{{ config(
    materialized         = 'incremental',
    unique_key           = ['JOB_ID', 'mdl_name', 'qc_metric', 'qc_context', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags                 = ['intermediate', 'cp', 'pr', 'qc_results', 'cac']
) }}

{#
  PREDICTION_COMPLETE intermediate QC results for CAC models (cac ent + gov).
  Triggered by CP_CAC_TO_AMPD_QC_EVENTS pub/sub topic.

  QC rules evaluated:
    1. Record count drop > 5% vs. previous successful run
    2. Any null in predicted value columns
    3. Distribution shift > 10% for any bin

  Equivalent to legacy cp_pr_cac_qc_results.sql.
  Downstream: mart_cp__pr_cac_qc_results consumes this table.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                   as JOB_ID,
        cast({{ cp_get_run_id('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }} as string) as RUN_ID,
        {{ cp_get_delta_date_as_date('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }}     as RUN_DATE,
        'PREDICTION_COMPLETE'                                               as ML_EVENT_TYPE
),

base_date as (
    select cast(RUN_DATE as string) as base_run_date
    from {{ ref('int_cp__pr_cac_ent_output_prev') }}
    limit 1
),

record_count_failures as (
    {{ cp_qc_check_record_count(
        ref('int_cp__pr_cac_qc_metrics_fillrate'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.05
    ) }}
),

fill_rate_failures as (
    {{ cp_qc_check_fill_rate(
        ref('int_cp__pr_cac_qc_metrics_fillrate'),
        '(select RUN_DATE from run_meta)'
    ) }}
),

dist_shift_failures as (
    {{ cp_qc_check_dist_shift(
        ref('int_cp__pr_cac_qc_metrics_dist'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.1
    ) }}
),

all_failures as (
    select * from record_count_failures
    union all
    select * from fill_rate_failures
    union all
    select * from dist_shift_failures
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
where m.RUN_DATE = {{ cp_get_delta_date_as_date('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }}
{% endif %}
