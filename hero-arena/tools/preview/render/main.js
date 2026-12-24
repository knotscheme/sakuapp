import * as THREE from 'three';
import {EffectComposer} from 'three/examples/jsm/postprocessing/EffectComposer.js';
import {RenderPass} from 'three/examples/jsm/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'three/examples/jsm/postprocessing/OutputPass.js';
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
window.setup=(W,H,D,bloom)=>{
 const R=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});R.setSize(W,H);document.body.appendChild(R.domElement);
 R.shadowMap.enabled=bloom;
 const sc=new THREE.Scene();sc.background=new THREE.Color(0x26344f);sc.fog=new THREE.Fog(0x26344f,40,90);
 const cam=new THREE.PerspectiveCamera(50,W/H,.1,300);window.cam=cam;
 sc.add(new THREE.HemisphereLight(0xcfe0ff,0x40506a,1.7));
 const sun=new THREE.DirectionalLight(0xffffff,2.2);sun.position.set(-8,18,14);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);
 Object.assign(sun.shadow.camera,{left:-25,right:25,top:20,bottom:-10});sc.add(sun);
 const fl=new THREE.Mesh(new THREE.BoxGeometry(120,4,14),new THREE.MeshLambertMaterial({color:0x6d7c92}));fl.position.y=-2;fl.receiveShadow=true;sc.add(fl);
 const gr=new THREE.GridHelper(120,30,0x8fa2bd,0x8293ab);gr.position.y=.02;gr.scale.z=.116;sc.add(gr);
 const wedge=(()=>{const g=new THREE.BufferGeometry();
  // Roblox wedge: full height at back (+Z), slope down to front (-Z)
  const v=[[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
  const t=[0,1,3,0,3,2, 2,3,5,2,5,4, 0,4,5,0,5,1, 0,2,4, 1,5,3];g.setAttribute('position',new THREE.Float32BufferAttribute(t.flatMap(i=>v[i]),3));g.computeVertexNormals();return g})();
 const cyl=new THREE.CylinderGeometry(.5,.5,1,28);cyl.rotateZ(Math.PI/2);
 const G={w:wedge,Ball:new THREE.SphereGeometry(.5,18,12),Cylinder:cyl,Block:new THREE.BoxGeometry(1,1,1),m:new RoundedBoxGeometry(1,1,1,2,.16)};
 const MG={},MT={};const meshOf=k=>{const q=(window.MESH||{})[k];if(!q)return null;if(!MG[k]){const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(q.p,3));g.setAttribute('normal',new THREE.Float32BufferAttribute(q.n,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(q.t,2));MG[k]=g}if(!MT[q.s]){MT[q.s]=new THREE.Texture(window.TIMG[q.s]);MT[q.s].colorSpace=THREE.SRGBColorSpace;MT[q.s].needsUpdate=true}return[MG[k],MT[q.s]]};
 const M={};const get=id=>{if(M[id])return M[id];const p=D.parts[id-1]||D.parts[id];const mm=p[5]&&meshOf(p[5]);const neon=p[2]=='Neon'||p[2]=='ForceField';const ff=p[2]=='ForceField';
  const col=p[0]==2&&!neon?'d9a25f':(p[0]==1&&!neon&&p[1]=='m'&&!mm?'5b6f96':p[3]);
  const mat=neon?new THREE.MeshBasicMaterial({color:'#'+col,transparent:true,side:2}):new (bloom?THREE.MeshStandardMaterial:THREE.MeshLambertMaterial)({color:'#'+col,transparent:true,side:2,...(bloom?{roughness:.7}:{})});
  if(mm&&!neon){mat.map=mm[1]}const m=new THREE.Mesh(mm?mm[0]:G[p[1]]||G.Block,mat);m.matrixAutoUpdate=false;m.castShadow=p[0]>0;m.neon=neon;m.ff=ff;m.who=p[0];m.nm=p[4];sc.add(m);return M[id]=m};
 const trailG=new THREE.Group();sc.add(trailG);
 let comp=null;if(bloom){comp=new EffectComposer(R);comp.addPass(new RenderPass(sc,cam));comp.addPass(new UnrealBloomPass(new THREE.Vector2(W/2,H/2),.45,.4,.92));comp.addPass(new OutputPass())}
  const beamG=new THREE.Group();sc.add(beamG);
 window.D=D;let cx=null,cy=3;
 window.frame=(i,fixed)=>{const F=D.frames[i];for(const k in M)M[k].visible=false;
  let ax=0,ay=0,vx=0,vy=0;
  for(const q of F.p){const m=get(q[0]);m.visible=true;m.material.opacity=(1-q[4])*(m.ff?.22:1);m.material.depthWrite=q[4]<.05;m.castShadow=m.who>0&&q[4]<.3;if(m.who==1&&m.material.emissive){m.material.emissive.set('#'+(F.hl?F.hl[0]:'000000')).multiplyScalar(F.hl?F.hl[1]:0)}
   const c=q.slice(5),s=q;m.matrix.set(c[3]*s[1],c[4]*s[2],c[5]*s[3],c[0],c[6]*s[1],c[7]*s[2],c[8]*s[3],c[1],c[9]*s[1],c[10]*s[2],c[11]*s[3],c[2],0,0,0,1);
   if(m.nm=='UpperTorso'&&m.who){if(m.who==1){ax=c[0];ay=c[1]}else if(m.who==2){vx=c[0];vy=c[1]}}}
  while(trailG.children.length){const o=trailG.children.pop();o.geometry.dispose();o.material.dispose()}
  const names=[...new Set(D.frames.slice(Math.max(0,i-20),i+1).flatMap(f=>(f.tr.length?f.tr:[]).map(t=>t[0])))];
  for(const n of names){const P=[],C=[];const pts=[];for(let j=Math.max(0,i-24);j<=i;j++){const f=D.frames[j];const t=(f.tr.find?f.tr:[]).find(t=>t[0]==n);if(!t)continue;const age=(F.t-f.t)/t[7];if(age<=1)pts.push([t,age])}
   for(let j=1;j<pts.length;j++){const [a,u]=pts[j-1],[b,v]=pts[j];const e=(t,u)=>{const w=1-.9*u;const m=[1,2,3].map(k=>(t[k]+t[k+3])/2);return[[1,2,3].map((k,z)=>m[z]+(t[k]-m[z])*w),[1,2,3].map((k,z)=>m[z]+(t[k+3]-m[z])*w)]};
    const [a0,a1]=e(a,u),[b0,b1]=e(b,v);P.push(...a0,...a1,...b1,...a0,...b1,...b0);const k=u=>{const z=(1-u)*.9;const w=Math.max(0,1-u/.3);return[1,3,5].map(i=>{const q=parseInt((pts[0][0][8]||'38e6ff').substr(i-1,2),16)/255;return z*(q*(1-w)+w)})};const A=k(u),B=k(v);C.push(...A,...A,...B,...A,...B,...B)}
   if(!P.length)continue;const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setAttribute('color',new THREE.Float32BufferAttribute(C,3));
   const m=new THREE.Mesh(g,new THREE.MeshBasicMaterial({vertexColors:true,blending:THREE.AdditiveBlending,transparent:true,depthWrite:false,side:2}));m.frustumCulled=false;trailG.add(m)}
  while(beamG.children.length){const o=beamG.children.pop();o.geometry.dispose();o.material.dispose()}
  for(const b of F.bm||[]){const A=new THREE.Vector3(b[0],b[1],b[2]+b[10]),B=new THREE.Vector3(b[3],b[4],b[5]+b[10]);const L=A.distanceTo(B);if(L<.05)continue;
   const m=new THREE.Mesh(new THREE.PlaneGeometry(b[6],L),new THREE.MeshBasicMaterial({color:'#'+b[8],transparent:true,opacity:1-b[9],side:2,depthWrite:false}));m.position.copy(A).lerp(B,.5);m.rotation.z=Math.atan2(B.y-A.y,B.x-A.x)-Math.PI/2;beamG.add(m)}
  const tx=ax+Math.max(-4,Math.min(4,(vx-ax)/2)),ty=Math.max(3.4,ay*.8+1);
  cx=cx==null||fixed?tx:cx+(tx-cx)*.12;cy=fixed?ty:cy+(ty-cy)*.12;
  cam.position.set(cx,cy+1.4,window.dist||17);cam.lookAt(cx,cy-.1,0);
  comp?comp.render():R.render(sc,cam)}
}
