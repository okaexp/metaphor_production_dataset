# Run from repository root: Rscript Analyses/06_table3.R
source("Analyses/public_inputs.R", encoding="UTF-8")
out_dir <- results_dir
participants <- C
trials <- linked
mean_or_na <- function(v) if(all(is.na(v))) NA_real_ else mean(v,na.rm=TRUE)
condition_means <- trials %>% group_by(participant_id,condition) %>% summarise(Q1=mean_or_na(Q1),.groups="drop") %>% pivot_wider(names_from=condition,values_from=Q1)
overall <- trials %>% group_by(participant_id) %>% summarise(Overall_Q1=mean_or_na(Q1),.groups="drop")
analysis <- C %>% left_join(overall,by="participant_id") %>% left_join(condition_means,by="participant_id") %>% transmute(id=participant_id,Age=age_at_study_c,Gender_female_1=as.numeric(gender_at_study_c=="female"),Education_level_1to5=education_at_study_c,Overall_Q1,One_Q1=One,HighThree_Q1=HighThree,LowThree_Q1=LowThree,RPMS,Figural_Analogies=FA,Animal_name_fluency=animal_fluency,Occupation_name_fluency=occupation_fluency,SST,Vocabulary=vocabulary)
vars <- names(analysis) |> setdiff("id")
stopifnot(
  nrow(participants) == 424L,
  nrow(trials) == 12720L,
  nrow(analysis) == 424L,
  dplyr::n_distinct(analysis$id) == 424L,
  sum(!is.na(trials$Q1)) == 10345L,
  sum(is.na(analysis$LowThree_Q1)) == 1L,
  sum(is.na(analysis[vars])) == 1L,
  sum(analysis$Gender_female_1 == 1, na.rm = TRUE) == 194L
)

# Check: participant Q1 is the mean of scored description-level Q1 rows.
check_overall <- trials |>
  dplyr::mutate(id = stringr::str_trim(participant_id)) |>
  dplyr::group_by(id) |>
  dplyr::summarise(recalculated = mean_or_na(Q1),
                   .groups = "drop") |>
  dplyr::left_join(analysis |> dplyr::select(id, Overall_Q1), by = "id")
stopifnot(max(abs(check_overall$recalculated - check_overall$Overall_Q1)) < 1e-8)

# Summary: sample SD and participant N for each variable.
descriptives <- purrr::map_dfr(seq_along(vars), function(i) {
  val <- analysis[[vars[i]]]
  tibble::tibble(
    number = i, variable = vars[i],
    N = sum(!is.na(val)), M = mean(val, na.rm = TRUE),
    SD = stats::sd(val, na.rm = TRUE),
    min = min(val, na.rm = TRUE), max = max(val, na.rm = TRUE)
  )
})

# Two-sided Pearson r/p, with pairwise available participants.
corr_long <- purrr::map_dfr(seq_along(vars), function(i) {
  purrr::map_dfr(seq_along(vars), function(j) {
    xx <- analysis[[vars[i]]]; yy <- analysis[[vars[j]]]
    ok <- is.finite(xx) & is.finite(yy)
    n <- sum(ok)
    if (i == j) {
      return(tibble::tibble(variable_row = vars[i], variable_col = vars[j],
                            row = i, col = j, N = n, r = 1, p = NA_real_))
    }
    test <- stats::cor.test(xx[ok], yy[ok], method = "pearson")
    tibble::tibble(variable_row = vars[i], variable_col = vars[j],
                   row = i, col = j, N = n,
                   r = as.numeric(test$estimate), p = test$p.value)
  })
})

# Check against C3/C4 latest R output, based on PASS3_583 Q1.
get_r <- function(a,b) corr_long |>
  dplyr::filter(variable_row == a, variable_col == b) |>
  dplyr::pull(r)
stopifnot(
  abs(get_r("Overall_Q1", "Vocabulary") - (-0.05673784774813241)) < 1e-8,
  abs(get_r("Overall_Q1", "SST") - 0.016611204295428214) < 1e-8
)

corr_table <- descriptives |>
  dplyr::select(number, variable, N, M, SD) |>
  dplyr::left_join(
    corr_long |>
      dplyr::filter(col < row) |>
      dplyr::mutate(
        column = as.character(col),
        value = paste0(formatC(r, digits = 3, format = "f"),
                 dplyr::case_when(p < .01 ~ "**", p < .05 ~ "*", TRUE ~ ""))
      ) |>
      dplyr::select(number = row, column, value) |>
      tidyr::pivot_wider(names_from = column, values_from = value),
    by = "number"
  )

readr::write_csv(descriptives,
                 file.path(out_dir, "descriptive_statistics_13vars.csv"))
readr::write_csv(corr_long,
                 file.path(out_dir, "pearson_pairwise_r_p_N_long.csv"))
readr::write_csv(corr_table,
                 file.path(out_dir, "manuscript_lower_triangle_13vars.csv"))

print(descriptives, n = Inf)
print(corr_table, n = Inf, width = Inf)
cat("Checked: 424 A-C linked participants, 10,345 scorable descriptions,",
    "one missing LowThree participant; C3/C4 correlation agreement.\n")
cat("Education_level_1to5 is an ordinal highest-education category,",
    "not directly measured years of schooling.\n")
