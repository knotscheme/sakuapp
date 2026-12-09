// 髪レイヤー（hair_<髪型>_<髪色>.png）を試作から書き出す。使い方: node tools/export_hair.js <__E入りの試作のコピー> <出力> [髪型キー,...]
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const out=process.argv[3];fs.mkdirSync(out,{recursive:true});const only=(process.argv[4]||'').split(',').filter(Boolean);const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.goto('file://'+process.argv[2]);await p.waitForTimeout(2500);
const o=await p.evaluate(only=>__E(`(()=>{const o={};const base={skin:0,hair:'h3',hc:0,face:'f1',eye:0,outfit:'apprentice',ot:0,hat:'none',cape:'none'};
 const KEYS=['cape','hairB','legL','legR','torso','armL','armR','head','face','hairF','hat'];
 const layer=(P,keep)=>{const Q={long:P.long,capeRaw:P.capeRaw,hatRaw:P.hatRaw};for(const k of KEYS)Q[k]=keep.includes(k)?P[k]:null;const c=mk(CW,CW);drawAv(c.g,Q,{});return c.c.toDataURL()};
 const only=${JSON.stringify(only)};
 for(const h of Object.keys(HAIRS)){if(only.length&&!only.includes(h))continue;for(let c=0;c<HAIRC.length;c++){const P=buildAv({...base,hair:h,hc:c});o['hair_'+h+'_'+c]=layer(P,['hairF']);o['hairb_'+h+'_'+c]=layer(P,['hairB'])}}
 return o})()`),only);
for(const k in o)fs.writeFileSync(out+'/'+k+'.png',Buffer.from(o[k].split(',')[1],'base64'));console.log(errs,Object.keys(o).length);await b.close()})();
