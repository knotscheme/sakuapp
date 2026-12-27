import os,sys; sys.path.insert(0,os.environ['S']); import fcn; from fcn import *
names=k['names']; hide=np.isin(k['fpart'],[i for i,n in enumerate(names) if n.startswith(('cloth','kao','lock','hair_cap','yui'))]); F0=k['F'][~hide]
sb=cv2.imread('art/raw/hero_head.jpg'); q=5.6; 
def cr(cx): x0=cx-310/(q*.62/1.332*1.0); return None
bare=lambda z: draw(k['V'],F0,k['N'],kuv,atl,z,828,5.6,620,860)
cv2.imwrite(S+'/n6.jpg',np.hstack([bare(z) for z in (0,-40,-67)]))
