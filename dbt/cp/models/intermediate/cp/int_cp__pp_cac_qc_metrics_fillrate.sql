{{ config(materialized='view', tags=['intermediate', 'cp', 'pp', 'qc_metrics', 'fillrate', 'union']) }}

{#
  Union of PREDICTION_PRERUN CAC fillrate metrics. Equivalent to VW_02_cp_pp_cac_qc_metrics_fillrate.
  This view unions all per-model/version fillrate metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pp_cac_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_cac_gov_qc_metrics_fillrate') }}
