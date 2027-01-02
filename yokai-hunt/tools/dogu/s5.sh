cd /home/user/sakuapp/yokai-hunt/rbx
(CH=5 HUMAN=1 HP=${H:-300} timeout 105 $S/lune/bin/lune run tests/sim.luau 0 ${T1:-900} 1 x touch > $S/r/s5a.txt 2>&1)& (CH=5 HUMAN=1 HP=${H:-300} FROM=${F:-mirror} timeout 105 $S/lune/bin/lune run tests/sim.luau 0 ${T1:-900} 1 x touch > $S/r/s5b.txt 2>&1)& wait
for a in a b; do echo "== $a"; grep -a . $S/r/s5$a.txt | tail -n ${N:-22} | cut -c1-420; done
