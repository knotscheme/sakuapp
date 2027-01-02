p='tools/nanashi_make.py'; s=open(p).read()
a="if mt == 'cloth' and p['name'] != 'cloth' else lk"
assert s.count(a)==1
s=s.replace(a,a+"; lk = lk*(pos[:, 2] < 748) if p['name'].startswith('uchi_') else lk*(pos[:, 2] > 757) if p['name'] == 'cloth' and v != 'front' else lk")
open(p,'w').write(s)
