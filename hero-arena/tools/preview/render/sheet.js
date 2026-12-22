// 確認用: コマを ならべた 一枚絵   node sheet.js name every dist
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const [,,n,ev,dist,from,to]=process.argv;const D=fs.readFileSync(__dirname+'/../cap/'+n+'.json','utf8');
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1600,height:1200}});
p.on('pageerror',e=>console.log('ERR',e.message));
await p.setContent('<style>body{margin:0}</style><body></body>');if(fs.existsSync(__dirname+'/mesh.js')){await p.addScriptTag({path:__dirname+'/mesh.js'});await p.evaluate(async()=>{window.TIMG={};for(const k in TEX){const i=new Image();i.src=TEX[k];await i.decode();TIMG[k]=i}})}await p.addScriptTag({path:__dirname+'/b.js'});
const u=await p.evaluate(([D,ev,dist,from,to])=>{D=JSON.parse(D);window.dist=dist;setup(320,224,D,false);const N=D.frames.length;const ix=[];const act=D.frames.map(f=>f.p.some(q=>D.parts[q[0]-1][0]==0));const a0=Math.max(0,act.indexOf(true)-6),a1=Math.min(N,act.lastIndexOf(true)-6);for(let i=Math.max(from,a0);i<Math.min(a1,to);i+=ev)ix.push(i);
const c=document.createElement('canvas');const cols=6;c.width=320*cols;c.height=224*Math.ceil(ix.length/cols);const g=c.getContext('2d');g.font='18px sans-serif';g.fillStyle='#fff';
ix.forEach((i,k)=>{frame(i,true);g.drawImage(document.querySelector('canvas'),320*(k%cols),224*Math.floor(k/cols),320,224);g.fillText(i+'  '+D.frames[i].t,320*(k%cols)+8,224*Math.floor(k/cols)+22)});return c.toDataURL('image/jpeg',.85)},[D,+ev,+(dist||13),+(from||0),+(to||9999)]);
fs.writeFileSync(__dirname+'/'+n+'.jpg',Buffer.from(u.split(',')[1],'base64'));await b.close()})()
