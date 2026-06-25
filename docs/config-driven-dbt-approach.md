# Config-Driven Approach for AMPD Pipelines (DBT-Compatible)

## Purpose
This document defines a config-driven implementation pattern for AMPD data pipelines that is fully compatible with DBT workflow conventions.

It complements:
- [docs/dbt-unification-architecture-plan.md](docs/dbt-unification-architecture-plan.md)
- [docs/dbt-unification-architecture-plan-visual.md](docs/dbt-unification-architecture-plan-visual.md)
- [docs/reusable-code-analysis.md](docs/reusable-code-analysis.md)

## Goal
Standardize reusable pipeline behavior through configuration and macros while preserving domain-specific business transformations in DBT model SQL.

## DBT Compatibility Summary
This approach is compatible with DBT because it maps directly to native DBT concepts:
- Config files map to source YAML, vars, and model metadata
- Reusable logic maps to macros
- Domain transformations stay in model SQL files
- Data quality maps to DBT generic and singular tests
- Environments map to DBT profiles and targets

## Core Design Principles
1. Configuration-first for reusable behavior
2. SQL-first for domain business logic
3. Macro-based abstraction for repeated transformation scaffolding
4. Test-first validation for data quality and parity
5. Environment abstraction through DBT profiles and vars (no hardcoded project IDs)

## Recommended DBT Project Structure
```text
/dbt_project
  dbt_project.yml
  packages.yml
  macros/
    casts.sql
    incremental.sql
    lineage.sql
    naming.sql
    dq_checks.sql
  models/
    sources/
      sources.yml
    staging/
      <domain>/
        stg_<domain>__*.sql
        staging_<domain>.yml
    intermediate/
      <domain>/
        int_<domain>__*.sql
        intermediate_<domain>.yml
    marts/
      <domain>/
        mart_<domain>__*.sql
        marts_<domain>.yml
  seeds/
  tests/
  snapshots/
  analyses/
```

## Layer Mapping from Current Pattern to DBT
- Legacy 00 tables -> DBT sources (or external table management + sources)
- Legacy 01 tables -> DBT staging models
- Legacy 02 tables -> DBT intermediate/marts models

This preserves the same conceptual contract described in [ampd_surveillance.md](ampd_surveillance.md).

## What Moves into Configuration

### 1) Source Configuration
- Source dataset and relation mapping
- External file URI pattern
- File format options (delimiter, header rows, quote handling)
- Freshness expectations

### 2) Schema and Casting Configuration
- Column type map
- Date parsing rules
- Safe cast policy
- Null/default policy

### 3) Incremental Loading Configuration
- Materialization strategy (incremental/table/view)
- Unique key(s)
- Delta column expression
- Lookback window
- Truncate/update/criteria mode semantics

### 4) Naming and Routing Configuration
- Domain-to-schema mapping
- Model naming conventions
- Layer-specific schema and alias behavior

### 5) Audit and Lineage Configuration
- load_date_01/load_date_02 policy (or canonical equivalents)
- source_filename derivation pattern
- run_date extraction pattern

### 6) Data Quality Configuration
- Required tests by layer
- Uniqueness and null checks
- Duplicate threshold checks
- Row-count guardrails

## What Stays in Model SQL
- Domain-specific joins
- Business rule calculations
- KPI and metric formulas
- Domain anomaly logic that is intentionally not generic

## Example Config Schema (YAML)
```yaml
version: 1

global:
  timezone: "UTC"
  audit:
    load_date_field_by_layer:
      staging: "load_date_01"
      marts: "load_date_02"
    lineage_fields:
      - "source_filename"
      - "run_date"

projects:
  - name: "HPI"
    domain: "hpi"
    source:
      dataset: "ampd_00_HPI"
      table_pattern: "00_HPI_*"
      external:
        format: "csv"
        delimiter: ","
        skip_leading_rows: 1
    models:
      staging_schema: "ampd_01_HPI"
      marts_schema: "ampd_02_HPI"
    incremental:
      mode: "criteria"
      unique_keys: ["loan_id", "run_date"]
      delta_expr: "run_date"
      lookback_days: 7
    casting:
      policy: "safe_cast"
      date_patterns:
        - "%Y%m%d"
        - "%F"
    quality:
      required_tests:
        - "not_null"
        - "unique_combination"
        - "accepted_values"
```

## DBT Macro Contract (Recommended)
Create a small, stable macro API used by models:
- `apply_cast_map(config_node)`
- `build_incremental_filter(config_node)`
- `inject_lineage_fields(config_node)`
- `inject_audit_fields(layer, config_node)`
- `resolve_target_schema(domain, layer)`
- `apply_dedupe(unique_keys, order_expr)`

These macros should be deterministic and side-effect free, making SQL behavior testable.

## Concrete Example: Ad Hoc Model Factory (Config-Driven)
This example shows how an analyst-defined ad hoc request is expressed in config and then rendered into DBT-native model and test files before `dbt parse` runs.

### 1) Ad Hoc Config Entry (YAML)
```yaml
version: 1

adhoc_models:
  - model_id: "hpi_weekly_price_spike_monitor"
    enabled: true
    domain: "hpi"
    owner: "surveillance-analytics@team"
    purpose: "Detect ZIP-level week-over-week median price spikes"
    tags: ["adhoc", "hpi", "surveillance"]
    lifecycle:
      created_at: "2026-06-25"
      expires_on: "2026-09-30"
      approval_ticket: "SURV-1842"
    source:
      from_model: "int_hpi__sales_base"
    select:
      dimensions:
        - "zip_code"
        - "week_end_date"
      metrics:
        - name: "median_sale_price"
          expr: "approx_quantiles(sale_price, 100)[offset(50)]"
        - name: "sale_count"
          expr: "count(*)"
    windows:
      - name: "prev_week_median"
        expr: "lag(median_sale_price) over (partition by zip_code order by week_end_date)"
    derived:
      - name: "wow_spike_pct"
        expr: "safe_divide(median_sale_price - prev_week_median, prev_week_median)"
      - name: "is_spike"
        expr: "case when wow_spike_pct >= 0.15 and sale_count >= 20 then true else false end"
    materialization:
      type: "incremental"
      unique_key: ["zip_code", "week_end_date"]
      partition_by:
        field: "week_end_date"
        data_type: "date"
      cluster_by: ["zip_code"]
      incremental:
        delta_expr: "week_end_date"
        lookback_days: 14
    quality:
      tests:
        - type: "not_null"
          column: "zip_code"
        - type: "not_null"
          column: "week_end_date"
        - type: "unique_combination"
          columns: ["zip_code", "week_end_date"]
        - type: "accepted_values"
          column: "is_spike"
          values: [true, false]
```

### 2) Generated DBT Model (Produced Pre-Parse)
Generated file path:
- `models/adhoc/generated/adhoc_hpi_weekly_price_spike_monitor.sql`

Example generated SQL:
```sql
{{ config(
    materialized='incremental',
    unique_key=['zip_code', 'week_end_date'],
    partition_by={'field': 'week_end_date', 'data_type': 'date'},
    cluster_by=['zip_code'],
    tags=['adhoc', 'hpi', 'surveillance']
) }}

with base as (
    select
        zip_code,
        week_end_date,
        sale_price
    from {{ ref('int_hpi__sales_base') }}
    {% if is_incremental() %}
      where week_end_date >= date_sub(current_date(), interval 14 day)
    {% endif %}
),
agg as (
    select
        zip_code,
        week_end_date,
        approx_quantiles(sale_price, 100)[offset(50)] as median_sale_price,
        count(*) as sale_count
    from base
    group by 1, 2
),
win as (
    select
        *,
        lag(median_sale_price) over (partition by zip_code order by week_end_date) as prev_week_median
    from agg
)
select
    zip_code,
    week_end_date,
    median_sale_price,
    sale_count,
    prev_week_median,
    safe_divide(median_sale_price - prev_week_median, prev_week_median) as wow_spike_pct,
    case when safe_divide(median_sale_price - prev_week_median, prev_week_median) >= 0.15
              and sale_count >= 20 then true else false end as is_spike,
    current_timestamp() as load_ts
from win
```

### 3) Generated DBT Tests YAML (Produced Pre-Parse)
Generated file path:
- `models/adhoc/generated/schema.adhoc.yml`

Example generated YAML:
```yaml
version: 2

models:
  - name: adhoc_hpi_weekly_price_spike_monitor
    description: "Ad hoc spike monitor for HPI weekly median sale price"
    columns:
      - name: zip_code
        tests: [not_null]
      - name: week_end_date
        tests: [not_null]
      - name: is_spike
        tests:
          - accepted_values:
              values: [true, false]
    tests:
      - dbt_utils.unique_combination_of_columns:
          combination_of_columns: [zip_code, week_end_date]
```

### 4) Parse and Run Workflow
1. Add or update ad hoc config entry.
2. Run generator:
   - `dbt run-operation generate_adhoc_models --args '{"config_path": "config/adhoc_models.yml"}'`
3. Validate generated artifacts:
   - `dbt parse`
4. Execute ad hoc model:
   - `dbt run --select adhoc_hpi_weekly_price_spike_monitor`
5. Validate quality:
   - `dbt test --select adhoc_hpi_weekly_price_spike_monitor`

### 5) Governance Guardrails for Ad Hoc
- Require `owner`, `purpose`, `approval_ticket`, and `expires_on` in config.
- Reject generation if required tests are missing.
- Reject generation when unsupported SQL expressions are detected.
- Tag all generated models with `adhoc` for selector isolation.
- Add scheduled cleanup for expired ad hoc models.

### 6) Macro Implementation Example for Ad Hoc
The following example shows exactly how macros parse the ad hoc config node and render SQL fragments that the generated model uses.

Example macro file:
- `macros/adhoc_factory.sql`

```sql
{% macro get_adhoc_node(model_id) %}
  {% set cfg = var('ampd_config') %}
  {% if 'adhoc_models' not in cfg %}
    {{ exceptions.raise_compiler_error('ampd_config.adhoc_models is missing') }}
  {% endif %}

  {% for node in cfg['adhoc_models'] %}
    {% if node['model_id'] == model_id %}
      {{ return(node) }}
    {% endif %}
  {% endfor %}

  {{ exceptions.raise_compiler_error('Unknown ad hoc model_id: ' ~ model_id) }}
{% endmacro %}

{% macro render_adhoc_dimensions(node) %}
  {{ return(node['select']['dimensions'] | join(',\n        ')) }}
{% endmacro %}

{% macro render_adhoc_metrics(node) %}
  {% set rendered = [] %}
  {% for metric in node['select']['metrics'] %}
    {% do rendered.append(metric['expr'] ~ ' as ' ~ metric['name']) %}
  {% endfor %}
  {{ return(rendered | join(',\n        ')) }}
{% endmacro %}

{% macro build_adhoc_incremental_filter(node) %}
  {% if 'incremental' not in node['materialization'] %}
    {{ return('1=1') }}
  {% endif %}

  {% set delta_expr = node['materialization']['incremental']['delta_expr'] %}
  {% set lookback_days = node['materialization']['incremental']['lookback_days'] %}
  {{ return(delta_expr ~ ' >= date_sub(current_date(), interval ' ~ lookback_days ~ ' day)') }}
{% endmacro %}

{% macro render_adhoc_model_config(node) %}
  {{
    return({
      'materialized': node['materialization']['type'],
      'unique_key': node['materialization']['unique_key'],
      'partition_by': node['materialization']['partition_by'],
      'cluster_by': node['materialization']['cluster_by'],
      'tags': node['tags']
    })
  }}
{% endmacro %}
```

Example generated model using the macros:
- `models/adhoc/generated/adhoc_hpi_weekly_price_spike_monitor.sql`

```sql
{% set node = get_adhoc_node('hpi_weekly_price_spike_monitor') %}

{{ config(**render_adhoc_model_config(node)) }}

with base as (
    select
        zip_code,
        week_end_date,
        sale_price
    from {{ ref(node['source']['from_model']) }}
    {% if is_incremental() %}
      where {{ build_adhoc_incremental_filter(node) }}
    {% endif %}
),
agg as (
    select
        {{ render_adhoc_dimensions(node) }},
        {{ render_adhoc_metrics(node) }}
    from base
    group by 1, 2
)
select * from agg
```

Key behavior:
- `get_adhoc_node` parses the correct config node by `model_id`.
- `render_adhoc_metrics` converts metric config into executable SQL select expressions.
- `build_adhoc_incremental_filter` generates the incremental predicate from config.
- `render_adhoc_model_config` maps config values into DBT `config(...)` arguments.

## DBT Workflow Compatibility

### Development
1. Add or update domain config
2. Build or update model SQL using shared macros
3. Run local validation:
   - `dbt deps`
   - `dbt parse`
   - `dbt run --select <domain>`
   - `dbt test --select <domain>`

### CI/CD
1. Parse and compile checks
2. Domain-scoped run in integration target
3. Full test suite with failure gates
4. Promotion with target-specific profiles

### Production
- Use target profiles per environment (dev/int/prd)
- Pass environment-specific values via vars and profiles
- Avoid hardcoded cross-environment project references

## Migration Implementation Steps
1. Define baseline config schema and macro contracts
2. Build a metadata inventory from current SQL assets
3. Select pilot domains:
   - template-heavy low complexity
   - incremental medium complexity
   - dynamic SQL high complexity
4. Migrate pilot domains to DBT models using config + macros
5. Run dual-run parity checks against legacy outputs
6. Expand domain-by-domain until full cutover

## Validation Requirements
Each migrated domain must pass:
- Row-count parity checks
- Key-level uniqueness parity
- Null profile parity
- Aggregate checksum parity at agreed grain
- Data owner sign-off

## Risks and Mitigations

Risk: Over-abstracting business logic into macros
- Mitigation: keep macros for framework behavior only; keep business rules in model SQL

Risk: Inconsistent audit field naming across legacy domains
- Mitigation: adopt canonical audit contract with compatibility aliases during transition

Risk: Dynamic procedural SQL cannot map 1:1 to one model
- Mitigation: split into staged models + shared macros + DBT tests

Risk: Environment coupling in existing SQL
- Mitigation: externalize all environment details into profiles and vars

## Definition of Done for Config-Driven DBT
A domain is complete when:
- Reusable scaffolding is represented by config + macros
- Domain transformations are represented by DBT models
- Tests pass in target environment
- Output parity is validated and signed off
- Legacy scheduled SQL is either retired or replaced by DBT orchestration

## Recommended Next Step
Use this document as the implementation contract for a pilot domain and create the first DBT config pack plus macro baseline before broader migration.
