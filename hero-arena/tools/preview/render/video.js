// node video.js name "title" dist  → frames piped to ffmpeg (normal → slow)
const {chromium}=require('playwright');const fs=require('fs');const {spawn}=require('child_process');
(async()=>{const [,,n,title,dist]=process.argv;const D=fs.readFileSync(__dirname+'/../cap/'+n+'.json','utf8');
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:720}});
await p.setContent('<style>body{margin:0}</style><body></body>');await p.addScriptTag({path:__dirname+'/b.js'});
const N=await p.evaluate(([D,d])=>{D=JSON.parse(D);window.dist=d;setup(960,540,D,true);window.o=document.createElement('canvas');o.width=960;o.height=540;return D.frames.map(f=>f.t)},[D,+dist]);
const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','image2pipe','-framerate','60','-c:v','mjpeg','-i','-','-c:v','libx264','-crf','18','-pix_fmt','yuv420p',__dirname+'/'+n+'.mp4']);ff.stderr.pipe(process.stderr);
const end=N[N.length-1];const imgs=[];const shot=(i,l)=>p.evaluate(([i,l,t])=>{frame(i);const g=o.getContext('2d');g.drawImage(document.querySelector('canvas'),0,0,960,540);g.font='bold 30px sans-serif';g.lineWidth=6;g.strokeStyle='#0b1220';g.fillStyle='#fff';g.strokeText(t,28,50);g.fillText(t,28,50);g.font='bold 20px sans-serif';g.strokeText(l,28,80);g.fillStyle='#7fe9ff';g.fillText(l,28,80);return o.toDataURL('image/jpeg',.92)},[i,l,title]);
const put=u=>new Promise(r=>ff.stdin.write(Buffer.from(u.split(',')[1],'base64'),r));
const cache={};
for(const [sp,l] of [[1,'ふつうの速さ'],[.3,'スロー']]){let last=-1,u;for(let t=0;t<end;t+=sp/60){let i=N.findIndex(x=>x>=t);if(i!=last){u=await shot(i,l);last=i}await put(u)}}
ff.stdin.end();ff.on('close',()=>b.close())})()
