# AMPD Surveillance DBT Unification Plan

## Document Purpose
This document provides a comprehensive architectural analysis and refactoring strategy for consolidating repository projects under [projects](projects) into a unified DBT process, guided by the data-layer principles in [ampd_surveillance.md](ampd_surveillance.md).

## Scope
- Repository root: [projects](projects)
- Modules analyzed: 24 project folders under [projects](projects)
- Primary implementation artifacts analyzed: SQL-first pipelines, with orchestration support in Airflow and Python

## Executive Summary
The codebase already follows a strong conceptual model that aligns with DBT layering:
- 00 layer: raw source ingestion
- 01 layer: typed and standardized transformations
- 02 layer: analytical and reporting transformations

This model is explicitly documented in [ampd_surveillance.md](ampd_surveillance.md#L3) and data flow expectations are defined in [ampd_surveillance.md](ampd_surveillance.md#L26).

The largest migration opportunity is not domain logic rewrite, but framework consolidation:
- Replace repetitive script scaffolding with DBT macros
- Replace hardcoded project-specific parameters with centralized configuration
- Preserve project-specific business logic in model SQL while standardizing ingestion, typing, incremental loading, audit metadata, and quality checks

## Section 1: Pattern Analysis

### 1.1 Shared Structural Patterns Across Projects
Observed common structure across modules:
- Stage-oriented folders: 00_Code, 01_Code, 02_Code
- Frequent support folders: Preprocessing, Airflow, Orchestration, Tableau

Observed dominant SQL script families:
- 01_TF (transform/procedural loading)
- 01_INS (insert/load)
- 01_CT (create table)
- 02_CT, 02_INS, 02_TF

Representative reusable templates:
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/00_Code/00_CT_Scripts/00_CT_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/00_Code/00_CT_Scripts/00_CT_template.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_CT_Scripts/01_CT_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_CT_Scripts/01_CT_template.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_INS_Scripts/01_INS_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_INS_Scripts/01_INS_template.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_TF_Scripts/01_TF_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/01_Code/01_TF_Scripts/01_TF_template.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_CT_Scripts/02_CT_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_CT_Scripts/02_CT_template.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_INS_Scripts/02_INS_template.sql](projects/idap_data_pipelines_us-surveillance-ampd_Appraisal/02_Code/02_INS_Scripts/02_INS_template.sql)

### 1.2 Shared Transformation and Operational Mechanics
Repeated logic appears across many modules:
- Staging-table pattern with suffixes like _stg and duplicate check tables
- Job-level metadata and logging in ampd_System_Logs
- Incremental criteria and date-based delta loading
- Source filename lineage extraction via _FILE_NAME
- Strong use of SAFE_CAST for schema tolerance
- Dynamic SQL in procedural scripts

Representative examples:
- [projects/idap_data_pipelines_us-surveillance-ampd_resiliency/01_Code/01_TF_Scripts/01_TF_Master_Template_2025-01-31.sql](projects/idap_data_pipelines_us-surveillance-ampd_resiliency/01_Code/01_TF_Scripts/01_TF_Master_Template_2025-01-31.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_resiliency/01_Code/01_TF_Scripts/01_TF_Resiliency_CLIP_Fire_Resiliency.sql](projects/idap_data_pipelines_us-surveillance-ampd_resiliency/01_Code/01_TF_Scripts/01_TF_Resiliency_CLIP_Fire_Resiliency.sql)

### 1.3 Alignment with AMPD Surveillance Design Guidance
The repository implementation strongly aligns with the documented architecture:
- 00 as raw external ingestion in [ampd_surveillance.md](ampd_surveillance.md#L5)
- 01 as typed, minimally manipulated standardization in [ampd_surveillance.md](ampd_surveillance.md#L9)
- 02 as analytical composition for downstream consumption in [ampd_surveillance.md](ampd_surveillance.md#L12)
- Two canonical flow variants in [ampd_surveillance.md](ampd_surveillance.md#L27)

### 1.4 Prime Candidates for Configuration-Driven Standardization
The following should move into centralized configuration instead of hardcoded SQL:
- Source definitions
  - Dataset names, source table names, URI patterns, file format options, delimiters, header rows
- Schema mappings
  - Column-level type targets, cast policies, date parsing strategies, default handling
- Incremental loading behavior
  - Loading type, delta key expressions, unique keys, dedupe strategy
- Naming conventions
  - Target relation names, stage naming, audit field conventions
- Audit and lineage fields
  - load_date_01, load_date_02, source_filename, run_date behavior
- Quality checks
  - Duplicate checks, delimiter checks, minimal row-count checks
- Runtime metadata
  - Product group, owner, resource tags, scheduler tags

### 1.5 Redundant Logic Patterns to Eliminate
Repeated patterns suitable for macro extraction:
- Stage creation and stage cleanup
- Typed select lists with SAFE_CAST
- Dynamic source filename extraction
- Incremental exclusion filters
- Record insertion summaries and loading-log writes
- Duplicate detection and conditional delete/upsert logic

## Section 2: Implementation Plan

### 2.1 Target DBT Architecture
Proposed layered DBT architecture:
- sources
  - Represents 00 and direct GCP-origin inputs
- staging
  - Represents 01 typed standardization models
- intermediate
  - Optional decomposition for complex transformation chains
- marts
  - Represents 02 analytical and reporting outputs
- macros
  - Shared framework logic for casting, incremental filters, metadata, and dedupe
- tests
  - Data quality and conformance checks

### 2.2 Central Configuration Design
Use a single top-level project manifest with per-domain overrides.

Recommended config sections:
- projects
  - project_id, bu_code, source_system, schedule_group
- sources
  - relation names, file options, URI and freshness policies
- models
  - layer, materialization, unique keys, partition and cluster hints
- transforms
  - cast map, date parser pattern, audit field policy
- loading
  - mode (truncate, criteria, update), delta expression, lookback window
- quality
  - required tests, threshold checks, null and uniqueness policy

### 2.3 Macro Strategy
Build reusable macros for repetitive behavior:
- source_relation resolver
- typed_select generator from config map
- incremental_where builder
- dedupe_by_key and latest_row selector
- audit_columns injector
- lineage_fields injector
- loading_log event writer (if preserving external operational logs)

### 2.4 Migration Execution Phases
Phase 0: Foundation
- Create DBT project scaffold and environments
- Define global conventions for layer naming and audit fields
- Build baseline macros and base config schema

Phase 1: Inventory and Mapping
- Auto-inventory all legacy SQL into metadata manifest
- Classify each model by complexity and migration path

Phase 2: Pilot Migrations
- Select 3 pilot domains:
  - low-complexity template-heavy
  - medium-complexity incremental
  - high-complexity dynamic SQL
- Run dual execution and compare outputs

Phase 3: Domain-Wave Migration
- Migrate domain by domain using shared macro and config toolkit
- Keep legacy schedules as wrappers calling DBT until orchestration consolidation is complete

Phase 4: Orchestration Consolidation
- Standardize run orchestration with DBT run and test selectors
- Gradually retire legacy direct-query orchestration scripts

Phase 5: Hardening and Decommission
- Enforce tests and CI quality gates
- Decommission legacy SQL scripts after parity sign-off

### 2.5 Validation and Cutover Controls
Adopt side-by-side parity checks before each cutover:
- Row-count parity
- Key uniqueness and null-profile parity
- Aggregate checksum by grain
- KPI variance thresholds for marts

Cutover gates:
- No unresolved schema drift
- No critical test failures
- Approved data-owner sign-off

## Risks and Edge Cases

### 3.1 High-Risk Areas
- Dynamic procedural SQL that packs multiple control-flow steps into one script
- Hardcoded environment relations across INT and PRD in SQL
- Inconsistent metadata fields across models, for example system_insert_date versus load_date_01 and load_date_02
- Non-SQL preprocessing dependencies in Python and shell

Representative references:
- [projects/idap_data_pipelines_us-surveillance-ampd_THVx/01_Code/01_INS_Scripts/01_INS_thvx_output_tracking_prd.sql](projects/idap_data_pipelines_us-surveillance-ampd_THVx/01_Code/01_INS_Scripts/01_INS_thvx_output_tracking_prd.sql)
- [projects/idap_data_pipelines_us-surveillance-ampd_claims/rename_and_replace.sh](projects/idap_data_pipelines_us-surveillance-ampd_claims/rename_and_replace.sh)
- [projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/TAFI_qc_metrics_tracking.sql](projects/idap_data_pipelines_us-surveillance-ampd_tax/Orchestration/TAFI_qc_metrics_tracking.sql)

### 3.2 Mitigation Strategy
- Isolate procedural control logic into macro plus model decomposition
- Externalize all environment-specific identifiers into profiles and vars
- Introduce a canonical audit contract with compatibility aliases during migration
- Preserve preprocessing scripts initially and replace only after equivalent DBT-native or orchestrator-native capability is validated

## Recommended Immediate Next Actions
1. Approve the unified config schema contract and naming conventions.
2. Select pilot domains and identify data owners for sign-off.
3. Implement DBT scaffold, macro baseline, and metadata inventory tooling.
4. Execute pilot dual-run and publish parity report.

## Success Criteria
- New tables and pipelines onboarded using config first, not copy-paste SQL templates
- Consistent 00 to 01 to 02 behavior across domains under DBT governance
- Reduced script duplication and lower maintenance overhead
- Verified output parity for migrated domains
