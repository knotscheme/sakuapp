# 技エフェクトだけを見る確認ページ（音つき）を作る。prototype/index.html に埋め込んだ FXS を使う
# 使い方：python3 tools/fx_viewer.py → prototype/fx_viewer.html
import re
h = open('prototype/index.html').read()
fxs = re.search(r'/\*FXS\*/(.*?)/\*FXS_END\*/', h, re.S).group(1)
page = r'''<!DOCTYPE html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<title>技エフェクト確認</title><style>
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;background:#0d0a1c;color:#fff;font:600 14px system-ui,sans-serif;user-select:none}
#st{position:relative;height:56vh;min-height:300px;overflow:hidden;background:radial-gradient(ellipse 60% 22% at 50% 78%,#3b3a46 0 60%,transparent 62%),linear-gradient(#1c3a2a,#2c5a36 55%,#244a2c);border-bottom:3px solid #3a2a6a}
#st .fx{position:absolute;background-repeat:no-repeat;image-rendering:pixelated;pointer-events:none}
#tag{position:absolute;left:0;right:0;top:12px;text-align:center;font:900 22px sans-serif;text-shadow:0 2px 0 #000,0 0 10px #c79bff;opacity:0}
#hint{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:18px;color:#cfc3ff;background:rgba(0,0,0,.45);z-index:9}
.ctl{display:flex;gap:8px;padding:10px;flex-wrap:wrap;align-items:center}
.ctl label{display:flex;align-items:center;gap:6px;color:#cfc3ff}
h3{margin:10px 12px 4px;font-size:13px;color:#a99be0}
.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(104px,1fr));gap:8px;padding:0 10px 8px}
button{font:800 13px sans-serif;color:#fff;border:0;border-radius:10px;padding:10px 6px;background:var(--c,#4a3a8a);box-shadow:0 3px 0 rgba(0,0,0,.45);cursor:pointer}
button:active{transform:translateY(2px);box-shadow:0 1px 0 rgba(0,0,0,.45)}
.big{--c:#c8341a;padding:10px 16px}
</style></head><body>
<div id="st"><div id="tag"></div><div id="hint">タップすると音が出ます</div></div>
<div class="ctl"><button class="big" id="all">▶ 全部つづけて再生</button>
<label>速さ <select id="sp"><option value="1">ふつう</option><option value="2">1/2（ゆっくり）</option><option value="4">1/4（コマ送り）</option></select></label>
<label><input type="checkbox" id="snd" checked> 音</label></div>
<h3>技が当たった所</h3><div class="g" id="g1"></div>
<h3>奥義</h3><div class="g" id="g2"></div>
<h3>その他</h3><div class="g" id="g3"></div>
<h3>たまごの孵化</h3><div class="g" id="g4"></div>
<h3>シークレットモンスターの専用技</h3><div class="g" id="g5"></div>
<script>
FXS_JS
const L=[
 ['hit_fire','火の当たり','#c8341a',1,'c',.5],['hit_water','水の当たり','#1a78c8',1,'g',.5],['hit_grass','草の当たり','#2e9a3a',1,'c',.5],['hit_light','光の当たり','#c89a1a',1,'c',.5],['hit_dark','闇の当たり','#6a2ab0',1,'c',.5],
 ['ult_fire','火の奥義','#c8341a',2,'g',1],['ult_water','水の奥義','#1a78c8',2,'g',1],['ult_grass','草の奥義','#2e9a3a',2,'g',1],['ult_light','光の奥義','#c89a1a',2,'g',1],['ult_dark','闇の奥義','#6a2ab0',2,'c',1.2],
 ['slash','爪あと','#b0501a',3,'c',.45],['charge','ため（魔法陣）','#3a4ab0',3,'g',.6],['buff','強化オーラ','#b08a1a',3,'g',.75],
 ['hatch_circle','孵化：魔法陣','#2a8a9a',4,'g',.8],['hatch_burst','孵化：光が弾ける','#b08a1a',4,'c',.9],['hatch_rainbow','孵化：虹の光','#a03ab0',4,'c',1],['hatch_aura','孵化：後ろの光の輪','#8a6a2a',4,'c',.85],
 ['sec_lilith_waza','リリス：技','#3aa0d8',5,'g',.55],['sec_lilith_ult','リリス：奥義','#3aa0d8',5,'g',1.2],['sec_nocturne_waza','ノクターン：技','#6a2ab0',5,'g',.56],['sec_nocturne_ult','ノクターン：奥義','#6a2ab0',5,'g',1.3],['sec_phoenix_waza','ヒイラギ：技','#c8341a',5,'g',.5],['sec_phoenix_ult','ヒイラギ：奥義','#c8341a',5,'g',1.3]];
const st=document.getElementById('st'),sp=document.getElementById('sp'),snd=document.getElementById('snd'),tag=document.getElementById('tag');
let ac;const A=()=>{if(!ac)ac=new(window.AudioContext||window.webkitAudioContext)();if(ac.state==='suspended')ac.resume();return ac};
document.getElementById('hint').onclick=e=>{A();e.target.remove()};
// ---- 音（その場で合成）
function tone(t,f0,f1,d,type='square',v=.15){const a=A(),o=a.createOscillator(),g=a.createGain();o.type=type;o.frequency.setValueAtTime(f0,t);o.frequency.exponentialRampToValueAtTime(Math.max(20,f1),t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.001,t+d);o.connect(g).connect(a.destination);o.start(t);o.stop(t+d+.02)}
let NB;function noise(t,d,v=.3,ft='lowpass',f0=2000,f1=200,q=1){const a=A();if(!NB){NB=a.createBuffer(1,a.sampleRate*2,a.sampleRate);const c=NB.getChannelData(0);for(let i=0;i<c.length;i++)c[i]=Math.random()*2-1}
 const s=a.createBufferSource(),f=a.createBiquadFilter(),g=a.createGain();s.buffer=NB;f.type=ft;f.Q.value=q;f.frequency.setValueAtTime(f0,t);f.frequency.exponentialRampToValueAtTime(Math.max(30,f1),t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.001,t+d);s.connect(f).connect(g).connect(a.destination);s.start(t);s.stop(t+d+.02)}
const SFX={
 hit_fire:(t,k)=>{noise(t,.35*k,.5,'lowpass',3000,300);tone(t,180,50,.25*k,'square',.12)},
 hit_water:(t,k)=>{tone(t,900,300,.08,'sine',.2);noise(t+.04*k,.4*k,.35,'bandpass',2500,600,2);tone(t+.1*k,600,1200,.12*k,'sine',.08)},
 hit_grass:(t,k)=>{noise(t,.3*k,.3,'highpass',3000,1500);[784,988,1175].forEach((f,i)=>tone(t+i*.05*k,f,f,.12*k,'triangle',.08))},
 hit_light:(t,k)=>{[1047,1319,1568,2093].forEach((f,i)=>tone(t+i*.04*k,f,f*1.01,.18*k,'square',.06));noise(t,.15,.15,'highpass',6000,4000)},
 hit_dark:(t,k)=>{tone(t,90,40,.5*k,'sawtooth',.18);noise(t+.08*k,.5*k,.35,'lowpass',1200,100);tone(t,1600,200,.18*k,'square',.05)},
 ult_fire:(t,k)=>{noise(t,.25*k,.25,'bandpass',800,3000,2);const b=t+.13*k;noise(b,1.4*k,.7,'lowpass',2500,80);tone(b,120,30,.9*k,'sine',.5);tone(b,200,40,.4*k,'square',.12)},
 ult_water:(t,k)=>{noise(t,.3*k,.15,'bandpass',300,1200,3);const b=t+.25*k;noise(b,1.1*k,.55,'bandpass',800,3500,.7);tone(b,80,160,.6*k,'sine',.3);noise(b+.5*k,.6*k,.25,'highpass',4000,2000)},
 ult_grass:(t,k)=>{noise(t,.4*k,.3,'lowpass',300,100);tone(t,60,90,.5*k,'sine',.3);const b=t+.25*k;noise(b,.8*k,.4,'highpass',2500,6000);[523,659,784,1047,1319].forEach((f,i)=>tone(b+i*.06*k,f,f,.2*k,'triangle',.08))},
 ult_light:(t,k)=>{tone(t,2000,500,.25*k,'square',.06);const b=t+.2*k;noise(b,.9*k,.35,'highpass',6000,2000);[523,659,784,1047,1319,1568].forEach((f,i)=>tone(b+i*.07*k,f,f,.5*k,'triangle',.09));tone(b,110,110,.8*k,'sine',.3)},
 ult_dark:(t,k)=>{tone(t,50,120,.75*k,'sawtooth',.16);noise(t,.8*k,.3,'bandpass',200,1500,4);const b=t+.75*k;noise(b,1*k,.7,'lowpass',2000,60);tone(b,140,30,.8*k,'sine',.5)},
 slash:(t,k)=>{[0,.12*k].forEach(d=>{noise(t+d,.18*k,.45,'bandpass',1500,7000,1.5)});tone(t,1800,900,.1,'square',.05)},
 charge:(t,k)=>{tone(t,200,1200,.5*k,'square',.07);tone(t,300,1800,.5*k,'triangle',.06);noise(t+.45*k,.3*k,.35,'lowpass',4000,300)},
 hatch_circle:(t,k)=>{[392,523,659,784].forEach((f,i)=>tone(t+i*.09*k,f,f,.3*k,'triangle',.08));noise(t+.4*k,.4*k,.15,'highpass',4000,8000)},
 hatch_burst:(t,k)=>{noise(t,.8*k,.5,'lowpass',6000,300);tone(t,880,1760,.3*k,'square',.06);[1047,1319,1568,2093].forEach((f,i)=>tone(t+.15*k+i*.06*k,f,f,.35*k,'triangle',.08))},
 hatch_rainbow:(t,k)=>{noise(t,1*k,.5,'lowpass',7000,300);[523,659,784,1047,1319,1568,2093].forEach((f,i)=>tone(t+.1*k+i*.06*k,f,f,.4*k,'square',.06))},
 hatch_aura:(t,k)=>{[784,988,1175,1568].forEach((f,i)=>tone(t+i*.12*k,f,f,.5*k,'sine',.07))},
 sec_lilith_waza:(t,k)=>SFX.hit_water(t,k),sec_lilith_ult:(t,k)=>SFX.ult_water(t,k*1.2),sec_nocturne_waza:(t,k)=>SFX.hit_dark(t,k),sec_nocturne_ult:(t,k)=>SFX.ult_dark(t,k),sec_phoenix_waza:(t,k)=>SFX.hit_fire(t,k),sec_phoenix_ult:(t,k)=>SFX.ult_fire(t,k*1.2),
 buff:(t,k)=>{[523,659,784,1047,1319].forEach((f,i)=>tone(t+i*.07*k,f,f,.25*k,'square',.07));noise(t,.6*k,.12,'highpass',3000,8000)},
};
// ---- 再生
function play(row){const[n,label,c,grp,an,sc]=row,F=FXS[n],k=+sp.value,W=st.clientWidth,H=st.clientHeight;
 const px=Math.min(W*.9,H*.95)*Math.min(sc,1)*(grp===2||grp===5?1:.75),dur=grp===5?sc*1000*k:(grp===2?950:grp===4?(n==='hatch_aura'?1400:850):n==='buff'?760:n==='charge'?560:480)*k;
 const d=document.createElement('div');d.className='fx';d.style.cssText=`width:${px}px;height:${px}px;background-image:url(${F.u});background-size:${F.n*100}% 100%;left:${W/2}px;top:${an==='g'?H*.82:H*.5}px;transform:translate(-50%,${an==='g'?-F.b*100+'%':'-50%'})`;
 st.appendChild(d);d.animate([{backgroundPosition:'0 0'},{backgroundPosition:`-${F.n*px}px 0`}],{duration:dur,easing:`steps(${F.n})`}).onfinish=()=>d.remove();
 if(grp===2&&n!=='ult_dark')st.animate([{transform:'translate(0,0)'},{transform:'translate(-6px,4px)'},{transform:'translate(5px,-3px)'},{transform:'translate(0,0)'}],{duration:220,delay:dur*.18,easing:'steps(4)'});
 tag.textContent=label;tag.style.color=c;tag.getAnimations().forEach(a=>a.cancel());tag.animate([{opacity:0,transform:'scale(1.4)'},{opacity:1,transform:'scale(1)',offset:.1},{opacity:1,offset:.85},{opacity:0}],{duration:dur+300});
 if(snd.checked){try{SFX[n](A().currentTime+.01,k)}catch(e){}}
 return dur}
L.forEach(r=>{const b=document.createElement('button');b.textContent=r[1];b.style.setProperty('--c',r[2]);b.onclick=()=>{document.getElementById('hint')?.remove();play(r)};document.getElementById('g'+r[3]).appendChild(b)});
let run=0;document.getElementById('all').onclick=async()=>{document.getElementById('hint')?.remove();const id=++run;for(const r of L){if(id!==run)return;const d=play(r);await new Promise(s=>setTimeout(s,d+450))}};
</script></body></html>'''
open('prototype/fx_viewer.html', 'w').write(page.replace('FXS_JS', fxs))
print('ok')
