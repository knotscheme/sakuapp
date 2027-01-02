# 型の見取り図：sty.py 刀 → sty_刀.jpg
import sys,os; who=sys.argv[1]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); D='/home/user/sakuapp/yokai-hunt/tools'
src=open(D+'/preview_anim.py').read().split("if __name__ == '__main__':")[0]; sys.argv=['x','hero']; g=dict(__name__='pv',__file__=D+'/preview_anim.py'); exec(compile(src,'pv','exec'),g); np,cv2=g['np'],g['cv2']
import styles; from motion import *
os.environ['STY']=who; st=g['ALL']['hero'](); rows=[]; names=[n for n in st if n.startswith(who)]
for n in names:
    fr=st[n][0]; T=len(fr)/30; seq=[(q,n,0) for q in fr]; tl=g['trails'](seq) if 0 else None
    E=[]
    for q in fr: g['R'].solve(q); E.append(g['R'].G+g['R'].d*352)
    sp=np.r_[0,np.linalg.norm(np.diff(np.array(E),axis=0),axis=1)]*30*.001877; pk=int(sp.argmax())
    idx=np.linspace(0,len(fr)-1,10).astype(int) if n.endswith('guard') else np.r_[max(0,pk-9),pk-6,pk-4,pk-2,pk-1,pk,pk+1,pk+2,pk+4,pk+8].clip(0,len(fr)-1)
    row=np.hstack([g['draw'](fr[i],28,230,270,fr[i]['hip'][:2]) for i in (idx if not n.endswith('guard') else idx[:10:3])]); 
    if n.endswith('guard'): row=np.hstack([row]+[g['draw'](fr[0],a,230,270,fr[0]['hip'][:2]) for a in (0,60,90,-40,-90,180)])
    cv2.putText(row,f'{n} T{T:.2f} pk{pk/30:.2f} {sp.max():.0f}m/s',(6,18),0,.5,(160,255,160),1); rows.append(row)
cv2.imwrite(f"{os.environ['WORK']}/sty_{who}.jpg",np.vstack(rows))
