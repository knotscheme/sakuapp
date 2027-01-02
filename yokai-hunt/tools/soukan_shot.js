// 相関図の頁を、wiki に載せる一枚の絵にする。  node tools/soukan_shot.js file://…/index.html 出力.png [幅]
const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(), p = await b.newPage({ viewport: { width: +process.argv[4] || 1280, height: 900 } }); await p.goto(process.argv[2] + '#soukan'); await p.waitForTimeout(1500);
  await p.addStyleTag({ content: '#soukan .nx,#soukan .toc,#soukan>p,#soukan>section:not(.so),header{display:none!important}#soukan{padding:24px 20px!important}' }); await p.locator('#soukan').screenshot({ path: process.argv[3] }); await b.close(); })();
