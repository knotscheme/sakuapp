cd /home/user/sakuapp/yokai-hunt/rbx
$S/selene/bin/selene src | grep "^error" | grep -v "ColorSequenceKeypoint\|PhysicalProp" &
$S/lune/bin/lune run tests/run.luau 2>&1 | tail -4 &
(CH=4 HUMAN=1 FROM=loom timeout 60 $S/lune/bin/lune run tests/sim.luau 0 130 1 x touch > $S/r/b_4l.txt 2>&1; grep -a "道のり\|^エラー" $S/r/b_4l.txt) & wait
