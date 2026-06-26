{% macro cp_get_run_id(event_type, pubsub_topic) %}
  (
    select pipeline_run_uid
    from {{ source('cp_system_logs', 'cp_qc_metrics_tracking') }}
    where event_type = '{{ event_type }}'
      and pubsub_topic = '{{ pubsub_topic }}'
    order by event_timestamp desc
    limit 1
  )
{% endmacro %}

{% macro cp_get_delta_date(event_type, pubsub_topic) %}
  (
    select cast(cast(max(event_timestamp) as date) as string)
    from {{ source('cp_system_logs', 'cp_qc_metrics_tracking') }}
    where event_type = '{{ event_type }}'
      and pubsub_topic = '{{ pubsub_topic }}'
  )
{% endmacro %}

{% macro cp_get_delta_date_as_date(event_type, pubsub_topic) %}
  (
    select cast(event_timestamp as date)
    from {{ source('cp_system_logs', 'cp_qc_metrics_tracking') }}
    where event_type = '{{ event_type }}'
      and pubsub_topic = '{{ pubsub_topic }}'
    order by event_timestamp desc
    limit 1
  )
{% endmacro %}
