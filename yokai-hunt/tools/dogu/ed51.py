import os; exec(open(os.environ['S']+'/e70.py').read())
L=[l for l in open('tools/make_mob.py') if l.startswith("    if n in NPC5: k2 |=")][0]
ed('tools/make_mob.py',(L,L+"    if n == 'banto': k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 37) & (pos[:, 1] > -64) & (pos[:, 2] > 880) & ((lu < 150) | (np.abs(pos[:, 0]) > 43) & (pos[:, 2] > 925))      # こめかみに写った生え際の線\n"))
