{{ config(
    materialized     = 'incremental',
    unique_key       = ['mdl_name', 'mdl_version', 'feature_name', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags             = ['intermediate', 'cp', 'pr', 'qc_metrics', 'fillrate']
) }}

{#
  Fill-rate QC metrics for cac/ent — PREDICTION_COMPLETE.
  For each feature column in the source view, computes:
    ttl_cnt, notnull_cnt, fill_rate (notnull/ttl), uni_cnt.
  One row per (mdl_name, mdl_version, feature_name, RUN_DATE).
  
  Equivalent to legacy 02_cp_pr_cac_ent_qc_metrics_fillrate.
#}

with run_meta as (
    select
        cast(unix_seconds(current_timestamp()) as string)                 as JOB_ID,
        {{ cp_get_run_id('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }}         as RUN_ID,
        cast({{ cp_get_delta_date('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }} as date) as RUN_DATE
),

source_data as (
    select *
    from {{ ref('stg_cp__pr_cac_ent_output') }}
    {%- if is_incremental() %}
    where {{ cp_intermediate_incremental_filter('PREDICTION_COMPLETE', 'CP_CAC_TO_AMPD_QC_EVENTS') }}
    {%- endif %}
),

/*
  Feature-level fill rate aggregation.
  Each UNION ALL block computes metrics for one feature column.
  Add or remove blocks here as the ML model's feature set changes.
  The column list is authoritative — derived from the actual staging table schema.
*/
fillrate_by_feature as (
    -- Feature columns for cac/ent model output.
    -- Pattern: SELECT '<col>' as feature_name, COUNT(*), COUNTIF(not null), COUNT(DISTINCT), RUN_ID, RUN_DATE
    -- Extend this union when new feature columns are added to the ML model.

    select
        JOB_ID,
        mdl_name,
        mdl_version,
        feature_name,
        ttl_cnt,
        notnull_cnt,
        round(safe_divide(notnull_cnt, ttl_cnt), 3) as fill_rate,
        uni_cnt,
        RUN_ID,
        RUN_DATE,
        current_datetime() as load_date_02
    from (
        select
            m.JOB_ID,
            'cac'       as mdl_name,
            'ent'    as mdl_version,
            cols.feature_name,
            cols.ttl_cnt,
            cols.notnull_cnt,
            cols.uni_cnt,
            m.RUN_ID,
            m.RUN_DATE
        from run_meta m
        cross join (
            /*
              Inline feature aggregations — one block per column.
              Source: INFORMATION_SCHEMA.COLUMNS for ampd_01_cp_pred_results.VW_01_cp_pr_cac_ent_output
              Audit columns excluded: JOB_ID, RUN_ID, RUN_DATE, load_date_01, SOURCE_FILENAME
            */
            select
                column_name                                as feature_name,
                count(*)                                   as ttl_cnt,
                countif(column_value is not null)          as notnull_cnt,
                count(distinct column_value)               as uni_cnt
            from source_data
            unpivot(column_value for column_name in (
                /* EXPAND: list all non-audit columns here */
                /* Example: srb_key, cac_predicted_value, cac_confidence_score */
            ))
            group by column_name
        ) cols
    )
)

select * from fillrate_by_feature
