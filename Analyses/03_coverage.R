# Run from repository root: Rscript Analyses/03_coverage.R
source("Analyses/public_inputs.R", encoding="UTF-8")
out <- results_dir
write_result <- function(x,name) write.csv(x,file.path(out,name),row.names=FALSE,na="",fileEncoding="UTF-8")
S <- c('ID','RID','part_condition','Condition','Topic','Sentence')
K <- c(S,'noun_sep_final')
T <- c('participant_id', S, 'trial_index')
# Length-prefixed keys are collision-free even if a value contains a delimiter.
key <- function(d, cols) {
  stopifnot(all(cols %in% names(d)), !anyNA(d[cols]))
  do.call(paste0, lapply(d[cols], function(v) paste0(nchar(as.character(v), type='bytes'), ':', v)))
}
stopifnot(nrow(A)==44645L, nrow(B)==5817L, nrow(Trials)==18060L,
  length(unique(A$participant_id))==602L, length(unique(B$StimID))==5817L,
  all(A$slot %in% 1:5))
B$PASS3_583_n <- as.integer(B$PASS3_583_n)
B$PASS3_583_mean <- as.numeric(B$PASS3_583_mean)
stopifnot(all(B$PASS3_583_n > 0L), all(is.finite(B$PASS3_583_mean)),
  all(B$PASS3_583_mean >= 1 & B$PASS3_583_mean <= 7), sum(B$PASS3_583_n)==94219L)
# Pool text-identical normed pairs. Do not count duplicate stimulus IDs twice.
# Weighted mean is equivalent to pooling individual ratings within saved precision.
a_key <- key(A,K); b_key <- key(B,K)
b_groups <- split(seq_len(nrow(B)), b_key)
first_b <- vapply(b_groups, function(i) i[1L], integer(1))
norms <- B[first_b,K,drop=FALSE]
norms$StimID_list <- vapply(b_groups, function(i) paste(sort(as.integer(B$StimID[i])),collapse=';'), character(1))
norms$n_ratings <- vapply(b_groups, function(i) sum(B$PASS3_583_n[i]), numeric(1))
norms$aptness_mean <- vapply(b_groups, function(i) weighted.mean(B$PASS3_583_mean[i],B$PASS3_583_n[i]), numeric(1))
norm_key <- key(norms,K)
stopifnot(nrow(norms)==5815L, !anyDuplicated(norm_key), sum(norms$n_ratings)==94219L)
A$has_norm <- a_key %in% norm_key
A$first_response <- A$slot == '1'
# Table 2 denominators: all valid normalized tokens/pairs in A, not B-only pairs.
conds <- c('Overall','One','HighThree','LowThree')
coverage <- do.call(rbind,lapply(conds,function(cnd){
  i <- if(cnd=='Overall') rep(TRUE,nrow(A)) else A$Condition==cnd
  j <- if(cnd=='Overall') rep(TRUE,nrow(norms)) else norms$Condition==cnd
  p <- unique(a_key[i]); m <- sum(p %in% norm_key); f <- i & A$first_response
  data.frame(Condition=cnd,A_pairs=length(p),B_normed_pairs=sum(j),matched_pairs=m,
    pair_coverage_pct=100*m/length(p),A_tokens=sum(i),matched_tokens=sum(i&A$has_norm),
    token_coverage_pct=100*sum(i&A$has_norm)/sum(i),first_tokens=sum(f),
    matched_first_tokens=sum(f&A$has_norm),first_token_coverage_pct=100*sum(f&A$has_norm)/sum(f))
}))
stopifnot(coverage$A_pairs[1]==24370L, coverage$matched_pairs[1]==5812L,
  coverage$matched_tokens[1]==24682L, coverage$first_tokens[1]==17586L,
  coverage$matched_first_tokens[1]==11402L)
write_result(coverage,'coverage_counts_and_percentages.csv')
# Display-ready Table 2 rows, at two decimal places.
table2 <- data.frame(Variable=c('Coverage of distinct description–vehicle pairs (%)',
 'Coverage of all normalized noun tokens (%)','Coverage of first-response noun tokens (%)'),check.names=FALSE)
for(i in seq_along(conds)) table2[[conds[i]]] <- sprintf('%.2f', c(coverage$pair_coverage_pct[i],
 coverage$token_coverage_pct[i], coverage$first_token_coverage_pct[i]))
write_result(table2,'Table2_coverage_rows.csv')
# Frequency = number of distinct producers of a description–vehicle pair.
a_groups <- split(seq_len(nrow(A)),a_key)
pairs <- A[vapply(a_groups,function(i)i[1L],integer(1)),K,drop=FALSE]
pairs$n_producers <- vapply(a_groups,function(i) length(unique(A$participant_id[i])),integer(1))
pairs$n_tokens <- lengths(a_groups)
pairs$has_norm <- key(pairs,K) %in% norm_key
freq <- do.call(rbind,lapply(c('1','2','3+'),function(g){
  i <- if(g=='3+') pairs$n_producers>=3L else pairs$n_producers==as.integer(g)
  data.frame(producer_frequency=g,A_pairs=sum(i),matched_pairs=sum(i & pairs$has_norm),
    coverage_pct=100*sum(i & pairs$has_norm)/sum(i))
}))
write_result(freq,'coverage_by_producer_frequency.csv')
write_result(norms[!norm_key %in% a_key,],'B_only_pairs.csv')
write_result(pairs[pairs$n_producers>=3 & !pairs$has_norm,],'A_unmatched_pairs_3plus_producers.csv')
# Supplementary trial-level coverage: denominator includes all allocated main trials.
# At least one matched token is sufficient; no later-slot substitution for slot 1.
t_key <- key(Trials,T); at_key <- key(A,T)
stopifnot(!anyDuplicated(t_key), all(at_key %in% t_key))
Trials$valid_token <- t_key %in% at_key
Trials$hit <- t_key %in% at_key[A$has_norm]
Trials$valid_first <- t_key %in% at_key[A$first_response]
Trials$first_hit <- t_key %in% at_key[A$first_response & A$has_norm]
trial_cov <- do.call(rbind,lapply(conds,function(cnd){
  i <- if(cnd=='Overall') rep(TRUE,nrow(Trials)) else Trials$Condition==cnd
  data.frame(Condition=cnd,n_trials=sum(i),n_valid_token_trials=sum(i & Trials$valid_token),
    n_hit_trials=sum(i & Trials$hit),trial_coverage_pct=100*sum(i&Trials$hit)/sum(i),
    n_valid_first_trials=sum(i & Trials$valid_first),n_first_hit_trials=sum(i&Trials$first_hit),
    first_trial_coverage_pct=100*sum(i&Trials$first_hit)/sum(i),
    first_valid_trial_coverage_pct=100*sum(i&Trials$first_hit)/sum(i&Trials$valid_first))
}))
write_result(trial_cov,'trial_coverage.csv')
# Participant-based criterion: distinct participants with >=1 valid token per description.
# The selected data contain one main trial per participant/description; assert this.
pd_key <- key(Trials,c('participant_id',S)); stopifnot(!anyDuplicated(pd_key))
dg <- split(seq_len(nrow(Trials)),key(Trials,S))
desc <- Trials[vapply(dg,function(i)i[1L],integer(1)),S,drop=FALSE]
desc$n_valid_producers <- vapply(dg,function(i) sum(Trials$valid_token[i]),integer(1))
desc$n_covered_producers <- vapply(dg,function(i) sum(Trials$hit[i]),integer(1))
stopifnot(nrow(desc)==360L, all(desc$n_valid_producers>0L))
desc$participant_coverage_pct <- 100*desc$n_covered_producers/desc$n_valid_producers
write_result(desc,'participant_coverage_by_description.csv')
stopifnot(sum(desc$participant_coverage_pct>=60)==359L)
print(table2,row.names=FALSE)
print(freq,row.names=FALSE)
