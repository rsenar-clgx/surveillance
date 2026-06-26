{% macro cp_staging_model(source_ref, event_type, pubsub_topic, unique_keys) %}
  /*
    Generic staging model generator for CP 01-layer tables.
    Applies the standard AMPD v3.0 pattern:
      - SELECT * from ML source
      - Inject JOB_ID, RUN_ID, RUN_DATE, load_date_01 audit fields
      - Incremental filter on RUN_DATE matching the latest event

    source_ref: fully-qualified BigQuery table expression (use cp_resolve_src_table or a known source ref)
    event_type: PREDICTION_PRERUN or PREDICTION_COMPLETE
    pubsub_topic: the pub/sub topic for this model's events
    unique_keys: list of columns for incremental merge dedup
  */
  {{ config(
    materialized = 'incremental',
    unique_key = unique_keys,
    incremental_strategy = 'merge',
    tags = ['staging', 'cp', event_type | lower]
  ) }}

  with source as (
    select *
    from {{ source_ref }}
    {% if is_incremental() %}
    where {{ cp_staging_incremental_filter(event_type, pubsub_topic) }}
    {% endif %}
  )

  select
    cast(unix_seconds(current_timestamp()) as string) as JOB_ID,
    src.*,
    cast({{ cp_get_run_id(event_type, pubsub_topic) }} as string) as RUN_ID,
    cast({{ cp_get_delta_date(event_type, pubsub_topic) }} as date)  as RUN_DATE,
    current_datetime()                                               as load_date_01
  from source src

{% endmacro %}
