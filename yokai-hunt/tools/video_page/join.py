"""受け取った動画をつなぐ。
使い方: python3 join.py 出力の置き場 資産のsha256=かけら1,かけら2,... [次の資産...]
資産＝ページが送った一区切り（videos の parts の順）。かけら＝read_asset が保存した .bin（byte_offset の順）。
sha256 が合わなければ止まる。最後に full.mp4（1920幅・30コマ）を作る。"""
import sys,hashlib,subprocess,pathlib
o=pathlib.Path(sys.argv[1]);o.mkdir(parents=True,exist_ok=True);P=[]
for n,a in enumerate(sys.argv[2:],1):
    want,fs=a.split('=',1);b=b''.join(pathlib.Path(f).read_bytes() for f in fs.split(','))
    got=hashlib.sha256(b).hexdigest()
    if not (len(want)>=12 and got.startswith(want)):sys.exit(f'{n}つ目が合わない（{got}）。読み直す')
    p=o/f'{n}.mp4';p.write_bytes(b);P.append(p)
N=len(P);f=''.join(f'[{i}:v]fps=30,setsar=1[v{i}];[{i}:a]aresample=48000[a{i}];' for i in range(N))+''.join(f'[v{i}][a{i}]' for i in range(N))+f'concat=n={N}:v=1:a=1[v][a]'
subprocess.run(['ffmpeg','-v','error','-y',*sum((['-i',str(p)] for p in P),[]),'-filter_complex',f,'-map','[v]','-map','[a]','-c:v','libx264','-preset','fast','-crf','19','-maxrate','9M','-bufsize','18M','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart',str(o/'full.mp4')],check=True)
print('できた',o/'full.mp4')
