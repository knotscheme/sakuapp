f='tools/anim.py'; s=open(f).read()
def R(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
R("+(np.maximum(np.abs(tu)-60, 0)/14)**2*st\n            if getattr","+(np.maximum(np.abs(tu)-60, 0)/14)**2*st+(np.maximum(m_ @ C[:, 0]*-sg-CROSS, 0)/.07)**2\n            if getattr")
R("+2.*np.maximum((E-U)[..., 2]/l1-.35, 0); i = J.argmin(1)","+2.*np.maximum((E-U)[..., 2]/l1-.35, 0)+(np.maximum(m_ @ C[:, 0]*-sg-CROSS, 0)/.07)**2; i = J.argmin(1)")
R("            for _ in range(10):\n                mv = np.zeros(3)\n","""            for _ in range(8):      # 二の腕が胸を横切らないように、反対側へ伸ばす手は体の前へ出す
                mv = np.zeros(3)
                for k, q in ((mk, G), (ok, G-d*s.gap)):
                    if s.who == 'hero' and (k == mk and p.get('pin', 0) < .5 or k == ok and two and p.get('lw', 0) <= 0):
                        sg = 1 if k == 'L' else -1; l1 = s.len['UpperArm'+k][0]; l = (q-U[k]) @ F; m = -sg*l[0]/l1; need = np.clip((m-.35)/.65, 0, 1)*.98*l1+max(m-1.3, 0)*.5*l1; ov = max(m-1.52, 0)*l1; mv = mv+F @ A([sg*ov, min(0, -need-l[1]), 0])
                if np.linalg.norm(mv) < .5: break
                G = G+mv*.6
            for _ in range(10):\n                mv = np.zeros(3)\n""")
R("                if abs(t) > 2.: b =","                x_ = (1 if k == 'L' else -1)*(C.T @ m)[0]\n                if x_ < -CROSS and s.tgt(q, k)[2] < .99: mc = C.T @ m; mc[0] = -CROSS*(1 if k == 'L' else -1); mc[1] = min(mc[1], -.35); q['u'+k] = C @ nz(mc)\n                if abs(t) > 2.: b =")
R("class Rig:","CROSS = .40      # 二の腕が体の内側へ入ってよい限り（胸の横向きの成分）\nclass Rig:")
open(f,'w').write(s)
