# Run from repository root: Rscript Analyses/04_figure1.R
source("Analyses/public_inputs.R", encoding="UTF-8")
write_result <- function(data,filename) write_csv(data,file.path(results_dir,filename),na="")
description_key <- c("ID", "RID", "part_condition", "Condition", "Topic", "Sentence")
pair_key <- c(description_key, "noun_sep_final")
trial_key <- c("participant_id", description_key, "trial_index")
condition_order <- c("Overall", "One", "HighThree", "LowThree")

trials <- Trials
stopifnot(
  nrow(A) == 44645, n_distinct(A$participant_id) == 602,
  nrow(B) == 5817, n_distinct(B$StimID) == 5817,
  nrow(trials) == 18060,
  all(A$slot %in% 1:5),
  all(B$PASS3_583_n > 0), all(between(B$PASS3_583_mean, 1, 7)),
  sum(B$PASS3_583_n) == 94219,
  nrow(distinct(trials, across(all_of(c("participant_id", description_key))))) == 18060,
  nrow(anti_join(A, trials, by = trial_key)) == 0
)

# 2. Pool B's two duplicated text-equivalent pairs ---------------------------
# The saved StimID means are weighted by the original number of ratings.
# This is NOT a new analysis of individual rater observations.
norms <- B %>%
  group_by(across(all_of(pair_key))) %>%
  summarise(
    n_ratings = sum(PASS3_583_n),
    n_stim_ids = n(),
    StimID_list = str_c(sort(as.integer(StimID)), collapse = ";"),
    aptness_mean = weighted.mean(PASS3_583_mean, PASS3_583_n),
    .groups = "drop"
  )
stopifnot(nrow(norms) == 5815, sum(norms$n_ratings) == 94219)

# 3. Match tokens to norms, and derive the pair-level distribution -----------
# Exact match of the seven columns. Do not harmonize spelling or change slots.
tokens <- A %>%
  left_join(select(norms, all_of(pair_key), aptness_mean), by = pair_key,
            relationship = "many-to-one") %>%
  mutate(has_norm = !is.na(aptness_mean),
         is_first = slot == 1L,
         first_hit = is_first & has_norm)

pairs <- tokens %>%
  group_by(across(all_of(pair_key))) %>%
  summarise(
    n_producers = n_distinct(participant_id),  # frequency is unique people, not tokens
    n_tokens = n(),
    has_norm = first(has_norm),
    aptness_mean = first(aptness_mean),
    .groups = "drop"
  ) %>%
  mutate(coverage_status = if_else(has_norm, "Normed", "Not normed"))

norms <- norms %>%
  left_join(pairs %>% select(all_of(pair_key)) %>% mutate(has_A_pair = TRUE),
            by = pair_key, relationship = "one-to-one") %>%
  mutate(has_A_pair = replace_na(has_A_pair, FALSE))

stopifnot(nrow(tokens) == 44645, nrow(pairs) == 24370,
          sum(pairs$has_norm) == 5812, sum(!norms$has_A_pair) == 3,
          sum(tokens$has_norm) == 24682, sum(tokens$is_first) == 17586,
          sum(tokens$first_hit) == 11402,
          sum(pairs$n_producers >= 3) == 3352,
          sum(pairs$n_producers >= 3 & pairs$has_norm) == 3350)

# 4. Description-level distribution (360 feature descriptions) --------------
# Start from assigned trials; all 360 descriptions are retained.
# n_valid_producers counts only participants with >=1 valid normalized token.
# Each participant has exactly one trial per description (asserted above).
trials_by_desc <- trials %>% count(across(all_of(description_key)), name = "n_trials")
pairs_by_desc <- pairs %>%
  group_by(across(all_of(description_key))) %>%
  summarise(n_pairs = n(), n_matched_pairs = sum(has_norm), .groups = "drop")
tokens_by_desc <- tokens %>%
  group_by(across(all_of(description_key))) %>%
  summarise(n_tokens = n(), n_matched_tokens = sum(has_norm),
            n_first_tokens = sum(is_first), n_matched_first_tokens = sum(first_hit),
            .groups = "drop")
producers_by_desc <- tokens %>%
  group_by(across(all_of(c(description_key, "participant_id")))) %>%
  summarise(hit = any(has_norm), first_hit = any(first_hit), .groups = "drop") %>%
  group_by(across(all_of(description_key))) %>%
  summarise(n_valid_producers = n(), n_covered_producers = sum(hit),
            n_first_covered_producers = sum(first_hit), .groups = "drop")
norms_by_desc <- norms %>% count(across(all_of(description_key)), name = "n_B_normed_pairs")

pct <- function(numerator, denominator) {
  100 * numerator / na_if(denominator, 0)
}

descriptions <- trials_by_desc %>%
  left_join(pairs_by_desc, by = description_key, relationship = "one-to-one") %>%
  left_join(tokens_by_desc, by = description_key, relationship = "one-to-one") %>%
  left_join(producers_by_desc, by = description_key, relationship = "one-to-one") %>%
  left_join(norms_by_desc, by = description_key, relationship = "one-to-one") %>%
  mutate(
    pair_coverage_pct = pct(n_matched_pairs, n_pairs),
    token_coverage_pct = pct(n_matched_tokens, n_tokens),
    first_token_coverage_pct = pct(n_matched_first_tokens, n_first_tokens),
    participant_coverage_pct = pct(n_covered_producers, n_valid_producers),
    trial_coverage_pct = pct(n_covered_producers, n_trials),
    first_trial_coverage_pct = pct(n_first_covered_producers, n_trials)
  )
stopifnot(nrow(descriptions) == 360, !anyNA(descriptions),
          all(count(descriptions, Condition)$n == 120),
          sum(descriptions$n_trials) == 18060,
          sum(descriptions$n_covered_producers) == 14583,
          sum(descriptions$n_first_covered_producers) == 11232,
          sum(descriptions$participant_coverage_pct >= 60) == 359)

# 5. Exact frequency distribution and descriptive summary --------------------
# Overall rows are pooled across all three conditions. Per-description means
# are unweighted, NOT the pooled ratios in Table 2.
with_overall <- function(data) {
  bind_rows(data, mutate(data, Condition = "Overall")) %>%
    mutate(Condition = factor(Condition, levels = condition_order))
}
frequency <- pairs %>%
  with_overall() %>%
  group_by(Condition, n_producers) %>%
  summarise(n_pairs = n(), n_normed = sum(has_norm), .groups = "drop") %>%
  complete(Condition, n_producers = seq_len(max(pairs$n_producers)),
           fill = list(n_pairs = 0L, n_normed = 0L)) %>%
  group_by(Condition) %>%
  mutate(n_not_normed = n_pairs - n_normed,
         coverage_pct = pct(n_normed, n_pairs),
         share_pct = pct(n_pairs, sum(n_pairs))) %>%
  ungroup() %>% arrange(Condition, n_producers)

summary_one <- function(data, variable, metric_name) {
  data %>%
    with_overall() %>%
    group_by(Condition) %>%
    summarise(
      N = sum(!is.na({{ variable }})),
      mean = mean({{ variable }}, na.rm = TRUE),
      SD = sd({{ variable }}, na.rm = TRUE),
      min = min({{ variable }}, na.rm = TRUE),
      Q1 = quantile({{ variable }}, 0.25, na.rm = TRUE, names = FALSE, type = 7),
      median = median({{ variable }}, na.rm = TRUE),
      Q3 = quantile({{ variable }}, 0.75, na.rm = TRUE, names = FALSE, type = 7),
      max = max({{ variable }}, na.rm = TRUE),
      .groups = "drop"
    ) %>% mutate(metric = metric_name, .before = 1)
}
summary_table <- bind_rows(
  summary_one(pairs, n_producers, "Producer frequency"),
  summary_one(descriptions, n_pairs, "Distinct vehicles per description"),
  summary_one(norms, aptness_mean, "Aptness norms"),
  summary_one(descriptions, pair_coverage_pct, "Pair coverage (%)"),
  summary_one(descriptions, token_coverage_pct, "All-token coverage (%)"),
  summary_one(descriptions, first_token_coverage_pct, "First-response token coverage (%)"),
  summary_one(descriptions, participant_coverage_pct, "Participant coverage (%)"),
  summary_one(descriptions, trial_coverage_pct, "Trial coverage (%)"),
  summary_one(descriptions, first_trial_coverage_pct, "First-response trial coverage (%)")
)

write_result(pairs, "A_pair_frequency.csv")
write_result(norms, "B_pooled_aptness_norms.csv")
write_result(descriptions, "description_distributions.csv")
write_result(frequency, "producer_frequency_distribution.csv")
write_result(summary_table, "distribution_summary.csv")

# 6. Exploratory figures using ggplot2 ---------------------------------------
# These are candidates, not finalized manuscript panels. Edit titles, theme,
# binwidths or colors here without changing the data or analysis.
plot_theme <- theme_classic(base_size = 12) +
  theme(legend.position = "bottom", plot.title.position = "plot")

# A. Frequency spectrum by availability of a Study B norm.
# Log scale on count axis; zero counts are omitted, NOT replaced by 1.
p_frequency <- frequency %>%
  filter(Condition == "Overall") %>%
  pivot_longer(c(n_normed, n_not_normed), names_to = "status", values_to = "count") %>%
  mutate(status = recode(status, n_normed = "Normed", n_not_normed = "Not normed")) %>%
  filter(count > 0) %>%
  ggplot(aes(n_producers, count, color = status, shape = status)) +
  geom_point(size = 2) + scale_y_log10() +
  scale_x_continuous(breaks = c(1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 38)) +
  labs(title = "Production frequency and norm availability",
       x = "Number of distinct producers", y = "Number of description–vehicle pairs (log scale)",
       color = NULL, shape = NULL) + plot_theme

# C. Mean aptness (one observation per normed pair; all 5815, including B-only).
p_aptness <- ggplot(norms, aes(aptness_mean)) +
  geom_histogram(binwidth = 0.25, boundary = 1, closed = "left", color = "white") +
  scale_x_continuous(breaks = 1:7, limits = c(1, 7)) +
  labs(title = "Aptness norms (N = 5,815 pairs)", x = "Mean aptness rating",
       y = "Number of normed pairs") + plot_theme

# D. Empirical CDFs of the four different per-description coverage measures.
# E.g. at x=60, y is the fraction of descriptions with coverage <=60%.
coverage_long <- descriptions %>%
  pivot_longer(c(pair_coverage_pct, token_coverage_pct, first_token_coverage_pct,
                 participant_coverage_pct), names_to = "metric", values_to = "coverage_pct") %>%
  mutate(metric = factor(metric,
    levels = c("pair_coverage_pct", "token_coverage_pct", "first_token_coverage_pct",
               "participant_coverage_pct"),
    labels = c("Distinct pairs", "All tokens", "First-response tokens", "Participants")),
    Condition = factor(Condition, levels = condition_order[-1]))
# 8. Manuscript figure: three panels (added 2026-12-11) -----------------------
# Adapted to public inputs; only the adopted CCDF composite is exported.
# Run once if necessary: install.packages("patchwork")
# All panels reuse the verified Stage 3 objects; no new preprocessing or tests.
if (!requireNamespace("patchwork", quietly = TRUE)) {
  stop('For the new manuscript figure, run install.packages("patchwork") and source this script again.')
}

manuscript_dir <- file.path(figures_dir, "manuscript")
dir.create(manuscript_dir, showWarnings = FALSE)

# Recommended arrangement: A and B above, C across the full lower row.
# Change to "ABC" for a single horizontal row of three panels.
manuscript_layout <- "AB\nCC"
manuscript_width_mm <- 180
manuscript_height_mm <- 155
if (identical(manuscript_layout, "ABC")) {
  manuscript_height_mm <- 85
}

# 8.1 Common theme and accessible colors -------------------------------------
# Only panel letters appear inside the figure. The figure title and Note are
# supplied separately in the manuscript, not embedded in the graphic.
manuscript_theme <- theme_classic(base_size = 10) +
  theme(
    plot.title = element_blank(),
    plot.tag = element_text(face = "bold", size = 12),
    plot.tag.position = "topleft",
    legend.position = "bottom",
    legend.title = element_blank(),
    legend.text = element_text(size = 8.5),
    axis.title = element_text(size = 10),
    axis.text = element_text(size = 9, color = "black"),
    plot.margin = margin(5.5, 7, 5.5, 7)
  )

norm_colors <- c("Normed" = "#0072B2", "Not normed" = "#D55E00")
coverage_colors <- c(
  "Distinct pairs" = "#555555",
  "All tokens" = "#0072B2",
  "First-response tokens" = "#009E73",
  "Participants" = "#D55E00"
)
coverage_lines <- c(
  "Distinct pairs" = "dotted",
  "All tokens" = "solid",
  "First-response tokens" = "longdash",
  "Participants" = "dotdash"
)

# 8.2 Panel A: production frequency and norm availability --------------------
# Reuse the original frequency spectrum. Only appearance/labels are changed.
# The original plot already excludes zero counts from the log count axis.
p_panel_A <- p_frequency +
  scale_x_continuous(breaks = c(1, 5, 10, 20, 30, 38)) +
  scale_color_manual(values = norm_colors, breaks = names(norm_colors)) +
  scale_shape_manual(values = c("Normed" = 16, "Not normed" = 17),
                     breaks = names(norm_colors)) +
  labs(title = NULL, tag = "A", x = "Number of distinct producers",
       y = "Number of pairs (log scale)", color = NULL, shape = NULL) +
  manuscript_theme

# 8.3 Panel B: distribution of aptness norms ---------------------------------
# Reuse the original histogram (bin width = 0.25; N = 5,815 pooled pairs).
p_panel_B <- p_aptness +
  labs(title = NULL, tag = "B", x = "Mean aptness rating",
       y = "Number of normed pairs") +
  manuscript_theme

# 8.4 Panel C: coverage across the 360 feature descriptions ------------------
# The adopted panel uses four per-description coverage measures.
# The dashed reference line at 60% represents the participant-based target;
# it is NOT a target for the pair or token measures.
coverage_guide <- guides(
  color = guide_legend(nrow = 2, byrow = TRUE),
  linetype = guide_legend(nrow = 2, byrow = TRUE)
)
coverage_axes <- list(
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 20)),
  scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.25),
                     labels = scales::label_percent()),
  scale_color_manual(values = coverage_colors),
  scale_linetype_manual(values = coverage_lines)
)

# C2: recommended threshold-exceedance plot (inclusive CCDF), P(coverage >= x).
# Compute at every observed value, plus 0, 60 and 100. The >= convention is
# intentional: an exact 60% counts as achieving the original target.
# Using direction = "vh" represents the left-continuous >= step function.
coverage_ccdf <- coverage_long %>%
  group_by(metric) %>%
  summarise(
    thresholds = list(sort(unique(c(0, 60, 100, coverage_pct)))),
    proportion = list(map_dbl(thresholds[[1]], ~ mean(coverage_pct >= .x))),
    .groups = "drop"
  ) %>%
  unnest(c(thresholds, proportion)) %>%
  rename(coverage_threshold_pct = thresholds) %>%
  arrange(metric, coverage_threshold_pct)

# Verify the threshold values already reported in Stage 3.
stopifnot(
  nrow(coverage_long) == 360L * 4L,
  all(count(coverage_long, metric)$n == 360L),
  sum(descriptions$token_coverage_pct >= 60) == 110L,
  sum(descriptions$first_token_coverage_pct >= 60) == 242L,
  sum(descriptions$participant_coverage_pct >= 60) == 359L
)
write_csv(coverage_ccdf, file.path(manuscript_dir, "panel_C_ccdf_data.csv"))

p_panel_C_ccdf <- ggplot(coverage_ccdf,
  aes(coverage_threshold_pct, proportion, color = metric, linetype = metric)) +
  geom_vline(xintercept = 60, color = "grey60", linetype = "dashed", linewidth = 0.4) +
  geom_step(direction = "vh", linewidth = 0.75) +
  coverage_axes + coverage_guide +
  labs(tag = "C", x = "Coverage threshold (%)",
       y = "Proportion of descriptions\nat or above threshold", color = NULL, linetype = NULL) +
  manuscript_theme

make_manuscript_figure <- function(panel_C) {
  patchwork::wrap_plots(A = p_panel_A, B = p_panel_B, C = panel_C,
                       design = manuscript_layout) +
    patchwork::plot_layout(guides = "keep")
}

manuscript_plots <- list(
  "Figure_ABC_CCDF" = make_manuscript_figure(p_panel_C_ccdf)
)

# PNG for reviewing the figure; PDF for vector graphics in the manuscript.
# Use cairo_pdf when available to improve Unicode/font rendering.
figure_pdf_device <- if (capabilities("cairo")) grDevices::cairo_pdf else grDevices::pdf

iwalk(manuscript_plots, function(plot, name) {
  ggsave(file.path(manuscript_dir, paste0(name, ".png")),
         plot = plot, width = manuscript_width_mm, height = manuscript_height_mm,
         units = "mm", dpi = 600, bg = "white")
  ggsave(file.path(manuscript_dir, paste0(name, ".pdf")),
         plot = plot, width = manuscript_width_mm, height = manuscript_height_mm,
         units = "mm", device = figure_pdf_device, bg = "white")
})

# Show the recommended version in the RStudio Plots pane.
print(manuscript_plots[["Figure_ABC_CCDF"]])
cat("\nManuscript figures:", manuscript_dir, "\n")
