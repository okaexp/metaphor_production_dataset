# Metaphor Production Dataset (MPD) - Version 1.0 (2026-12-17)

This repository accompanies the article **A large-scale dataset of Japanese nominal metaphor production under semantic-feature constraints: Aptness norms and cognitive individual differences** by Ryunosuke Oka, Akira Utsumi, and Takashi Kusumi.

MPD combines freely produced Japanese metaphor vehicles, independent aptness ratings, and cognitive individual-difference measures. The stimulus set comprises 360 feature descriptions of 120 topics under three conditions: one semantic feature (`One`), three semantically similar features (`HighThree`), and three semantically dissimilar features (`LowThree`).

## Dataset overview

| Study | Content |
|---|---|
| Study A | Metaphor production: 602 participants, 18,060 main trials, and 44,645 retained normalized noun tokens representing 24,370 distinct description–vehicle pairs. |
| Study B | Metaphor aptness: 583 raters and 94,219 ratings on a 7-point scale, covering 5,817 stimulus IDs (5,815 distinct normed pairs). |
| Study C | Cognitive individual differences: 424 participants from Study A completed six tasks (RPMS, figural analogies, animal and occupation fluency, SST, and vocabulary). |

The combined norms contain 24,373 distinct description–vehicle pairs, including 5,812 pairs observed in Study A and rated in Study B.

## Repository structure

| Directory | Contents |
|---|---|
| [`Norms/`](Norms/) | Feature descriptions and metaphor-vehicle production frequencies and aptness norms. |
| [`Datasets/`](Datasets/) | Participant attributes, individual responses and ratings, normalized tokens, cognitive task scores and item-level results, and linked analysis data. |
| [`Materials/`](Materials/) | Japanese standalone experimental programs, stimuli, and noun normalization and exclusion dictionaries. |
| [`Analyses/`](Analyses/) | Python and R scripts for data processing, verification, descriptive statistics, figures, reliability, and statistical analyses. |

### Norms and datasets

- [`Norms/MPD_stimuli.csv`](Norms/MPD_stimuli.csv): the 360 feature descriptions and their semantic-feature information.
- [`Norms/MPD_vehicle_norms.csv`](Norms/MPD_vehicle_norms.csv): producer and token frequencies, rating counts, and aptness means and standard deviations.
- [`Datasets/data_dictionary.md`](Datasets/data_dictionary.md): file descriptions, variable definitions, identifiers, and data-linking instructions for all 15 dataset and norm CSV files.

Study A and Study C share `participant_id`; Study B uses a separate `rater_id`. Link feature descriptions by `description_id` and match metaphor vehicles using the exact description–vehicle pair. CSV files are UTF-8; missing aptness values are not zero ratings.

### Experimental materials

Open [`Materials/index.html`](Materials/index.html) in a desktop browser to access the six standalone tasks. The required jsPsych 7.2.1 files are included. The programs preserve the task procedures without sending responses to an external server. See [`Materials/README.md`](Materials/README.md) for task specifications and instructions.

RPMS and vocabulary stimuli, test programs, and answer keys are not distributed; their item-level scores and total scores are included in the datasets. The original external fluency scoring dictionaries and the figural analogy stimulus-generation R code are not included.

### Analyses

See [`Analyses/README.md`](Analyses/README.md) for dependencies, execution commands, and script descriptions. Run the scripts from the repository root. The scripts use the supplied processed data to reproduce the reported analyses, including Tables 2 and 3 and Figure 1. The archived E1 rarefied entropy values are supplied for reproduction of the reported analysis; new random resampling in public-ID order may yield slightly different values.

## Citation

If you use MPD, please cite the accompanying article and indicate the repository version used:

Oka, R., Utsumi, A., & Kusumi, T. *A large-scale dataset of Japanese nominal metaphor production under semantic-feature constraints: Aptness norms and cognitive individual differences*.

## Terms of use and licenses

Research data and materials are available under the conditions in [`TERMS_OF_USE.md`](TERMS_OF_USE.md). Original MPD analysis and experimental code is distributed under the MIT License ([`LICENSE_CODE.txt`](LICENSE_CODE.txt)). Third-party software and assets retain their respective licenses; see [`THIRD_PARTY_NOTICES.txt`](THIRD_PARTY_NOTICES.txt).
