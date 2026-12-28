cd $S/ad
for x in "yakusoku 20 102" "muen 44 112" "hataori 66 104" "hatsuhi 110 166" "hyoka 24 60"; do set -- $x
 for k in 0 1 2; do RG=$2,$3,$k,3 OPENBLAS_NUM_THREADS=1 $S/venv/bin/python og1080.py $1 x x & done; wait; echo $1 $(ls og/$1 | wc -l) $(date +%T); done
