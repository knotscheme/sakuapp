const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+process.argv[2]);await p.waitForTimeout(2500);
const u=await p.evaluate(()=>__E(`(()=>{drawTown();return bgp.c.toDataURL()})()`));
fs.writeFileSync(process.argv[3],Buffer.from(u.split(',')[1],'base64'));console.log(errs);await b.close()})();
