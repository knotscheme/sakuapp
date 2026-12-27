import re
p='tools/nanashi_shape.py'; s=open(p).read()
i=s.index("    for q in ([(0, 37.5, 872)"); j=s.index("\n",i); L=s[i:j]
L=re.sub(r"\((-?\d+), ([\d.]+), (\d+)\)",lambda m:f"({m[1]}, {m[2]}, {int(m[3])-3.5})",L); s=s[:i]+L+s[j:]
s=s.replace("np.radians(48+66*s0)","np.radians(37+75*s0)")
open(p,'w').write(s)
