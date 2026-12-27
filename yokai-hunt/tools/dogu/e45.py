def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("f1 = np.radians(24+44*s0+16*dr); l1 = np.radians(66+5*s0); f2 = np.radians(48+96*s0+20*dr); l2 = np.radians(80-6*s0); f3 = np.radians(150+20*s0); l3 = np.radians(70-14*s0)",
 "f1 = np.radians(25+82*s0+12*dr); l1 = np.radians(66-14*s0); f2 = np.radians(58+100*s0+14*dr); l2 = np.radians(80-22*s0); f3 = np.radians(150+32*s0); l3 = np.radians(70-34*s0)"),
("g(np.radians(44), f0*.62+f1*.38)","g(np.radians(44-8*s0), f0*.55+f1*.45)")])
ed('tools/nanashi_make.py',[("lk*(pos[:, 2] > 757) if","lk*np.clip((pos[:, 2]-757)/16, 0, 1) if")])
