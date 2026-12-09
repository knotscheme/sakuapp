import base64, json, os, sys
A='rbx/assets/av/'
def u(f): return 'data:image/png;base64,'+base64.b64encode(open(A+f,'rb').read()).decode()
names=["ツンツン","ツインテール","ショート","ロングストレート","ポニーテール","ボブ","ウルフ","サイドポニー","ゆるふわロング","おだんご","センター分け","片目かくれ","ベリーショート","もこもこ","三つ編み","おさげ","縦ロール","オールバック","ハーフアップ","アホ毛ボブ"]
H=[]
for i,n in enumerate(names,1):
    h='h%d'%i
    H.append({'id':h,'n':n,'f':u('hair_%s_2.png'%h),'b':u('hairb_%s_2.png'%h) if os.path.exists(A+'hairb_%s_2.png'%h) else None})
base={'head':u('head_0.png'),'face':u('face_f1_0.png'),'body':u('body_0_frill.png')}
tpl=open('tools/hair_editor/template.html').read()
open(sys.argv[1],'w').write(tpl.replace('/*DATA*/','const H='+json.dumps(H,ensure_ascii=False)+';const B='+json.dumps(base)+';'))
