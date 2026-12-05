// 街を左右に広げた絵（2560×720）を試作から書き出す：左の 640 は訓練場、まん中の 1280 はいつもの街、右の 640 はレイドの門の広場（街の左右の木の壁に、道の通り道をあける）
// 訓練場も街と同じ素材（地面・道・木・街灯・茂み）で描くので、雰囲気が変わらない。ダミーはゲームの中で別の絵として置く。
// 使い方：試作に window.__E=s=>eval(s); を入れたコピーを作って
//   node tools/export_town_wide.js <そのhtml> assets/town_normal.png          … ふだんの街
//   XMAS=1 node tools/export_town_wide.js <そのhtml> assets/town_xmas.png     … クリスマスの街（地面は雪・木はクリスマスツリー・茂み→雪だるま・花→プレゼント）
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+process.argv[2]);await p.waitForTimeout(3000);
if(process.env.XMAS)await p.evaluate(()=>{window.XMAS=1});
const u=await p.evaluate(()=>__E(`(()=>{
if(window.XMAS){for(const s of['g','v','r'])TEXP['town_'+s]=TEXP['Xmas_'+s];MAPP.t_tree=MAPP.x_tree;MAPP.t_bush=MAPP.x_snowman;MAPP.t_flower=MAPP.x_gifts;const e=mk(1,1);MAPP.g_grass={c:e.c,w:1,h:1}}
// 1) いつもの街。左の木の壁（x=18）のうち、道（y=240〜288）のところと、そのすぐ下の1本を消して、道を左のはしまでのばす（下の木が通り道のじゃまにならないように）
drawTown();
const town=mk(1280,720);town.g.drawImage(bgp.c,0,0);
setBg(1280,720);bgp.g.drawImage(town.c,0,0);
floor(0,96,64,234);road(0,240,64,48);
stamp(TREE(),18,142);for(let y=402;y<760;y+=52)stamp(TREE(),18,y);
// 右の木の壁（x=1262）も同じように道のところをあける
floor(1216,96,64,234);road(1216,240,64,48);
stamp(TREE(),1262,142);for(let y=402;y<760;y+=52)stamp(TREE(),1262,y);
const T=mk(1280,720);T.g.drawImage(bgp.c,0,0);
// 2) 訓練場（640×720）：街と同じ地面・道・木。まん中にバトルの石の台
setBg(640,720);
floor(0,0,640,720,'#7ccf5a','#78ca56',grassDeco);
road(150,240,490,48);
// まん中：バトルの台（ダンジョンのはじめの石の台）を訓練場の舞台にする。ダミーはゲームの中でこの上に置く
const cx=300,cy=440;platform(cx,cy,'#9a9aa8','Grassland');
for(const x of[120,430])stamp(LAMP(),x,242);
for(const[x,y]of[[90,620],[560,630],[110,300],[560,420]])stamp(BUSH(),x,y);
tallGrass(470,520,130,90);
if(MAPP.t_flower)for(const[x,y]of[[70,420],[540,560],[200,640],[600,330]])stamp(MAPP.t_flower,x,y);
// まわりの木：上の列・下の列は街と同じ間かく、左は縦の列（右は街へつづくので木を置かない）
for(let x=-30;x<680;x+=50)stamp(TREE(),x,52);
for(let y=90;y<720;y+=52)stamp(TREE(),18,y);
for(let x=-30;x<680;x+=50)stamp(TREE(),x+25,742);
const L=mk(640,720);L.g.drawImage(bgp.c,0,0);
// 3) レイドの門の広場（640×720）：道が門の前の石だたみまで続く。門の絵はゲームの中で置く（中心 x=360・足もと y=330）
setBg(640,720);
floor(0,0,640,720,'#7ccf5a','#78ca56',grassDeco);
road(0,240,300,48);
for(const[x,y]of[[180,242],[560,330]])stamp(LAMP(),x,y);
for(const[x,y]of[[80,620],[520,640],[90,420],[600,470],[300,520]])stamp(BUSH(),x,y);
tallGrass(150,470,130,80);
if(MAPP.t_flower)for(const[x,y]of[[60,360],[420,560],[240,660],[560,420]])stamp(MAPP.t_flower,x,y);
for(let x=-30;x<680;x+=50)stamp(TREE(),x,52);
for(let y=90;y<720;y+=52)stamp(TREE(),618,y);
// 街の右の木の列（x=1262）の右はしは、こちらの絵の x=-18 に出る
stamp(TREE(),-18,142);for(let y=402;y<760;y+=52)stamp(TREE(),-18,y);
for(let x=-30;x<680;x+=50)stamp(TREE(),x+25,742);
const RR=mk(640,720);RR.g.drawImage(bgp.c,0,0);
const W=mk(2560,720);W.g.drawImage(L.c,0,0);W.g.drawImage(T.c,640,0);W.g.drawImage(RR.c,1920,0);
return W.c.toDataURL()})()`));
fs.writeFileSync(process.argv[3],Buffer.from(u.split(',')[1],'base64'));console.log(errs);await b.close()})();
