{{ config(materialized='view', tags=['intermediate', 'cp', 'pr', 'qc_metrics', 'dist', 'union']) }}

{#
  Union of PREDICTION_COMPLETE CAC distribution metrics. Equivalent to VW_02_cp_pr_cac_qc_metrics_dist.
  This view unions all per-model/version dist metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pr_cac_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pr_cac_gov_qc_metrics_dist') }}
