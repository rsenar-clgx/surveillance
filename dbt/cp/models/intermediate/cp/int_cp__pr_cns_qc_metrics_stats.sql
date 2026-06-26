{{ config(
    materialized     = 'incremental',
    unique_key       = ['mdl_name', 'var_name', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags             = ['intermediate', 'cp', 'pr', 'qc_metrics', 'stats']
) }}

{#
  Statistical summary QC metrics for cns — PREDICTION_COMPLETE.
  For each column, computes: ttl_cnt, notnull_cnt, isnull_cnt, uni_cnt,
  min_value, max_value, avg_value.
  One row per (mdl_name, var_name, RUN_DATE).

  Equivalent to legacy 02_cp_pr_cns_qc_metrics_stats.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                 as JOB_ID,
        null                                                              as SOURCE_FILENAME,
        {{ cp_get_run_id('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}         as RUN_ID,
        cast({{ cp_get_delta_date('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }} as date) as RUN_DATE
),

source_data as (
    select *
    from {{ ref('stg_cp__pr_cns_ent_output') }}
    {%- if is_incremental() %}
    where {{ cp_intermediate_incremental_filter('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}
    {%- endif %}
)

,stats_1 as (
    select
        m.JOB_ID,
        m.SOURCE_FILENAME,
        'cns'           as mdl_name,
        'clip_id'           as var_name,
        count(*)               as ttl_cnt,
        countif(clip_id is not null) as notnull_cnt,
        countif(clip_id is null)     as isnull_cnt,
        count(distinct clip_id)  as uni_cnt,
        cast(null as string)              as min_value,
        cast(null as string)              as max_value,
        cast(null as string)              as avg_value,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()     as load_date_02
    from source_data
    cross join run_meta m
)
,stats_2 as (
    select
        m.JOB_ID,
        m.SOURCE_FILENAME,
        'cns'           as mdl_name,
        'srb_key'           as var_name,
        count(*)               as ttl_cnt,
        countif(srb_key is not null) as notnull_cnt,
        countif(srb_key is null)     as isnull_cnt,
        count(distinct srb_key)  as uni_cnt,
        cast(null as string)              as min_value,
        cast(null as string)              as max_value,
        cast(null as string)              as avg_value,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()     as load_date_02
    from source_data
    cross join run_meta m
)
,stats_3 as (
    select
        m.JOB_ID,
        m.SOURCE_FILENAME,
        'cns'           as mdl_name,
        'cns_predicted_value'           as var_name,
        count(*)               as ttl_cnt,
        countif(cns_predicted_value is not null) as notnull_cnt,
        countif(cns_predicted_value is null)     as isnull_cnt,
        count(distinct cns_predicted_value)  as uni_cnt,
        cast(null as string)              as min_value,
        cast(null as string)              as max_value,
        cast(null as string)              as avg_value,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()     as load_date_02
    from source_data
    cross join run_meta m
)

select * from stats_1
union all
select * from stats_2
union all
select * from stats_3
