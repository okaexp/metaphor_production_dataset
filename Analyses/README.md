# MPD analysis scripts — Version 1.0 (2026-12-17)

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
| `01_normalize_nouns.py` | Optional noun extraction and normalization; requires MeCab IPA/NEologd configuration. Not required for manuscript reproduction. |
| `02_verify_datasets.py` | Rebuild norms from individual PASS3 ratings and verify Q1/Q2, Table 2 statistics, all six cognitive task totals, RPMS/vocabulary Cronbach's alpha, and correlations with aptness. |
| `03_coverage.R` | Calculates coverage statistics for Table 2, as well as trial-level and participant-level coverage. |
| `04_figure1.R` | Distribution summaries and generation of Figure 1 (PNG/PDF). |
| `05_models.R` | Statistical analyses of metaphor production, aptness, response diversity, and individual differences. |
| `06_table3.R` | Participant-level descriptive statistics and Pearson correlations for Table 3. |
| `07_B_reliability.py` | Study B reliability estimates: ICC(2,k) and split-half reliability. |
| `08_E1_rarefaction.py` | Optional verification of observed entropy and demonstration of rarefaction. |
| `public_inputs.R` | Helper functions for preparing analysis inputs from the public datasets. |