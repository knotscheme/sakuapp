# 使い方: shots.sh 出力名=UI:N:BLADE ...  （並べて撮る）
S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt/rbx
i=0; for q in "$@"; do ( n=${q%%=*}; IFS=: read u k b <<< "${q#*=}"
 sed "s#/tmp/ui.json#$S/h/ui_$n.json#g" tests/sim.luau > tests/sim_$n.luau
 UI=$u N=$k BLADE=$b timeout 80 $S/lune/bin/lune run tests/sim_$n.luau 1 30 1 ${T:-village} touch new > $S/r/ui_$n.log 2>&1; rm tests/sim_$n.luau
 $S/venv/bin/python ../tools/rbx_shot.py $S/h/ui_$n.json $S/uibg.png $S/h/ui_$n.png || tail -3 $S/r/ui_$n.log ) & i=$((i+1)); [ $((i%4)) = 0 ] && wait; done; wait
