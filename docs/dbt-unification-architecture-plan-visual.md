# AMPD Surveillance DBT Unification Plan

A visual companion to [docs/dbt-unification-architecture-plan.md](docs/dbt-unification-architecture-plan.md).

## At a Glance

```mermaid
flowchart LR
  subgraph Legacy[Current legacy state]
    P1[24 project modules]
    SQL[2100+ SQL scripts]
    AIR[Airflow / Orchestration / Preprocessing]
    TMP[Copy-paste templates]
  end

  subgraph Standards[Shared rules from ampd_surveillance.md]
    L00[00: raw external ingestion]
    L01[01: typed standardization]
    L02[02: analytical marts]
    AUD[Audit fields and lineage]
  end

  subgraph DBT[Target DBT system]
    CFG[Central config file]
    SRC[DBT sources]
    STG[Staging models]
    INT[Intermediate models]
    MART[Marts]
    MAC[Reusable macros]
    TST[Data tests]
  end

  P1 --> TMP
  SQL --> TMP
  AIR --> SQL

  TMP --> CFG
  CFG --> SRC
  CFG --> STG
  CFG --> INT
  CFG --> MART
  CFG --> MAC
  CFG --> TST

  L00 --> SRC
  L01 --> STG
  L02 --> MART
  AUD --> STG
  AUD --> MART
```

## What Repeats Across Projects

```mermaid
mindmap
  root((Repeated patterns))
    Stage structure
      00_Code
      01_Code
      02_Code
    Operational scaffolding
      Job IDs
      Loading logs
      Staging tables
      Duplicate checks
    Ingestion rules
      External tables
      GCS URIs
      File-name lineage
      Date parsing
    Transformation rules
      SAFE_CAST
      Incremental filters
      Conditional delete or upsert
      Merge logic
```

## Where the Reference Doc Fits

```mermaid
flowchart TB
  R[ampd_surveillance.md] --> D00[00 tables
raw source files in GCS]
  R --> D01[01 tables
typed, minimal manipulation]
  R --> D02[02 tables
merged and analytical]
  D00 --> F1[Source definitions]
  D01 --> F2[Typed staging models]
  D02 --> F3[Analytical marts]
```

## Configuration-First Design

```mermaid
flowchart LR
  C[central config yaml/json] --> S[source mappings]
  C --> M[model metadata]
  C --> T[transform rules]
  C --> L[load strategy]
  C --> Q[quality policy]

  S --> SRC1[00 sources]
  M --> MOD1[DBT model names and materializations]
  T --> MAC1[macros for casts and parsing]
  L --> INC1[incremental / update / truncate behavior]
  Q --> TEST1[generic and custom tests]
```

## Migration Shape

```mermaid
flowchart TB
  A[Phase 0: DBT scaffold] --> B[Phase 1: inventory and manifest]
  B --> C[Phase 2: pilot domains]
  C --> D[Phase 3: domain-by-domain migration]
  D --> E[Phase 4: orchestration cutover]
  E --> F[Phase 5: hardening and decommission]

  C --> P1[Low complexity template-heavy]
  C --> P2[Medium complexity incremental]
  C --> P3[High complexity dynamic SQL]
```

## Recommended DBT Layer Map

| Legacy concept | DBT target | Notes |
|---|---|---|
| 00 raw table | source | External or direct-source definition |
| 01 typed table | staging model | Casts only, plus audit fields |
| 02 analytical table | mart or intermediate model | Joins, aggregations, business logic |
| Template SQL | macro | Shared casting, filtering, and metadata logic |
| Loading log / step logic | test + run metadata | Keep only if operationally required |

## Risk Hotspots

```mermaid
flowchart LR
  R1[Dynamic procedural SQL] --> M1[Split into smaller models and macros]
  R2[Hardcoded env refs] --> M2[Move to profiles and vars]
  R3[Mixed audit field names] --> M3[Define one canonical audit contract]
  R4[Python and shell glue] --> M4[Keep temporarily, retire after parity]
```

## Open Questions

- Which domain should be the first pilot: a template-heavy project, an incremental ETL project, or a high-complexity dynamic SQL project?
- Should legacy loading logs remain as a DBT-adjacent operational artifact, or be replaced by DBT run metadata plus tests?
- Do we want one shared audit field contract for all models, or project-level compatibility aliases during transition?

## Handoff Summary

This plan is best shared as a visual architecture review: the key decision is to move repeated SQL scaffolding into centralized DBT macros and config, while leaving domain-specific business transformations in model SQL.
