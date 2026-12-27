cd /home/user/sakuapp/yokai-hunt/rbx; S=/tmp/claude-0/s/610201669388/scratchpad
for i in 1 2 3 4; do HUMAN=1 timeout 110 $S/lune/bin/lune run tests/sim.luau 0 300 $i $([ $i -lt 4 ] && echo x touch || echo x no) >$S/c$i.txt 2>&1 & done; wait
for i in 1 2 3 4; do echo "== $i"; grep "打たれ\|合図\|流れ\|道のり\|エラー\|戦いの長さ\|字\|✗" $S/c$i.txt | cut -c1-300|head -24; done
