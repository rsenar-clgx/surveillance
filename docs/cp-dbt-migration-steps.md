# CP Project: SQL to dbt Conversion — Step-by-Step Migration Log

**Date:** 2026-06-25  
**Project:** `idap_data_pipelines_us-surveillance-ampd_cp`  
**Output:** `dbt/cp/`  
**Guide:** `docs/config-driven-dbt-approach.md`

---

## Overview

Converted 149 legacy BigQuery procedural SQL scripts (AMPD Template v3.0) from the CP
(Collateral Protection) project into a fully config-driven dbt native structure.

### Source project structure analyzed

```
projects/idap_data_pipelines_us-surveillance-ampd_cp/
  00_Code/
    00_CT_Scripts/             External table CREATE OR REPLACE definitions
  01_Code/
    01_CT_Scripts/
      PREDICTION_COMPLETE/     VW_01_cp_pr_* view definitions (current run)
      PREDICTION_PRERUN/       VW_01_cp_pp_* view definitions
    01_TF_Scripts/
      PREDICTION_COMPLETE/     01_cp_pr_* load scripts (AMPD v3.0 procedural)
      PREDICTION_PRERUN/       01_cp_pp_* load scripts
    01_INS_Scripts/            Insert templates (not converted — template only)
  02_Code/
    02_CT_Scripts/
      PREDICTION_COMPLETE/     VW_02_cp_pr_* view definitions
      PREDICTION_PRERUN/       VW_02_cp_pp_* view definitions
    02_TF_Scripts/
      PREDICTION_COMPLETE/     QC metrics + QC results scripts
      PREDICTION_PRERUN/       QC metrics + QC results scripts
    02_INS_Scripts/            Insert templates (not converted — template only)
    02_Schemas/                VW_02_cp_qc_results view definitions
```

### Domain vocabulary

| Term | Meaning |
|------|---------|
| `pp` | PREDICTION_PRERUN — input data QC before model runs |
| `pr` | PREDICTION_COMPLETE — output data QC after model runs |
| `occ` | Occupancy model |
| `cst` | Construction Type model |
| `cns` | Census model |
| `csf` | Collateral Score Factor model |
| `cac` | Combined Assessment Combined model |
| `ent` | Enterprise version |
| `gov` | Government version |

### BigQuery datasets in legacy project

| Dataset | Purpose |
|---------|---------|
| `ampd_01_cp_pred_pre` | 01-layer PRERUN staging tables |
| `ampd_01_cp_pred_results` | 01-layer COMPLETE staging tables |
| `ampd_02_cp` | 02-layer QC metrics + results tables |
| `ampd_System_Logs` | System tracking, loading logs, pub/sub message log |

---

## Step 1 — Create dbt project root files

**Files created:**
- `dbt/cp/dbt_project.yml`
- `dbt/cp/packages.yml`

**`dbt_project.yml` key settings:**

```yaml
name: 'ampd_cp'
profile: 'ampd_cp'
models:
  ampd_cp:
    staging:
      +schema: "ampd_01_cp"
      +materialized: incremental
      +incremental_strategy: merge
    intermediate:
      +schema: "ampd_02_cp"
      +materialized: incremental
    marts:
      +schema: "ampd_02_cp"
      +materialized: table
```

**`packages.yml`:** adds `dbt_utils` (>=1.0.0) and `dbt_expectations` (>=0.9.0).

**Design rationale:**  
All 01-layer models materialize incrementally into `ampd_01_cp` schema.  
All 02-layer models target `ampd_02_cp` schema. No hardcoded project IDs — those
go in the dbt profile (`DBT_GCP_PROJECT` env var).

---

## Step 2 — Create config-driven pipeline YAML

**File created:** `dbt/cp/config/cp_pipeline.yml`

**What it captures:**

```
global:
  audit fields per layer (load_date_01 / load_date_02)
  lineage fields (RUN_ID, RUN_DATE, JOB_ID)
  QC thresholds (dist_shift 10%, record drop 5%, fill rate drop 10%)
  system_log_dataset / loading_log

datasets:
  staging_prerun, staging_complete, intermediate, marts

pipeline_stages:
  PREDICTION_PRERUN (pp) — pub/sub topics per model group
  PREDICTION_COMPLETE (pr) — pub/sub topics per model group

models (5 entries):
  occ, cst, cns, csf, cac
  Each entry defines:
    - versions (ent/gov)
    - combined_table flag
    - stages (pp/pr)
    - pubsub_topic (core = CP_TO_AMPD_QC_EVENTS, cac = CP_CAC_TO_AMPD_QC_EVENTS)
    - src_filter (ML source table name pattern per version)
    - unique_keys per metric type
    - qc_rules (unique value checks for categorical columns)

qc_result_tables (2 entries):
  02_cp_qc_results    — core models (occ/cst/cns/csf)
  02_cp_cac_qc_results — CAC model
```

**Design rationale:**  
Per `config-driven-dbt-approach.md`, "Config files map to source YAML, vars, and model
metadata." All per-model parameters that were previously hardcoded as `SET` statements
in each procedural script are now expressed once in config and referenced by macros.

---

## Step 3 — Create macros

**Files created in `dbt/cp/macros/`:**

### `cp_get_run_metadata.sql`

Three macros for resolving run context from `ampd_System_Logs.cp_qc_metrics_tracking`:

| Macro | Returns | Replaces legacy |
|-------|---------|----------------|
| `cp_get_run_id(event_type, pubsub_topic)` | `pipeline_run_uid` string | `SET RUN_ID = (SELECT pipeline_run_uid ...)` |
| `cp_get_delta_date(event_type, pubsub_topic)` | date as string | `SET DELTA_DATE = (SELECT CAST(...))` |
| `cp_get_delta_date_as_date(event_type, pubsub_topic)` | date type | same, used in WHERE clauses |

### `cp_incremental_filters.sql`

| Macro | Used in | Replaces |
|-------|---------|---------|
| `cp_staging_incremental_filter(event_type, pubsub_topic)` | `{% if is_incremental() %}` blocks | `CRITERIA_PROCEDURE` date-match logic |
| `cp_intermediate_incremental_filter(event_type, pubsub_topic)` | 02-layer `{% if is_incremental() %}` | same pattern for intermediate models |

### `cp_resolve_src_table.sql`

Resolves dynamic ML source table name from `ML_QC_pubsub_start_message_log` JSON payload.

Replaces the multi-step `EXECUTE IMMEDIATE` + `regexp_extract_all` + `UNNEST` pattern
used in every 01-layer load script to locate the ML output table.

### `cp_staging_model.sql`

Generic macro for the 01-layer load pattern. Documents the AMPD v3.0 contract:
`SELECT * + {JOB_ID, RUN_ID, RUN_DATE, load_date_01}` from ML source.

Used as documentation/contract reference; individual staging model files call
`source()` + `cp_staging_incremental_filter` + `cp_get_run_id` directly.

### `cp_qc_metrics_fillrate.sql`

Generates fill-rate metric computation (replaces the dynamic `INFORMATION_SCHEMA`
UNION ALL build pattern in `02_cp_pr_occ_ent_qc_metrics_fillrate.sql`).

Outputs per feature column: `ttl_cnt, notnull_cnt, fill_rate, uni_cnt`.

### `cp_qc_metrics_dist.sql`

Generates distribution metric computation from a list of `metric_configs`.

Replaces the repeated UNION ALL blocks (one per categorical/binned column) in
each `02_cp_*_qc_metrics_dist.sql` script.

### `cp_qc_metrics_stats.sql`

Generates statistical summary from a `column_configs` list.

Replaces UNION ALL per-column blocks in `02_cp_*_qc_metrics_stats.sql`.

### `cp_qc_validate.sql`

Five QC business rule macros — the `IF ... INSERT` conditional blocks extracted
from `cp_pr_qc_results.sql` and `cp_pp_qc_results.sql`:

| Macro | QC Rule |
|-------|---------|
| `cp_qc_check_record_count(...)` | Record count must not drop >5% vs. baseline |
| `cp_qc_check_fill_rate(...)` | No nulls in predicted value columns |
| `cp_qc_check_dist_shift(...)` | Distribution shift must not exceed 10% per bin |
| `cp_qc_check_unique_count(...)` | Categorical column must have expected distinct values |
| `cp_qc_check_fill_rate_drop(...)` | PRERUN: input fill rates must not drop >10% |

---

## Step 4 — Create sources.yml

**File created:** `dbt/cp/models/sources/sources.yml`

Three source groups registered:

```yaml
cp_system_logs       (ampd_System_Logs)
  - cp_qc_metrics_tracking        # run event log
  - ml_qc_pubsub_start_message_log # ML pub/sub payloads
  - 01_CP_Loading_Log             # audit log

cp_staging_complete  (ampd_01_cp_pred_results)
  - 12 tables: 01_cp_pr_{occ/cst/cns/csf/cac}_{ent/gov/combined}_output

cp_staging_prerun    (ampd_01_cp_pred_prerun)
  - 12 tables: 01_cp_pp_{occ/cst/cns/csf/cac}_{ent/gov/combined}_input
```

**Design rationale:**  
Replaces hardcoded dataset references (e.g., `` `ampd_01_cp_pred_results.01_cp_pr_occ_ent_output` ``)
with `{{ source('cp_staging_complete', '01_cp_pr_occ_ent_output') }}`.
Environment project IDs come from the dbt profile (`DBT_GCP_PROJECT`).

Freshness checks added to `cp_qc_metrics_tracking` (warn after 3 days, error after 7).

---

## Step 5 — Create PREDICTION_COMPLETE staging models (12 models)

**Files created in `dbt/cp/models/staging/cp/`:**

| dbt Model | Legacy Script | Source Table |
|-----------|--------------|-------------|
| `stg_cp__pr_occ_ent_output` | `01_cp_pr_occ_ent_output.sql` | `01_cp_pr_occ_ent_output` |
| `stg_cp__pr_occ_gov_output` | `01_cp_pr_occ_gov_output.sql` | `01_cp_pr_occ_gov_output` |
| `stg_cp__pr_occ_output` | `01_cp_pr_cst_output@01_cp_pr_occ_output.sql` | `01_cp_pr_occ_output` |
| `stg_cp__pr_cst_ent_output` | `01_cp_pr_cst_ent_output.sql` | `01_cp_pr_cst_ent_output` |
| `stg_cp__pr_cst_gov_output` | `01_cp_pr_cst_gov_output.sql` | `01_cp_pr_cst_gov_output` |
| `stg_cp__pr_cst_output` | `01_cp_prediction_loadtables@01_cp_pr_cst_output.sql` | `01_cp_pr_cst_output` |
| `stg_cp__pr_cns_ent_output` | `01_cp_pr_cns_ent_output.sql` | `01_cp_pr_cns_ent_output` |
| `stg_cp__pr_cns_gov_output` | `01_cp_pr_cns_gov_output.sql` | `01_cp_pr_cns_gov_output` |
| `stg_cp__pr_csf_ent_output` | `01_cp_pr_csf_ent_output.sql` | `01_cp_pr_csf_ent_output` |
| `stg_cp__pr_csf_gov_output` | `01_cp_pr_csf_gov_output.sql` | `01_cp_pr_csf_gov_output` |
| `stg_cp__pr_cac_ent_output` | `01_cp_pr_cac_ent_output.sql` | `01_cp_pr_cac_ent_output` |
| `stg_cp__pr_cac_gov_output` | `01_cp_pr_cac_gov_output.sql` | `01_cp_pr_cac_gov_output` |

**Pattern applied to each model:**

```sql
{{ config(materialized='incremental', unique_key=['srb_key', 'RUN_DATE'], ...) }}

with source as (
    select * from {{ source('cp_staging_complete', '<table>') }}
    {% if is_incremental() %}
    where {{ cp_staging_incremental_filter('<event_type>', '<pubsub_topic>') }}
    {% endif %}
)
select
    cast(unix_seconds(current_timestamp()) as string) as JOB_ID,
    src.*,
    {{ cp_get_run_id(...) }}                          as RUN_ID,
    cast({{ cp_get_delta_date(...) }} as date)        as RUN_DATE,
    current_datetime()                                as load_date_01
from source src
```

**What was eliminated:**
- ~600 lines of `DECLARE`/`SET` initialization boilerplate
- `EXECUTE IMMEDIATE` staging table create/drop pattern
- Step 1 → Step 99 procedural flow
- Loading log INSERT blocks (handled by dbt run logging)
- Duplicate check (`_dupchk_step2`) blocks — replaced by dbt `unique_combination_of_columns` tests

---

## Step 6 — Create PREDICTION_PRERUN staging models (12 models)

Same pattern as Step 5 but sourcing from `cp_staging_prerun` / `ampd_01_cp_pred_pre`.

| dbt Model | Source Table |
|-----------|-------------|
| `stg_cp__pp_occ_ent_input` | `01_cp_pp_occ_ent_input` |
| `stg_cp__pp_occ_gov_input` | `01_cp_pp_occ_gov_input` |
| `stg_cp__pp_occ_input` | `01_cp_pp_occ_input` |
| `stg_cp__pp_cst_ent_input` | `01_cp_pp_cst_ent_input` |
| `stg_cp__pp_cst_gov_input` | `01_cp_pp_cst_gov_input` |
| `stg_cp__pp_cst_input` | `01_cp_pp_cst_input` |
| `stg_cp__pp_cns_ent_input` | `01_cp_pp_cns_ent_input` |
| `stg_cp__pp_cns_gov_input` | `01_cp_pp_cns_gov_input` |
| `stg_cp__pp_csf_ent_input` | `01_cp_pp_csf_ent_input` |
| `stg_cp__pp_csf_gov_input` | `01_cp_pp_csf_gov_input` |
| `stg_cp__pp_cac_ent_input` | `01_cp_pp_cac_ent_input` |
| `stg_cp__pp_cac_gov_input` | `01_cp_pp_cac_gov_input` |

**Staging YAML** (`staging_cp.yml`) adds `not_null` tests on `srb_key` and `RUN_DATE`,
plus `dbt_utils.unique_combination_of_columns` on `[srb_key, RUN_DATE]` for all 24 models.

---

## Step 7 — Create `_prev` intermediate view models (20 views)

**Files created:** `int_cp__{pr|pp}_{model}_{version}_{io}_prev.sql`

These replace the `VW_01_cp_*_prev` view definitions from `01_Code/01_CT_Scripts/`.

**Pattern:** Join the staging table with the QC results mart to find the last
`QC_VALIDATION_SUCCESS` run, then filter the staging table to that run's records.

```sql
{{ config(materialized='view') }}

with last_success as (
    select pipeline_run_uid, run_date, run_sequence_id,
           row_number() over (order by run_sequence_id desc) as rn
    from {{ ref('mart_cp__pr_qc_results') }}
    where response_type = 'PREDICTION_COMPLETE'
      and event_type    = 'QC_VALIDATION_SUCCESS'
),
prev_run as (select pipeline_run_uid, run_date from last_success where rn = 1)

select stg.*
from {{ ref('stg_cp__pr_occ_ent_output') }} stg
join prev_run on cast(stg.RUN_ID as string) = prev_run.pipeline_run_uid
             and cast(stg.RUN_DATE as string) = prev_run.run_date
```

**10 pr models:** occ_ent, occ_gov, cst_ent, cst_gov, cns_ent, cns_gov, csf_ent, csf_gov, cac_ent, cac_gov  
**10 pp models:** same pattern, referencing `stg_cp__pp_*` and `mart_cp__pp_qc_results`

---

## Step 8 — Create QC fill-rate intermediate models (20 models)

**Files created:** `int_cp__{pr|pp}_{model}_{version}_qc_metrics_fillrate.sql`

Replaces: `02_cp_{pr|pp}_{model}_{version}_qc_metrics_fillrate.sql`

**Pattern per model:**
```sql
{{ config(materialized='incremental', unique_key=['mdl_name','mdl_version','feature_name','RUN_DATE']) }}

with run_meta as ( ... cp_get_run_id / cp_get_delta_date ... ),
source_data as (
    select * from {{ ref('stg_cp__{stage}_{model}_{version}_output') }}
    {% if is_incremental() %} where {{ cp_intermediate_incremental_filter(...) }} {% endif %}
),
fillrate_by_feature as (
    select JOB_ID, mdl_name, mdl_version, feature_name,
           ttl_cnt, notnull_cnt,
           round(safe_divide(notnull_cnt, ttl_cnt), 3) as fill_rate,
           uni_cnt, RUN_ID, RUN_DATE, current_datetime() as load_date_02
    from run_meta cross join (
        -- UNPIVOT pattern: one row per feature column
        select column_name as feature_name, count(*) as ttl_cnt, ...
        from source_data unpivot(column_value for column_name in (...))
        group by column_name
    ) cols
)
select * from fillrate_by_feature
```

**10 pr models:** occ_ent, occ_gov, cst_ent, cst_gov, cns_ent, cns_gov, csf_ent, csf_gov, cac_ent, cac_gov  
**10 pp models:** same, using input staging refs

---

## Step 9 — Create QC distribution intermediate models (20 models)

**Files created:** `int_cp__{pr|pp}_{model}_{version}_qc_metrics_dist.sql`

Replaces: `02_cp_{pr|pp}_{model}_{version}_qc_metrics_dist.sql`

**Pattern per model:** One CTE per categorical/binned metric column (UNION ALL), each computing `metric_cnt` and `metric_per` (proportion) per `metric_bin`.

Example for occ_ent (3 metrics):
- `occ_predicted_occupancy_category` — direct group by
- `occ_predicted_occupancy_category_confidence_score` — binned with CASE WHEN (<20, 20-40, 40-60, 60-80, 80-100)
- `occ_predicted_occupancy_category_confidence_rank` — cast to string, group by

**20 models** covering all model/version/stage combinations.

---

## Step 10 — Create QC stats intermediate models (6 models)

**Files created:** `int_cp__{pr|pp}_{occ|cst|cns}_qc_metrics_stats.sql`

Replaces: `02_cp_{pr|pp}_{model}_qc_metrics_stats.sql` (uses combined output/input table, not per-version)

**Pattern:** UNION ALL of per-column aggregates:
```sql
select '{col}' as var_name, count(*) as ttl_cnt,
       countif({col} is not null) as notnull_cnt,
       countif({col} is null) as isnull_cnt,
       count(distinct {col}) as uni_cnt,
       cast(min({col}) as string) as min_value,   -- if include_min_max
       cast(max({col}) as string) as max_value,
       cast(round(avg(...), 2) as string) as avg_value  -- if include_avg
```

**6 models:** pr_occ, pr_cst, pr_cns, pp_occ, pp_cst, pp_cns

---

## Step 11 — Create combined union view models (8 views)

**Files created:** union view models in `intermediate/cp/`

These replace the `VW_02_cp_*` view DDL scripts from `02_Code/02_CT_Scripts/`.

| dbt Model | Legacy View | Union of |
|-----------|------------|---------|
| `int_cp__pr_qc_metrics_fillrate_all` | `VW_02_cp_pr_qc_metrics_fillrate` | 8 per-model fillrate tables (core) |
| `int_cp__pr_qc_metrics_dist_all` | `VW_02_cp_pr_qc_metrics_dist` | 8 per-model dist tables (core) |
| `int_cp__pr_cac_qc_metrics_fillrate` | `VW_02_cp_pr_cac_qc_metrics_fillrate` | 2 CAC fillrate tables |
| `int_cp__pr_cac_qc_metrics_dist` | `VW_02_cp_pr_cac_qc_metrics_dist` | 2 CAC dist tables |
| `int_cp__pp_qc_metrics_fillrate_all` | `VW_02_cp_pp_qc_metrics_fillrate` | 8 per-model fillrate tables (core) |
| `int_cp__pp_qc_metrics_dist_all` | `VW_02_cp_pp_qc_metrics_dist` | 8 per-model dist tables (core) |
| `int_cp__pp_cac_qc_metrics_fillrate` | *(CAC prerun fillrate)* | 2 CAC fillrate tables |
| `int_cp__pp_cac_qc_metrics_dist` | *(CAC prerun dist)* | 2 CAC dist tables |

All materialize as `view` — same semantics as legacy CREATE VIEW DDL.

---

## Step 12 — Create intermediate QC results models (4 models)

**Files created:** `int_cp__{pr|pp}_{core|cac}_qc_intmd_results.sql`

Replaces: The `IF ... INSERT INTO ampd_02_cp.02_cp_qc_intmd_results` conditional blocks
inside `cp_pr_qc_results.sql`, `cp_pr_cac_qc_results.sql`, `cp_pp_qc_results.sql`, `cp_pp_cac_qc_results.sql`.

**Pattern:** Uses `cp_qc_validate.sql` macros to evaluate each rule as a SELECT
(returns rows only on failure), then UNIONs all failure rows:

```sql
with record_count_failures as ( {{ cp_qc_check_record_count(...) }} ),
fill_rate_failures         as ( {{ cp_qc_check_fill_rate(...) }} ),
dist_shift_failures        as ( {{ cp_qc_check_dist_shift(...) }} ),
occ_unique_value_failures  as ( {{ cp_qc_check_unique_count(...) }} ),
...
all_failures as (union all of above)

select m.JOB_ID, f.mdl_label, m.ML_EVENT_TYPE, f.qc_metric, f.qc_context,
       f.qc_flag, f.qc_flag_desc, m.RUN_ID, m.RUN_DATE, current_datetime()
from all_failures f cross join run_meta m
```

**QC rules by model type:**

| Rule | Core (pr) | CAC (pr) | Core (pp) | CAC (pp) |
|------|-----------|----------|-----------|----------|
| Record count drop >5% | ✓ | ✓ | ✓ | ✓ |
| Predicted value nulls | ✓ | ✓ | — | ✓ |
| Distribution shift >10% | ✓ | ✓ | ✓ | ✓ |
| Unique value count (occ) | ✓ | — | — | — |
| Unique value count (cst) | ✓ | — | — | — |
| Fill rate drop >10% (input) | — | — | ✓ | — |

---

## Step 13 — Create mart models (4 models)

**Files created in `dbt/cp/models/marts/cp/`:**

| dbt Model | Legacy Table | Event Type | Pub/Sub Topic |
|-----------|-------------|-----------|--------------|
| `mart_cp__pr_qc_results` | `02_cp_qc_results` | PREDICTION_COMPLETE | CP_TO_AMPD_QC_EVENTS |
| `mart_cp__pr_cac_qc_results` | `02_cp_cac_qc_results` | PREDICTION_COMPLETE | CP_CAC_TO_AMPD_QC_EVENTS |
| `mart_cp__pp_qc_results` | `02_cp_qc_results` (pp rows) | PREDICTION_PRERUN | CP_TO_AMPD_QC_EVENTS |
| `mart_cp__pp_cac_qc_results` | `02_cp_cac_qc_results` (pp rows) | PREDICTION_PRERUN | CP_CAC_TO_AMPD_QC_EVENTS |

**Pattern:** Reads from `int_cp__*_qc_intmd_results`, aggregates all failure rows into
a single pass/fail verdict per run:

```sql
{{ config(
    materialized='incremental', unique_key=['run_sequence_id'],
    partition_by={'field': 'run_date', 'data_type': 'date'},
    cluster_by=['response_type', 'event_type']
) }}

...
verdict as (
    select
        m.JOB_ID,
        case when count(f.qc_flag_type) > 0 then 'QC_VALIDATION_FAILURE'
             else 'QC_VALIDATION_SUCCESS' end as event_type,
        string_agg(concat(mdl>>metric:desc), ' ') as pass_or_fail_desc,
        (select coalesce(max(run_sequence_id),0)+1 from {{ this }}) as run_sequence_id,
        ...
    from run_meta m left join failures f on true
    group by ...
)
```

**Legacy filtered views** (`VW_02_cp_qc_results`, `VW_02_cp_cac_qc_results`) are replaced
by querying the mart directly with `ORDER BY run_sequence_id DESC LIMIT 1` at the
consumer layer (Tableau, ad-hoc).

---

## Output file counts

| Location | Files | Purpose |
|----------|-------|---------|
| `dbt_project.yml` | 1 | Project config |
| `packages.yml` | 1 | dbt_utils, dbt_expectations |
| `config/cp_pipeline.yml` | 1 | Config-driven model metadata |
| `macros/` | 8 | Reusable scaffolding macros |
| `models/sources/` | 1 | Source registrations |
| `models/staging/cp/` | 25 | 24 SQL models + 1 YAML |
| `models/intermediate/cp/` | 79 | 78 SQL models + 1 YAML |
| `models/marts/cp/` | 5 | 4 SQL models + 1 YAML |
| **Total** | **121** | |

---

## Layer mapping summary

```
Legacy                          →  dbt
─────────────────────────────────────────────────────────────────────
00_CT_Template.sql              →  sources.yml (external table source)
VW_01_cp_*_{current}.sql        →  (implicit — stg models ARE the latest-run view)
VW_01_cp_*_prev.sql             →  int_cp__*_prev.sql (view, joins mart for QC filter)
01_cp_*_loadtables.sql          →  (orchestration — replaced by dbt run order)
01_cp_pr_*.sql (load scripts)   →  stg_cp__pr_*.sql (incremental, merge)
01_cp_pp_*.sql (load scripts)   →  stg_cp__pp_*.sql (incremental, merge)
02_cp_*_qc_metrics_fillrate.sql →  int_cp__*_qc_metrics_fillrate.sql
02_cp_*_qc_metrics_dist.sql     →  int_cp__*_qc_metrics_dist.sql
02_cp_*_qc_metrics_stats.sql    →  int_cp__*_qc_metrics_stats.sql
VW_02_cp_pr_qc_metrics_*.sql    →  int_cp__pr_qc_metrics_*_all.sql (union view)
cp_pr_qc_results.sql (IF blocks)→  int_cp__pr_qc_intmd_results.sql
cp_pp_qc_results.sql (IF blocks)→  int_cp__pp_qc_intmd_results.sql
02_cp_qc_results (table)        →  mart_cp__pr/pp_qc_results.sql
02_cp_cac_qc_results (table)    →  mart_cp__pr/pp_cac_qc_results.sql
VW_02_cp_qc_results.sql         →  (query mart directly with LIMIT 1)
01_INS_Template.sql             →  (not converted — insert-only template, no logic)
02_INS_Template.sql             →  (not converted — insert-only template, no logic)
```

---

## What was eliminated vs. what was preserved

### Eliminated (moved to macros/config)
- ~600-line `DECLARE`/`SET` initialization blocks per script
- `EXECUTE IMMEDIATE` staging table create/drop/count/check pattern
- Step 1 → Step 99 procedural execution flow
- Loading log INSERT/error handling boilerplate
- `_stg` and `_dupchk_step2` temp table management
- `@@query_label` GCP cost tracking SET statements
- Hardcoded `ampd_System_Logs` dataset references
- Hardcoded project IDs in table backtick paths

### Preserved (in model SQL — business logic)
- QC threshold values (5%, 10%) → `config/cp_pipeline.yml` (configurable)
- Distribution bin CASE WHEN expressions per model
- Confidence score bucketing logic (<20, 20-40, 40-60, 60-80, 80-100)
- Expected distinct value counts (6 for cst_type, 5 for confidence_rank)
- Record-level QC check conditions per model
- Fill rate nullability rules per model/version

---

## How to run

```bash
cd dbt/cp

# Install packages
dbt deps

# Parse and validate
dbt parse

# Run all models
dbt run --select ampd_cp

# Run by layer
dbt run --select tag:staging
dbt run --select tag:intermediate
dbt run --select tag:marts

# Run by pipeline stage
dbt run --select tag:pr
dbt run --select tag:pp

# Run single domain
dbt run --select tag:staging,tag:pr,occ

# Test all
dbt test --select ampd_cp

# Source freshness
dbt source freshness
```

---

## Notes and known non-conforming elements

1. **Dynamic ML source table resolution** — The legacy scripts use `regexp_extract_all`
   on `ML_QC_pubsub_start_message_log.data_sets` JSON to find the current ML output
   table at runtime. In dbt, this is handled by `cp_resolve_src_table` macro but
   requires the ML system to expose a stable table reference. Recommended: have the
   ML pipeline always write to a fixed table name (e.g., `cp_occ_ent_current`).

2. **`_stg` staging tables** — Legacy scripts use `ampd_System_Logs.*_stg` temp tables
   as an intermediate step. dbt's incremental merge strategy eliminates the need for
   these entirely.

3. **Loading log** — `ampd_System_Logs.01_CP_Loading_Log` is not written to by dbt
   models. dbt's run results and artifact store replace this audit log. If the loading
   log is required for downstream consumers, add a post-hook.

4. **`cp_pp_qc_results_temp.sql` / `cp_pr_qc_results_temp.sql`** — These were
   identified as temporary staging scripts used during development. They are not
   converted to permanent dbt models.
