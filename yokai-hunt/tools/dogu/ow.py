import sys,os; L=sys.argv[1:]; s=open('preview_anim.py').read().split("if __name__ == '__main__':")[0]; sys.argv=['x','oni']; sys.path.insert(0,'.'); __file__='preview_anim.py'; exec(s)
st=ALL[who](); rows=[]
for a in L:
    n,az=a.split(':')[:2]; S,_,v=st[n]; idx=np.linspace(0,len(S),6,endpoint=False).astype(int); rows.append(np.hstack([draw(S[i],int(az),330,360,S[i]['hip'][:2],i*v/30) for i in idx]))
cv2.imwrite(WK+'/ow.jpg',np.vstack(rows))
