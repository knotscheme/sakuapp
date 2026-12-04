// ポスターを PNG にする：node tools/poster/render.js 出力.png [logo]
const {chromium}=require('playwright');const path=require('path');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080}});
await p.goto('file://'+path.resolve(__dirname,'poster.html')+(process.argv[3]?'?logo=1':''));await p.waitForTimeout(800);
await (await p.$('#p')).screenshot({path:process.argv[2]});await b.close()})()
