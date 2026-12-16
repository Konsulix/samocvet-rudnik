import numpy as np
from PIL import Image
from pathlib import Path
import os,json
os.chdir(Path(__file__).resolve().parent)
rng=np.random.default_rng(413)
table=rng.uniform(-1,1,1<<18).astype('f')
def noise(p,f,seed=0):
    a=p*f+seed*3.71
    i=np.floor(a).astype('i')
    t=a-i
    t=t*t*(3-2*t)
    x,y,z=t.T
    h=i[:,0]+317*i[:,1]+7919*i[:,2]
    def row(j):return table[j&262143]*(1-x)+table[(j+1)&262143]*x
    def layer(j):return row(j)*(1-y)+row(j+317)*y
    return layer(h)*(1-z)+layer(h+7919)*z
def norm(a):return np.linalg.norm(a,axis=-1)
def unit(a):return a/norm(a)[...,None]
def sat(x):return np.clip(x,0,1)
