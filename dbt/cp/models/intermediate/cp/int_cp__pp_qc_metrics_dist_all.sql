{{ config(materialized='view', tags=['intermediate', 'cp', 'pp', 'qc_metrics', 'dist', 'union']) }}

{#
  Union of all PREDICTION_PRERUN per-model/version distribution metrics. Equivalent to VW_02_cp_pp_qc_metrics_dist.
  This view unions all per-model/version dist metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pp_occ_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_occ_gov_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_cns_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_cns_gov_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_csf_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_csf_gov_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_cst_ent_qc_metrics_dist') }}
union all
select * from {{ ref('int_cp__pp_cst_gov_qc_metrics_dist') }}
