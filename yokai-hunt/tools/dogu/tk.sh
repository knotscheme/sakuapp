cd /home/user/sakuapp/yokai-hunt/rbx; L=$S/lune/bin/lune
SKIN=shogatsu BLADE=hatsuhi CH=20 HUMAN=1 HP=300 timeout 114 $L run tests/sim.luau 0 95 1 x touch > $S/r/s20.log 2>&1 &
SKIN=shogatsu BLADE=hatsuhi HUMAN=1 timeout 110 $L run tests/sim.luau 0 60 1 x touch > $S/r/s1.log 2>&1 &
SKIN=kyubi HUMAN=1 timeout 110 $L run tests/sim.luau 0 40 1 x touch > $S/r/sk.log 2>&1 & wait
for i in s20 s1 sk; do echo $i; grep -a "✗\|エラー\|rror" $S/r/$i.log | sort | uniq -c | head -6 | cut -c1-300; tail -n 1 $S/r/$i.log | cut -c1-200; done
