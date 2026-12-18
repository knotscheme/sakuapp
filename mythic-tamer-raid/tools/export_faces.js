const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const out=process.argv[3];const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.goto('file://'+process.argv[2]);await p.waitForTimeout(2000);
const o=await p.evaluate(()=>__E(`(()=>{const o={};const base={skin:0,hair:'h3',hc:0,face:'f1',eye:0,outfit:'apprentice',ot:0,hat:'none',cape:'none'};
 const KEYS=['cape','hairB','legL','legR','torso','armL','armR','head','face','hairF','hat'];
 const layer=(P,keep)=>{const Q={long:P.long,capeRaw:P.capeRaw,hatRaw:P.hatRaw};for(const k of KEYS)Q[k]=keep.includes(k)?P[k]:null;const c=mk(CW,CW);drawAv(c.g,Q,{});return c.c.toDataURL()};
 for(const f of Object.keys(FACES))for(let e=0;e<EYEC.length;e++){if(f==='f9'&&e>0)continue;const P=buildAv({...base,face:f,eye:e});o['face_'+f+(f==='f9'?'':'_'+e)]=layer(P,['face'])}
 return o})()`));
for(const k in o)fs.writeFileSync(out+'/'+k+'.png',Buffer.from(o[k].split(',')[1],'base64'));console.log(errs,Object.keys(o).length);await b.close()})();
