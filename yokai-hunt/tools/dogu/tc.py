import sys,os; S=os.environ['S']; sys.path[:0]=[S,'tools']; import numpy as np, nanashi_shape as N; from dv import show
P=N.clothes(); print(len(P), sum(len(p['F']) for p in P)); C=dict(dark=(78,80,84),darkhem=(60,62,66),hair=(42,42,46),hem=(180,192,200),red=(50,45,120),inner=(130,140,150),cloth=(196,208,216),cord=(70,95,115),rope=(70,95,115),tassel=(70,95,115),tabi=(70,72,76),zori=(80,100,120),black=(60,60,60))
BF=N.BF[N.visible()]; ps=[(N.BV,BF,(150,176,208))]+[(p['V'],p['F'],C.get(p['mat'],(0,255,0))) for p in P]
import pickle; pickle.dump(P,open(S+'/clothes.pkl','wb')); show(ps,S+'/dr.jpg',cz=455,sc=1.02,W=480,H=960,azs=(0,-40,-67,180)); show(ps,S+'/dr2.jpg',cz=630,sc=2.4,W=700,H=800,azs=(0,-67,180)); show(ps,S+'/dr3.jpg',cz=815,sc=4.2,W=620,H=780,azs=(0,-67,180))
