cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=2
for t in ${T:-mob_shape make_mob mob_rig mob_motion}; do $S/venv/bin/python tools/$t.py kitsune > $S/r/$t.k.txt 2>&1 || { tail -4 $S/r/$t.k.txt; exit; }; done; $S/venv/bin/python $S/look.py
