p='tools/nanashi_make.py'; s=open(p).read()
a="    return on, pos, nor, col, a[:, 0]\n"; assert s.count(a)==1
s=s.replace(a,"    if p['name'].startswith('tamoto'): col = A([168, 186, 196.])*(.93+.05*np.sin(pos[:, 2]*.11+pos[:, 0]*.3)+.03*np.sin(pos[:, 2]*.29))[:, None]; a = a*0+1      # 脇の布：腕を上げた時だけ見える所なので、白い布の色で塗る\n"+a)
a="sh = np.maximum(sh, .8)"; assert s.count(a)==1
i=s.index("            if nm == 'cloth': e ="); s=s[:i]+"            if nm.startswith('tamoto'): sh = np.maximum(sh, .9)\n"+s[i:]
open(p,'w').write(s)
