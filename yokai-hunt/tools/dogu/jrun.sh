S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S OMP_NUM_THREADS=1
echo ${*:-shiranagashi uemura honeshigure tsujikaze yakusoku} | tr ' ' '\n' | xargs -P 4 -I{} sh -c "timeout 100 $S/venv/bin/python $S/jd.py {} g > $S/jd_{}.txt 2>&1"; for i in ${*:-shiranagashi uemura honeshigure tsujikaze yakusoku}; do tail -6 $S/jd_$i.txt; done
