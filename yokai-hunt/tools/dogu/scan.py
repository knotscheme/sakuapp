import sys,time; T='/home/user/sakuapp/yokai-hunt/tools'; sys.path.insert(0,T)
src=open(T+'/motion.py').read(); a="(.92, (-150, -120, -80), (.58, -.72, -.36), 0)"; assert src.count(a)==1
import types,test_anim as TA
i=src.index("    # 納刀"); j=src.index("\n    # ",i+10); k=src.index("def hero():"); ke=src.index("def oni():")
h=src[k:ke]; ret=[l for l in h.splitlines() if l.strip().startswith(('for n','return'))][-3:]; print(ret)
t0=time.time()
# i0/g0 だけ作り、納刀だけを組む
head=src[k:src.index("    S, v = gait(B, 'walk'")]; head=head
tail='    return C\n'
for v in ["(.92, (-150, -120, -70), (.80, -.50, -.33), 0)","(.92, (-150, -120, -72), (.74, -.58, -.34), 0)","(.92, (-150, -124, -72), (.80, -.52, -.40), 0)","(.92, (-156, -120, -76), (.80, -.50, -.28), 0)","(.92, (-146, -126, -64), (.76, -.54, -.36), 0)","(.92, (-142, -128, -74), (.84, -.45, -.33), 0)"]:
    blk=src[i:src.index('    # 一の太刀',i)]; head=src[k:src.index("    S, v = gait(B, 'walk'")]; ns=dict(TA.__dict__); tl=h[h.index('    for n, (S, lp, v) in C.items():'):]; exec(compile(head+blk.replace(a,v)+tl,'m','exec'),ns); TA.ALL['hero']=ns['hero']
    print(v,[l[:60]+l[l.index('手首'):] for l in TA.check('hero') if 'sheathe' in l],round(time.time()-t0),flush=True)
