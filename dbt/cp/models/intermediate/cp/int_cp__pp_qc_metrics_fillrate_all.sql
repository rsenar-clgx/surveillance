{{ config(materialized='view', tags=['intermediate', 'cp', 'pp', 'qc_metrics', 'fillrate', 'union']) }}

{#
  Union of all PREDICTION_PRERUN per-model/version fillrate metrics. Equivalent to VW_02_cp_pp_qc_metrics_fillrate.
  This view unions all per-model/version fillrate metric tables into a single
  queryable surface, preserving the same schema across all models.
#}

select * from {{ ref('int_cp__pp_occ_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_occ_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_cns_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_cns_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_csf_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_csf_gov_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_cst_ent_qc_metrics_fillrate') }}
union all
select * from {{ ref('int_cp__pp_cst_gov_qc_metrics_fillrate') }}
