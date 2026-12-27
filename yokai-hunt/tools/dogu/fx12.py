import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("U3(338, 354.6, bu), U3(341.4, 355.0, bu*1.02), U3(345, 355.7, bu*1.02), U3(348.6, 357.0, bu*.98)], [5.2, 4.4, 2.8, .6]","U3(338, 354.0, bu), U3(341.2, 355.9, bu*1.03), U3(344.8, 357.0, bu*1.03), U3(348.4, 357.0, bu*.98)], [6.0, 5.0, 3.1, .5]")
R("U3(329.5, 357.0, bd), U3(332, 356.6, bd*1.04), U3(334.6, 355.8, bd*1.06), U3(337, 354.8, bd*1.02)], [4.4, 3.7, 2.4, .6]","U3(329.5, 357.4, bd), U3(332, 355.6, bd*1.04), U3(334.9, 354.6, bd*1.06), U3(337.9, 354.7, bd*1.02)], [5.2, 4.4, 2.7, .5]")
R("(-84*o, 0, 0)","(-58*o, 0, 0)"); R("(62*o, 0, 0)","(66*o, 0, 0)")
open(f,'w').write(s)
f=S+'/roar.py'; s=open(f).read(); R("rx(-84)","rx(-58)"); R("rx(62)","rx(66)"); R("at=(0,-400,600)","at=(0,-360,610)")
R("lambda" if 0 else "cv2.imwrite(S+'/roar.jpg'","cv2.imwrite(S+'/roar0.jpg'" if 0 else "cv2.imwrite(S+'/roar.jpg'")
open(f,'w').write(s)
