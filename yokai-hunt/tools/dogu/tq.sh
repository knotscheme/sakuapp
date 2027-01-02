cd /home/user/sakuapp/yokai-hunt/rbx
L=$S/lune/bin/lune
timeout 110 $L run tests/sim.luau 1 30 1 village touch won > $S/r/a.log 2>&1 &
FEST=1 timeout 110 $L run tests/sim.luau 1 30 1 village notouch won > $S/r/b.log 2>&1 &
wait; for i in a b; do grep -a "✗\|エラー\|届かない\|交換\|そろえば" $S/r/$i.log | head -12 | cut -c1-400; done
