p='tools/shogatsu_make.py'; s=open(p).read(); a="        elif mt == 'cape': on, pos, nor, _ = paint("; assert s.count(a)==1
s=s.replace(a,"        elif mt == 'cape':\n            on, pos, nor, _ = paint("); open(p,'w').write(s)
