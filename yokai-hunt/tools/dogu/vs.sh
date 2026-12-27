cd /home/user/sakuapp/yokai-hunt/rbx; S=/tmp/claude-0/s/610201669388/scratchpad
timeout 100 $S/lune/bin/lune run tests/sim.luau 1 30 1 village notouch new >$S/va.txt 2>&1 & timeout 100 $S/lune/bin/lune run tests/sim.luau 1 30 1 village touch won >$S/vb.txt 2>&1 & wait; tail -40 $S/va.txt; echo ---; tail -30 $S/vb.txt
