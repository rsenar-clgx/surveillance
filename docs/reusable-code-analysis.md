# Reusable Code Analysis for AMPD Surveillance Repository

Date: 2026-06-25

## Purpose
This report summarizes the reusable code estimate derived from the repository analysis and provides the assumptions behind the percentage so teams can use it for planning and prioritization.

## Executive Result
Estimated reusable code percentage: 55%

Practical range: 50% to 60%

## Scope and Inputs
Analysis scope focused on SQL, which is the dominant implementation layer in this repository.

Measured values:
- Total SQL files: 2,034
- Explicit template SQL files: 157
- Scaffold-pattern SQL files: 1,016
- Total SQL lines: 580,000
- Explicit template SQL lines: 25,194
- Scaffold-pattern SQL lines: 518,685

Derived percentages:
- Explicit template LOC as share of total LOC: 4.34%
- Scaffold-pattern LOC as share of total LOC: 89.43%

## Method
The estimate uses a conservative reuse model:

1. Directly reusable template code is counted at full weight.
2. Scaffold-pattern files contain both reusable framework logic and domain-specific business transformations.
3. Therefore, scaffold-pattern LOC is only partially credited as reusable, not fully.
4. The weighted result is presented as a range, with 55% as a planning midpoint.

Why this approach:
- Counting only explicit templates understates reuse.
- Counting all scaffold-pattern LOC as reusable overstates reuse.
- A weighted midpoint is more realistic for migration planning.

## Interpretation
What the 55% estimate means:
- Roughly half of current SQL implementation effort can likely be abstracted into shared DBT macros, configuration, and standardized model patterns.
- The remaining code is expected to stay domain-specific, especially business logic in SELECT transformations and project-specific data rules.

## Confidence and Limitations
Confidence level: Medium

Main limitations:
- This is a pattern-based estimate, not token-level clone detection.
- SQL-focused scope does not include detailed reuse quantification for Python orchestration or shell utilities.
- Some scaffold markers may appear in files with mixed implementation styles.

## Recommended Next Step for Higher Precision
Run a stricter duplicate-analysis pass with token-level clone detection and normalized SQL parsing to produce:
- Exact reusable framework LOC
- Exact domain-specific LOC
- Reuse percentage by project and by layer (00, 01, 02)

## Suggested Use in Planning
Use 55% as the baseline for initial DBT migration planning, with a risk-adjusted envelope of 50% to 60% until stricter clone analysis is completed.

## 00/01/02-Only Sensitivity Analysis
To isolate the analysis to reusable pipeline layers only, metrics were recomputed using SQL files strictly under `00_Code`, `01_Code`, and `02_Code` paths.

Scoped measured values:
- Total scoped SQL files: 1,830
- Total scoped SQL lines: 517,241
- Explicit template scoped SQL files: 104
- Explicit template scoped SQL lines: 9,520
- Scaffold-pattern scoped SQL lines: 484,131

Scoped derived percentages:
- Explicit template LOC share (scoped): 1.84%
- Scaffold-pattern LOC share (scoped): 93.60%

Using the same conservative weighting model as the main report:
- Updated reusable midpoint (00/01/02 only): 54.87%
- Updated practical range (00/01/02 only): 49.58% to 59.87%

Impact versus prior headline estimate:
- Previous midpoint: 55.00%
- Scoped midpoint: 54.87%
- Net change: -0.13 percentage points (effectively flat)

Interpretation:
- Restricting to `00_Code`/`01_Code`/`02_Code` does not materially change the reusable estimate under the current model.
- This suggests most reusable scaffolding and most domain-specific complexity both already reside inside those core layers.
