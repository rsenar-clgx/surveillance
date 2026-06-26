{{ config(
    materialized         = 'incremental',
    unique_key           = ['run_sequence_id'],
    incremental_strategy = 'merge',
    tags                 = ['marts', 'cp', 'pp', 'qc_results', 'cac'],
    partition_by         = {'field': 'run_date', 'data_type': 'date'},
    cluster_by           = ['response_type', 'event_type']
) }}

{#
  Final PREDICTION_PRERUN QC results for CAC models.
  Aggregates failures from int_cp__pp_cac_qc_intmd_results.

  Equivalent to legacy rows in 02_cp_cac_qc_results with response_type = 'PREDICTION_PRERUN'.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                  as JOB_ID,
        cast({{ cp_get_run_id('PREDICTION_PRERUN', 'CP_CAC_TO_AMPD_QC_EVENTS') }} as string) as RUN_ID,
        {{ cp_get_delta_date_as_date('PREDICTION_PRERUN', 'CP_CAC_TO_AMPD_QC_EVENTS') }}     as RUN_DATE,
        'CP_CAC_TO_AMPD_QC_EVENTS'                                         as event_metadata
),

failures as (
    select *
    from {{ ref('int_cp__pp_cac_qc_intmd_results') }}
    {% if is_incremental() %}
    where RUN_DATE = (select RUN_DATE from run_meta)
    {% endif %}
),

next_seq as (
    select coalesce(max(run_sequence_id), 0) + 1 as next_id
    from {{ this }}
),

verdict as (
    select
        m.JOB_ID                                                           as job_id,
        'cac'                                                              as mdl_name,
        'PREDICTION_PRERUN'                                                as response_type,
        case
            when count(f.qc_flag_type) > 0 then 'QC_VALIDATION_FAILURE'
            else 'QC_VALIDATION_SUCCESS'
        end                                                                as event_type,
        m.event_metadata,
        case
            when count(f.qc_flag_type) > 0 then 'QC_VALIDATION_FAILURE'
            else 'QC_VALIDATION_SUCCESS'
        end                                                                as pass_or_fail_flag,
        string_agg(
            concat(f.mdl_name, '>>', f.qc_metric, ':', f.qc_flag_desc),
            ' '
        )                                                                  as pass_or_fail_desc,
        m.RUN_ID                                                           as pipeline_run_uid,
        cast(m.RUN_DATE as string)                                         as run_date,
        (select next_id from next_seq)                                     as run_sequence_id,
        current_datetime()                                                 as event_timestamp
    from run_meta m
    left join failures f on true
    group by m.JOB_ID, m.RUN_ID, m.RUN_DATE, m.event_metadata
)

select * from verdict
