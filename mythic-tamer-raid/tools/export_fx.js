const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const out=process.argv[3];fs.mkdirSync(out,{recursive:true});const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+process.argv[2]);await p.waitForTimeout(2000);
const o=await p.evaluate(()=>__E(`(()=>{const o={};const u=c=>(c.c||c).toDataURL();
 for(const st of Object.keys(DST))for(const ch of '0123456789+')o['dg_'+st+'_'+(ch==='+'?'plus':ch)]=u(dgGlyph(st,ch));
 o.star_crit=u(dgStar(48,['#ff5a2a','#ffd84a','#fffbe0']));o.star_big=u(dgStar(64,['#ff6ab0','#ffe066','#ffffff']));
 for(const el of Object.keys(FXC)){o['pj_'+el]=u(projSpr(el));o['pt_'+el]=u(partSpr(el))}
 return o})()`));
for(const k in o)fs.writeFileSync(out+'/'+k+'.png',Buffer.from(o[k].split(',')[1],'base64'));console.log(errs,Object.keys(o).length);await b.close()})();
