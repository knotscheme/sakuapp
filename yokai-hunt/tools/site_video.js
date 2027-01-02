// スマホの大きさで開き、画面に入った動画だけが動くかを見る
const {chromium,devices}=require('playwright');(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});const c=await b.newContext({...devices['iPhone 13'],deviceScaleFactor:1});const p=await c.newPage();const er=[];p.on('pageerror',e=>er.push(e.message));await p.goto(process.argv[2]+'#ougi');await p.waitForTimeout(800);
console.log('h264',await p.evaluate(()=>document.createElement('video').canPlayType('video/mp4; codecs="avc1.64001f"')));
const n=await p.locator('#ougi video').count();let ok=0;for(let i=0;i<n;i++){const v=p.locator('#ougi video').nth(i);await v.scrollIntoViewIfNeeded();await p.waitForTimeout(500);if(await v.evaluate(x=>!x.paused&&x.currentTime>0))ok++}
console.log('動画',n,'動いた',ok,'同時に動く数',await p.evaluate(()=>[...document.querySelectorAll('video')].filter(v=>!v.paused).length),er);await p.screenshot({path:process.argv[3]});await b.close()})()
