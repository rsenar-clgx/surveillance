{{ config(
    materialized         = 'incremental',
    unique_key           = ['JOB_ID', 'mdl_name', 'qc_metric', 'qc_context', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags                 = ['intermediate', 'cp', 'pp', 'qc_results']
) }}

{#
  PREDICTION_PRERUN intermediate QC results for core models (occ, cst, cns, csf).

  QC rules evaluated:
    1. Fill rate drop > 10% vs. previous run (input data degradation)
    2. Distribution shift > 10% for any input feature bin
    3. Input volume drop > 5% vs. previous run

  Equivalent to legacy cp_pp_qc_results.sql.
  Downstream: mart_cp__pp_qc_results consumes this table.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)               as JOB_ID,
        cast({{ cp_get_run_id('PREDICTION_PRERUN', 'CP_TO_AMPD_QC_EVENTS') }} as string) as RUN_ID,
        {{ cp_get_delta_date_as_date('PREDICTION_PRERUN', 'CP_TO_AMPD_QC_EVENTS') }}     as RUN_DATE,
        'PREDICTION_PRERUN'                                             as ML_EVENT_TYPE
),

base_date as (
    select cast(RUN_DATE as string) as base_run_date
    from {{ ref('int_cp__pp_cst_ent_input_prev') }}
    limit 1
),

-- Rule 1: Fill rate on input features must not drop >10%
cst_fill_rate_failures as (
    {{ cp_qc_check_fill_rate_drop(
        ref('int_cp__pp_cst_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        'cst_ins',
        0.1
    ) }}
),

occ_fill_rate_failures as (
    {{ cp_qc_check_fill_rate_drop(
        ref('int_cp__pp_occ_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        'occ_ins',
        0.1
    ) }}
),

cns_fill_rate_failures as (
    {{ cp_qc_check_fill_rate_drop(
        ref('int_cp__pp_cns_qc_metrics_stats'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        'cns_ins',
        0.1
    ) }}
),

-- Rule 2: Distribution shift on input features
dist_shift_failures as (
    {{ cp_qc_check_dist_shift(
        ref('int_cp__pp_qc_metrics_dist_all'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.1
    ) }}
),

-- Rule 3: Input volume drop >5%
record_count_failures as (
    {{ cp_qc_check_record_count(
        ref('int_cp__pp_qc_metrics_fillrate_all'),
        '(select RUN_DATE from run_meta)',
        '(select cast(base_run_date as date) from base_date)',
        0.05
    ) }}
),

all_failures as (
    select * from cst_fill_rate_failures
    union all
    select * from occ_fill_rate_failures
    union all
    select * from cns_fill_rate_failures
    union all
    select * from dist_shift_failures
    union all
    select * from record_count_failures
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
where m.RUN_DATE = {{ cp_get_delta_date_as_date('PREDICTION_PRERUN', 'CP_TO_AMPD_QC_EVENTS') }}
{% endif %}
