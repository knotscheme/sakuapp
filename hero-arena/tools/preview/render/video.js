// node video.js 名前 "タイトル" きょり … ふつうの速さ → スロー の 動画
const {chromium}=require('playwright');const fs=require('fs');const {spawn}=require('child_process');
(async()=>{const [,,n,title,dist]=process.argv;const D=fs.readFileSync((process.env.CAP||__dirname+'/../cap')+'/'+n+'.json','utf8');
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:720}});
await p.setContent('<style>body{margin:0}</style><body></body>');if(fs.existsSync(__dirname+'/mesh.js')){await p.addScriptTag({path:__dirname+'/mesh.js'});await p.evaluate(async()=>{window.TIMG={};for(const k in TEX){const i=new Image();i.src=TEX[k];await i.decode();TIMG[k]=i}})}await p.addScriptTag({path:__dirname+'/b.js'});
const [N,a0]=await p.evaluate(([D,d])=>{D=JSON.parse(D);window.dist=d;setup(960,540,D,true);window.o=document.createElement('canvas');o.width=960;o.height=540;window.C={};
 const act=D.frames.map(f=>f.p.some(q=>D.parts[q[0]-1][0]==0));const e=Math.min(D.frames.length,Math.max(act.lastIndexOf(true)+4,60));return [D.frames.slice(0,e).map(f=>f.t),0]},[D,+dist]);
const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','image2pipe','-framerate','60','-c:v','mjpeg','-i','-','-c:v','libx264','-crf','20','-pix_fmt','yuv420p',__dirname+'/'+n+'.mp4']);ff.stderr.pipe(process.stderr);
const end=N[N.length-1];
// 全コマを 1回だけ 描いて、2つの 速さで つかいまわす
await p.evaluate(async n=>{for(let i=0;i<n;i++){frame(i);C[i]=await createImageBitmap(document.querySelector('canvas'))}},N.length);
const shot=(i,l)=>p.evaluate(([i,l,t])=>{const g=o.getContext('2d');g.drawImage(C[i],0,0);g.font='bold 30px sans-serif';g.lineWidth=6;g.strokeStyle='#0b1220';g.fillStyle='#fff';g.strokeText(t,28,50);g.fillText(t,28,50);g.font='bold 20px sans-serif';g.strokeText(l,28,80);g.fillStyle='#7fe9ff';g.fillText(l,28,80);return o.toDataURL('image/jpeg',.92)},[i,l,title]);
const put=u=>new Promise(r=>ff.stdin.write(Buffer.from(u.split(',')[1],'base64'),r));
for(const [sp,l] of [[1,'ふつうの速さ'],[.3,'スロー']]){let last=-1,u;for(let t=0;t<end;t+=sp/60){let i=N.findIndex(x=>x>=t);if(i!=last){u=await shot(i,l);last=i}await put(u)}}
ff.stdin.end();ff.on('close',()=>b.close())})()
