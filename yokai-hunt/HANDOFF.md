# 引き継ぎ：禍狩 -MAGAGARI-（yokai-hunt/）

別のアカウントの Claude がこの続きを作るための文書。ここと **`LEARNED.md`（好み・失敗・コツの全部）**、`GDD.md` `STORY.md` `STAGES.md` `CAST.md` `art_prompts.md` を読めば再開できる。
作業の枝は `claude/relaxed-einstein-siyabu`。一区切りごとに保存（commit と push）する。

## はじめに読む：引き継いだら、この順で（2026-12-28 13:20 日本時間、最終）
0. 新しいアカウントで利用者がする事：Claude に GitHub（knotscheme/sakuapp）をつなぐ → 下の接続先と鍵を入れた環境を作る → その環境で会話を始め、「枝 claude/relaxed-einstein-siyabu の yokai-hunt/HANDOFF.md と LEARNED.md を最初から最後まで読んで、続きを進めて」と送る。前のアカウントの定時の確認（公開の番）は、切り替える時に前の側で止める。
1. 環境：許可する接続先は apis.roblox.com、wikiwiki.jp、api.wikiwiki.jp、www.virvoxproject.com、virvoxproject.com、zunko.jp、mocap.cs.cmu.edu（最後の一つは、人の動きの元データを取り直す時だけ）。apis.roblox.com の鍵（x-api-key）と、環境変数 WIKIWIKI_API_KEY_ID / WIKIWIKI_SECRET は、利用者が環境の設定に入れ直す（チャットに書かせない）。
2. 道具は、下の「5. 道具のそろえ方」。
3. **アップロードと公開は、利用者が「解除できた」と言うまで一切しない**（期間が延びた。古い「12/29 4:30」は無効。自分から時刻で動かない）。言われたら `curl -s -H 'x-api-key: x' https://apis.roblox.com/assets/v1/assets/113194937046298` が普通に返る事を一度だけ見る。返らなければ何も送らず、利用者に伝える。別の Roblox アカウントで代わりに上げない。
   - 解除されたら、**新しい物を送る前に**、六章の手の古い絵 3 つを Open Cloud で archive する：139675409426461・98025288928255・92889452257183（`hada6_color/normal/rough` の最初の版。色だけでなく rough にも体の形が写っていた）。手元の `art/rbx/hada6_*` は無地に直してある。
   - 送る前の `look` では、色の絵だけでなく **normal・rough・glow も**目で見る。体・顔の展開図の形が分かる物は送らない。最初の日は少しだけ送り、審査が通ってから次へ。
4. 公開する物（全部できていて未公開）：六章、刀 無縁・白障・紅蓮、着せ替え 裏衣・紅蓮、紅蓮のバフ、井戸、回避とダッシュ、自動撮影、章の終わりの映像のつなぎ、ゲーム内の地図。`look` で全部の絵を目で見る → `rbx_slow.py` で一つずつ送る → `up.sh`（字の焼き付けも） → 審査 → 公開 → 実機 `ch=6` → 保存 → 報告。送っていない物の一覧は `rbx_upload.py look` が出す（手で数えない）。そのあと、紅蓮のゲームパス（999 Robux）を作り、番号を `Outfit` の `pass` に入れる。
5. **wiki は 2026-12-28 に七章まで書いた**（利用者の希望：ネタバレしてよいので細かく書き、wiki を元に作る）。詳しくは「攻略wiki」の所。六章を公開したら、頁と一覧の「次の更新で」の断りを外す（六章の頁の上、FrontPage、`tests/wiki.luau` の 3 つの一覧と CH[6]）。
6. **いまの所**：紅蓮は、衣装・刀・鬼の腕・バフの印まで全部できた。井戸は組み込み済み（下の「井戸」）。**お供（豆狸・猫又）と日替わりの依頼板もできた（未公開。下の「お供」「依頼板」）**。利用者は「勝手に進めて公開して」と言っている（確認を待たずに、作る → 検査 → 公開 → 短く報告）。
7. 前のアカウントの定時の確認は消した（二重に公開しないため）。公開するのは新しい側だけ。**覚え書き（メモリ）はアカウントごとの物で、引き継がれない。** 決まりはこの文書の 0・0-2 と `LEARNED.md` にある。

8. **アカウントごとの物で、新しい側から開けない物**：動画を受け取るページ「場面の切り出し」（元は `tools/clip_page.html`。アーティファクトとして出し直し、データベースとファイル置き場の機能を付ける。集まりの名は `batches`、写真は資産として届く）と、wiki の貼り付け用のページ。出し直した URL を利用者に渡す。wiki 用の別の会話（鍵の試し）も使えないので、鍵が入った環境なら `tools/wiki_post.py` を直に使う。
9. 解除コードは二つある（全部の着せ替え用と、開発者用）。利用者が控えを持っている。忘れた時は、新しいコードを作って `rbx/src/server/Codes.luau` にハッシュだけを足し、チャットで伝える。

## 0. 決まりごと（ユーザーが決めた。必ず守る）
- **返事はいつも日本語。** 設定の操作を頼む時は、必ず直接の URL も付ける。
- モデリングは全部 Claude。画像はユーザーが Gemini で作る。**人物・生き物を Claude が勝手に作らない。** まずプロンプトを渡し、画像を待つ。
- プロンプトはチャットに、分けずに一つのコード枠で。一度に 6 個まで。どの画像を一緒に投げるかも書く。
- 「イラストを忠実に再現してね」。正面は正面、横は横、斜めは斜めの設計図と並べて比べてから見せる。NPC のように雑に作らない。
- 順番に作り、一つできるたびに検査→公開→保存→短く報告（許可を待たなくてよい、と言われている）。
- 予定にない要素を足す時は、先に提案。盗み合う仕組みは入れない。
- **体の肌が写った画像は、展開図でも絶対にアップロードしない。** 送る前に必ず全部を目で見る（下の `look`）。血・内臓・動物の死骸に見える絵もだめ。1 枚ずつ送り、審査を確かめる。
- リポジトリは `/home/user/sakuapp` にある前提の道具が多い。場所が違う時は `grep -rl /home/user/sakuapp tools` で直す。
- 解除コードは repo に書かない（repo は公開。`rbx/src/server/Codes.luau` にはハッシュだけ）。Roblox の鍵は触らない・聞かない。
- ドラマの曲や録音は使わない（嘆きの声は自作の `tools/wail.py`）。外から取る物は、データだけを、中を見てから使う。
- 使用量を抑える。サブエージェントは使わない。

## 0-2. 世界観と品質の物差し（ここがずれると、別のゲームになる）
作る前に必ず読む。見せる前に、下の「だめだった物」に当てはまらないかを一つずつ確かめる。
**世界観**：霧の中の日本。サイレントヒルのような静かな不安と、大人が読める悲しい話。妖怪は元は人や思いで、倒すのではなく名を取り戻して送る。灯り（琥珀）と霧（青灰）と墨が基調。派手な色は技と灯りだけ。流血・内臓は無し。
**見た目の目標**：PS3 の頃の作品に、できるだけ近く。
- 引き継いだら最初に、これを開いて目を合わせる：`art/raw/look_*.jpg`（完成画）、`hero_*`、各妖怪の設計図、`wiki/img/`、`art/rbx/ui/hero_*.png`（いまの主人公の出来）。**いまの出来が下限。これより粗い物は出さない。**
- 人・妖怪・道具は、墨の線がある塗りの設計図から起こす。背景・読み込み画面・質感の素材は、写真のような絵。水彩・アニメ顔・写真そのままの人は不採用だった。
- 設計図と、同じ向き同士で並べて見る（横は横、斜め 36°は斜め、背は背）。違いを自分で書き出し、直してから見せる。前に作った物を曲げて寄せず、設計図から作る。
**だめだった物と、その直し方**
| 言われた事 | 守る事 |
|---|---|
| 粘土みたい、テクスチャがちゃっちい | 布の織り・縫い目・汚れ・しわの影を入れる。てからせない |
| 関節がグニャグニャ、手がグニャ、手が貫通 | 動かした姿で膝・脇・股・手首・指を寄りで見る。刀は両手で本当に握る |
| 人間の動きをしていない、スーッと滑る | 動きは人の実測から。敵も足を運ぶ。顎だけ動かさず全身で吠える |
| 攻撃が軽い、でも遅いのもだめ | 重みは溜め・止め・音・揺れで出す。待ち時間は足さない。振りを途中で止めない |
| 刀が地味、同じような形、色違い、獅子の頭の付いた刀は「超ダサい」 | 本物の刀の比率のまま、見せ場を一つ。刀ごとに形・技・奥義・無双を変える |
| 奥義がチープ、ただ跳ねているだけ | それ相当の衝撃と爽快感。幻想的に。ただし敵の合図は隠さない |
| ボスが小さい／大きすぎる | 大きく。獅子 18 m、機神 8 m が上限の目安 |
| 顔や輪郭が違う、かつら、穴や隙間 | 横顔・顎・首・耳・生え際まで合わせる |
| 画面がチープ、字が重なる、邪魔 | 和紙・墨・木の質感。電話の画面で重なりを見る |
| 勝手に質の低いキャラを増やす | 人物・生き物は、必ずユーザーの絵から |
| 村が暗い | 村だけは灯りと人の気配で温かく。狩り場は霧で暗く |

## 1. ゲームの場所
- universe **10790665378** / place **119962593460690**（非公開）。遊ぶ：https://www.roblox.com/games/119962593460690
- 設定：https://create.roblox.com/dashboard/creations/experiences/10790665378/overview
- コミュニティ：https://www.roblox.com/share/g/341221787（ID 341221787）。参加して開発者に話すと刀「結灯」。
- 九尾のゲームパス 2134094953（999 Robux）：https://create.roblox.com/dashboard/creations/experiences/10790665378/monetization/passes
- Open Cloud は `apis.roblox.com`。鍵（ヘッダー `x-api-key`）はクラウド環境の「Network secrets」に入れる物で、アカウントごとに入れ直しが要る。

## 2. いまの状態
**公開中 = v91**：一〜五章、祭り場、正月の討伐（大獅子、12/27〜1/11、一章クリア後）、着せ替え（九尾・初春の獅子・開発者）、刀 18 本、開発者の家と NPC、15 分に一度品をくれる女の子。

**できていて未公開**：上の「はじめに読む」の 4 の全部。模擬戦は誤り 0。実機ではどれも未確認。

**六章の刀（できた）**「無縁（むえん）」「白障（しらさわり・仮の名）」
- [x] モデル（`tools/swords.py` の `#MUEN<`〜`#MUEN>`。元は `tools/dogu/six7/m.py`、直してから走らせると差し替わる）
- [x] 無縁の Blade を 19600 面に減らした
- [x] 技の絵 `tools/shiro_fx.py`（fx_sl_muen / fx_sl_shirasawari / fx_shoji / fx_te）と、地から生える肋骨 `tools/abara.py`（art/rbx/abara.glb）
- [x] 動き・技・奥義・無双・音・検査への組み込み（client/Abara.luau、client/Shoji.luau。技の絵の確認は `bash tools/dogu/fxs.sh 名=N:刀番号:はじめ:間隔:枚数`）
- [ ] 送信、公開（装備画面用の絵は作った）
- 回避（六章と一緒に公開）：短押し＝避ける（息を 2 割使う。息切れ中は避けられない）、長押し＝避けずに駆ける。立ち止まっている時と斬っている途中は、押した瞬間に避ける
- 六章クリアの着せ替えセット（ユーザーの希望）：案「裏衣（うらごろも・仮）」＋刀 白障。完成画は art/raw/look_uragoromo.jpg（ユーザー作の二枚目。一枚目 _v1 は「地味」で不採用）。背後に障子 6 枚が浮かび影の腕が伸びる。三面図 uragoromo_sheet・上半身 uragoromo_upper・部品 uragoromo_parts も揃った。いま製作中（右腕は全部の図で黒。上半身図の三体目の肌色は描き間違い）。鞘は刀の設計図のほうに合わせる

技の案（ユーザー了承ずみは白障のみ。無縁は Claude の案）
- **白障**：斬った所に障子の格子が浮かび、手の影が一つずつ増える／溜め斬り＝影の数だけ、手が障子を突き破って伸び追い打ち／奥義＝四方の障子が閉まって敵を囲み、明かりが消え、灯った瞬間に一太刀で障子ごと斬り開く／無双＝周りに障子が立ち並び、太刀に合わせて影の手が一緒に打つ
- **無縁**：斬った所に鬼火が残る／溜め斬り＝地から肋骨が生えて敵を閉じ込め、噛み砕く／奥義＝斬るたびに肋骨が増えて囲み、止めで巨大ながしゃどくろが叩き潰す／無双＝がしゃどくろが横に並んで打つ
- 二つともバフは 3 つまで（五章からの刀の決まり）。設計図と部品図が違う時は**設計図が正しい**。

### 自動撮影（wiki・宣伝の画像用）
- `client/Photo.luau`。管理者だけ、設定の「視点と音」で入り切り（保存項目 `shot`）。見せ場と二十秒ごとに撮り、狩りの終わりに端末のアルバムへ保存する窓を出す。未公開・実機では未確認。

### 攻略wiki（wikiwiki.jp）
- 原稿は `wiki/*.txt`（1〜5章と一覧。13ページ）。一覧4ページは `rbx/tests/wiki.luau` がゲームの数字から書き出す（`LAST` が載せる章の上限）。
- wikiの開設と貼り付けは利用者が行う。サイト本体は、この環境からの接続を断る。開設済み（https://wikiwiki.jp/magagari/ ）。本文は貼り付け済み。画像も入れ終えた（9ページ）。画像は `tools/wiki_img.py` → `wiki/img/`（9枚）を、利用者がwikiへ添付する。この置き場のURLをwikiに書かない。
- 更新は `python3 tools/wiki_post.py`（違いを見る）→ `--write`。鍵は環境変数 `WIKIWIKI_API_KEY_ID` `WIKIWIKI_SECRET`（利用者が環境の設定で入れ、新しい会話から効く）。本物のAPIで、つながる事と読む事は確認済み（MenuBar の書き込みも成功）。画像の添付は `--img ページ名 画像`（模擬でだけ確認）。見出しの印 `[#…]` と波線の字の違いは数えず、印は書き込む時も残す。
- 2026-12-28 の更新：一〜五章に「物語（ネタバレ）」を足し、六章・七章（制作中）・登場人物・手紙一覧の頁を新しく作り、絵図とプレイ画像も API で添付した。登場人物と手紙一覧も `tests/wiki.luau` がゲームの文から書き出す（手で直さず、`Tale`・`Letters` を直す）。
- **七章は `wiki/第七章　覚えていた村.txt` を道筋の元にして作る。** 作る途中で変えたら、同じ時に頁も直す。舞台ができたら「予定」「制作中」を外し、`tests/wiki.luau` の LAST・FOES・CH に七章を足す。
- **八章から先は wiki に書かない**（消しても履歴に残り、結末まで読まれる）。細かい攻略の形は `STAGES.md` に書き、章を作り始める時に頁を作る。
- プレイ動画・スクショは、利用者が「場面の切り出し」のページ（元は `tools/clip_page.html`。非公開のアーティファクト）から送る。端末の中で写真に切り出し、写真だけが届く。`db_list batches` → 一覧の絵 `sheet` を `read_asset` で見る → 要る番号の `shots[].id` だけ読む。他の人の名前・アイコン・時計は消してから載せる。載せる前に、どの絵をどこに置くかを見せる。

## 3. これからの順番
1. 紅蓮・井戸・お供 2 匹・依頼板：できた（未公開）
2. 止められた期間が明けたら：六章＋刀＋裏衣＋紅蓮のアップロード → `up.sh` → 審査の確認 → 公開 → 実機検査 `ch=6` → 保存 → 報告（上の 3・4）
3. お供 4 匹（豆狸 1 章・猫又 3 章・提灯の子 9 章〔絵が要る〕・シロ 12 章。物語で仲間になる。すでに終えた人にも渡す。設計図は art/raw の mamedanuki_sheet・nekomata_sheet・shiro_sheet、思い出の品を渡すとなつく・飾りが増える・短い昔の場面が出る案は CAST.md の 3-2）→ 日替わりの依頼板
4. 自分の部屋は**先に提案**。龍神・月蝕の追加画像、七章以降の画像は**プロンプトから**
5. ついで：機神のすね当てと手を設計図へ寄せる／九尾の登場・勝ちポーズ・里での立ち姿・名札の飾り／鯉口を切って抜く寄りの映像
6. あとの予定（約束ずみで、まだ作っていない）：素材集めの協力の狩り（里の門から、物語とは別に行く）、序章、七〜十二章、外国語への対応、ナナシ以外の人の編と主人公、催しごとの討伐（一つの催しに一体、専用の素材と服と刀）
7. 公開前に：音声の利用条件とクレジット、ジャンル、最大人数（約 20）、年齢の設定

残っている検査：六章の UI 絵（手燭・結末）、`tools/test_mob.py` の六章分、3・4・20 章の模擬戦、刀を足した後の村の通し、`$S/cross.py`（関節：新しい刀・走り・跳び）。実機でまだ見ていない：轍・八握・結灯の技、女の子。

ユーザーに聞いたまま返事の無い事：没になった刀の案 3 つ（霧渡り・黒鉄・白無垢）を章クリアの無料の褒美にするか／出立画面のボスを最初から見せるか。

## 4. 新しい刀を足す時に直す所
見本は `tools/dogu/e_wy.py`（轍・八握を足した時の全部の差分）。
`shared/Config`（ougi.of / arts / musou.of / 太刀の表）・`shared/Buff`・`shared/Forge`（swords と swordOrder）・`client/Sounds`・`client/Styles`（St.<id> と筆の角の表）・`client/Spirit`（KIND / GIANT）・`client/Grand`（BOOM / start）・`client/Swing`（plant / scatter / VOICE）・`client/Trial`（WITH / BUD / COUNT）・`server/Main.server` の BUD・`server/World`（岩の爪のような部品）・`tools/styles.py`（CUT / guard / chain / SEAT。そのあと動きを書き出す）・`shared/Ruby` の読み・`tests/sim.luau` の刀の並び 2 か所・`tests/run.luau` のバフ 3 つの許し・装備の絵。
刀の番号：1 mumei 2 shiranagashi 3 uemura 4 honeshigure 5 tsujikaze 6 yakusoku 7 nureba 8 yamaoroshi 9 mizukagami 10 yonaki 11 hataori 12 yatsuka 13 hyoka 14 wadachi 15 shirasawari 16 muen 17 yuibi 18 kyubi 19 guren 20 hatsuhi 21 pc。

## 5. 道具のそろえ方
`tools/dogu/` に、作業場所（スクラッチ、以下 `$S`）の道具と動きの元データを入れてある。
```
export S=<自分のスクラッチの絶対パス>
cd yokai-hunt && S=$S nohup bash tools/dogu/setup.sh > $S/setup.log 2>&1 &     # 写すだけなら最後に files
```
毎回の初め：`export S=…; export WORK=$S OMP_NUM_THREADS=2 PYTHONPATH=$S:tools`。
- `$S/msg.sh "文"` は commit と push を**すぐ**行う（末尾の署名は自分の物に直す）。試しに走らせない。
- 声：`docker run -d --name vv voicevox/voicevox_engine:cpu-latest` を立て、`VV=http://<その IP>:50021 $S/venv/bin/python tools/voice.py 名…`
- 主人公の衣装・人物の途中のファイル（`*_parts` `*_rig`）は `tools/dogu/data/` にあり、`setup.sh` が戻す。妖怪の途中のファイルは大きいので入れていない。`$S/venv/bin/python tools/sheet_masks.py <名>`（設計図から型を取る）→ `S=$S SH=1 bash $S/r5.sh <名>` で作り直せる。
- 2026-12-28 に、保存ずみの中身だけの空の場所で予行演習した：単体の検査 不合格 0、六章の模擬戦 誤り 0、裏衣の絵が元と全く同じ、妖怪（形代）の形も作り直せた。試していない物：rojo・lune・selene・venv を一から入れる所（同じ版を `setup.sh` に書いてある）。
- 道具箱には使い終わった一度きりの物も混ざっている。`$S/six6/a.py`〜`j.py` と `e_*.py` は**もう当ててあるので走らせない**。

## 6. よく使う手順
| する事 | 命令 |
|---|---|
| 刀のモデル | `$S/venv/bin/python tools/swords.py <名>`、寸法表は `… swords.py table`、見本は `bash $S/swz.sh <名>` → `$S/z.jpg` |
| 主人公の動き | `bash $S/hzp.sh <頭文字>` → `MOTION=$S/hero_all.pkl $S/venv/bin/python tools/export_motion.py hero [動き]` |
| 妖怪・人 | `S=$S bash $S/r5.sh <名>` → `tools/rbx_mob.py <名>` → `python3 tools/rbx_bones.py` |
| 単体の検査 | `cd rbx && $S/lune/bin/lune run tests/run.luau`、`$S/selene/bin/selene src` |
| 模擬戦 | `STUB=1 CH=6 HUMAN=1 [FROM=last] [BLADE=番号] $S/lune/bin/lune run tests/sim.luau 0 <秒> 1 x touch`（村は `1 30 1 village touch won`） |
| 画面の絵 | `[CH=n] [SEC=9] bash $S/shots.sh 名=UI:N:BLADE` → `$S/h/ui_名.png` |
| ふりがな | `LUNE=$S/lune/bin/lune $S/venv/bin/python tools/rbx_ruby.py all \| tail -1`（読みの無い所 0） |
| **送る前** | `$S/venv/bin/python tools/rbx_upload.py look $S/look.jpg` → 絵を必ず目で見る |
| 一つずつ送る | `python3 tools/rbx_slow.py ui/x.png …` |
| 字の焼き付けと残り全部 | `S=$S bash $S/up.sh`（裏で。終わると `$S/r/up.log` に done） |
| 公開 | `ROJO=$S/rojo/bin/rojo bash tools/rbx_publish.sh 10790665378 119962593460690` |
| 実機の検査 | 公開の直後に `python3 tools/rbx_live.py 10790665378 119962593460690 skip ch=6 > $S/lv.log`（「誤り 0」で合格） |

注意：1 部品 19900 面未満／骨の影響 4 本まで／裏の面は見えない／1 m = 3.2 スタッド、作る時の (x, 奥行 y, 高さ z) → `Vector3.new(-x, z, y)*3.2`／`Main.client` は local が 200 個まで／スクリプトは 1,048,576 字まで／Beam の絵は縦が長さ、上が Attachment0／模擬戦のあと `git checkout -q rbx/new`／見本の撮影で変わった stage20・arena・village の glb は `git checkout` で戻す／出来事の名前（RemoteEvent の合図）は全章で重ねない／新しい漢字は焼き付けてから公開。

## 7. 決まっている中身
- 主人公ナナシは顔を白布で隠し、**顔は絶対に見せない**。歩く時は納刀。戦い以外の場面で刀を抜かない。全 12 章＋序章。一章ごとに、次が気になる引きを入れる。
- 着せ替え＝見た目だけ。付いてくる刀は普通の武器で、強化もできる（開発者だけは常にノートパソコン）。課金は Robux で直接、ガチャ無し。派手で、効果付き。持っていないキャラの服は買えない。
- 奥義で 30 秒のバフ（仲間全員）。四章までの刀は 2 つ、以降・課金・催しは 3 つまで。課金の刀の印は専用の絵、効き目も一段高い。
- 刀は一本ごとに形も技も奥義も無双も変える（色違いはだめ）。見せ場は一つ、本物の刀の比率、重い塗り。
- ボスはモンスターハンターのように大きく。ただし大獅子は 18 m、機神は 8 m（それより大きいのは「デカすぎ」）。
- 妖怪は今の不気味な動きのまま。人は体の雛形（`tools/body_base.py`）で作る。関節をグニャつかせない。穴や抜けを作らない。髪をかつらに見せない。
- 妖怪は青い炎で消える。地面をテカらせない。敵は早く出しすぎない。読み物に絡む敵は、閉じてから出す。ボタンのふりがなは要らない。
- 正月の討伐の服と刀「初日」：金歯 40・唐草 60・初日の欠片 20 ＋ 刀「約束」と「氷華」を +5。
- 難しさの名は 並／鬼／地獄。世界中で遊べるようにするのが最後の目標。

## 章の終わりの映像（After.luau）に足した「つなぎ」：未公開
- 1・3・4・5章の最後に、次の舞台への一言と物を足した（中身は STAGES.md「次の舞台へ引っ張る物」）。新しい絵は ui/bg_sato.jpg（tools/rbx_sato_bg.py）で、まだ上げていない。
- 模擬の通し再生は誤り 0。三章の鈴と絹糸（立体）の見た目は、実機でまだ見ていない。
- 途中の一枚を撮る：STOP=秒 STUB=1 shots.sh 名=film:章+1:0

## ゲーム内の地図：できた（未公開。公開前に絵を上げる）
- 決まりごと shared/Chart.luau、升目と名 shared/ChartData.luau（tools/wiki_map.py game が書き出す）、画面 client/Chart.luau、記録 server/Save.luau の walk と map（章ごと 16 進。人ごと）。0.4 秒ごとにサーバーが場所を見て晴らす。章を終えると全部晴れる。
- 上げる絵：ui/chart_<章>_<段>.png、chart_set.png、chart_paper.jpg、bg_sato.jpg。字「図」などの焼き直し（up.sh）も要る。
- 右上の「里へ帰る」は「地図」に替わり、里へ帰るは地図の右下。鍵盤は M と、今まで通り H。獅子の討伐には地図が無く、里へ帰るの札のまま。
- 見る：STUB=1 shots.sh 名=chart:章:進み具合(0〜9、x は終えた後)。STUB=1 は、まだ上げていない ui の絵も手元の絵で写す。
- まだ：実機の重さ（モヤの絵は一章ぶんで 300〜500 枚、動かすのは二つの枠だけ）。
- 攻略wiki用の絵図は wiki/img/map_ch1〜6.jpg（6 は六章の公開後）。頁の「進み方」の上に置く。灯ノ里の絵図はまだ。
- 地形を変えた時：`cd rbx && lune run tests/maps.luau <maps.json>` → `python3 tools/wiki_map.py <maps.json> <shippori-mincho 700 の font> game`（wiki 用は game の代わりに章の番号）。
- wiki への絵図とプレイ画像の添付は、利用者に貼り付け文を渡した所。結果はまだ聞いていない。

## 裏衣（うらごろも・仮）の作り方
- 見本：art/raw/look_uragoromo.jpg（完成画）、uragoromo_sheet（正面・左斜め・背）、uragoromo_upper（正面・右斜め・左斜め・背）、uragoromo_parts。三面図の真ん中は横ではなく斜め。右腕は全部の図で、琥珀のひびが入った黒。
- 形：裂けた袖の黒い羽織（右の二の腕に生成りの裏地）、腰から下は 8 枚ほどの長い裂け布で裏が灯る障子、墨の飛んだ生成りの着物と長い前垂れ、濃い灰の半襟、黒い帯と臙脂の組紐（輪・房・真鍮の鈴は左腰）、背で交わり左肩で結ぶ臙脂のたすき、左肩に壊れた障子の五枚重ね、右の前腕と手は黒、左の前腕は黒い巻き布、膝で絞る炭色の袴、黒い脛巻きと足袋、草履、裾の裂けた白い面布と白い紐。
- 手順：nanashi_shape の着物を元に `uragoromo_shape.py` → `_make.py` → `_rig.py`（空 0）→ `hero_export.py` → `rbx_bones.py` → `kit_shot.py`。shogatsu_* の六本が見本。shogatsu の名が出る所（shared の Raid・Dangles・Assets・Forge・Outfit、server/World、client/Aura、tools の dangle・hero_export・kit_shot・rbx_bones）に足す。
- 背の障子 6 枚と影の腕は client/Shoji.luau を使い回す。普段は半透明、斬撃と奥義で強く光り、カメラと主人公の間に来たら消える。影の腕は必ず障子から出す。
- 六章を終えた人に無料（すでに終えた人にも）。見た目だけ。刀 白障も渡す。art/base/skin.png（肌だけの絵）は絶対に上げない。


## 紅蓮（ぐれん。課金の着せ替え、id は guren）：できた（未公開）
- 見本：art/raw の look_guren（完成画）、guren_front、guren_sideback、guren_head、guren_parts、guren_sheet。刀は guren_sword・guren_sword_parts、奥義の鬼の腕は oniude_look・oniude_parts・oniude_sheet（刀：柄頭と鞘の先に鬼の爪、鍔に角二本、刃文が溶岩、鞘は割れた岩肌に荒縄。腕：指を開いた黒い岩の手に溶岩のひび、籠手に鬼の面と注連縄、根元は岩を割って生える。腕の絵の籠手の面は角が下向きに描かれているが、角を上にする）。guren_head の横顔の無精ひげは描かない。籠手の鬼の顔は角が上、目貫は鬼の爪。
- **済んだ**：肩の鬼の面 `tools/guren_mask.py`、形 `guren_shape.py`、絵 `guren_make.py`、重み `guren_rig.py`、揺れ（dangle.py の GUREN）、書き出し art/rbx/guren.glb（133,494 面）、姿絵 19 枚、Outfit・World・Aura・検査への組み込み。模擬戦は着た状態で誤り 0。
- **光る所**：`guren_glow.png` と `guren_extra_glow.png` を SurfaceAppearance の EmissiveMaskContent に載せる（rbx_upload.py が書く。強さは client/Guren.luau が脈打たせる）。実機では未確認。光らない時は、目を別の Neon の部品にする。
- **効果** client/Guren.luau：燃える足跡（fx_ato）、角と肩の火の粉、刃の炎と、避けた時の炎の輪（fx_honoo。絵は `tools/honoo_fx.py`）。炎の輪は 22 枚を重ねた続いた火の壁（出来上がり。模擬戦で誤り 0、実機は未確認）。
- **刀 紅蓮の刀（id guren、一覧の 19 番）：できた**（未公開）。モデル `tools/swords.py guren`、通常の太刀＝溶岩の弧（fx_sl_guren）と連なる炎・残る溶けた傷（fx_kizu）、締め＝地割れ（fx_hibi）、溜め斬り＝火柱と鬼の爪（fx_tsume）。client/Homura.luau（割れ目・傷・爪）と Guren.luau（炎）。
- **鬼の腕：できた**（未公開）。`tools/oniude.py`（shape → bake → motion → glb。film で動きを見る）。形は手＋前腕（M_Body、絵 oniude）と籠手・縄・岩（M_Extra、絵 oniude_extra）。client/Ude.luau が動かす：無双「焦熱」＝二本が払い・つかみ、締めは大きな一本が叩き潰す（当たりは太刀の 0.38 秒後。HIT の表が動きの当たり時刻。視点の手前には立たない）。奥義「業火の拳」＝斬るたびに地割れが増え、8 m の腕が開いて握って落ちる（Grand の BOOM.guren → Ude.boom）。
- 見る：`bash $S/gfs.sh 名=5:19:1.6:0.14:16`（無双。番号は 1 通し 2 太刀 3 溜め 4 奥義 5 無双）。腕は本物の絵で描かれる。
- **バフ：できた**（未公開）。鬼の剛腕（攻 +30%）・鬼の胸当て（守 35%）・炎の追い打ち（当てた後に炎がもう一度、`flare`）。印は art/raw/buff_guren.jpg → `tools/rbx_buff.py`。模擬戦（`BLADE=guren`、名前で渡す。番号だと差し替わらない）で、奥義と 3 つのバフが働いて誤り 0。
- **まだ**：公開後にゲームパス 999 Robux を作り、番号を Outfit の pass に入れる（それまで「支度中」と出る）／アップロードと、実機での見え方の確認。
- 見る道具：`$S/venv/bin/python $S/grc.py`（設計図と並べる → grc_all / all2 / up / lo）、`$S/grm.py 名.jpg run:.25:30 …`（動かす。出力は $S の中）、`$S/ring.py`（炎の輪と足跡）、`$S/skl.py`（送る絵の肌の所）。
- **肌の絵の安全策**：衣装の書き出し（hero_export.py の FACE）で、布に隠れる黒い顔を別の場所へ移し、首・胸元・腕の肌は無地の四角にする。新しい衣装でも FACE に場所を足し、`skl.py` で見る。

## 井戸（いど）：組み込み済み（未公開）
- 決まりごと shared/Ido.luau（15 の品、日本の零時で日が変わる）、画面 client/Ido.luau、記録 server/Save.luau の `Save.ido`、受け口 server/Village.luau の `ido`。無料・一日一回、同じ品は二度出ない。15 そろった後は玉鋼 5。章を終えると、誰の品か分かる。
- 絵：art/raw/ui_items7.jpg → `tools/rbx_items2.py` → ui/items8.png（まだ送っていない）。画面を見る：`STUB=1 bash $S/shots.sh 名=ido:0:1`（0 汲む前 1 上がった所 2 集めた棚）。
- 検査：村の模擬に 5 項目。単体の検査・読み・字の焼き付けは済み。村の模擬（ONLY=1）も エラー 0 だめ 0。画面の絵も目で確認ずみ。

## お供（豆狸・猫又）：組み込み済み（未公開）
- 仲間になる場面：里に帰ると待っている（豆狸は門のそばで握り飯の包み、猫又は六郎太の家の前の二つ目の茶わん）。短く、飛ばせる。もう章を終えた人にも、次に里へ入った時に出る。決まりは shared/Otomo.luau、画面と動きは client/Otomo.luau、記録は Save の `tomo`。
- 作る順：`tools/otomo.py`（形）→ `mob_rig.py`（減面・絵）→ `otomo_rig.py`（骨・動き）→ `rbx_mob.py`（glb）。思い出の品の飾りは `otomo_kazari.py`（渡した品だけ見える。1 匹に 4 つ）、一覧の顔は `otomo_face.py`（ui/otomo.png）、動きの動画は `otomo_movie.py`。
- 検査：`TOMO=1 STUB=1 … village touch new`（場面から品渡しまで）、`UI=tomo`、狩りは `PAL=mamedanuki|nekomata`（`HURT=1` で握り飯の回復も出る）。
- 上げる物：ui/otomo.png、kazari_*、2 匹の glb と質感。残りの 2 匹：提灯の子は絵が要る、シロは 12 章。

## 依頼板：組み込み済み（未公開）
- 高札を「依頼板を見る」に変えた（前の寄合の知らせは、板の中のボタンで読む）。毎日三枚：小さい妖怪・大きい妖怪・腕前。日付から決まり、皆同じ。**終えた章の物だけ**出る（日の途中で章を終えても、その日は貼り替わらない）。日本の零時で替わる。三つ納めると玉鋼 5。盗み合いは無く、その場にいた全員に数が入る。
- 決まりと文は shared/Irai.luau、画面と狩りの途中の知らせは client/Irai.luau。記録は Save の `board` `claim`：朝の祓った数を控えて（`use.irai`）、今の数から引く。だからサーバーを移っても合う。腕前の数は `kills` の `#parry` `#clean` `#ougi`（頼まれている日だけ書く。図鑑の数には出さない）。
- 検査：`tests/run.luau`（七通りの進み具合 × 121 日で、続けて同じ物が出ない・行けない章が出ない）、村の模擬 `village touch won` に 14 項目、画面は `STUB=1 bash $S/shots.sh 名=irai:1:5`（0 朝 1 途中 2 全部済み。三つ目は日のずれ、3 は狩りの途中の知らせ）。
- 狩りの途中の数えと知らせは `IRAI=datara CH=2 STUB=1`（依頼を決め打ち）。狩りの模擬で「✗ 指 …」が一つ出る事があるが、依頼板・お供より前の版でも同じ（模擬の時刻の違い）。原因は未調査。
- 見た目（作り直し済み。2026-12-28 に利用者が「これで決まり」）：もらった板と紙の絵（art/raw/irai_board・irai_paper）に、図鑑の絵から起こした墨絵、朱の印。`FONTS=… python tools/rbx_irai.py` が全部作る。妖怪や頼む人を足したら、これを流し、client/Irai.luau の INK・WHO の並びも合わせる（Irai.luau に出る順）。済の印は絵の上、礼のボタンは紙の下。
- 上げる物：字の焼き直し（up.sh）、ui/bg_irai.jpg・irai_kami1〜3・irai_sumi1〜5・irai_in。実機では未確認。

## まだ決まっていない事・次に頼む絵
- 七章の一組目 6 枚（忘れ浜・海坊主・磯撫で・船幽霊・化け蟹・波江）は届いた（`art/raw/*_sheet.jpg`・`key_ch7.jpg`）。**妖怪4体は形・色・骨・動き・書き出しまで完成（検査 不合格 0。2026-12-28 に利用者が「これで決まり」。実機では未確認）**。骨 `tools/ch7_rig.py`、動き `tools/ch7_motion.py`、動画 `tools/ch7_movie.py 名`。海坊主は半分の大きさで作ってあるので、ゲームでは `Puppet.new(who, 2)`。**四体はゲームに組み込み済み**（Config の強さと技・図鑑の文と絵・声 `rbx_sound.py ch7`・津波 `Fx.surge`・潮渦 `Fx.whirl`）。ただし `Config.ch7 = false` の間は、図鑑にも読み込みにも出ない。七章の舞台まで揃ったら true にする。舞台が無い間の模擬戦は、別の章の相手と入れ替える：`CH=6 STUB=1 HUMAN=1 FROM=last TRY=gashadokuro:umibozu`（四体とも誤り 0）。まだの所：Stage.foes / Stage.boss / Irai（依頼）/ rbx_irai の墨絵 / 素材（Forge.items。絵待ち。いまは玉鋼だけ落とす）/ 海坊主が灯台の光の間だけ実体になる仕掛け。次は波江、舞台、謎、灯台の光。作り方：形 `tools/ch7_shape.py`、色 `tools/ch7_paint.py`、設計図と並べて見る `tools/cmp7.py 名前`。注意：化け蟹の背は横の絵に合わせて顔に見えない甲羅、大きいハサミは本人の左だけ／磯撫での尾の針は少し大きく／海坊主は見上げる大きさ、胸の灯籠は灯台の光で少し光る。二組目（灘吉・灯台の中・船の墓場・小道具・素材とお守り）は利用者が作成中で、プロンプトは出さない。龍神・月蝕の追加の図は、そのあと。
- 利用者の返事を待っている事は LEARNED.md の 8。
