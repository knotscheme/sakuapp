// プレイ動画の録画（試作を Playwright で動かす）。使い方：node video.js <作業フォルダ>
// 作業フォルダに t/vid.html（試作の最後に window.__E を足したもの）と t/keyart.png を置く。
// 出力：<作業フォルダ>/vid/*.webm（音なし）と ev.json（効果音を入れる時刻）。音は make_video.py で合成して重ねる
const {chromium}=require('playwright');const S=process.argv[2];
(async()=>{const b=await chromium.launch();const ctx=await b.newContext({viewport:{width:1920,height:1080},recordVideo:{dir:S+'/vid',size:{width:1920,height:1080}}});
const p=await ctx.newPage();const T0=Date.now();const errs=[];p.on('pageerror',e=>errs.push(e.message));
const EV=[];const ev=n=>EV.push([n,(Date.now()-T0)/1000]);
await p.addInitScript(()=>{document.addEventListener('DOMContentLoaded',()=>{const st=document.createElement('style');st.textContent='#rbx,.note{display:none!important}html,body{margin:0!important;padding:0!important;overflow:hidden!important;background:#000!important}#stage{position:fixed!important;left:0!important;top:0!important;margin:0!important;transform:scale(2)!important;transform-origin:0 0!important;border:0!important;box-shadow:none!important;border-radius:0!important}#cap{position:absolute;left:0;right:0;bottom:0;height:86px;background:linear-gradient(transparent,rgba(10,5,30,.9) 50%);z-index:99;pointer-events:none}#cap b{position:absolute;left:28px;bottom:18px;font:900 34px sans-serif;color:#fff;-webkit-text-stroke:2px #3a1a6a;paint-order:stroke;text-shadow:0 0 10px #c79bff;animation:capIn .35s cubic-bezier(.2,1.5,.4,1) both}@keyframes capIn{from{transform:translateX(-40px);opacity:0}}#end{position:absolute;inset:0;z-index:200;background:#000 url(keyart.png) center/cover;opacity:0;transition:opacity .6s}';document.head.appendChild(st)})});
await p.goto('file://'+S+'/t/vid.html');ev('load');
const W=ms=>p.waitForTimeout(ms);
const cap=async t=>{ev('cap');await p.evaluate(t=>{let c=document.getElementById('cap');if(!c){c=document.createElement('div');c.id='cap';document.getElementById('stage').appendChild(c)}c.innerHTML=t?'<b>'+t+'</b>':''},t)};
const E=s=>p.evaluate(s=>window.__E(s),s);
const next=async n=>{for(let i=0;i<n;i++){const a=await p.$('.arr[aria-label="次"]');if(a){await a.click();ev('click')}await W(420)}};
const tab=async i=>{const t=(await p.$$('.fdt button'))[i];if(t){await t.click();ev('tab')}await W(250)};
await W(2600);
// 街
await E("closeModal();hero.x=560;hero.y=360;hero.tx=560;hero.ty=360;setCam(260,150)");ev('scene');await cap('Build your village & raise mythic pets');
await W(300);await E("hero.tx=760;hero.ty=330");await W(1400);await E("hero.tx=660;hero.ty=420");await W(1300);
// 美容院：髪型・髪色
await E("openHair()");ev('scene');await cap('Change your hairstyle & color');await W(400);await next(3);await tab(1);await next(2);await W(200);
// 整形外科：顔・瞳の色
await E("closeModal();openClinic()");ev('scene');await cap('Pick your face & eyes');await W(400);await next(2);await tab(1);await next(2);await W(200);
// 服屋：衣装・帽子
await E("closeModal();openCloth()");ev('scene');await cap('Dress up in cute outfits');await W(400);await next(3);await tab(1);await next(1);await W(200);
// クラス
await E("closeModal();openClassShop()");ev('scene');await cap('7 hero classes with unique powers');
for(const i of [1,2,4]){await W(650);const r=(await p.$$('.fcr'))[i];if(r){await r.click();ev('click')}}
await W(500);
// バトル
await E("closeModal();RS.max=4;room=[{you:1,name:'あなた',cfg:S.av,cls:S.cls},{name:'ガロ',cfg:botCfg(),cls:'Guardian'},{name:'ミナ',cfg:botCfg(),cls:'Summoner'},{name:'レン',cfg:botCfg(),cls:'Hunter'}];startBattle()");ev('battle');await cap('Co-op idle raids with friends');
await W(900);
// 派手に：ボス登場（敵を周りに集める）→ 魔導書の秘術 → 自分のモンスターの奥義（カットイン）
await E("for(let i=0;i<14;i++)B.queue.push({id:B.d.mi[i%4],hp:B.base*2});B.wave=9;nextWave();if(B.boss){B.boss.x=B.ax+170;B.boss.y=B.ay+10}for(let i=0;i<12;i++){const e=spawn({id:B.d.mi[i%4],hp:B.base*4});const t=i/12*6.28;e.x=B.ax+Math.cos(t)*190;e.y=B.ay+Math.sin(t)*95}");ev('boss');await W(1300);
await E("bookSpell(B.allies.find(a=>a.you))");ev('spell');await W(1100);
await E("ougi(B.mons.find(m=>m.mine))");ev('ougi');await W(3400);
await cap('');await p.evaluate(()=>{const e=document.createElement('div');e.id='end';document.getElementById('stage').appendChild(e);requestAnimationFrame(()=>e.style.opacity=1)});ev('end');
await W(2600);ev('stop');
require('fs').writeFileSync(S+'/ev.json',JSON.stringify(EV));console.log(JSON.stringify(EV),errs);
const v=p.video();await ctx.close();console.log(await v.path());await b.close()})();
