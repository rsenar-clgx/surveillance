{% macro cp_resolve_src_table(event_type, pubsub_topic, src_filter) %}
  /*
    Resolves the dynamic ML source table name from the pub/sub message log.
    In dbt, we wrap this as a subquery so the model can reference it inline.
    At pipeline runtime, the ML system writes to a table whose name matches src_filter.
    
    Usage: {{ cp_resolve_src_table('PREDICTION_COMPLETE', 'CP_TO_AMPD_QC_EVENTS', '%occ%_enterprise') }}
  */
  (
    select
      concat(
        regexp_extract(project_id, r'^[^.]+'),
        '.',
        unnested_tbl_nm
      ) as src_table
    from (
      select
        *,
        regexp_extract_all(
          data_sets,
          r"'data_set_location':\s*'([^']*)"
        ) as tbl_name_array
      from {{ source('cp_system_logs', 'ml_qc_pubsub_start_message_log') }}
      where pubsub_topic = '{{ pubsub_topic }}'
        and event_type = '{{ event_type }}'
        and pipeline_run_uid = {{ cp_get_run_id(event_type, pubsub_topic) }}
      limit 1
    ) t,
    unnest(t.tbl_name_array) as unnested_tbl_nm
    where unnested_tbl_nm like '{{ src_filter }}'
  )
{% endmacro %}
