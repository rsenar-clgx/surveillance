{{ config(
    materialized         = 'incremental',
    unique_key           = ['JOB_ID', 'mdl_name', 'qc_metric', 'qc_context', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags                 = ['intermediate', 'cp', 'pr', 'qc_results']
) }}

{#
  PREDICTION_COMPLETE intermediate QC results for core models (occ, cst, cns, csf).
  Applies all QC business rules against the current run's metrics and emits
  one row per QC check failure (or one success row per stage if all pass).

  Equivalent to logic in legacy cp_pr_qc_results.sql (the IF...INSERT blocks).
  QC rules evaluated:
    1. Record count drop > 5% vs. previous successful run
    2. Any null in predicted value columns (fill rate < 1.0)
    3. Distribution shift > 10% for any bin vs. previous run
    4. Unique value count checks for categorical columns (occ, cst)
  
  Downstream: mart_cp__pr_qc_results consumes this table.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                as JOB_ID,
        cast({{ cp_get_run_id('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }} as string) as RUN_ID,
        {{ cp_get_delta_date_as_date('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}     as RUN_DATE,
        'PREDICTION_COMPLETE'                                            as ML_EVENT_TYPE
),

base_date as (
    -- Previous successful run date (flexible base batch)
    select cast(RUN_DATE as string) as base_run_date
    from {{ ref('int_cp__pr_cns_ent_output_prev') }}
    limit 1
),

-- Rule 1: Record count must not drop >5% vs. baseline
record_count_failures as (
    {{ cp_qc_check_record_count(
        ref('int_cp__pr_qc_metrics_fillrate_all'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.05
    ) }}
),

-- Rule 2: No nulls allowed in predicted value columns
fill_rate_failures as (
    {{ cp_qc_check_fill_rate(
        ref('int_cp__pr_qc_metrics_fillrate_all'),
        '(select RUN_DATE from run_meta)'
    ) }}
),

-- Rule 3: Distribution shift must not exceed 10% for any bin
dist_shift_failures as (
    {{ cp_qc_check_dist_shift(
        ref('int_cp__pr_qc_metrics_dist_all'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.1
    ) }}
),

-- Rule 4: Unique value count for occ categorical columns
occ_unique_value_failures as (
    {{ cp_qc_check_unique_count(
        ref('int_cp__pr_occ_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        'occ', 'occ_predicted_occupancy_category_confidence_rank', 5
    ) }}
),

-- Rule 4b: Unique value count for cst categorical columns
cst_unique_value_failures as (
    {{ cp_qc_check_unique_count(
        ref('int_cp__pr_cst_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        'cst', 'cst_predicted_construction_type', 6
    ) }}
    union all
    {{ cp_qc_check_unique_count(
        ref('int_cp__pr_cst_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        'cst', 'cst_predicted_construction_type_confidence_rank', 5
    ) }}
),

all_failures as (
    select * from record_count_failures
    union all
    select * from fill_rate_failures
    union all
    select * from dist_shift_failures
    union all
    select * from occ_unique_value_failures
    union all
    select * from cst_unique_value_failures
)

select
    m.JOB_ID,
    f.mdl_label     as mdl_name,
    m.ML_EVENT_TYPE as event_type,
    f.qc_metric,
    f.qc_context,
    f.qc_flag       as qc_flag_type,
    f.qc_flag_desc,
    m.RUN_ID,
    m.RUN_DATE,
    current_datetime() as load_date_02
from all_failures f
cross join run_meta m

{% if is_incremental() %}
where m.RUN_DATE = {{ cp_get_delta_date_as_date('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}
{% endif %}
