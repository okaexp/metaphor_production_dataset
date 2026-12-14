"""PASS3 only, original within-list ICC and Monte Carlo split-half. Public ID order changes exact draws."""
from pathlib import Path
import numpy as np
import pandas as pd
SEED=20261111
N_ITER=500
def corr(x,y):
    if x.size<3 or np.var(x)==0 or np.var(y)==0:return np.nan
    return float(np.corrcoef(x,y)[0,1])
def icc(mat):
    n,k=mat.shape
    avg=mat.mean()
    subj=mat.mean(axis=1);rater=mat.mean(axis=0)
    SSs=k*((subj-avg)**2).sum();SSr=n*((rater-avg)**2).sum()
    err=mat-subj[:,None]-rater[None,:]+avg
    SSe=(err*err).sum()
    ms_s=SSs/(n-1);ms_r=SSr/(k-1);ms_e=SSe/((n-1)*(k-1))
    # Two-way random absolute agreement, single and k-rater average (Shrout/Fleiss 2)
    icc21=(ms_s-ms_e)/(ms_s+(k-1)*ms_e+k*(ms_r-ms_e)/n)
    icc2k=(ms_s-ms_e)/(ms_s+(ms_r-ms_e)/n)
    # two-way consistency, k-rater average
    icc3k=(ms_s-ms_e)/ms_s if ms_s else np.nan
    return icc21,icc2k,icc3k

def rngsplit(mat, rng):
    n,k=mat.shape
    inds=rng.permutation(k)
    k1=k//2
    a=mat[:,inds[:k1]].mean(axis=1)
    b=mat[:,inds[k1:]].mean(axis=1)
    return corr(a,b), a,b


def main():
    root=Path(__file__).resolve().parent.parent
    main=pd.read_csv(root/'Datasets/StudyB_aptness_ratings.csv')
    assert len(main)==94219 and main.rater_id.nunique()==583 and main.stimulus_id.nunique()==5817
    mats={}; rows=[]
    for g,t in main.groupby('rating_group'):
        p=t.pivot(index='stimulus_id',columns='rater_id',values='aptness_rating')
        assert p.notna().all().all()
        mat=p.to_numpy(float); mats[g]=mat
        i21,i2k,i3k=icc(mat)
        rows.append(dict(rating_group=g,n_items=mat.shape[0],n_raters=mat.shape[1],ICC2k=i2k,ICC21=i21,ICC3k=i3k))
    groups=pd.DataFrame(rows); rng=np.random.default_rng(SEED); reps=[]
    for it in range(N_ITER):
        within=[]; weights=[]
        for g,mat in sorted(mats.items()):
            r,_,_=rngsplit(mat,rng); within.append(r); weights.append(mat.shape[0]-3)
        reps.append(np.tanh(np.average(np.arctanh(np.clip(within,-.999999,.999999)),weights=weights)))
    out=root/'Analyses/results'; out.mkdir(parents=True,exist_ok=True)
    groups.to_csv(out/'B_reliability_by_group.csv',index=False)
    summary=pd.DataFrame([dict(ICC2k_mean=groups.ICC2k.mean(),ICC2k_min=groups.ICC2k.min(),ICC2k_max=groups.ICC2k.max(),split_half_public_order=np.mean(reps),split_half_public_order_sd=np.std(reps,ddof=1),historical_split_half_rounded=.8063)])
    summary.to_csv(out/'B_reliability_summary.csv',index=False)
    print(summary.to_string(index=False))
if __name__=='__main__':main()
