{% macro cp_qc_metrics_dist(source_view_ref, mdl_name, mdl_version, metric_configs, event_type, pubsub_topic) %}
  /*
    Generates distribution QC metrics for categorical and binned columns.
    For each metric in metric_configs, emits one row per distinct value (metric_bin) with:
      metric_cnt (count) and metric_per (proportion).

    metric_configs: list of dicts with keys:
      - metric_name: string label for the column
      - column: BigQuery column expression (can be a CASE WHEN bin expression)
      - group_expr: same expression used in GROUP BY (usually matches column or is a name)

    Example:
      metric_configs = [
        {'metric_name': 'occ_predicted_occupancy_category',
         'column': 'occ_predicted_occupancy_category',
         'group_expr': 'occ_predicted_occupancy_category'},
        {'metric_name': 'occ_predicted_occupancy_category_confidence_score',
         'column': "case when occ_predicted_occupancy_category_confidence_score <20 then '<20'
                        when occ_predicted_occupancy_category_confidence_score >=20 and ... then '20-40' ... end",
         'group_expr': "case when occ_predicted_occupancy_category_confidence_score <20 then '<20' ..."}
      ]
  */
  with run_meta as (
    select
      cast(unix_seconds(current_timestamp()) as string) as JOB_ID,
      cast({{ cp_get_run_id(event_type, pubsub_topic) }} as string)   as RUN_ID,
      cast({{ cp_get_delta_date(event_type, pubsub_topic) }} as date) as RUN_DATE
  )

  {% for mc in metric_configs %}
  ,dist_{{ loop.index }} as (
    select
      m.JOB_ID,
      '{{ mdl_name }}'      as mdl_name,
      '{{ mdl_version }}'   as mdl_version,
      '{{ mc.metric_name }}' as metric_name,
      cast({{ mc.column }} as string)                              as metric_bin,
      count(*)                                                     as metric_cnt,
      round(count(*) * 1.0 / sum(count(*)) over (), 3)            as metric_per,
      m.RUN_ID,
      m.RUN_DATE,
      current_datetime()   as load_date_02
    from {{ source_view_ref }}
    cross join run_meta m
    group by {{ mc.group_expr }}, m.JOB_ID, m.RUN_ID, m.RUN_DATE
  )
  {% endfor %}

  {% for mc in metric_configs %}
  {% if not loop.first %}union all{% endif %}
  select * from dist_{{ loop.index }}
  {% endfor %}

  {% if is_incremental() %}
  -- wrap incremental filter around outer union
  -- Note: BigQuery requires filter outside the union; use a CTE wrapper in the model.
  {% endif %}

{% endmacro %}
