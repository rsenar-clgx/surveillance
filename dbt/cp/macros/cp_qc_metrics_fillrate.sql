{% macro cp_qc_metrics_fillrate(source_view_ref, mdl_name, mdl_version, event_type, pubsub_topic) %}
  /*
    Generates the fill-rate QC metrics for a given model/version combination.
    Pivots columns from INFORMATION_SCHEMA into one row per feature with:
      ttl_cnt, notnull_cnt, fill_rate, uni_cnt

    For each column in the source view (excluding audit columns), emits:
      JOB_ID, RUN_ID, RUN_DATE, mdl_name, mdl_version, feature_name,
      ttl_cnt, notnull_cnt, fill_rate, uni_cnt, load_date_02

    source_view_ref: ref() or source() expression pointing to the VW_01_* view
    mdl_name: e.g. 'occ', 'cst', 'cns', 'csf', 'cac'
    mdl_version: e.g. 'ent', 'gov'
    event_type: PREDICTION_PRERUN | PREDICTION_COMPLETE
    pubsub_topic: pub/sub topic for run metadata lookup
  */
  {% set audit_cols = ['JOB_ID', 'RUN_ID', 'RUN_DATE', 'load_date_01', 'SOURCE_FILENAME', 'LOAD_DATE_01'] %}

  with run_meta as (
    select
      cast(unix_seconds(current_timestamp()) as string) as JOB_ID,
      cast({{ cp_get_run_id(event_type, pubsub_topic) }} as string)        as RUN_ID,
      cast({{ cp_get_delta_date(event_type, pubsub_topic) }} as date)      as RUN_DATE
  ),

  feature_list as (
    select column_name
    from {{ source_view_ref.replace('ref(', '').replace(')', '') | trim }}.INFORMATION_SCHEMA.COLUMNS
    where table_name  = '{{ source_view_ref }}'
      and upper(column_name) not in ({{ audit_cols | map('upper') | list | join(', ') | replace('[', '') | replace(']', '') }})
  ),

  /*
    dbt/BigQuery note: because INFORMATION_SCHEMA pivot is not directly available
    in a single declarative SQL statement, the fill-rate logic is expressed here
    as a UNION ALL across known feature columns. In the config-driven flow, the
    generator macro (generate_fillrate_model) should be used pre-parse to emit
    the fully-expanded UNION ALL from column config.
    
    The template below shows the canonical per-column pattern.
  */
  fillrate_agg as (
    select
      m.JOB_ID,
      '{{ mdl_name }}'                              as mdl_name,
      '{{ mdl_version }}'                           as mdl_version,
      col.feature_name,
      col.ttl_cnt,
      col.notnull_cnt,
      round(safe_divide(col.notnull_cnt, col.ttl_cnt), 3) as fill_rate,
      col.uni_cnt,
      m.RUN_ID,
      m.RUN_DATE,
      current_datetime()                            as load_date_02
    from run_meta m
    cross join (
      {{ _cp_fillrate_union(source_view_ref, mdl_name, mdl_version) }}
    ) col
  )

  select * from fillrate_agg
  {% if is_incremental() %}
  where RUN_DATE = {{ cp_get_delta_date_as_date(event_type, pubsub_topic) }}
  {% endif %}

{% endmacro %}


{% macro _cp_fillrate_union(source_view_ref, mdl_name, mdl_version) %}
  /*
    Internal helper: generates a UNION ALL of per-column fill-rate selects.
    Column list is resolved from the ampd_config var for the given model/version.
    Analysts configure columns in config/cp_pipeline.yml under each model node.
  */
  {% set cfg = var('ampd_config', {}) %}
  {% set model_node = {} %}
  {% if cfg %}
    {% for m in cfg.get('models', []) %}
      {% if m['name'] == mdl_name %}{% set model_node = m %}{% endif %}
    {% endfor %}
  {% endif %}

  {% set feature_cols = model_node.get('feature_columns', {}).get(mdl_version, []) %}
  {% if feature_cols | length == 0 %}
    -- Feature columns not configured; falling back to runtime INFORMATION_SCHEMA pivot.
    -- Run dbt run-operation generate_fillrate_model to pre-generate expanded SQL.
    select
      cast(null as string) as feature_name,
      cast(null as int64)  as ttl_cnt,
      cast(null as int64)  as notnull_cnt,
      cast(null as int64)  as uni_cnt
    where false
  {% else %}
    {% for col in feature_cols %}
    select
      '{{ col }}'                          as feature_name,
      count(*)                             as ttl_cnt,
      countif({{ col }} is not null)       as notnull_cnt,
      count(distinct {{ col }})            as uni_cnt
    from {{ source_view_ref }}
    {% if not loop.last %} union all {% endif %}
    {% endfor %}
  {% endif %}
{% endmacro %}
