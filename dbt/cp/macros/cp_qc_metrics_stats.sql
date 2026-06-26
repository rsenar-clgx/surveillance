{% macro cp_qc_metrics_stats(source_view_ref, mdl_name, column_configs, event_type, pubsub_topic) %}
  /*
    Generates statistical summary QC metrics for a model.
    For each column in column_configs, emits one row with:
      ttl_cnt, notnull_cnt, isnull_cnt, uni_cnt, min_value, max_value, avg_value

    column_configs: list of dicts with keys:
      - var_name: string label
      - column: column expression
      - include_avg: bool (true for numeric columns)
      - include_min_max: bool (true for sortable columns)

    Example (from 02_cp_pr_occ_qc_metrics_stats):
      column_configs = [
        {'var_name': 'clip_id',      'column': 'clip_id',      'include_avg': false, 'include_min_max': false},
        {'var_name': 'srb_key',      'column': 'srb_key',      'include_avg': false, 'include_min_max': false},
        {'var_name': 'occ_predicted_occupancy_category',
         'column': 'occ_predicted_occupancy_category', 'include_avg': false, 'include_min_max': false},
        {'var_name': 'occ_predicted_occupancy_category_confidence_score',
         'column': 'occ_predicted_occupancy_category_confidence_score', 'include_avg': true, 'include_min_max': true},
      ]
  */
  with run_meta as (
    select
      cast(unix_seconds(current_timestamp()) as string) as JOB_ID,
      cast({{ cp_get_run_id(event_type, pubsub_topic) }} as string)   as RUN_ID,
      cast({{ cp_get_delta_date(event_type, pubsub_topic) }} as date) as RUN_DATE
  )

  {% for col in column_configs %}
  ,stats_{{ loop.index }} as (
    select
      m.JOB_ID,
      cast(null as string)                            as SOURCE_FILENAME,
      '{{ mdl_name }}'                                as mdl_name,
      '{{ col.var_name }}'                            as var_name,
      count(*)                                        as ttl_cnt,
      countif({{ col.column }} is not null)           as notnull_cnt,
      countif({{ col.column }} is null)               as isnull_cnt,
      count(distinct {{ col.column }})                as uni_cnt,
      {% if col.include_min_max %}
      cast(min({{ col.column }}) as string)           as min_value,
      cast(max({{ col.column }}) as string)           as max_value,
      {% else %}
      cast(null as string)                            as min_value,
      cast(null as string)                            as max_value,
      {% endif %}
      {% if col.include_avg %}
      cast(round(avg(safe_cast({{ col.column }} as float64)), 2) as string) as avg_value,
      {% else %}
      cast(null as string)                            as avg_value,
      {% endif %}
      m.RUN_ID,
      m.RUN_DATE,
      current_datetime()                              as load_date_02
    from {{ source_view_ref }}
    cross join run_meta m
  )
  {% endfor %}

  {% for col in column_configs %}
  {% if not loop.first %}union all{% endif %}
  select * from stats_{{ loop.index }}
  {% endfor %}

{% endmacro %}
