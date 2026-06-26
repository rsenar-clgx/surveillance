{{ config(
    materialized     = 'incremental',
    unique_key       = ['mdl_name', 'mdl_version', 'metric_name', 'metric_bin', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags             = ['intermediate', 'cp', 'pr', 'qc_metrics', 'dist']
) }}

{#
  Distribution QC metrics for occ/ent — PREDICTION_COMPLETE.
  For each categorical/binned column, computes metric_cnt and metric_per (proportion).
  One row per (mdl_name, mdl_version, metric_name, metric_bin, RUN_DATE).

  Equivalent to legacy 02_cp_pr_occ_ent_qc_metrics_dist.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                 as JOB_ID,
        {{ cp_get_run_id('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}         as RUN_ID,
        cast({{ cp_get_delta_date('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }} as date) as RUN_DATE
),

source_data as (
    select *
    from {{ ref('stg_cp__pr_occ_ent_output') }}
    {%- if is_incremental() %}
    where {{ cp_intermediate_incremental_filter('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS') }}
    {%- endif %}
)

,dist_1 as (
    select
        m.JOB_ID,
        'occ'            as mdl_name,
        'ent'         as mdl_version,
        'occ_predicted_occupancy_category'         as metric_name,
        cast(occ_predicted_occupancy_category as string) as metric_bin,
        count(*)                as metric_cnt,
        round(count(*) * 1.0 / sum(count(*)) over (), 3) as metric_per,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()      as load_date_02
    from source_data
    cross join run_meta m
    group by occ_predicted_occupancy_category, m.JOB_ID, m.RUN_ID, m.RUN_DATE
)
,dist_2 as (
    select
        m.JOB_ID,
        'occ'            as mdl_name,
        'ent'         as mdl_version,
        'occ_predicted_occupancy_category_confidence_score'         as metric_name,
        cast(case when occ_predicted_occupancy_category_confidence_score < 20 then '<20' when occ_predicted_occupancy_category_confidence_score < 40 then '20-40' when occ_predicted_occupancy_category_confidence_score < 60 then '40-60' when occ_predicted_occupancy_category_confidence_score < 80 then '60-80' when occ_predicted_occupancy_category_confidence_score <= 100 then '80-100' else '>100' end as string) as metric_bin,
        count(*)                as metric_cnt,
        round(count(*) * 1.0 / sum(count(*)) over (), 3) as metric_per,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()      as load_date_02
    from source_data
    cross join run_meta m
    group by case when occ_predicted_occupancy_category_confidence_score < 20 then '<20' when occ_predicted_occupancy_category_confidence_score < 40 then '20-40' when occ_predicted_occupancy_category_confidence_score < 60 then '40-60' when occ_predicted_occupancy_category_confidence_score < 80 then '60-80' when occ_predicted_occupancy_category_confidence_score <= 100 then '80-100' else '>100' end, m.JOB_ID, m.RUN_ID, m.RUN_DATE
)
,dist_3 as (
    select
        m.JOB_ID,
        'occ'            as mdl_name,
        'ent'         as mdl_version,
        'occ_predicted_occupancy_category_confidence_rank'         as metric_name,
        cast(cast(occ_predicted_occupancy_category_confidence_rank as string) as string) as metric_bin,
        count(*)                as metric_cnt,
        round(count(*) * 1.0 / sum(count(*)) over (), 3) as metric_per,
        m.RUN_ID,
        m.RUN_DATE,
        current_datetime()      as load_date_02
    from source_data
    cross join run_meta m
    group by occ_predicted_occupancy_category_confidence_rank, m.JOB_ID, m.RUN_ID, m.RUN_DATE
)

select * from dist_1
union all
select * from dist_2
union all
select * from dist_3
