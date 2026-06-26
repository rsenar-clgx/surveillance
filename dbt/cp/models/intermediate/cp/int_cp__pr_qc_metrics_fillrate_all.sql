{{ config(materialized='view', tags=['intermediate', 'cp', 'pr', 'qc_metrics', 'fillrate', 'union']) }}

{#
  Union of all PREDICTION_COMPLETE per-model/version fillrate metrics. Equivalent to VW_02_cp_pr_qc_metrics_fillrate.
  This view unions all per-model/version fillrate metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pr_occ_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_occ_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_cns_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_cns_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_csf_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_csf_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_cst_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pr_cst_gov_qc_metrics_fillrate') }}
