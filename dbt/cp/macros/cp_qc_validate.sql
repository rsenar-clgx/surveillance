{% macro cp_qc_check_record_count(fillrate_view_ref, delta_date_expr, base_date_expr, threshold=0.05) %}
  /*
    QC rule: record count must not drop more than threshold (default 5%) vs. baseline.
    Returns a row per model/version where the drop exceeds the threshold.
    Used in mart QC results models.
  */
  select
    concat(curr.mdl_name, ' ', curr.mdl_version) as mdl_label,
    'record count'                                as qc_metric,
    'output dataset'                              as qc_context,
    'QC_VALIDATION_FAILURE'                       as qc_flag,
    'record count decreased more than {{ (threshold * 100) | int }}%;' as qc_flag_desc
  from (
    select distinct mdl_name, mdl_version, ttl_cnt
    from {{ fillrate_view_ref }}
    where RUN_DATE = {{ delta_date_expr }}
  ) curr
  join (
    select distinct mdl_name, mdl_version, ttl_cnt
    from {{ fillrate_view_ref }}
    where RUN_DATE = {{ base_date_expr }}
  ) base
    on curr.mdl_name = base.mdl_name
   and curr.mdl_version = base.mdl_version
  where safe_divide(curr.ttl_cnt - base.ttl_cnt, base.ttl_cnt) < -{{ threshold }}
{% endmacro %}


{% macro cp_qc_check_fill_rate(fillrate_view_ref, delta_date_expr, fill_rate_col='fill_rate', threshold=0.0) %}
  /*
    QC rule: all predicted value columns must have fill_rate = 1.0 (no nulls).
    Returns a row per feature where any null is found.
  */
  select
    concat(mdl_name, ' ', mdl_version) as mdl_label,
    'predicted value'                   as qc_metric,
    feature_name                        as qc_context,
    'QC_VALIDATION_FAILURE'             as qc_flag,
    'missing predicted value;'          as qc_flag_desc
  from {{ fillrate_view_ref }}
  where RUN_DATE = {{ delta_date_expr }}
    and (ttl_cnt - notnull_cnt) > 0
{% endmacro %}


{% macro cp_qc_check_dist_shift(dist_view_ref, delta_date_expr, base_date_expr, threshold=0.1) %}
  /*
    QC rule: distribution shift must not exceed threshold (default 10%).
    Returns a row per metric_name where any bin's proportion shifted beyond threshold.
  */
  select
    concat(curr.mdl_name, ' ', curr.mdl_version) as mdl_label,
    'distribution'                                as qc_metric,
    curr.metric_name                              as qc_context,
    'QC_VALIDATION_FAILURE'                       as qc_flag,
    'distribution shifted more than {{ (threshold * 100) | int }}%;' as qc_flag_desc
  from (
    select * except(JOB_ID, RUN_ID)
    from {{ dist_view_ref }}
    where RUN_DATE = {{ delta_date_expr }}
  ) curr
  join (
    select * except(JOB_ID, RUN_ID)
    from {{ dist_view_ref }}
    where RUN_DATE = {{ base_date_expr }}
  ) base
    on curr.mdl_name  = base.mdl_name
   and curr.mdl_version = base.mdl_version
   and curr.metric_name = base.metric_name
   and curr.metric_bin  = base.metric_bin
  where abs(curr.metric_per - base.metric_per) > {{ threshold }}
{% endmacro %}


{% macro cp_qc_check_unique_count(stats_view_ref, delta_date_expr, mdl_name, var_name, expected_distinct_count) %}
  /*
    QC rule: a predicted categorical column must have exactly expected_distinct_count unique values.
    Returns a row when the count does not match.
  */
  select
    '{{ mdl_name }}'         as mdl_label,
    'unique_value'           as qc_metric,
    '{{ var_name }}'         as qc_context,
    'QC_VALIDATION_FAILURE'  as qc_flag,
    '{{ mdl_name }}: {{ var_name }} does not have {{ expected_distinct_count }} unique values;' as qc_flag_desc
  from {{ stats_view_ref }}
  where RUN_DATE = {{ delta_date_expr }}
    and mdl_name = '{{ mdl_name }}'
    and var_name = '{{ var_name }}'
    and uni_cnt  != {{ expected_distinct_count }}
{% endmacro %}


{% macro cp_qc_check_fill_rate_drop(stats_view_ref, delta_date_expr, base_date_expr, mdl_name_filter, threshold=0.1) %}
  /*
    PRERUN QC rule: input data fill rate must not drop by more than threshold vs. baseline.
    Used for PREDICTION_PRERUN checks against input tables.
  */
  select
    '{{ mdl_name_filter }}'  as mdl_label,
    'fill_rate'              as qc_metric,
    'all'                    as qc_context,
    'QC_VALIDATION_FAILURE'  as qc_flag,
    '{{ mdl_name_filter }}: Input data fill rates dropped over {{ (threshold * 100) | int }}%;' as qc_flag_desc
  from (
    select
      curr.mdl_name,
      curr.var_name,
      round(ifnull(curr.notnull_cnt, 0) / curr.ttl_cnt, 3) as fill_rate_curr,
      round(ifnull(base.notnull_cnt, 0) / base.ttl_cnt, 3) as fill_rate_base
    from (
      select * from {{ stats_view_ref }} where run_date = {{ delta_date_expr }}
    ) curr
    join (
      select * from {{ stats_view_ref }} where run_date = {{ base_date_expr }}
    ) base
      on curr.mdl_name = base.mdl_name
     and curr.var_name = base.var_name
    where curr.mdl_name = '{{ mdl_name_filter }}'
  )
  where (fill_rate_curr - fill_rate_base) < -{{ threshold }}
{% endmacro %}
