import os,re
exec(open(os.environ['S']+'/e70.py').read())
s=open('tools/airobo_parts.py').read(); i=s.index("    slab(s+'pan'"); j=s.index("    slab(s+'sid'"); s=s[:i]+s[j:]; open('tools/airobo_parts.py','w').write(s)
ed('tools/airobo_parts.py',("loft([fr(-9, Q), fr(-22, Q)","loft([fr(7, Q), fr(-22, Q)"),
("(667, 160, 195, 672, 704, .34, 2, (-2, -7))])","(667, 160, 195, 672, 704, .34, 2, (-2, -7))], 'iron', 'gold')\n    grid(s+'hem', [[(L_(x), Y_(y), Z(z)) for x, y, z in ((157, 690, 655), (166, 668, 652), (180, 662, 662), (194, 668, 652), (200, 690, 655))], [(L_(x), Y_(y), Z(z)) for x, y, z in ((153, 690, 668), (164, 664, 667), (180, 658, 679), (196, 664, 667), (203, 690, 668))]], 4, (0, -1, 0), edge='gold')"))
p='rbx/tests/sim.luau'; t=open(p).read(); a="if T > q.at and not q.on then q.on = true;"; assert t.count(a)==1; t=t.replace(a,"if T > q.at and not q.on and not env.require(clientDir.Hud).press.dodge then q.at = T + 0.2 end\n\t\t\t"+a.replace("not q.on","not q.on and env.require(clientDir.Hud).press.dodge")); t=t.replace("local q = DASH_ or { at = T + 3,","local q = DASH_ or { at = T + 3,"); open(p,'w').write(t)
