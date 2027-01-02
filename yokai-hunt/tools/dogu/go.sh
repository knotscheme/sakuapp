timeout 100 $S/venv/bin/python tools/kaihatsu_make.py 2>&1 | grep "rror\|line \|斜め\|谷"
(timeout 60 $S/venv/bin/python $S/kh21.py; cp $S/look.jpg $S/look21.jpg; timeout 60 $S/venv/bin/python $S/kh22.py) & timeout 60 $S/venv/bin/python $S/ks2.py & wait
