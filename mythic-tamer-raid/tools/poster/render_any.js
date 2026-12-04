// 任意のページを PNG にする：node tools/poster/render_any.js ページ.html 出力.png 幅 高さ
const {chromium}=require('playwright');const path=require('path');
(async()=>{const [f,o,w,h]=process.argv.slice(2);const b=await chromium.launch();const p=await b.newPage({viewport:{width:+w,height:+h}});
const [file,qs]=f.split('?');await p.goto('file://'+path.resolve(file)+(qs?'?'+qs:''));await p.waitForTimeout(800);await (await p.$('#p')).screenshot({path:o});await b.close()})()
