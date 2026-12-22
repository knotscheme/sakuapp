// 確認用：ステージの 一覧の 絵   node stage.js stages.json 出力.jpg id,id,…   （three を まとめた t.js が いる）
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const [,,inp,out,ids]=process.argv;const D=JSON.parse(fs.readFileSync(inp,'utf8'));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
await p.setContent('<body></body>');await p.addScriptTag({path:__dirname+'/t.js'});if(fs.existsSync(__dirname+'/mesh.js'))await p.addScriptTag({path:__dirname+'/mesh.js'});
const BG={};for(const i of ids.split(',')){const f=(process.env.BG||'')+'/'+i+'.jpg';if(process.env.BG&&fs.existsSync(f))BG[i]='data:image/jpeg;base64,'+fs.readFileSync(f,'base64')}
const u=await p.evaluate(async({D,ids,BG})=>{for(const k in BG){const i=new Image();i.src=BG[k];await i.decode();BG[k]=i}
const T=window.THREE,W=960,H=540,rn=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});rn.setSize(W,H);rn.shadowMap.enabled=true;
const cols=ids.length>1?2:1,cv=document.createElement('canvas');cv.width=W*cols;cv.height=H*Math.ceil(ids.length/cols);const g=cv.getContext('2d');
ids.forEach((id,n)=>{const sc=new T.Scene(),cam=new T.PerspectiveCamera(50,W/H,.1,600);cam.position.set(0,13,52);cam.lookAt(0,9,0);
sc.add(new T.HemisphereLight(0xcfe0ff,0x50586a,1.6));const s=new T.DirectionalLight(0xffffff,2);s.position.set(-30,60,50);s.castShadow=true;Object.assign(s.shadow.camera,{left:-90,right:90,top:80,bottom:-60,far:250});s.shadow.mapSize.set(2048,2048);sc.add(s);
for(const [c,z,col,k,neon,tr,name] of D[id].parts){let G;if(k=='B')G=new T.BoxGeometry(1,1,1);else if(k=='C'){G=new T.CylinderGeometry(.5,.5,1,22);G.rotateZ(Math.PI/2)}else if(name=='Baby'||k!='W'&&k.length==1){G=new T.SphereGeometry(.5,20,14)}
else if(k=='W'){G=new T.BufferGeometry();const a=[-.5,-.5,-.5],b=[-.5,-.5,.5],e=[-.5,.5,.5],a2=[.5,-.5,-.5],b2=[.5,-.5,.5],e2=[.5,.5,.5];G.setAttribute('position',new T.Float32BufferAttribute([a,b,e,a2,e2,b2,a,a2,b2,a,b2,b,b,b2,e2,b,e2,e,a,e,e2,a,e2,a2].flat(),3));G.computeVertexNormals()}
else{const q=(window.MESH||{})[k.split('/').pop()];if(q){G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(q.p,3));G.setAttribute('normal',new T.Float32BufferAttribute(q.n,3))}else G=new T.SphereGeometry(.5,12,8)}
let m;if(name=='Backdrop'){const cc=document.createElement('canvas');cc.width=4;cc.height=256;const x=cc.getContext('2d'),gr=x.createLinearGradient(0,0,0,256);D[id].sky.forEach((h,i)=>gr.addColorStop([0,.6,1][i],'#'+h));x.fillStyle=gr;x.fillRect(0,0,4,256);if(BG[id]){cc.width=1344;cc.height=756;x.drawImage(BG[id],0,0,1344,756);x.globalCompositeOperation='multiply';x.fillStyle='rgb(188,184,204)';x.fillRect(0,0,1344,756)}const t=new T.CanvasTexture(cc);t.colorSpace=T.SRGBColorSpace;m=new T.MeshBasicMaterial({map:t})}
else m=neon?new T.MeshBasicMaterial({color:'#'+col,transparent:tr>0,opacity:1-tr}):new T.MeshLambertMaterial({color:k.length>1?'#e0407a':'#'+col,transparent:tr>0,opacity:1-tr,side:2});
const o=new T.Mesh(G,m);o.matrixAutoUpdate=false;o.matrix.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1).multiply(new T.Matrix4().makeScale(...z));o.receiveShadow=o.castShadow=!neon&&name!='Backdrop';sc.add(o)}
for(const x of [-8,8]){const o=new T.Mesh(new T.CapsuleGeometry(1.1,3,6,12),new T.MeshLambertMaterial({color:x<0?0xe8b090:0x90b0e8}));o.position.set(x,2.6,0);o.castShadow=true;sc.add(o)}
rn.render(sc,cam);g.drawImage(rn.domElement,W*(n%cols),H*Math.floor(n/cols));g.font='bold 24px sans-serif';g.fillStyle='#fff';g.fillText(id,W*(n%cols)+14,H*Math.floor(n/cols)+30)});return cv.toDataURL('image/jpeg',.86)},{D,ids:ids.split(','),BG});
fs.writeFileSync(out,Buffer.from(u.split(',')[1],'base64'));await b.close()})()
