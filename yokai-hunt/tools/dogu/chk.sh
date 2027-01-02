cd /home/user/sakuapp/yokai-hunt/rbx; S=/tmp/claude-0/s/610201669388/scratchpad; L=$S/lune/bin/lune
timeout 100 $L run tests/sim.luau 1 30 1 village touch won >$S/vb.txt 2>&1 &
timeout 100 $L run tests/sim.luau 1 30 1 village notouch new >$S/va.txt 2>&1 &
HUMAN=1 timeout 110 $L run tests/sim.luau 0 330 1 x touch >$S/c1.txt 2>&1 &
HUMAN=1 timeout 110 $L run tests/sim.luau 0 330 3 x no >$S/c2.txt 2>&1 &
wait; grep -v ○ $S/va.txt | head -20; grep -v ○ $S/vb.txt | head -20; for f in c1 c2; do echo "== $f"; grep -v "骨のずれ(stud)\|^○" $S/$f.txt | cut -c1-500 | head -30; done; timeout 60 $L run tests/run.luau 2>&1 | tail -3
