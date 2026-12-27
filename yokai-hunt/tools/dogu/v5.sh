S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt
for v in "$@"; do NOGIT=1 T=1 N=3 VIEW=$v timeout 118 bash $S/st.sh 5 --look > $S/r/v_$v.log 2>&1 & done; wait
git checkout -q art/rbx/arena.glb; for v in "$@"; do tail -n1 $S/r/v_$v.log | cut -c1-300 | grep -v Saved; done; cd $S; venv/bin/python tile.py t.jpg 2 $(for v in "$@"; do echo stage5_$v.jpg; done)
