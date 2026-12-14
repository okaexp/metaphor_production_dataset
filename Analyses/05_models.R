# Run from repository root: Rscript Analyses/05_models.R
source("Analyses/public_inputs.R", encoding="UTF-8")
suppressPackageStartupMessages({library(lme4); library(lmerTest); library(emmeans)})
out_dir <- results_dir
save_csv <- function(x,f) readr::write_csv(x,file.path(out_dir,f),na="")
# -----------------------------------------------------------------------------
# 処理条件のtreatment coding（重要）
# 条件の順序は HighThree, LowThree, One とし、HighThreeを参照群とする。
#                     ConditionLowThree   ConditionOne
#    HighThree                0                0
#    LowThree                 1                0
#    One                      0                1
# したがって lmer/glmer の係数では、
#   ConditionLowThree = LowThree − HighThree
#   ConditionOne      = One − HighThree
# 比較を見やすくするため emmeans では、
#   C1: HighThree − LowThree = (+1,-1, 0)
#   C2: HighThree − One      = (+1, 0,-1)
#   E2: LowThree − One       = ( 0,+1,-1)
# と明示的に定義する。E4の ConditionLowThree:zAbility も
# 「能力が1SD増えたときのLowThreeの傾き − HighThreeの傾き」である。
# -----------------------------------------------------------------------------
# 条件の順序（HighThreeを参照水準とする）
cond_levels <- c("HighThree", "LowThree", "One")

# Conditionをfactorに変換し、HighThreeを参照群とするtreatment codingを設定
make_condition <- function(x) {
  f <- factor(x, levels = cond_levels)
  contrasts(f) <- stats::contr.treatment(
    n = 3,
    base = 1
  )
  return(f)
}
condition_contrasts <- list(
  C1_HighThree_minus_LowThree = c(+1,-1, 0),
  C2_HighThree_minus_One      = c(+1, 0,-1),
  E2_LowThree_minus_One       = c( 0,+1,-1)
)

# Public input adapter: same analysis units, no source IDs.
trials <- linked %>% transmute(participant_id=factor(participant_id), ID=factor(as.integer(topic_id)), Condition=make_condition(condition), PASS3_583_plan1_sentence=Q1, PASS3_583_plan2_sentence=Q2)
A602 <- Trials %>% mutate(participant_id=factor(participant_id),ID=factor(as.integer(ID)),Condition=make_condition(Condition))
E1data <- E1 %>% mutate(ID=factor(as.integer(ID)),Condition=make_condition(Condition))
mean_or_na <- function(x) if(all(is.na(x))) NA_real_ else mean(x,na.rm=TRUE)
participants <- C %>% transmute(participant_id=factor(participant_id,levels=levels(trials$participant_id)),vocab_score_v09=vocabulary,sst_score_v10_human_review_provisional=SST,rpms_score_v09=RPMS,fa_score_v09=FA,animal_score_v10_final=animal_fluency,job_score_v10_final=occupation_fluency) %>% left_join(trials %>% group_by(participant_id) %>% summarise(PASS3_583_plan1_mean=mean_or_na(PASS3_583_plan1_sentence), PASS3_583_plan2_mean=mean_or_na(PASS3_583_plan2_sentence),.groups="drop"),by="participant_id")
stopifnot(nrow(trials)==12720,nrow(A602)==18060,nrow(E1data)==360,nrow(participants)==424, !anyNA(participants$participant_id),sum(A602$n_valid_slots)==44711)
# E1の入力データをRで独立検算する。
# Pythonで事前に求めたShannon entropyをそのまま信用せず、
# 個々の第一回答の喩辞型からRで再計算して一致を確認する。
first_tokens <- first_tokens %>%
  mutate(ID = as.character(ID), Condition = as.character(Condition))
H_check <- first_tokens %>%
  count(ID, Condition, noun_normalized, name='frequency') %>%
  group_by(ID, Condition) %>%
  mutate(p = frequency / sum(frequency)) %>%
  summarise(H_from_tokens = -sum(p*log2(p)),
            n_from_tokens = sum(frequency), .groups='drop') %>%
  left_join(E1data %>% transmute(ID=as.character(ID),
                                Condition=as.character(Condition),
                                shannon_bits, n_valid_first),
            by=c('ID','Condition'))
stopifnot(nrow(H_check)==360,
          all(abs(H_check$H_from_tokens-H_check$shannon_bits)<1e-8),
          all(H_check$n_from_tokens==H_check$n_valid_first))
save_csv(H_check,'E1_Shannon_independent_R_input_verification.csv')

# -----------------------------------------------------------------------------
# C1・C2・E2：文別の案1適切性に対する特徴条件の効果
# 使用モデル：参加者のランダム切片＋120主題（ID）のランダム切片・Conditionのランダム傾き。
# 以前の「IDを固定効果とする暫定モデル」ではなく、Oka修正版で実行したモデルを維持する。
# 参加者のConditionランダム傾きは、特異適合を考慮して含めていない。
# この簡略化とisSingular()の結果を、最終的な分析ログに記録すること。
# -----------------------------------------------------------------------------
apt <- trials %>% filter(!is.na(PASS3_583_plan1_sentence))
apt$Condition <- make_condition(apt$Condition)

# Conditionの水準と係数の対応を保存：
# (Intercept)=HighThree、Condition2=LowThree−HighThree、Condition3=One−HighThree
stopifnot(identical(levels(apt$Condition), cond_levels))
writeLines(capture.output(contrasts(apt$Condition)),
           file.path(out_dir, 'Condition_treatment_coding_R.txt'))
stopifnot(nrow(apt) == 10345, n_distinct(apt$participant_id) == 424)

model_C12E2 <- lmerTest::lmer(
  PASS3_583_plan1_sentence ~ Condition +
    (1 | participant_id) +
    (1 + Condition | ID),
  data = apt, REML = TRUE,
  control = lme4::lmerControl(optimizer = 'bobyqa', optCtrl = list(maxfun = 2e5))
)
writeLines(capture.output(summary(model_C12E2)),
           file.path(out_dir, 'C1_C2_E2_lmerTest_summary.txt'))
writeLines(capture.output({
  cat('isSingular =', lme4::isSingular(model_C12E2), '\n')
  print(lme4::VarCorr(model_C12E2))
}), file.path(out_dir, 'C1_C2_E2_random_effect_diagnostics_R.txt'))

# Satterthwaite法で、3条件の平均と計画比較を推定する。
# 10,345試行なのでlmerTest.limitをデフォルトの3000より大きくする。
# Kenward–Roger法は大規模データで計算負荷が大きいため、ここでは使用しない。
emm_C12E2 <- emmeans::emmeans(
  model_C12E2, ~ Condition,
  lmer.df = 'satterthwaite',
  lmerTest.limit = 11000,
  disable.pbkrtest = TRUE
)
save_csv(as_tibble(summary(emm_C12E2, infer = c(TRUE, FALSE))),
         'C1_C2_E2_condition_estimated_means_R.csv')

# contrastの向きを明示：
# C1=HighThree−LowThree、C2=HighThree−One、E2=LowThree−One。
# Adopted contrasts are two-sided and unadjusted.
contrasts_C12E2 <- emmeans::contrast(
  emm_C12E2, method = condition_contrasts, adjust = 'none'
)
C12E2_tests <- as_tibble(summary(
  contrasts_C12E2, infer = c(TRUE, TRUE), adjust = 'none'
))
save_csv(C12E2_tests, 'C1_C2_E2_planned_contrasts_R.csv')
E2_test <- C12E2_tests %>% filter(contrast == 'E2_LowThree_minus_One')
stopifnot(nrow(E2_test) == 1L)
save_csv(E2_test, 'E2_LowThree_minus_One_R.csv')
writeLines(capture.output(print(summary(
  contrasts_C12E2, infer = c(TRUE, TRUE), adjust = 'none'
))), file.path(out_dir, 'C1_C2_E2_planned_contrasts_R.txt'))

# -----------------------------------------------------------------------------
# C3・C4：研究A・Cを連結した424名の語彙／SSTと適切性の相関。
# Adopted tests: participant-level Q1, two-sided Pearson, no adjustment.
cor_rows <- purrr::map_dfr(c('C3','C4'), function(h) {
  trait <- if (h == 'C3') 'vocab_score_v09' else 'sst_score_v10_human_review_provisional'
  yy <- 'PASS3_583_plan1_mean'
  d0 <- participants %>% select(all_of(c(trait,yy))) %>% drop_na()
  ct <- cor.test(d0[[trait]],d0[[yy]], method='pearson')
  tibble(hypothesis=h, score=yy, n=nrow(d0), pearson_r=unname(ct$estimate),
         p_pearson=ct$p.value, ci95_lower=ct$conf.int[[1]],ci95_upper=ct$conf.int[[2]])
})
save_csv(cor_rows,'C3_C4_correlations_R.csv')

# Adopted C1–C4 tests are unadjusted; no pooled Holm family.
# -----------------------------------------------------------------------------
# E1：360刺激文それぞれの喩辞の語彙的多様性（Shannon entropy）。
# Utsumiの解釈多様性の考え方を参照しているが、意味特徴の解釈多様性とは別指標。
# H = -sum_{type t} p_t * log2(p_t)、有効タイプ数 = 2^H。
# 各参加者・刺激文からは原回答のslot=1を最大1件だけ使用する。
# 1件のslot=1から複数の正規化名詞が得られた場合は、
# 「＋」で結合した1つの語彙型とし、複数の独立回答とはみなさない。
# 主分析は実測H、感度分析は各文の人数を28名に揃えた希少化H。
# 希少化はPythonで固定シードにより200回反復した平均値を入力する。
# -----------------------------------------------------------------------------
model_E1 <- lmerTest::lmer(shannon_bits ~ Condition + (1 | ID),
                          data=E1data,REML=TRUE,
                          control=lme4::lmerControl(optimizer='bobyqa'))
saveRDS(model_E1, file.path(out_dir,'E1_shannon_lmer_model.rds'))
save_csv(as_tibble(summary(contrast(emmeans(model_E1,~Condition),
                                     method=condition_contrasts,adjust="none"),infer=TRUE,adjust="none")),
         'E1_Shannon_planned_contrasts_R.csv')

model_E1_rare <- lmerTest::lmer(shannon_rarefied_bits ~ Condition + (1 | ID),
                               data=E1data,REML=TRUE,
                               control=lme4::lmerControl(optimizer='bobyqa'))
save_csv(as_tibble(summary(contrast(emmeans(model_E1_rare,~Condition),
                                     method=condition_contrasts,adjust="none"),infer=TRUE,adjust="none")),
         'E1_rarefied_Shannon_contrasts_R.csv')

save_csv(E1data %>% group_by(Condition) %>% summarise(
  n_sentence=n(), mean_H=mean(shannon_bits),sd_H=sd(shannon_bits),
  mean_H_rarefied=mean(shannon_rarefied_bits),sd_H_rarefied=sd(shannon_rarefied_bits),
  mean_effective_types=mean(effective_types),
  mean_effective_types_rarefied=mean(effective_types_rarefied),.groups='drop'),
  'E1_diversity_descriptives_R.csv')

# -----------------------------------------------------------------------------
# E3：最低2回答という教示を超えて追加回答を行ったか（3回答以上）
# 元の0〜5スロットのbeta-binomial GLMMではなく、二項GLMMで検討する。
# 【測定上の重要な留保】今回の入力CSVには前処理前のn_raw_slotsがなく、
# n_valid_slots（旧RT・blur等のフィルタ後の有効スロット数）しか存在しない。
# 従ってproduced_extra=1は「前処理後に3スロット以上残った」を意味する。
# 「実際に3回答以上入力した」とは同義でない。今後、原データからn_raw_slotsを
# 復元した場合は、変数を切り替えて再実行し、版を分けて記録する。
# 0〜1スロットの試行も母数に含める。最低2回答に達した試行だけに絞る
# 感度分析は別途行い、結果に応じて都合よく分母を変更しない。
# -----------------------------------------------------------------------------
E3_distribution <- A602 %>%
  count(Condition, n_valid_slots, name = 'n_trials') %>%
  arrange(Condition, n_valid_slots)
save_csv(E3_distribution, 'E3_valid_slot_distribution_R.csv')
stopifnot(all(!is.na(A602$n_valid_slots)),
          all(A602$n_valid_slots %in% 0:5))

# 指標の出所を明示したまま、元のOka修正版と同じ二値アウトカムを作る。
e3_source_variable <- 'n_valid_slots'
A602_extra <- A602 %>%
  mutate(produced_extra = as.integer(n_valid_slots >= 3L))

E3_descriptives <- A602_extra %>%
  group_by(Condition) %>%
  summarise(n_trials = n(),
            n_extra = sum(produced_extra),
            proportion_extra = mean(produced_extra),
            n_below_2 = sum(n_valid_slots < 2L),
            mean_valid_slots = mean(n_valid_slots),
            sd_valid_slots = sd(n_valid_slots),
            .groups = 'drop') %>%
  mutate(source_variable = e3_source_variable)
save_csv(E3_descriptives, 'E3_extra_response_descriptives_R.csv')

model_E3_extra <- lme4::glmer(
  produced_extra ~ Condition +
    (1 | participant_id) +
    (1 | ID),
  data = A602_extra,
  family = binomial(link = 'logit'),
  control = lme4::glmerControl(
    optimizer = 'bobyqa', optCtrl = list(maxfun = 2e5)
  )
)

# コンソール表示だけでなく、モデル要約をファイルに保存する。
writeLines(capture.output(summary(model_E3_extra)),
           file.path(out_dir, 'E3_extra_binary_GLMM_summary_R.txt'))
E3_singular <- lme4::isSingular(model_E3_extra)
E3_conv_message <- model_E3_extra@optinfo$conv$lme4$messages
if (is.null(E3_conv_message)) E3_conv_message <- '警告メッセージなし'
writeLines(c(
  paste('アウトカム：produced_extra = as.integer(', e3_source_variable, ' >= 3)', sep=''),
  paste('isSingular =', E3_singular),
  paste('収束に関するメッセージ =', paste(E3_conv_message, collapse='; ')),
  '注意：n_valid_slotsは前処理後の有効スロット数。原入力数とは一致しない場合がある。'
), file.path(out_dir, 'E3_extra_binary_GLMM_diagnostics_R.txt'))

# Condition別のモデル推定確率（0〜1）を出力する。
E3_emm <- emmeans::emmeans(model_E3_extra, ~ Condition)
save_csv(as_tibble(summary(E3_emm, type = 'response',
                           infer = c(TRUE, FALSE))),
         'E3_extra_condition_probabilities_R.csv')

# 3つの計画比較：HighThree−LowThree、HighThree−One、LowThree−One。
# GLMMのlogit尺度では「logオッズの差」であり、response尺度ではオッズ比。
# 比較のp値は3比較内Holm補正を併記する（探索的分析）。
E3_contrasts <- emmeans::contrast(E3_emm,
  method = condition_contrasts, adjust = 'none')
E3_logOR <- as_tibble(summary(E3_contrasts,
                              infer = c(TRUE, TRUE), adjust = 'none')) %>%
  mutate(p_Holm_three_pairs = p.adjust(p.value, method = 'holm'))
E3_OR <- as_tibble(summary(E3_contrasts,
                          infer = c(TRUE, TRUE), type = 'response',
                          adjust = 'none')) %>%
  mutate(p_Holm_three_pairs = p.adjust(p.value, method = 'holm'))
save_csv(E3_logOR, 'E3_extra_three_condition_logOR_R.csv')
save_csv(E3_OR, 'E3_extra_three_condition_OR_R.csv')
writeLines(capture.output(print(summary(E3_contrasts,
  infer = c(TRUE, TRUE), type = 'response', adjust = 'none'))),
  file.path(out_dir, 'E3_extra_three_condition_OR_R.txt'))

# -----------------------------------------------------------------------------
# E4：特徴条件×6種類の認知能力の交互作用（6課題を同時投入）。
# 各能力は参加者単位（n=424）でz標準化する。
# 10,345行の文別データで直接z標準化すると、参加者ごとの回答数が
# 標準化の重みに影響するため、繰り返し観測行では標準化しない。
# この同時投入モデルの各能力の傾きは、他の5能力を統計的に調整した値。
# -----------------------------------------------------------------------------
abilities <- c(Vocabulary='vocab_score_v09',
               SST='sst_score_v10_human_review_provisional',
               RPMS='rpms_score_v09',FA='fa_score_v09',
               Animal='animal_score_v10_final',Job='job_score_v10_final')
participant_z <- participants %>% select(participant_id,all_of(unname(abilities)))
for (nm in names(abilities)) {
  col <- abilities[[nm]]
  participant_z[[paste0('z',nm)]] <- as.numeric(scale(participant_z[[col]]))
}
zcols <- paste0('z',names(abilities))
e4data <- apt %>% select(-any_of(zcols)) %>%
  left_join(participant_z %>% select(participant_id,all_of(zcols)),
            by='participant_id')
stopifnot(nrow(e4data)==10345, all(complete.cases(e4data[zcols])))

# C1・C2・E2と同じく、IDにはConditionのランダム傾きを含める。
E4formula <- as.formula(paste0(
  'PASS3_583_plan1_sentence ~ Condition * (',paste(zcols,collapse=' + '),
  ') + (1 + Condition | ID) + (1 | participant_id)'))

# モデルの固定効果・ランダム効果を推定する（個別の傾き比較は後段）。
model_E4 <- lmerTest::lmer(E4formula,data=e4data,REML=TRUE,
              control=lme4::lmerControl(optimizer='bobyqa',optCtrl=list(maxfun=2e5)))
summary(model_E4)

# add: 2026/11/23
# model diagnostics
# ------------------------------------------------------------
# E4: 最終モデルの最小限の診断
# ------------------------------------------------------------

E4_diagnostics <- capture.output({
  
  cat("=== E4: Singularity ===\n")
  print(lme4::isSingular(model_E4, tol = 1e-4))
  
  cat("\n=== Optimizer status ===\n")
  print(model_E4@optinfo$conv$opt)
  
  cat("\n=== Convergence messages ===\n")
  print(model_E4@optinfo$conv$lme4$messages)
  
  cat("\n=== Random effects ===\n")
  print(lme4::VarCorr(model_E4))
  
  cat("\n=== Hessian eigenvalues ===\n")
  H <- model_E4@optinfo$derivs$Hessian
  
  if (is.matrix(H) && all(is.finite(H))) {
    eig <- eigen(
      (H + t(H)) / 2,
      symmetric = TRUE,
      only.values = TRUE
    )$values
    
    print(range(eig))
  } else {
    cat("Hessian unavailable\n")
  }
  
  cat("\n=== Model summary ===\n")
  print(summary(model_E4))
})

writeLines(
  E4_diagnostics,
  file.path(
    out_dir,
    "E4_joint_model_diagnostics_20261123.txt"
  )
)

saveRDS(model_E4, file.path(out_dir,'E4_joint_six_ability_LMM.rds'))
writeLines(capture.output(summary(model_E4)),
           file.path(out_dir,'E4_joint_six_ability_lmerTest_summary.txt'))
# -----------------------------------------------------------------------------
# E4：すべての能力について3条件の傾きを比較する。
# emtrends()は、能力が参加者間で1SD高いときの適切性（案1）の傾きを
# HighThree／LowThree／Oneの条件別に推定する。
# 交互作用として検証するのは、同じ能力の「条件間の傾きの差」であって、
# 能力の水準別に適切性の平均値を直接比較することではない。
# 比較の向きはC1／C2／E2と同じ：
#   HighThree−LowThree、HighThree−One、LowThree−One。
# 6能力×3比較＝18検定を保存し、未補正p値・18検定BH-FDRを併記。
# 95%CIは未補正の区間であり、p値の補正に対応する同時信頼区間ではない。
# いずれも探索的分析として扱い、結果によって補正の範囲を変更しない。
# -----------------------------------------------------------------------------
E4_slopes_by_ability <- list()
E4_contrasts_by_ability <- list()

for (ability_name in names(abilities)) {
  zvar <- paste0('z', ability_name)
  cat('E4の条件別傾き・傾き差を計算：', ability_name, '\n')

  # Satterthwaite法を指定して大標本での自由度計算を許可する。
  # 処理時間やメモリ負荷が大きい場合は、最終モデルの収束・df法を再確認する。
  tr_E4 <- emmeans::emtrends(
    model_E4,
    specs = ~ Condition,
    var = zvar,
    lmer.df = 'satterthwaite',
    lmerTest.limit = 11000,
    disable.pbkrtest = TRUE
  )
  slope_table <- as_tibble(summary(tr_E4,
                                  infer = c(TRUE, TRUE))) %>%
    mutate(ability = ability_name,
           standardized_predictor = zvar,
           .before = 1)
  E4_slopes_by_ability[[ability_name]] <- slope_table

  pair_E4 <- emmeans::contrast(
    tr_E4, method = condition_contrasts, adjust = 'none'
  )
  pair_table <- as_tibble(summary(pair_E4,
                                 infer = c(TRUE, TRUE),
                                 adjust = 'none')) %>%
    mutate(ability = ability_name,
           standardized_predictor = zvar,
           .before = 1)
  E4_contrasts_by_ability[[ability_name]] <- pair_table
}

E4_slopes_R <- dplyr::bind_rows(E4_slopes_by_ability)
E4_slope_diffs_R <- dplyr::bind_rows(E4_contrasts_by_ability) %>%
  mutate(p_BH_across_18 = p.adjust(p.value, method = 'BH'))
stopifnot(nrow(E4_slopes_R) == 18L,
          nrow(E4_slope_diffs_R) == 18L,
          n_distinct(E4_slope_diffs_R$ability) == 6L,
          all(E4_slope_diffs_R$contrast %in% names(condition_contrasts)))

save_csv(E4_slopes_R,
         'E4_six_abilities_condition_specific_slopes_R.csv')
save_csv(E4_slope_diffs_R,
         'E4_six_abilities_all_three_slope_contrasts_R.csv')
writeLines(capture.output(print(E4_slope_diffs_R, n = Inf, width = Inf)),
           file.path(out_dir, 'E4_six_abilities_all_three_slope_contrasts_R.txt'))

# E4の3比較を論文・研究ノートで確認しやすい形で個別にも保存する。
save_csv(E4_slope_diffs_R %>%
           filter(contrast == 'C1_HighThree_minus_LowThree'),
         'E4_slope_differences_HighThree_vs_LowThree_R.csv')
save_csv(E4_slope_diffs_R %>%
           filter(contrast == 'C2_HighThree_minus_One'),
         'E4_slope_differences_HighThree_vs_One_R.csv')
save_csv(E4_slope_diffs_R %>%
           filter(contrast == 'E2_LowThree_minus_One'),
         'E4_slope_differences_LowThree_vs_One_R.csv')

# 研究報告の追跡可能性を高めるため、使用したR・パッケージの情報を残す。
writeLines(capture.output(sessionInfo()),
           file.path(out_dir, 'R_sessionInfo.txt'))
cat("Analysis complete. Results:",out_dir,"\n")
