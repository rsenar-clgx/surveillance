{{ config(materialized='view', tags=['intermediate', 'cp', 'pr', 'prev']) }}

{#
  Previous-run view for stg_cp__pr_cac_gov_output.
  Joins the staging table with the QC results mart to isolate records
  from the most recent run that passed QC (response_type = 'PREDICTION_COMPLETE',
  event_type = 'QC_VALIDATION_SUCCESS').
  
  Equivalent to legacy VW_01_cp_pr_cac_gov_output_prev.
#}

with last_success as (
    select
        pipeline_run_uid,
        run_date,
        run_sequence_id,
        row_number() over (order by run_sequence_id desc) as rn
    from {{ ref('mart_cp__pr_cac_qc_results') }}
    where response_type = 'PREDICTION_COMPLETE'
      and event_type    = 'QC_VALIDATION_SUCCESS'
),

prev_run as (
    select pipeline_run_uid, run_date
    from last_success
    where rn = 1
)

select stg.*
from {{ ref('stg_cp__pr_cac_gov_output') }} stg
join prev_run
  on cast(stg.RUN_ID as string)   = prev_run.pipeline_run_uid
 and cast(stg.RUN_DATE as string) = prev_run.run_date
