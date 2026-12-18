// クリスマスの街（assets/town_xmas.png）を試作から書き出す：地面は雪、木はクリスマスツリー、茂み→雪だるま、花→プレゼント、背の高い草はなし、建物の屋根に雪
// 使い方：試作に window.__E=s=>eval(s); を入れたコピーを作って  node tools/export_town_xmas.js <そのhtml> assets/town_xmas.png
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+process.argv[2]);await p.waitForTimeout(3000);
if(process.env.ROOF_SNOW)await p.evaluate(()=>{window.ROOF_SNOW=1}); // 屋根に雪をのせる（人工的に見えるので、ふだんは使わない）
const u=await p.evaluate(()=>__E(`(()=>{for(const s of['g','v','r'])TEXP['town_'+s]=TEXP['Xmas_'+s];
MAPP.t_tree=MAPP.x_tree;MAPP.t_bush=MAPP.x_snowman;MAPP.t_flower=MAPP.x_gifts;const e=mk(1,1);MAPP.g_grass={c:e.c,w:1,h:1};
const snow=sp=>{const W=sp.w,H=sp.h,c=mk(W,H);c.g.drawImage(sp.c,0,0);const d=c.g.getImageData(0,0,W,H),a=d.data;const top=[];for(let x=0;x<W;x++){let y=0;while(y<H&&a[(y*W+x)*4+3]<128)y++;top.push(y)}
 for(let x=0;x<W;x++){const y0=top[x];if(y0>=H*0.62)continue;const th=13+Math.round(Math.sin(x/7)*3+Math.sin(x/3)*1.5);for(let y=y0+1;y<Math.min(H,y0+th);y++){const i=(y*W+x)*4;if(a[i+3]<128)continue;const sh=y>=y0+th-1?1:0;a[i]=sh?200:246;a[i+1]=sh?220:250;a[i+2]=255}}
 c.g.putImageData(d,0,0);return {c:c.c,w:W,h:H}};
if(window.ROOF_SNOW)for(const k in MAPP)if(k.startsWith('b_'))MAPP[k]=snow(MAPP[k]);
drawTown();return bgp.c.toDataURL()})()`));
fs.writeFileSync(process.argv[3],Buffer.from(u.split(',')[1],'base64'));console.log(errs);await b.close()})();
