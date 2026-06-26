{% macro cp_staging_incremental_filter(event_type, pubsub_topic) %}
  /*
    Builds the incremental WHERE filter for staging models.
    Limits to records matching the latest delta date from the tracking table.
    Used inside {% if is_incremental() %} blocks.
  */
  cast(RUN_DATE as string) = {{ cp_get_delta_date(event_type, pubsub_topic) }}
{% endmacro %}

{% macro cp_intermediate_incremental_filter(event_type, pubsub_topic) %}
  /*
    Builds the incremental WHERE filter for intermediate (02-layer) models.
    Limits to records matching the latest delta date.
  */
  RUN_DATE = {{ cp_get_delta_date_as_date(event_type, pubsub_topic) }}
{% endmacro %}
