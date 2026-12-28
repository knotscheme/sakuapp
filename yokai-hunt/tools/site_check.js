// 攻略サイトの試験：後ろに何も付けないアドレスで開き、押せる物を全部押す。  node tools/site_check.js https://…/ または file://…/index.html
const { chromium } = require('playwright');
async function run() {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const er = [];
  p.on('pageerror', e => er.push(e.message));
  await p.goto(process.argv[2]);
  await p.waitForTimeout(500);
  console.log('討伐の残り日数', await p.textContent('#raidday'));
  await p.tap('header a[href="#menu"]');
  await p.fill('#q', '牛鬼');
  await p.waitForTimeout(150);
  console.log('検索の結果', await p.locator('#hit li').count());
  await p.fill('#q', '');
  await p.tap('#x', { timeout: 2000 });
  await p.waitForTimeout(150);
  console.log('閉じるで元へ戻る', await p.isVisible('#top'));
  let ans = 0, fold = 0, bad = 0;
  const ids = await p.locator('article').evaluateAll(l => l.map(x => x.id));
  for (const i of ids) {
    await p.goto(process.argv[2] + '#' + i);
    await p.waitForTimeout(30);
    if (!await p.isVisible('#' + i)) { bad++; console.log('開かない', i); }
    for (const e of await p.locator('#' + i + ' .ans').all()) {
      await e.tap();
      ans++;
      if (!await e.evaluate(x => x.lastElementChild.offsetWidth > 0 && x.firstElementChild.offsetWidth === 0)) { bad++; console.log('答えが出ない', i); }
    }
    for (const e of await p.locator('#' + i + ' summary').all()) {
      await e.tap();
      fold++;
      if (!await e.evaluate(x => x.parentElement.open)) { bad++; console.log('折りたたみが開かない', i); }
    }
  }
  console.log('頁', ids.length, '答え', ans, '折りたたみ', fold, '不具合', bad, 'エラー', er);
  await b.close();
}
run().catch(e => { console.log('止まった：', e.message.split('\n')[0]); process.exit(1); });
