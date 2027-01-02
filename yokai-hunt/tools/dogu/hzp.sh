# 刀ごとに分けて同時に計算し、まとめる
P="${@:-slash heavy shiranagashi uemura honeshigure tsujikaze yakusoku nureba yamaoroshi mizukagami yonaki}"
for p in $P; do echo $p; done | OMP_NUM_THREADS=1 xargs -P 4 -I{} timeout 110 $S/venv/bin/python $S/hz.py {}
$S/venv/bin/python - $P <<'Q'
import os,sys,pickle; S=os.environ['S']; f=S+'/hero_all.pkl'; d=pickle.load(open(f,'rb'))
for p in sys.argv[1:]: d.update(pickle.load(open(f'{S}/hz_{p}.pkl','rb')))
pickle.dump(d,open(f,'wb'))
Q
