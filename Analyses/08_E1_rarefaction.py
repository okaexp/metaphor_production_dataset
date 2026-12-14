"""Verify observed entropy and demonstrate historical rarefaction on public row order; frozen values are model inputs."""
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.stats import entropy
root=Path(__file__).resolve().parent.parent
r=pd.read_csv(root/'Datasets/StudyA_production_responses.csv',keep_default_na=False)
f=pd.read_csv(root/'Datasets/E1_360_sentence_diversity.csv')
r=r[(r.slot==1)&r.first_response_type_for_E1.ne('')].merge(f[['description_id','topic_id','condition']],on='description_id',validate='many_to_one')
assert len(r)==16942
rng=np.random.default_rng(20261111); rows=[]
for (topic,condition),g in r.groupby(['topic_id','condition']):
    labels=g.first_response_type_for_E1.to_numpy(); _,cnt=np.unique(labels,return_counts=True)
    vals=[]
    for _ in range(200):
        _,n=np.unique(rng.choice(labels,size=28,replace=False),return_counts=True); vals.append(entropy(n,base=2))
    rows.append((topic,condition,len(labels),entropy(cnt,base=2),np.mean(vals),np.std(vals,ddof=1)))
out=pd.DataFrame(rows,columns=['topic_id','condition','n','H','public_order_rarefied_H','public_order_rarefied_SD']).merge(f,on=['topic_id','condition'],validate='one_to_one')
assert (out.n==out.n_valid_first).all() and np.allclose(out.H,out.shannon_bits,atol=1e-10,rtol=0)
p=root/'Analyses/results';p.mkdir(parents=True,exist_ok=True);out.to_csv(p/'E1_rarefaction_public_order_check.csv',index=False)
print('Observed entropy agrees. Public-order rarefaction is a demonstration, not the frozen model input. Max delta:',max(abs(out.public_order_rarefied_H-out.shannon_rarefied_bits)))
