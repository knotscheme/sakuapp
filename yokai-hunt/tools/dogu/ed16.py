p='tools/kit_shot.py'; s=open(p).read()
i=s.index("def shot("); j=s.index("for b in BL:"); s=s[:i]+"import nm as NMS\nBT=NMS.atl(SRC)\n"+s[j:]
s=s.replace("A2=np.hstack([atl,np.clip(t[0],0,255).astype(np.uint8)])","nr2=[cv2.imread(f'art/rbx/{tx}_{q}.png') for q in('normal','rough')]; T2=[np.hstack([BT[0],np.clip(t[0],0,255).astype(np.uint8)])]+[np.hstack([x,cv2.resize(y,(2048,2048)) if y is not None else np.full((2048,2048,3),d,np.uint8)]) for x,y,d in zip(BT[1:],nr2,((255,128,128),130))]")
a=s.index("im=shot("); b=s.index("al=im[...,3:]/255; c=")
s=s[:a]+"im,on=NMS.shade(V-[P['Hips'][0],P['Hips'][1],0],F,N,U,T2,16 if SK=='shogatsu' else 34,478,1.42*2,W*2,H*2,8,(0,0,0)); im=np.dstack([im,on*255.]); "+s[b:]
s=s.replace("np.clip(c*1.1,0,255)","np.clip(c,0,255)"); open(p,'w').write(s)
