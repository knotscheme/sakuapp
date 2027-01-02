S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=${T:-1}
timeout 118 $S/venv/bin/python tools/rbx_stage.py "$@" 2>&1 | grep -v -E "INFO|ERROR|^$|StumpBig" | tail -${N:-14}
[ -n "$NOGIT" ] || git checkout -q art/rbx/arena.glb
