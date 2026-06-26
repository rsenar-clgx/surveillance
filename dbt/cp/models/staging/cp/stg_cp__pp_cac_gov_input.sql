{{ config(
    materialized = 'incremental',
    unique_key   = ['srb_key', 'RUN_DATE'],
    incremental_strategy = 'merge',
    tags         = ['staging', 'cp', 'pp']
) }}

{# Staging model for 01_cp_pp_cac_gov_input - PREDICTION_PRERUN #}
{# Applies standard AMPD v3.0 load pattern: SELECT * + audit fields from ML source. #}

with source as (
    select *
    from {{ source('cp_staging_prerun', '01_cp_pp_cac_gov_input') }}
    {% if is_incremental() %}
    where {{ cp_staging_incremental_filter('PREDICTION_PRERUN', 'CP_CAC_TO_AMPD_QC_EVENTS') }}
    {% endif %}
)

select
    cast(unix_seconds(current_timestamp()) as string)                  as JOB_ID,
    src.*,
    {{ cp_get_run_id('PREDICTION_PRERUN', 'CP_CAC_TO_AMPD_QC_EVENTS') }}          as RUN_ID,
    cast({{ cp_get_delta_date('PREDICTION_PRERUN', 'CP_CAC_TO_AMPD_QC_EVENTS') }} as date) as RUN_DATE,
    current_datetime()                                                 as load_date_01
from source src
