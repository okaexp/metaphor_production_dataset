"""Regenerate core norms, Q1/Q2, Table 2 descriptive statistics and task-score checks.
All inputs are the adopted public-candidate CSVs; no source IDs or restricted keys.
"""
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.stats import pearsonr
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT/'Analyses/results'; OUT.mkdir(parents=True,exist_ok=True)
def read(name,**kwargs): return pd.read_csv(ROOT/name,**kwargs)
def save(df,name): df.to_csv(OUT/name,index=False)
def same(a,b): return np.allclose(a,b,rtol=0,atol=1e-10,equal_nan=True)
S=read('Norms/MPD_stimuli.csv',keep_default_na=False)
R=read('Datasets/StudyA_production_responses.csv',keep_default_na=False)
A=read('Datasets/StudyA_production_tokens.csv',keep_default_na=False).rename(columns={'normalized_vehicle':'vehicle'})
B=read('Datasets/StudyB_aptness_ratings.csv',keep_default_na=False)
C=read('Datasets/StudyC_cognitive_scores.csv')
E=read('Datasets/E1_360_sentence_diversity.csv')
P=read('Datasets/StudyA_participants.csv')
L=read('Datasets/ABC_linked_trials.csv')
N=read('Norms/MPD_vehicle_norms.csv',keep_default_na=False)
key=['description_id','vehicle']; trial=['participant_id','description_id','trial_number']; slot=trial+['slot']
assert len(S)==360 and len(R)==90300 and len(A)==44645 and len(B)==94219 and len(C)==424 and len(P)==602
assert P.participant_id.is_unique and C.participant_id.is_unique and set(C.participant_id)<=set(P.participant_id)
assert not R.duplicated(slot).any() and not A.duplicated(slot+['token_index']).any() and not B.duplicated(['rater_id','stimulus_id']).any()
assert set(B.practice_score)<= {3,4} and B.rater_id.nunique()==583 and B.stimulus_id.nunique()==5817
assert R.valid_slot.sum()==44711
# Check historical response-slot exclusion with fixed threshold from historical 603-session pool.
# R trimws default does not remove full-width spaces. Do not refit threshold on the public subset.
blank=R.response.str.strip(' \t\r\n').eq(''); short=~blank & R.focus_duration_ms.le(1000)
outlier=~blank & ~short & R.focus_duration_ms.gt(103054.84485986464)
assert (blank.sum(),short.sum(),outlier.sum())==(44760,8,821)
assert np.array_equal((~(blank|short|outlier)).astype(int),R.valid_slot)
T=R.groupby(trial,as_index=False).valid_slot.sum().rename(columns={'valid_slot':'n_valid_slots'})
assert len(T)==18060 and (T.n_valid_slots>=3).sum()==6230
assert A.merge(R[slot+['valid_slot']],on=slot,validate='many_to_one').valid_slot.eq(1).all()
# B norms: pool ratings themselves, not unweighted averages of stimulus means.
BN=B.groupby(key,as_index=False).aptness_rating.agg(n_ratings='size',mean_aptness='mean',sd_aptness='std')
IDN=B.groupby(['stimulus_id','rating_group']+key,as_index=False).aptness_rating.agg(n_ratings='size',mean_aptness='mean',sd_aptness='std')
assert len(BN)==5815 and len(IDN)==5817
save(IDN,'B_stimulus_norms.csv')
AP=A.groupby(key,as_index=False).agg(n_producers=('participant_id','nunique'),n_tokens=('participant_id','size'),n_first_slot_tokens=('slot',lambda x:(x==1).sum()))
U=AP.merge(BN,on=key,how='outer',validate='one_to_one')
assert len(AP)==24370 and len(U)==24373
for k in ['n_producers','n_tokens','n_first_slot_tokens','n_ratings']: U[k]=U[k].fillna(0).astype(int)
check=U.merge(N,on=key,suffixes=('_new','_saved'),validate='one_to_one'); assert len(check)==24373
for k in ['n_producers','n_tokens','n_first_slot_tokens','n_ratings','mean_aptness','sd_aptness']:
    assert same(check[k+'_new'],pd.to_numeric(check[k+'_saved'],errors='coerce')),k
save(U,'vehicle_norms_reproduced.csv')
# Q1: normed token -> original-slot mean -> equal-weight available-slot mean.
# Q2: only original slot 1; no substitution with later valid slot.
AT=A.merge(BN[key+['mean_aptness']],on=key,how='left',validate='many_to_one')
assert AT.mean_aptness.notna().sum()==24682
SS=AT.groupby(slot,as_index=False).mean_aptness.mean()
Q=SS.groupby(trial,as_index=False).mean_aptness.mean().rename(columns={'mean_aptness':'Q1'})
Q=Q.merge(SS[SS.slot.eq(1)][trial+['mean_aptness']].rename(columns={'mean_aptness':'Q2'}),on=trial,how='left',validate='one_to_one')
Q=T[T.participant_id.isin(C.participant_id)].merge(Q,on=trial,how='left',validate='one_to_one')
assert len(Q)==12720 and Q.Q1.notna().sum()==10345 and Q.Q2.notna().sum()==7946
q=Q.merge(L,on=trial,suffixes=('_new','_saved'),validate='one_to_one'); assert len(q)==12720
for k in ['Q1','Q2','n_valid_slots']: assert same(q[k+'_new'],q[k+'_saved']),k
save(Q,'linked_trials_reproduced.csv')
# Table 2, counts and unweighted per-description statistics.
T=T.merge(S[['description_id','condition']],on='description_id',validate='many_to_one')
AT=AT.merge(S[['description_id','condition']],on='description_id',validate='many_to_one')
U=U.merge(S[['description_id','condition']],on='description_id',validate='many_to_one')
rows=[]
for cond in ['Overall','One','HighThree','LowThree']:
    sub=lambda d:d if cond=='Overall' else d[d.condition.eq(cond)]
    t=sub(T); x=sub(AT); u=sub(U); e=sub(E); s=sub(S)
    pairs=u[u.n_producers.gt(0)]; norms=u[u.n_ratings.gt(0)]; ntypes=pairs.groupby('description_id').size(); first=x[x.slot.eq(1)]
    hit=x[x.mean_aptness.notna()]
    rows.append(dict(condition=cond,n_descriptions=len(s),n_trials=len(t),retained_slots=t.n_valid_slots.sum(),tokens=len(x),distinct_forms=x.vehicle.nunique(),distinct_pairs=len(pairs),vehicles_per_description_M=ntypes.mean(),vehicles_per_description_SD=ntypes.std(),normed_pairs=len(norms),aptness_M=norms.mean_aptness.mean(),aptness_SD=norms.mean_aptness.std(),aptness_median=norms.mean_aptness.median(),aptness_min=norms.mean_aptness.min(),aptness_max=norms.mean_aptness.max(),pair_coverage_pct=100*pairs.n_ratings.gt(0).mean(),token_coverage_pct=100*x.mean_aptness.notna().mean(),first_token_coverage_pct=100*first.mean_aptness.notna().mean(),entropy_M=e.shannon_bits.mean(),entropy_SD=e.shannon_bits.std()))
D=pd.DataFrame(rows); save(D,'Table2_descriptives.csv')
# Per-description participant coverage (denominator = producers of >=1 valid normalized token).
coverage=AT.groupby(['description_id','participant_id'],as_index=False).mean_aptness.agg(lambda x:x.notna().any()).groupby('description_id').mean_aptness.mean()
assert (coverage>=.6).sum()==359
assert (D.iloc[0].distinct_forms,D.iloc[0].distinct_pairs,D.iloc[0].normed_pairs)==(7800,24370,5815)
# Six cognitive tasks: left join zero-response fluency participants, never impute other tasks.
alpha=[]
for filename,col,score,n in [('RPMS','RPMS','score',12),('Figural_Analogies','FA','score',11),('Animal_fluency','animal_fluency','score',None),('Occupation_fluency','occupation_fluency','score',None),('SST','SST','final_score',20),('Vocabulary','vocabulary','score',20)]:
    d=read('Datasets/StudyC_task_responses/'+filename+'.csv',keep_default_na=False)
    assert set(d.participant_id)<=set(C.participant_id)
    sums=d.groupby('participant_id')[score].sum().reindex(C.participant_id)
    if n is None: sums=sums.fillna(0)
    else: assert len(d)==424*n and d.groupby('participant_id').size().eq(n).all() and not d.duplicated(['participant_id','item_id']).any()
    assert same(sums,C[col]),col
    if filename in ('RPMS','Vocabulary'):
        w=d.pivot(index='participant_id',columns='item_id',values=score).to_numpy(float)
        k=w.shape[1]; val=k/(k-1)*(1-w.var(axis=0,ddof=1).sum()/w.sum(axis=1).var(ddof=1))
        alpha.append(dict(task=filename,alpha=val))
save(pd.DataFrame(alpha),'StudyC_alpha.csv')
# Independent check of Table 3 C3/C4; main table script is R.
q=Q.groupby('participant_id').Q1.mean().rename('Q1').reset_index().merge(C,on='participant_id',validate='one_to_one')
for col,expected in [('vocabulary',-.05673784774813241),('SST',.016611204295428214)]:
    r,p=pearsonr(q.Q1,q[col]); assert abs(r-expected)<1e-8; print(col,r,p)
print(D.to_string(index=False)); print(pd.DataFrame(alpha).to_string(index=False)); print('PASS: historical slots, pooled norms, Q1/Q2, Table 2 and all six cognitive scores.')
