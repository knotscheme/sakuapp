timeout 100 $S/venv/bin/python tools/kaihatsu_make.py 2>&1 | grep "rror\|line " ; timeout 60 $S/venv/bin/python $S/kh14.py
