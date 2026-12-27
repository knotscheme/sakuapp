cd /home/user/sakuapp/yokai-hunt
[ -n "$B" ] && $S/venv/bin/python $S/bd.py & [ -n "$T" ] && $S/venv/bin/python $S/tl.py & wait
$S/venv/bin/python - <<'P'
import os,numpy as np; S=os.environ['S']; a,b=[dict(np.load(S+f,allow_pickle=True)) for f in('/fxb.npz','/fxt.npz')]; n=[*map(str,a['names']),*map(str,b['names'])]; np.savez(S+'/mob_kitsune_hi.npz',**{**a,**b,'names':n})
P
($S/venv/bin/python $S/fxo.py &  $S/venv/bin/python tools/make_mob.py kitsune 2>&1 | grep "完了\|rror" & wait)
