cd /home/user/sakuapp/yokai-hunt; for n in $*; do echo $n; done | xargs -P4 -I{} sh -c 'timeout 170 $S/venv/bin/python tools/mob_shape.py {} > $S/ms_{}.log 2>&1 || tail -3 $S/ms_{}.log'
