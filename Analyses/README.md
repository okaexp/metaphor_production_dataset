# MPD analysis scripts — release candidate, 2026-12-14

## Setup and execution

Merge this archive's `Analyses/` and `Materials/StudyA/normalization/` into the repository root containing `Norms/`, `Datasets/` and the `Materials/` directory. Preserve all existing files. From that root:

```sh
python -m pip install -r Analyses/requirements.txt
python Analyses/02_verify_datasets.py
python Analyses/07_B_reliability.py
Rscript Analyses/03_coverage.R
Rscript Analyses/04_figure1.R
Rscript Analyses/06_table3.R
Rscript Analyses/05_models.R
```

Use R >= 4.1 with `tidyverse` (dplyr >= 1.1.1, ggplot2 >= 3.4), `lme4`, `lmerTest`, `emmeans`, `patchwork`. For example, install these in R with `install.packages(c("tidyverse", "lme4", "lmerTest", "emmeans", "patchwork"))`. Do not use the `Analyses/` folder itself as the working directory. Output is written under `Analyses/results/` and `Analyses/figures/`; these folders are generated, not part of the distributed inputs.

| File | Purpose |
|---|---|
| `01_normalize_nouns.py` | Optional replay of P01/P10 noun processing from historically retained responses; requires original MeCab IPA/NEologd configuration. Not required for manuscript reproduction. |
| `02_verify_datasets.py` | Rebuild norms directly from individual PASS3 ratings, check historical slots, Q1/Q2, Table 2 statistics and all six cognitive task totals, RPMS/vocabulary raw alpha, C3/C4. |
| `03_coverage.R` | Table 2 coverage and trial/participant coverage, using the historical denominator. |
| `04_figure1.R` | Distribution summaries and adopted Figure 1 (ABC inclusive CCDF; PNG/PDF). |
| `05_models.R` | C1/C2/E2 LMM, C3/C4 Pearson, E1 observed and frozen rarefied entropy LMM, E3 binomial GLMM with Holm within three contrasts, E4 six abilities jointly standardized across participants with BH across 18 contrasts. |
| `06_table3.R` | 13-variable participant-level descriptive statistics and pairwise unadjusted Pearson tests. |
| `07_B_reliability.py` | ICC(2,k) and 500 within-group split-halves, Fisher-z pooling weighted by items minus 3; actual 5,817 stimulus IDs, not 5,815 pooled pairs. |
| `08_E1_rarefaction.py` | Optional verification of observed entropy and demonstration of n=28, 200-repeat rarefaction using the public row order. Does not replace frozen rarefied values. |
| `public_inputs.R` | In-memory adapter from public CSVs to original analysis units. Not a standalone analysis. |
