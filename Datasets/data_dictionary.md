# MPD data dictionary — draft v5 (2026-12-14)

This dictionary documents the 15 candidate CSVs in `Norms/` and `Datasets/`. The original analysis (Processed v14) and frozen public IDs are unchanged. All files are UTF-8 CSV (some may contain a UTF-8 BOM); headers are in the first row. Text fields preserve Japanese strings. Empty text fields may represent empty responses or inapplicable fields; empty numeric aptness/similarity fields denote missing or inapplicable values, not zero. Counts and 0/1 indicators use explicit zeros. Do not convert literal lexical strings into missing values. Read text columns without automatic NA conversion and parse numeric columns explicitly.

## Joining and analysis units

- Join A and C by `participant_id`; B has independent `rater_id`. Never link B raters to A/C participants by their ID numbers.
- Join all stimulus-level files by `description_id`; `topic_id` alone does not identify a unique description. A–B normative pairing is exact `description_id` + `vehicle` (A token column `normalized_vehicle`). No additional spelling harmonization.
- Join A tokens to responses by participant, description, trial and original slot. All main trials, including trials with zero retained slots, are in the response file. Count participants, slots, tokens and pairs separately.
- B has 5,817 stimulus IDs but 5,815 normed pairs. Pool individual ratings for identical description–vehicle pairs; use actual IDs and rating groups for reliability.
- Use available normed tokens within each original slot, then equal-weight available slots for Q1. Q2 is original slot 1 only. Participant-level Q1 is the unweighted mean of available trial Q1s; do not treat missing values as zero. There are 10,345 valid Q1 trials and 7,946 valid Q2 trials among 12,720 linked trials.
- Participant coverage per description divides the number of producers with at least one normed token by producers with at least one valid normalized token (not all allocated trials). E1's historical lexical types differ from the descriptive noun dataset; use the frozen E1 input for manuscript reproduction.

## Demographic record selection

Study A uses the adopted historical first occurrence in original-then-additional recruitment-file order. Study C uses the original Table 3 rule: remove two Qualtrics metadata rows, trim the ID, restrict to completed records (`Finished == 1`), sort by ID and `StartDate`, and keep the earliest record for each ID. Study B uses the same completed-record/earliest-start rule, as confirmed by the author on 2026-12-14. Among the 583 accepted B raters, 604 completed records corresponded to their source IDs (21 redundant records). No ties on ID and start time were found. Only age and gender from the selected record are released in this candidate; no source ID, date, time or recruitment metadata. Study B demographic statistics must use one row per rater, not one row per rating: 226 men, 357 women; age M = 41.5111492281, sample SD = 9.5767542811, range 20–70 (reported M = 41.51, SD = 9.58). This changes only demographic reporting, not ratings, inclusion, norms or analysis results. The B selection is a confirmed release decision, not a recovered historical script.

## Files and variables

### `Norms/MPD_stimuli.csv`

One row per feature description; 360 rows, 120 topics × 3 conditions. Key: `description_id`.

| Column | Definition |
|---|---|
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `topic_id` | Original numeric topic ID (1–120). |
| `condition` | Feature-description condition: One, HighThree, or LowThree. |
| `topic` | Japanese topic string. |
| `description` | Japanese feature description as presented. |
| `feature_1` | First semantic feature; wording retained from the stimulus audit. |
| `feature_2` | Second semantic feature; blank for One. |
| `feature_3` | Third semantic feature; blank for One. |
| `mean_feature_similarity` | Frozen mean pairwise cosine similarity (Ruri-small) among the three semantic features; blank for One. |
| `list_id` | Study A stimulus list (A–L). |
| `original_rid` | Original RID (historical stimulus identifier); not a unique description key. |

### `Norms/MPD_vehicle_norms.csv`

One row per distinct description–vehicle pair; 24,373 rows (18,558 A-only, 5,812 both, 3 B-only). Key: `description_id`, `vehicle`.

| Column | Definition |
|---|---|
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `topic_id` | Original numeric topic ID (1–120). |
| `condition` | Feature-description condition: One, HighThree, or LowThree. |
| `topic` | Japanese topic string. |
| `description` | Japanese feature description as presented. |
| `vehicle` | Normalized Japanese metaphor vehicle; exact text match within description_id. |
| `n_producers` | Number of distinct Study A producers of the pair (0 for B-only). |
| `n_tokens` | Number of retained Study A normalized noun tokens (0 for B-only). |
| `n_first_slot_tokens` | Number of those tokens in original slot 1 (0 for B-only). |
| `n_ratings` | Number of Study B individual ratings pooled over all matching stimulus IDs (0 if not rated). |
| `mean_aptness` | Mean of the pooled individual ratings (1–7); blank if not rated. |
| `sd_aptness` | Sample SD of pooled individual ratings (n−1); blank if not rated. |
| `observed_in_study_a` | 1 = observed in retained A tokens; 0 = not observed. |
| `rated_in_study_b` | 1 = rated in B; 0 = no norm. |

### `Datasets/StudyA_participants.csv`

One row per accepted Study A participant; 602 rows. Key: `participant_id`. Demographics: first occurrence in the historical original-then-additional recruitment file order.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `age` | Age in years at the study in this file. |
| `gender` | Reported gender: male or female. |
| `education` | Ordinal education code: 1 junior high school, 2 high school, 3 junior college/vocational school, 4 university, 5 graduate school. |
| `list_id` | Study A stimulus list (A–L). |
| `participated_in_study_c` | 1 = included in Study C linked sample; 0 = not included. |

### `Datasets/StudyA_production_responses.csv`

One row per allocated original response slot; 90,300 rows. Key: `participant_id`, `description_id`, `trial_number`, `slot`. Includes blanks and invalid slots, not rejected participants or practice trials.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `trial_number` | Original main-trial index (6–35); not renumbered to 1–30. |
| `slot` | Original response slot (1–5); slot 1 is the first response, not the first retained slot. |
| `response` | Original free-text response (empty string if blank). |
| `response_retained_historical` | Historical retained response; empty for nonretained slots. Four historical text discrepancies from the raw response are retained as distinct fields. |
| `focus_duration_ms` | Accumulated input-field focus duration, milliseconds; not response latency. |
| `valid_slot` | 1 = historically retained; 0 = excluded. |
| `exclusion_reason` | Empty for retained slots; otherwise blank, duration_le_1000, or duration_outside_3sd. |
| `first_response_type_for_E1` | Frozen E1 lexical type for original slot 1 (multiple nouns combined into one type); empty if not available. E1 uses its own historical input, not the descriptive token filter. |

### `Datasets/StudyA_production_tokens.csv`

One row per retained normalized noun token; 44,645 rows. Key: `participant_id`, `description_id`, `trial_number`, `slot`, `token_index`.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `trial_number` | Original main-trial index (6–35); not renumbered to 1–30. |
| `slot` | Original response slot (1–5); slot 1 is the first response, not the first retained slot. |
| `token_index` | Index of retained noun within original slot (1-based), not index over all extracted nouns. |
| `extracted_noun` | Pre-normalization noun from historical P10_B noun extraction. |
| `normalized_vehicle` | Final context-specific normalized vehicle; join to Norms/MPD_vehicle_norms.csv as vehicle using description_id. |

### `Datasets/StudyB_aptness_ratings.csv`

One row per accepted rater × actual stimulus ID; 94,219 rows, 583 raters, 5,817 stimulus IDs, 36 groups. Key: `rater_id`, `stimulus_id`. Demographics repeat across rating rows; count each rater once for demographic statistics.

| Column | Definition |
|---|---|
| `rater_id` | Independent random public Study B rater ID, R0001–R0583. Not linkable to A/C IDs. |
| `rating_group` | Original rating group CondGID (1–36). |
| `stimulus_id` | Original Study B StimID. Two pairs of stimulus IDs share the same description and vehicle; retain actual IDs for reliability. |
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `vehicle` | Normalized Japanese metaphor vehicle; exact text match within description_id. |
| `aptness_rating` | Individual seven-point aptness rating (integer 1–7). |
| `practice_score` | Number correct on first four binary practice questions (3 or 4 for accepted PASS3 raters). |
| `age` | Age in years, selected from the earliest completed Study B demographic record. |
| `gender` | Reported gender (male/female), from the same selected demographic record. |

### `Datasets/StudyC_cognitive_scores.csv`

One row per linked Study C participant; 424 rows, all a subset of Study A. Key: `participant_id`. All six totals are frozen adopted values.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `RPMS` | Total correct (0–12). |
| `FA` | Total correct (0–11). |
| `animal_fluency` | Count of valid, nonduplicate animal names. |
| `occupation_fluency` | Count of valid, nonduplicate occupation names. |
| `SST` | Sum of final SST item scores (0–40). |
| `vocabulary` | Sum of vocabulary item scores (0–40). |
| `age_at_study_c` | Age in years at Study C; distinct from Study A age. |
| `gender_at_study_c` | Reported gender at Study C (male/female). |
| `education_at_study_c` | Ordinal education code: 1 junior high school, 2 high school, 3 junior college/vocational school, 4 university, 5 graduate school. Recorded at Study C. |

### `Datasets/ABC_linked_trials.csv`

One row per Study A main trial for the 424 linked participants; 12,720 rows. Key: `participant_id`, `description_id`, `trial_number`. Join C totals by participant_id.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `trial_number` | Original main-trial index (6–35); not renumbered to 1–30. |
| `topic_id` | Original numeric topic ID (1–120). |
| `condition` | Feature-description condition: One, HighThree, or LowThree. |
| `n_valid_slots` | Number of retained response slots in the trial (0–5), before noun extraction. |
| `Q1` | Mean normed noun aptness within original slots, then mean across available slots of the trial. Blank if no normed token. |
| `Q2` | Mean normed noun aptness in original slot 1 only. Blank if no normed token in slot 1. |

### `Datasets/E1_360_sentence_diversity.csv`

One row per description; 360 rows. Frozen E1 model input including historical rarefaction. Key: `description_id`.

| Column | Definition |
|---|---|
| `description_id` | Unique feature-description ID; join to Norms/MPD_stimuli.csv. |
| `topic_id` | Original numeric topic ID (1–120). |
| `condition` | Feature-description condition: One, HighThree, or LowThree. |
| `n_valid_first` | Number of historical nonempty first-response lexical types, counting participants; total 16,942. |
| `n_types` | Number of distinct E1 lexical types in the description. |
| `shannon_bits` | Observed Shannon entropy (base 2). |
| `effective_types` | 2 raised to shannon_bits. |
| `shannon_rarefied_bits` | Mean Shannon entropy across 200 historical samples without replacement of 28 observations (seed 20261111). |
| `shannon_rarefied_sd` | SD of Shannon entropy across the 200 historical samples. |
| `effective_types_rarefied` | 2 raised to shannon_rarefied_bits. |
| `min_sample_n_for_rarefaction` | Number of observations sampled per description (28). |

### `Datasets/StudyC_task_responses/RPMS.csv`

One row per participant × item; 5,088 rows (424 × 12). Key: `participant_id`, `item_id`.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `item_id` | Sequential item number 1–12 in the original ordered item key. |
| `score` | Correctness (0 incorrect, 1 correct). Stimuli, response options and answer keys excluded. |

### `Datasets/StudyC_task_responses/Figural_Analogies.csv`

One row per participant × item; 4,664 rows (424 × 11). Key: `participant_id`, `item_id`.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `item_id` | Original FA stimulus ID (not consecutive). |
| `selected_option` | Selected answer option (1–8). |
| `score` | Correctness (0 incorrect, 1 correct). |

### `Datasets/StudyC_task_responses/Animal_fluency.csv`

One row per nonempty response token; 4,684 rows. Key: `participant_id`, `token_position`. Use all 424 participants in the cognitive score file as the denominator.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `token_position` | Position in the original answer split on Japanese comma (、), 1-based; gaps can occur. |
| `response_token` | Original response token. |
| `normalized_token` | NFKC-normalized token with whitespace removed. |
| `canonical_token` | Effective representative form used in the adopted scoring. |
| `valid` | 1 = valid category response, 0 = invalid. |
| `duplicate` | 1 = canonical form previously occurred in same response, 0 = not a duplicate. |
| `score` | 1 = valid and nonduplicate, 0 = not counted. |

### `Datasets/StudyC_task_responses/Occupation_fluency.csv`

One row per nonempty response token; 3,769 rows. Key: `participant_id`, `token_position`. Use all 424 participants in the cognitive score file as the denominator.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `token_position` | Position in the original answer split on Japanese comma (、), 1-based; gaps can occur. |
| `response_token` | Original response token. |
| `normalized_token` | NFKC-normalized token with whitespace removed. |
| `canonical_token` | Effective representative form used in the adopted scoring. |
| `valid` | 1 = valid category response, 0 = invalid. |
| `duplicate` | 1 = canonical form previously occurred in same response, 0 = not a duplicate. |
| `score` | 1 = valid and nonduplicate, 0 = not counted. |

### `Datasets/StudyC_task_responses/SST.csv`

One row per participant × item; 8,480 rows (424 × 20). Key: `participant_id`, `item_id`.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `item_id` | Sequential item number 1–20, original trial indices 3–22. |
| `word1` | First Japanese stimulus word. |
| `word2` | Second Japanese stimulus word. |
| `response` | Original free-text response. |
| `bert_score` | Saved BERT score (0, 1, or 2). |
| `final_score` | Adopted final item score (0, 1, or 2). |
| `score_source` | Provenance: model_unreviewed, propagated_exact_word_pair_answer, direct_review_consensus, or direct_review_adjudicated_conflict. |

### `Datasets/StudyC_task_responses/Vocabulary.csv`

One row per participant × item; 8,480 rows (424 × 20). Key: `participant_id`, `item_id`.

| Column | Definition |
|---|---|
| `participant_id` | Random public participant ID, P0001–P0602. Same ID across Studies A and C; never a recruitment ID. |
| `item_id` | Sequential item number 1–20, original trial indices 3–22. |
| `score` | Adopted item score (0, 1, or 2). Stimulus words, selected responses and keys excluded. |
