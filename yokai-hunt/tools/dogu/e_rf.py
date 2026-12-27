import os
exec(open(os.environ['S']+'/e70.py').read())
ed('tools/mob_rig.py',("import dog, fox, lion","import dog, fox, lion, airobo_rig"),("    if n == 'kitsune': fox.skel(B, LIMB, SOFT)","    if n == 'airobo': airobo_rig.skel(B, LIMB, SOFT)\n    if n == 'kitsune': fox.skel(B, LIMB, SOFT)"),
("    elif n == 'shiro': W = dog.weights","    elif n == 'airobo': W = airobo_rig.weights(part, V)\n    elif n == 'shiro': W = dog.weights"))
ed('tools/mob_shape.py',("CFG.update(CH5)","CFG.update(CH5); from airobo_rig import AIROBO; CFG.update(AIROBO)"))
ed('tools/mob_motion.py',("    M = Mob(n); base, C = SPEC[n]()","    if n == 'airobo': import airobo_rig; SPEC[n] = airobo_rig.spec\n    M = (airobo_rig.solver(Mob) if n == 'airobo' else Mob)(n); base, C = SPEC[n]()"))
ed('tools/preview_mob.py',("JA = dict(","JA = dict(airobo=2450, "))
