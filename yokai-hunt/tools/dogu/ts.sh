export S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S KITS=$S/tj OMP_NUM_THREADS=1 CPU=1; cd /home/user/sakuapp/yokai-hunt
printf "%s\n" $1 | tr ' ' '\n' | xargs -P 4 -I{} sh -c "timeout ${T:-110} \$S/venv/bin/python tools/tale_shot.py {} ${2---fast} > \$S/r/ts_{}.txt 2>&1 || echo NG {}"
grep -h "Error\|error" $S/r/ts_*.txt | head; f=""; for n in $1; do f="$f tale_$n.png"; done; $S/venv/bin/python $S/tile5.py t.jpg 2 $f
