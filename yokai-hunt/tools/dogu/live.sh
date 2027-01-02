cd /home/user/sakuapp/yokai-hunt; S=/tmp/claude-0/s/610201669388/scratchpad; rm -f $S/l1 $S/l2
timeout 115 python3 tools/rbx_live.py 10790665378 119962593460690 musou > $S/l1 2>&1 & timeout 115 python3 tools/rbx_live.py 10790665378 119962593460690 touch musou > $S/l2 2>&1 & wait
head -c 6000 $S/l1; echo; echo =====touch; head -c 3000 $S/l2
