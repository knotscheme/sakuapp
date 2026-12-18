const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const out=process.argv[3];fs.mkdirSync(out,{recursive:true});const b=await chromium.launch();const p=await b.newPage({viewport:{width:960,height:540}});const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+process.argv[2]);await p.waitForTimeout(2500);
const av=await p.evaluate(src=>__E(src),`(()=>{const o={};const base={skin:0,hair:'h3',hc:0,face:'f1',eye:0,outfit:'apprentice',ot:0,hat:'none',cape:'none'};
 const KEYS=['cape','hairB','legL','legR','torso','armL','armR','head','face','hairF','hat'];
 const layer=(P,keep,po)=>{const Q={long:P.long,capeRaw:P.capeRaw,hatRaw:P.hatRaw};for(const k of KEYS)Q[k]=keep.includes(k)?P[k]:null;const c=mk(CW,CW);drawAv(c.g,Q,po);return c.c.toDataURL()};
 const armNoBook=(cfg)=>{const sk=SKINS[cfg.skin],o2=OUTFITS[cfg.outfit],tc=TINTC[cfg.ot||0];K=1.5;try{const OC=OUTFITP[cfg.outfit]&&splitCloth(OUTFITP[cfg.outfit],o2.tint&&tc,o2.kigu?'k':o2.long,OUTFITP[cfg.outfit+'_skin']);const OS=OUTFITP[cfg.outfit+'_skin']&&splitCloth(OUTFITP[cfg.outfit+'_skin'],null,o2.kigu?'k':o2.long,OUTFITP[cfg.outfit]);if(OC)return over(tintSkin(OS?OS.armR:BASEP.armR,sk),OC.armR);const cloth=f=>{const q=mk(AV,AV);f(q);return OL(q)};const sl=cloth(q=>o2.sleeve(q,tc));return over(tintSkin(BASEP.armR,sk),fitP(sl,[30,52,9,10],[58,51,9,8],1))}finally{K=1}};
 const V={'':0,p1:Math.SQRT1_2,p2:1,n1:-Math.SQRT1_2,n2:-1};
 for(let s=0;s<SKINS.length;s++)for(const of of Object.keys(OUTFITS)){const tints=OUTFITS[of].tint?TINTC.map((_,i)=>i):[0];for(const t of tints){const cfg={...base,skin:s,outfit:of,ot:t};const P2=buildAv(cfg);P2.armR=armNoBook(cfg);
  for(const [v,sv] of Object.entries(V)){const lL=sv*20,aL=sv*15;const po={lL,lR:-lL,aL,aR:-aL,b:Math.abs(sv)>.6?-1:0};o['body_'+s+'_'+of+(OUTFITS[of].tint?'_'+t:'')+(v?'_'+v:'')]=layer(P2,['legL','legR','torso','armL','armR'],po)}}}
 return o})()`);
for(const k in av)fs.writeFileSync(out+'/'+k+'.png',Buffer.from(av[k].split(',')[1],'base64'));
console.log('errs',errs,Object.keys(av).length);await b.close()})();
