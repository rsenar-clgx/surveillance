{{ config(materialized='view', tags=['intermediate', 'cp', 'pp', 'qc_metrics', 'dist', 'union']) }}

{#
  Union of PREDICTION_PRERUN CAC distribution metrics.
  This view unions all per-model/version dist metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pp_cac_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_cac_gov_qc_metrics_dist') }}
