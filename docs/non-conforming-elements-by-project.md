# Non-Conforming Elements by Project

Date: 2026-06-25

## Purpose
This document catalogs, for each project under [projects](projects), the elements that do not conform to the reusable pattern described in [docs/reusable-code-analysis.md](docs/reusable-code-analysis.md).

Pattern baseline (from reusable analysis):
- Reusable pattern is template/scaffold-oriented SQL that can be abstracted to shared DBT macros and centralized configuration.
- Non-conforming elements are project-specific, environment-coupled, ad-hoc/manual, or orchestration-specific artifacts that are not directly portable as reusable templates.

## Non-Conforming Element Types
- Hardcoded environment/system coupling: references to specific environments or centralized system-log artifacts in project SQL.
- Ad-hoc and archive/manual flows: one-off scripts, archived scripts, setup scripts, and tactical recovery/QA scripts.
- Non-SQL orchestration/preprocessing: Airflow DAGs, Python entrypoints, or shell scripts outside reusable SQL template patterns.

## Per-Project Examples

### 1) idap_data_pipelines_us-surveillance-ampd_AVM
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_AVM/02_Code/02_INS_Scripts/02_INS_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_AVM/02_Code/02_INS_Scripts/02_INS_template.sql)

### 2) idap_data_pipelines_us-surveillance-ampd_Appraisal
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_TF_Scripts/01_TF_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_TF_Scripts/01_TF_template.sql)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_TF_Scripts/Archive/02_TF_ADM_Monthly_Report.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_TF_Scripts/Archive/02_TF_ADM_Monthly_Report.sql)

### 3) idap_data_pipelines_us-surveillance-ampd_Cost
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Cost/01_Code/01_INS_Scripts/01_INS_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Cost/01_Code/01_INS_Scripts/01_INS_template.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Cost/Airflow/DAGs/AMPD_COST.py](projects/idap_data_pipelines_us-surveillance-ampd_Cost/Airflow/DAGs/AMPD_COST.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Cost/Ad-hoc/Budget_Report_QA_Script.sql](projects/idap_data_pipelines_us-surveillance-ampd_Cost/Ad-hoc/Budget_Report_QA_Script.sql)

### 4) idap_data_pipelines_us-surveillance-ampd_DataSolutions
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/00_Code/00_CT_Scripts/00_CT_PROPENSITY_GEN2_RESULTS.sql](projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/00_Code/00_CT_Scripts/00_CT_PROPENSITY_GEN2_RESULTS.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/Airflow/DAGs/DAG_DSOL_RAM.py](projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/Airflow/DAGs/DAG_DSOL_RAM.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/02_Code/Archive/02_RAM_QC_STATE_FLAG_METRICS_JOINED.sql](projects/idap_data_pipelines_us-surveillance-ampd_DataSolutions/02_Code/Archive/02_RAM_QC_STATE_FLAG_METRICS_JOINED.sql)

### 5) idap_data_pipelines_us-surveillance-ampd_Fraud
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Fraud/01_Code/01_TF_Scripts/01_TF_Fraud_lscm_delq_hist_prime.sql](projects/idap_data_pipelines_us-surveillance-ampd_Fraud/01_Code/01_TF_Scripts/01_TF_Fraud_lscm_delq_hist_prime.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Fraud/Airflow/DAGs/FRAUD_F8_Quarterly_Report.py](projects/idap_data_pipelines_us-surveillance-ampd_Fraud/Airflow/DAGs/FRAUD_F8_Quarterly_Report.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Fraud/02_Code/02_TF_Scripts/Archive/02_Fraud_alert_frequency_base_20220408.sql](projects/idap_data_pipelines_us-surveillance-ampd_Fraud/02_Code/02_TF_Scripts/Archive/02_Fraud_alert_frequency_base_20220408.sql)

### 6) idap_data_pipelines_us-surveillance-ampd_HPI
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_HPI/01_Code/01_TF_Scripts/01_TF_HPI_Output_Bulk_Export_by_COUNTY.sql](projects/idap_data_pipelines_us-surveillance-ampd_HPI/01_Code/01_TF_Scripts/01_TF_HPI_Output_Bulk_Export_by_COUNTY.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_HPI/Airflow/DAGs/HPI_DATA_CURRENCY_NAR.py](projects/idap_data_pipelines_us-surveillance-ampd_HPI/Airflow/DAGs/HPI_DATA_CURRENCY_NAR.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_HPI/02_Code/02_TF_Scripts/Archive/02_TF_HPI_Pair_Counts_Agg V1.sql](projects/idap_data_pipelines_us-surveillance-ampd_HPI/02_Code/02_TF_Scripts/Archive/02_TF_HPI_Pair_Counts_Agg%20V1.sql)

### 7) idap_data_pipelines_us-surveillance-ampd_IUW
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_IUW/01_Code/01_TF_Scripts/01_TF_AOR_Climate_Zipcode.sql](projects/idap_data_pipelines_us-surveillance-ampd_IUW/01_Code/01_TF_Scripts/01_TF_AOR_Climate_Zipcode.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_IUW/Airflow/DAGs/IUW_AOR.py](projects/idap_data_pipelines_us-surveillance-ampd_IUW/Airflow/DAGs/IUW_AOR.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_IUW/Preprocessing/GCP Setup for RCV.sql](projects/idap_data_pipelines_us-surveillance-ampd_IUW/Preprocessing/GCP%20Setup%20for%20RCV.sql)

### 8) idap_data_pipelines_us-surveillance-ampd_Insurance
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_Insurance/01_Code/01_TF_Scripts/01_TF_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Insurance/01_Code/01_TF_Scripts/01_TF_template.sql)

### 9) idap_data_pipelines_us-surveillance-ampd_LocationInc
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_LocationInc/01_Code/01_TF_Scripts/01_TF_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_LocationInc/01_Code/01_TF_Scripts/01_TF_template.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_LocationInc/Airflow/DAGs/LOC_NS_QTR.py](projects/idap_data_pipelines_us-surveillance-ampd_LocationInc/Airflow/DAGs/LOC_NS_QTR.py)

### 10) idap_data_pipelines_us-surveillance-ampd_ModelX
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ModelX/Preprocessing/01_Train-prf_snapshots_20221005.sql](projects/idap_data_pipelines_us-surveillance-ampd_ModelX/Preprocessing/01_Train-prf_snapshots_20221005.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ModelX/Preprocessing/THVx_QC_start/main.py](projects/idap_data_pipelines_us-surveillance-ampd_ModelX/Preprocessing/THVx_QC_start/main.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ModelX/01_Code/01_TF_Scripts/Archive/01_TF_ML_Training_Subjects_20201202.sql](projects/idap_data_pipelines_us-surveillance-ampd_ModelX/01_Code/01_TF_Scripts/Archive/01_TF_ML_Training_Subjects_20201202.sql)

### 11) idap_data_pipelines_us-surveillance-ampd_REAS
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_REAS/00_Code/00_CT_Scripts/00_CT_LT_Fleming_Extract.sql](projects/idap_data_pipelines_us-surveillance-ampd_REAS/00_Code/00_CT_Scripts/00_CT_LT_Fleming_Extract.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_REAS/Airflow/DAGs/TRENDS_INDICES_CBSA.py](projects/idap_data_pipelines_us-surveillance-ampd_REAS/Airflow/DAGs/TRENDS_INDICES_CBSA.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_REAS/02_Code/02_INS_Scripts/Archive/02_INS_RT_CBSA.sql](projects/idap_data_pipelines_us-surveillance-ampd_REAS/02_Code/02_INS_Scripts/Archive/02_INS_RT_CBSA.sql)

### 12) idap_data_pipelines_us-surveillance-ampd_THVx
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_THVx/Preprocessing/Views/vw_THVx_QC_pubsub_start_message_log.sql](projects/idap_data_pipelines_us-surveillance-ampd_THVx/Preprocessing/Views/vw_THVx_QC_pubsub_start_message_log.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_THVx/Ad-hoc/THVx_Trigger.py](projects/idap_data_pipelines_us-surveillance-ampd_THVx/Ad-hoc/THVx_Trigger.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_THVx/02_Code/02_CT_Scripts/Archive/02_CT_THVx_trainval_indexes_geo_monitor.sql](projects/idap_data_pipelines_us-surveillance-ampd_THVx/02_Code/02_CT_Scripts/Archive/02_CT_THVx_trainval_indexes_geo_monitor.sql)

### 13) idap_data_pipelines_us-surveillance-ampd_THVx_FairLending
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_THVx_FairLending/01_Code/01_TF_Scripts/ampd_TF_Master_Template_v3.0.1_20250813.sql](projects/idap_data_pipelines_us-surveillance-ampd_THVx_FairLending/01_Code/01_TF_Scripts/ampd_TF_Master_Template_v3.0.1_20250813.sql)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_THVx_FairLending/Ad-hoc/hmda_extract_loanapplicantregister.sql](projects/idap_data_pipelines_us-surveillance-ampd_THVx_FairLending/Ad-hoc/hmda_extract_loanapplicantregister.sql)

### 14) idap_data_pipelines_us-surveillance-ampd_aprise
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_aprise/01_Code/01_TF_Scripts/PREDICTION_COMPLETE/01_aprisenlp_prediction_loadtables.sql](projects/idap_data_pipelines_us-surveillance-ampd_aprise/01_Code/01_TF_Scripts/PREDICTION_COMPLETE/01_aprisenlp_prediction_loadtables.sql)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_aprise/Ad-hoc/01_aprisenlp_prediction_preload.sql](projects/idap_data_pipelines_us-surveillance-ampd_aprise/Ad-hoc/01_aprisenlp_prediction_preload.sql)

### 15) idap_data_pipelines_us-surveillance-ampd_ccem
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/ccemlabor_qc_metrics_tracking.sql](projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/ccemlabor_qc_metrics_tracking.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/main.py](projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/main.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/ampd_02_CCEMLABOR.sql](projects/idap_data_pipelines_us-surveillance-ampd_ccem/Orchestration/ampd_02_CCEMLABOR.sql)

### 16) idap_data_pipelines_us-surveillance-ampd_claims
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_claims/00_Code/00_CT_Scripts/00_CT_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_claims/00_Code/00_CT_Scripts/00_CT_template.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_claims/Resources/rename_and_replace.sh](projects/idap_data_pipelines_us-surveillance-ampd_claims/Resources/rename_and_replace.sh)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_claims/Ad-hoc/Symbility Database/ORIGINAL - GetClaimLiberty1122_Tanya Script.sql](projects/idap_data_pipelines_us-surveillance-ampd_claims/Ad-hoc/Symbility%20Database/ORIGINAL%20-%20GetClaimLiberty1122_Tanya%20Script.sql)

### 17) idap_data_pipelines_us-surveillance-ampd_cp
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_cp/01_Code/01_TF_Scripts/PREDICTION_PRERUN/01_cp_pp_occ_gov_input.sql](projects/idap_data_pipelines_us-surveillance-ampd_cp/01_Code/01_TF_Scripts/PREDICTION_PRERUN/01_cp_pp_occ_gov_input.sql)

### 18) idap_data_pipelines_us-surveillance-ampd_dttp
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_dttp/01_Code/01_TF_Scripts/PREDICTION_COMPLETE/01_TF_dttp_rto_pr_validation.sql](projects/idap_data_pipelines_us-surveillance-ampd_dttp/01_Code/01_TF_Scripts/PREDICTION_COMPLETE/01_TF_dttp_rto_pr_validation.sql)

### 19) idap_data_pipelines_us-surveillance-ampd_ias
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ias/01_Code/01_TF_Scripts/01_TF_Master_Template_2025-01-31.sql](projects/idap_data_pipelines_us-surveillance-ampd_ias/01_Code/01_TF_Scripts/01_TF_Master_Template_2025-01-31.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_ias/Airflow/DAGs/IAS_AVA.py](projects/idap_data_pipelines_us-surveillance-ampd_ias/Airflow/DAGs/IAS_AVA.py)

### 20) idap_data_pipelines_us-surveillance-ampd_imagery
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_imagery/01_Code/01_TF_Scripts/01_TF_IEF_garage_type.sql](projects/idap_data_pipelines_us-surveillance-ampd_imagery/01_Code/01_TF_Scripts/01_TF_IEF_garage_type.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_imagery/Airflow/DAGs/Imagery_Photo_id.py](projects/idap_data_pipelines_us-surveillance-ampd_imagery/Airflow/DAGs/Imagery_Photo_id.py)

### 21) idap_data_pipelines_us-surveillance-ampd_lqdm
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_lqdm/01_Code/01_TF_Scripts/01_TF_lqdm_errors.sql](projects/idap_data_pipelines_us-surveillance-ampd_lqdm/01_Code/01_TF_Scripts/01_TF_lqdm_errors.sql)

### 22) idap_data_pipelines_us-surveillance-ampd_resiliency
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Preprocessing/00_Resiliency_CLIP_Geo_Map_Export.sql](projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Preprocessing/00_Resiliency_CLIP_Geo_Map_Export.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Airflow/DAGs/RESILIENCY_FIRE_RESILIENCY.py](projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Airflow/DAGs/RESILIENCY_FIRE_RESILIENCY.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Preprocessing/00_Resiliency_CLIP_Geo_Map_Export.sql](projects/idap_data_pipelines_us-surveillance-ampd_resiliency/Preprocessing/00_Resiliency_CLIP_Geo_Map_Export.sql)

### 23) idap_data_pipelines_us-surveillance-ampd_sdap
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_sdap/01_Code/01_TF_Scripts/01_TF_IPI_input_edr_ent_property_refint_vw_codetable.sql](projects/idap_data_pipelines_us-surveillance-ampd_sdap/01_Code/01_TF_Scripts/01_TF_IPI_input_edr_ent_property_refint_vw_codetable.sql)

### 24) idap_data_pipelines_us-surveillance-ampd_tax
- Hardcoded environment/system coupling:
  - [projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/_TAFI Production (Prod) Deletion.sql](projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/_TAFI%20Production%20(Prod)%20Deletion.sql)
- Non-SQL orchestration/preprocessing:
  - [projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/main.py](projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/main.py)
- Ad-hoc/archive/manual flow:
  - [projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/start@TAFI_qc_start.sql](projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/start@TAFI_qc_start.sql)

## Cross-Project Observations
- Environment-coupled SQL appears in all 24 projects, reducing direct portability without variable/config extraction.
- Ad-hoc and archive scripts are widespread and signal historical/manual process divergence from reusable pipeline patterns.
- Non-SQL orchestration exists in many domains, which means full reuse requires both DBT standardization and orchestrator integration strategy.

## Suggested Normalization Priorities
1. Externalize environment and dataset/project IDs into DBT profiles/vars.
2. Convert repeated operational SQL scaffolding into macros and standardized model contracts.
3. Isolate ad-hoc/archive logic into clearly versioned migration backlog items.
4. Define orchestrator-to-DBT execution contracts for domains with Airflow/Python entrypoints.
