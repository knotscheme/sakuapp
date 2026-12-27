S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=1
echo yonaki mumei shiranagashi uemura honeshigure tsujikaze yakusoku nureba yamaoroshi mizukagami | tr ' ' '\n' | xargs -P 3 -I{} sh -c 'BLADE={} '$S'/venv/bin/python tools/rbx_book.py hero 2>&1 | tail -1'
