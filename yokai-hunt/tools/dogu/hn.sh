cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=1; mkdir -p $S/r
one(){ for t in mob_shape make_mob mob_rig mob_motion; do $S/venv/bin/python tools/$t.py $1 > $S/r/$t.$1.txt 2>&1 || { echo NG $t $1; tail -3 $S/r/$t.$1.txt; return; }; done; grep -h "手の肌\|三角形" $S/r/make_mob.$1.txt; }
export -f one; echo $* | tr ' ' '\n' | xargs -P4 -I{} bash -c 'one {}'
