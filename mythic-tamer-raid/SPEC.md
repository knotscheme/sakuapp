# ゲーム開発仕様書（SPEC.md）

- **仮タイトル**：『Mythic Tamer Raid（幻獣テイマー・レイド）』
- **プラットフォーム**：Roblox（2D UIメイン ＋ 同一サーバー内の協力マルチプレイ）
- **開発環境**：Claude Code ＋ Rojo ＋ Roblox Studio（Luau）
- **アートスタイル**：**64×64px ドット絵（ピクセルアート）で世界観を統一**
- **版**：v1.3（2026-12-02 2頭身・見下ろし視点・論理解像度640×360に変更。ビジュアル試作 `prototype/index.html` を追加）

> **Claude Code へ**：この文書が唯一の正（Single Source of Truth）。数値は「初期値」であり、すべて `Config/` 配下のマスタデータに置き、ロジックへ直書きしないこと。仕様にない判断が必要な場合は、勝手に決めずに `SPEC.md` の「未決事項」に追記して確認を求めること。

---

## 0. 用語

| 用語 | 意味 |
|---|---|
| テイマー / マイキャラ | プレイヤー本人の2Dアバター |
| モンスター | 手懐けて編成する仲間。敵としても出現 |
| 街（Town） | ログイン直後の拠点画面。7施設を持つ |
| ルーム | ダンジョン挑戦用の待機部屋。1〜4人 |
| ウェーブ | ダンジョン内の戦闘単位。1試合 = 5ウェーブ |
| 手懐け | 戦闘中に餌を投げてモンスターを仲間にする行為 |
| フィーバー | ルーム共有ゲージ100%で発動する20秒の強化状態 |
| ドット / px | 素材上の1ピクセル（画面上ではN倍に拡大表示） |

---

## 1. ゲームコンセプト・基本方針

- **ジャンル**：2D協力型・放置＆半自動バトルRPG（テイマー＆モンスター育成）
- **ターゲット**：老若男女が直感的に遊べる、明るく親しみやすい王道ファンタジー
- **コア体験ループ**
  1. 2Dのマイキャラ（着せ替え・髪型・顔パーツ自由変更）を作成・育成する
  2. 街の施設で準備（装備・餌購入・アップグレード・融合）を整える
  3. 5つのダンジョンでルームを作成／参加し、他プレイヤーと協力して3〜10分の短時間バトルに挑む
  4. 戦闘中に「餌」でモンスターを手懐け、「融合」でさらに強力な幻獣へ進化させる
  5. 街へ戻り、強化して次の難易度へ
- **技術的鉄則**
  - 3D空間・物理演算・地形には依存しない。**全画面・UI・キャラ・バトル演出を `ScreenGui` 配下の 2D（`Frame` / `ImageLabel` / `TextLabel` / `TextButton`）で構築**する。
  - **マスタデータ（設定値）とロジックを完全分離**。モンスター・装備・衣装・ダンジョンはデータ追加だけで増やせること。
  - **サーバー権威**：通貨・経験値・ドロップ・手懐け判定・ダメージ計算はすべてサーバーで行う。クライアントは入力送信と表示のみ。
  - ドット絵は**ぼかさない**：すべての `ImageLabel` に `ResampleMode = Enum.ResamplerMode.Pixelated` を設定する。

---

## 2. アートディレクション：64×64px ドット絵統一規格

> **参考品質**：九城真／深紅城「64×64サイズのドットのメイキング、そしてだらだらと語る」（note, 2024-12-21, https://note.com/nine_castle/n/n235f9d83ccc8 ）。『極夜列車ベアズテール』のキャラチップ（64×64）向けメイキング。本章はこの記事の描き方を基準にする（記事も「唯一の正解ではなく一つの描き方」としている）。

### 2.0 参考記事から採用する原則

| # | 記事の要点 | 本プロジェクトでの採用ルール |
|---|---|---|
| 1 | 64×64は**デフォルメ強め・頭大きめの約3頭身**にすると、縮小しても潰れない | **ユーザー指定により2頭身に変更**（メイプルストーリー程度の頭の大きさ・大きな瞳）。デフォルメを強くする考え方は記事どおり（2.2） |
| 2 | **混合スタイル**：イラストでラフ → 64×64に縮小 → それを下地にドットを打つ。イラストに慣れた人はポーズ・頭身を決めやすい | AI には**ドット絵ではなくフラット塗りのイラスト**を描かせ、縮小して下地にする（10章）。AIが苦手な「ドットのグリッド」を描かせない |
| 3 | 縮小直後の周囲の**「ゴミ」（白っぽいジャギ）を背景色／透過色で塗りつぶして消す** | `pixelize.py` で縁の半端な色・孤立ドットを自動除去 |
| 4 | **線画レイヤーを別に作り**、ラフを見ながら「ここだ」という線をドットで引く | 輪郭線は自動で1px付け、内側の線は手作業で引く（線画レイヤーを分ける） |
| 5 | 色は最初**ベース色1つに対し影1〜2色**に絞り、スポイトで塗りつぶして「引き算」する | 1素材＝**ベース＋影1〜2色（＋必要ならハイライト1色）** |
| 6 | 色が絞れたら**ラフを消し、使わない色をパレットから削除** | 完成素材は**インデックスカラー（パレット付きPNG）** で保存。未使用色ゼロ |
| 7 | パレットの色を変えると画面の色が連動する → 色調整が楽 | 色調整・色違い（Shiny）・属性違いは**パレット差し替え**で行う |
| 8 | 仕上げ：**色味の調整**（例：全体に赤みを足す、陰影を濃く）、**ドット線の整え**、**線の色トレス**、**アンチエイリアスの整え** | 仕上げ工程を4つ固定（10章 手順4）。最後に全素材を並べて色味をそろえる |
| 9 | **線の色トレス**：髪の輪郭を髪色になじむ茶色にすると、線の主張が抑えられてやわらかい印象になる | 輪郭線は**純黒禁止**。隣接する塗りの最暗色（髪→濃い茶、肌→濃い赤茶）にする |
| 10 | 完璧なドットにしようとハードルを上げる必要はない。縮小＋ゴミ消し＋縁取り（カードワース式）でも低解像度感はそろう | 品質を**2段階**に分ける（2.1「品質レベル」）。まず Lv1 で全素材をそろえ、目立つものから Lv2 に仕上げる |
| 11 | ツールは EDGE / EDGE2（無料／有料）か Aseprite（有料・レイヤー効果あり）。普段のイラストソフトの2値ペンでも可 | 手直しは **EDGE2 または Aseprite** を推奨（パレット連動・インデックス管理ができるもの） |

### 2.1 基本規格

| 項目 | 規格 |
|---|---|
| マイキャラ（テイマー） | **96×96px** キャンバス（64px基準の座標を1.5倍した位置に描く。足裏 y=90） |
| 雑魚モンスター | **64×64px** キャンバス |
| ボスモンスター | **128×128px**（ドット密度はキャラと同じ。単に大きく描く） |
| アイテム・UIアイコン | **32×32px** |
| エフェクト | 64×64px／コマ（横並びスプライトシート） |
| 背景（バトル） | **1920×1100px**のマップを256pxブロックで生成。画面には640×360だけ映し、カメラが自分を追従 |
| 街マップ | **1280×720px**（32pxタイル 40×22.5枚）。カメラがマイキャラを追従し、画面には640×360だけ映す |
| 論理解像度 | **640×360**。画面サイズに合わせて整数倍（×2/×3）で拡大。整数倍に収まらない端末（スマホ横持ち等）は小数倍＋Pixelatedを許容し、余白はレターボックス |
| 頭身 | **2頭身**（頭26px＋体24px。髪込みの頭部が全高の約半分。2.2参照） |
| 視点 | 街・バトルとも**見下ろし（トップダウン）**。キャラとモンスターは**右向きの3/4（少し斜め）**で描き、左向きは**左右反転**で使う（移動・攻撃の向きで自動切替）。奥側の腕・脚は少し暗くして奥行きを出す |
| UI | 紫の地に金の縁取りのパネル（四隅に金の鋲）、見出しは赤いリボン、ボタンは立体的な金・紫・赤・緑の4種、街の施設名は木の看板、下部にアイコン付きメニュー。バトルは円形の必殺ボタン（ゲージが円周で溜まる）、ウェーブ進行の丸印、ミニマップ枠 |
| 輪郭線 | **1px**。純黒ではなく隣接する塗りの最暗色（**色トレス**：髪→濃い茶、肌→濃い赤茶） |
| 陰影 | 1素材につき **ベース＋影1〜2色（＋ハイライト1色まで）**。光源は**左上固定** |
| アンチエイリアス | 縮小やツールによる**自動のぼかしは禁止**。仕上げ工程で**手打ちのドットAA（中間色を1〜2ドット置く）は可**。輪郭の外側（透過との境目）にはAAを置かない |
| ディザリング | 原則禁止（背景の空・グラデーションのみ可） |
| 色数 | キャラ1体 **16〜24色程度**、雑魚モンスター16色程度、ボス32色程度が目安（厳密な縛りではなく、使う色を選んで絞る） |
| パレット | 世界観をそろえるため**共通の基準パレット（64色）** を `assets/palette/master64.png` に置き、各素材はそこから色を選ぶ。素材ごとのパレットは**インデックスPNGに埋め込み**、未使用色を残さない |
| 品質レベル | **Lv1（カードワース式）**：縮小＋ゴミ消し＋1px縁取り＋減色まで（`pixelize.py` で自動）。仮素材・量産用。**Lv2（仕上げ）**：線画の引き直し・色の引き算・4つの仕上げ工程まで手作業。マイキャラ基本パーツ・ボス・看板衣装は必ず Lv2 |
| 透過用背景色 | **マゼンタ `#FF00FF` 単色**（白い服・白い肌を使うため白背景は禁止） |
| 染色パーツ | 髪・肌・一部衣装は**グレースケール（白〜明るいグレー4階調）**で描き、Robloxの `ImageColor3` で乗算着色する |

### 2.2 64×64 キャラクター テンプレート（全パーツ共通座標）

すべてのアバターパーツは**64×64の同一キャンバス上の絶対位置**に描く（パーツごとにトリミングしない）。これにより重ねるだけで1pxもズレない。座標は左上原点、`x` 右、`y` 下。

2頭身・右向き3/4：顔のパーツ（目・口）は中心より右へ寄せ、右目を大きく左目を小さく、耳は左側だけ見せる。頭（輪郭）が y10〜36 の26px、体が y35〜60 の約25px。髪は頭の上下左右に2〜3pxふくらむ。目は 4×6px の大きな瞳（ハイライト2点）。

```
y= 0 ┌──────────────────────────────┐
     │   (髪・帽子のはみ出し領域 y0〜9)     │
y=10 │      ┌──────────┐          │
     │      │   HEAD    │ 30×26     │  x17〜46, y10〜36（目 y23〜28）
     │      │           │           │
y=36 │      └──┬───────┘  ← 首ピボット (32,36)
     │    ┌┐┌──┴───┐┌┐            │
     │    ││ TORSO  ││  胴 14×13    │  x25〜38, y35〜47
     │    └┘└─┬──┬─┘└┘  腕 4×10    │  画面左腕 x21〜24 / 右腕 x39〜42
y=47 │         │L│ │L│  ← 股ピボット │  肩ピボット (23,37) / (40,37)
     │         │E│ │E│  脚 4×13     │  画面左脚 x26〜29 / 右脚 x34〜37
y=60 │         └─┘ └─┘ ← 足裏ライン y=60 │
y=63 └──────────────────────────────┘
```

| 部位 | 領域（x, y） | ピボット | 回転 |
|---|---|---|---|
| Head（頭） | x17–46, y10–36 | (32,36) 首 | ±8°（うなずき・ボブのみ） |
| Torso（胴） | x25–38, y35–47 | (32,47) | ±5° |
| ArmL（画面左の腕） | x21–24, y36–47 | (23,37) 肩 | ±110°（攻撃の振りかぶり） |
| ArmR（画面右の腕） | x39–42, y36–47 | (40,37) 肩 | ±110° |
| LegL（画面左の脚） | x26–29, y47–60 | (28,47) 股 | ±20° |
| LegR（画面右の脚） | x34–37, y47–60 | (35,47) 股 | ±20° |

- 左右は x=31.5 を軸にした鏡像（右の座標 = 63 − 左の座標）。
- この座標は初期値。A-01（素体）を Lv2 で仕上げた時点で実寸を測り、`PixelTemplate.luau` と本表を更新する。

- 左右の腕・脚は**片側だけ描き、ツールで左右反転コピーを自動生成**する（ランタイムでの反転に依存しない）。
- ピボットを中心に回転させる計算（Robloxの `Rotation` は要素の中心で回るため補正する）：
  - 画像中心 `C=(32,32)`、ピボット `P`、角度 `θ` のとき、表示位置 = `P + R(θ)·(C − P)`（いずれも素材px × 表示倍率）。`Avatar2D` モジュールに実装する。
- ドット絵は非90°回転でギザつくため、**回転角は上表の範囲に制限**。より滑らかにしたい場合は Phase 4 で「RotSprite方式の事前回転コマ」を書き出して差し替える。

### 2.3 描画レイヤー（ZIndex）

| ZIndex | レイヤー | 変更施設 | 染色 |
|---|---|---|---|
| 1 | Cape（マント） | 服屋 | 一部可 |
| 2 | HairBack（後ろ髪・ツインテール等） | 美容院 | 髪色 |
| 3 | LegL / LegR（素体の脚） | — | 肌色 |
| 4 | Bottom（ズボン・靴：脚ごとに分割） | 服屋 | 一部可 |
| 5 | Torso（素体の胴） | — | 肌色 |
| 6 | Top（上着：胴部分） | 服屋 | 一部可 |
| 7 | ArmL / ArmR（素体の腕） | — | 肌色 |
| 8 | Sleeve（上着の袖：腕ごとに分割） | 服屋 | 一部可 |
| 9 | Head（素体の頭） | — | 肌色 |
| 10 | Face（目・眉・口） | 整形外科 | 瞳色のみ可 |
| 11 | HairFront（前髪） | 美容院 | 髪色 |
| 12 | Hat（帽子・王冠） | 服屋 | 固定 |
| 13 | Book（魔導書：手前の手に持つ。腕に追従） | 魔導書ショップ | 本ごとの色 |

- 見た目パーツ（服・髪・顔）は**おしゃれ専用でステータスに影響しない**。装備（武器・防具・アクセ）のステータスは見た目と分離する（武器のみ見た目表示あり）。
- 頭グループ（Head / Face / HairFront / HairBack / Hat）は一緒に動く。

### 2.4 モンスター規格

- 雑魚：64×64、足裏ライン y=60、中心 x=32。ボス：128×128、足裏ライン y=124。
- モンスターはパーツ分割しない**1枚絵**。動きはコード（2.5）＋必要に応じスプライトシート。
- 色違い（レア個体・属性違い）は**パレットスワップ**（ツールで別色PNGを書き出す）で作る。`ImageColor3` 乗算はモンスターには使わない（ドットの色味が濁るため）。

### 2.5 アニメーション方針（2段階）

**Step 1（必須・全キャラ）：コード駆動アニメ**（`TweenService` / `RunService.Heartbeat`）

| モーション | 内容 | 初期値 |
|---|---|---|
| Idle（呼吸） | 頭グループを1px上下 | 0.6秒周期 |
| Walk（歩行） | 脚を ±20° 交互、腕を逆位相 ±15°、全体を1〜2px上下 | 0.4秒/1歩 |
| Hop（モンスター移動） | 全体を4px跳ねる＋ ±6°傾き | 0.3秒周期 |
| Attack（攻撃） | ターゲット方向へ8px突進→武器腕を −45°→0° 振り抜き→戻る | 0.35秒 |
| Hurt（被弾） | 白フラッシュ1コマ（`ImageColor3`を白に0.05秒）＋2px後退 | 0.15秒 |
| Down（戦闘不能） | 90°傾けてフェードアウト | 0.5秒 |

- 位置の移動量は**素材px単位（=表示倍率の整数倍）でスナップ**し、サブピクセルのにじみを防ぐ。

**Step 2（任意・主役/ボス/看板衣装のみ）：スプライトシート**

- 横一列に並べる。1コマ64×64（ボスは128×128）。`ImageRectOffset` / `ImageRectSize` で切替。
- 推奨コマ数：Idle 2〜4、Walk 4、Attack 3〜4、Hurt 1、Skill 4〜6。再生 8〜12fps。

### 2.8 ユーザー提供の素体・顔パーツ（試作に組み込み済み）

| 素材 | 元画像 | 変換スクリプト | 出力 |
|---|---|---|---|
| 素体（全身＋パーツ分割の見本） | `assets/raw/base_body_sheet.jpg` | `tools/pixelize_base.py` | `assets/pixel/base_full.png`（96×96、足裏 y=89、右向きに反転） |
| 顔パーツ10セット＋目の位置見本の頭 | `assets/raw/face_sheet.jpg` | `tools/pixelize_faces.py` | `assets/pixel/face_01〜10.png`（96×96、素体の頭の目の位置に配置） |
| 髪型10種（グレー） | `assets/raw/hair_sheet.jpg` | `tools/pixelize_hair.py` | `assets/pixel/hair_01〜10.png`（96×96、頭頂を素体の頭頂に合わせて配置。グレーのまま保存し、ゲーム内で髪色に染める） |

- 素体シートの「パーツ分割」は全身と大きさが違うため、**全身の絵を座標で切り分けて**パーツにしている：頭＝y≦47、脚＝y≧73（x≦48が奥の脚）、奥の腕＝x≦40かつy≧53、手前の腕＝x≧58かつy≧49、残りが胴。肩・股の回転の支点は (37,56)(60,51)(43,73)(54,73)。
- 顔は肌色の背景から目・眉・鼻・口・ほおを切り抜き、見本の頭（耳込みの幅369px、目の間隔143px）から縮小率を決めて、素体の頭の両目の中点 (51.8, 35) に置く（頭の中心より少し下）。
- 肌色の変更は素体の肌色を掛け算で変える。瞳の色の変更は瞳の青灰色の画素を選んだ色に置き換える（セット9のきらめき瞳はそのまま）。
- 髪は、明るさに応じて選んだ髪色を掛け合わせて染める（暗い線は髪色の濃い影色、明るいハイライトは白寄りに）。
- 髪の大きさは髪型ごとに決める：**頭頂部（てっぺんの丸み）のこめかみでの幅が、素体の頭の耳込みの幅（x25〜73＝49px）になる縮小率**にし、頭頂部の中心とてっぺんを素体の頭に合わせる。そのうえで前髪が目にかかりすぎる髪型は、目が見えるまで最大4px上げる。髪が頭より小さく見えず、耳の位置も髪の耳の部分とそろう。
- 服・帽子・マントは引き続きコード描画で、素体の胴・腕・脚の位置に合わせて重ねている。本番ではこれらも同じ手順（見本シート→スクリプト変換）で差し替える。

- **作業キャンバスは128×128**（96px基準の座標を (12, 28) ずらして置く）。髪の上や横のはみ出し（リボン・おだんご・ポニーテール）が切れないようにするため。ゲーム内のキャラの表示も128キャンバス。
- **調整エディタ**：`editor/index.html`（`tools/build_editor.py` で素材を埋め込んで生成。公開URL https://knotscheme.github.io/sakuapp/mythic-tamer-raid/editor/ ）。髪・顔ごとの位置と大きさの調整、ペン・消しゴム・スポイト・元に戻す、まとめて保存（1段目：素体／2段目：髪01〜10／3段目：顔01〜10、各128×128）と設定（位置・大きさ）のコピーができる。受け取った値は `assets/adjust.json` に保存し、変換スクリプトが元の素材シートから縮小率と位置を計算し直して `assets/pixel/final/` に書き出す（ゲームはこちらを使う）。エディタは常に調整前の画像を表示するので、送られる値はいつも「元の位置からの差」になる。エディタでの描き込み（ペン・消しゴム）は `assets/edits/` に保存し、調整前の画像との差分の画素だけを、調整後の位置・大きさに写して重ねる。

- **モンスター**：エンブレム（頭の上の炎・しずく等）は付けない。体から離れた飾りは変換時に捨てる（`--nodeco`）。同じ種族の5体（火・水・草・光・闇）を横一列に並べたシートを `tools/pixelize_monsters.py` で64×64に変換（`assets/pixel/mon/<種族>_<属性>.png`）。背景は四隅の色を背景色として透明にする（白でも可だが、マゼンタ #FF00FF か真緑 #00FF00 が確実）。輪郭線の内側の白は残し、離れた飾りはいちばん近い個体に含める。5体は同じ縮小率で、足元 y=60・中心 x=32。変換済みのものはコード描画より優先して使う（No.001〜030：スライム・ラビット・マッシュ・バット・フィッシュ・フラワー 済み）。色背景（マゼンタ等）の時は、囲まれた背景色のすき間をすべて抜き、縁に混ざった背景色を取り除く。**輪郭線は全モンスター共通**：外周に残った元の線（暗い画素・最大2px）を外し、ほぼ黒（#1A1222）に隣の色を2割混ぜた1pxの線を斜めも含めて引き直す（線の太さ・色のばらつきをなくす）。

### 2.7 ドット絵の描き方ルール（試作のコード描画・本番の手直し共通）

調査した一般的なドット絵の技法を、描画処理と仕上げの基準にする。

| 技法 | ルール |
|---|---|
| 色相をずらした色ランプ | 1つの色から5段階＋縁の光の6色を作る。影は**紫寄りの暗色**、光は**黄白**へ混ぜる（明るさだけを変えない） |
| 光の当たり方で塗り分け | 丸い部分は球として向きを求め、光（左上手前）との角度で5段階に塗り分ける。肌は正面寄りの柔らかい光にして、顔が暗くなりすぎないようにする |
| 縁の光（リムライト） | 光と反対側（右下）の縁に、水色寄りの明るい色を1〜2px |
| 選択アウトライン | 輪郭は隣の色を暗くした色。**光が当たる上・左は明るめ（60%）、影側の下・右は暗め（34%）** |
| 髪 | 毛束ごとに塗り、頭頂付近に**天使の輪**（途切れ途切れの明るい帯）、前髪に毛の流れの暗い線、前髪の下の額に影 |
| 瞳（96px） | 太い上まつげ（目尻を跳ね上げる）→ 瞳は上が暗く下が明るいグラデーション → 瞳孔 → 左上に大きいハイライト・右下に小さいハイライト → 薄い下まつげ。奥の目は細く（5px）、手前の目は広く（7px） |
| 奥行き | 奥側の腕・脚・胴の左側を少し暗くする |
| 浮き防止 | 足元に楕円の影 |

### 2.6 演出（ドット絵に合わせた「ド派手」技演出）

| 演出 | 実装 | 備考 |
|---|---|---|
| 画面シェイク | バトルルートFrameを ±2〜4素材px で0.2秒振動 | 整数pxで揺らす |
| ヒットストップ＋フラッシュ | 0.05秒停止＋全画面を白／属性色で1コマ点滅 | 大技・フィーバー時のみ |
| 放射パーティクル | **角丸なしの正方形Frame**（2×2〜4×4素材px）を20〜30個、四方へ飛ばしてフェード | ドット感維持のため `UICorner` / `UIGradient` は使わない |
| ダメージ数値 | ピクセルフォント（`Enum.Font.Arcade` 等）。通常=白・小、クリティカル/スキル=金色・大＋1px縁取り（`UIStroke`）、ポンと跳ねて消える | 例：`999,999!!` |
| スキルカットイン | 画面横からマイキャラ（拡大表示）＋技名帯がスライドイン（0.3秒）→技発動 | 例：『紅蓮・爆炎連撃！』 |
| フィーバー | 背景を属性色に点滅＋画面端に光のライン | 20秒間 |

---

## 3. マイキャラクター（2Dアバター＆おしゃれ）

- 常に表示：街では中央、ルームではパーティ欄、バトルでは自陣。
- いつでも見た目変更可（服屋・美容院・整形外科）。戦闘中は変更不可。
- 髪型10種（ユーザー提供：ツンツン／ツインテール／ショート／ロングストレート／ポニーテール／ボブ／ウルフ／サイドポニー／ゆるふわロング／おだんご。髪色12色に染められる）、顔10種（ユーザー提供の顔パーツ：ぱっちり／キリッと／こまり顔／わくわく／クール／まつげ／ジト目／ねこ口／きらめき瞳／すまし）。
- 初期解放：素体1／顔・髪は全種（色も全色）／衣装は「見習いテイマー服」のみ。
- テイマーは**魔導書を手に持つ**（剣・盾は持たない。4.3）。
- 髪色・肌色・染色衣装色は**プリセットパレット（各12色）から選択**（フリーカラーは不可：ドット絵の世界観を守るため）。

---

## 4. プレイヤー育成・クラス・ステータス

### 4.1 プレイヤーレベル

- 経験値獲得源：ダンジョンクリア、モンスター討伐、手懐け成功、融合実行
- **必要EXP**：`ExpToNext(L) = floor(50 × L^1.6)`、レベル上限 100
- **テイマー（プレイヤー）は攻撃しない**。戦うのはモンスターだけで、テイマーは魔導書でモンスターを強化し、指示を出す（4.3）。
- **基礎ステータス**
  - `HP = 300 + 40 × (L − 1)`（敵に狙われるため。0になると10秒後に復活）
  - `コイン倍率 = 1 + 0.005 × (L − 1)`、`手懐け補正 = 1 + 0.002 × (L − 1)`

### 4.3 魔導書（テイマーの装備は本1冊だけ）

剣・盾・鎧などの装備はない。テイマーは**魔導書を1冊**持ち、それで連れているモンスターのステータスを強化する（`Config/Books.luau`）。

| BookId | 名称 | 効果 | 価格 |
|---|---|---|---|
| `novice` | 見習いの魔導書 | 全モンスターの攻撃 +5% | 初期 |
| `beast` | 獣王の書 | 攻撃 +25% | 900 |
| `wind` | 疾風の書 | 攻撃速度 +25% | 900 |
| `star` | 星詠みの書 | 技が通常攻撃4回ごとに出る（通常5回） | 1,500 |
| `fire` 〜 `dark` | 炎／水／草／光／闇の書 | その属性のモンスターの攻撃 +40% | 各700 |
| `sage` | 賢者の書 | 攻撃 +15%・攻撃速度 +15%・クリティカル +10% | 3,000 |

- **魔導書の秘術（旧・必殺技）**：魔導書ゲージ（時間経過で毎秒+1.2、自分のモンスターの攻撃1回ごとに+2、タップで+0.5）が100%になると使える。カットイン（テイマーと本の名前）→効果。秘術の内容はクラスで決まる。

| クラス | 秘術 | 効果 |
|---|---|---|
| ビーストテイマー | 獣王の号令 | 味方モンスター全員の攻撃 ×2.5（10秒） |
| ガーディアン | 守護の結界 | 攻撃 ×2（10秒）＋味方テイマーの被ダメージ半減（10秒）＋HP30%回復 |
| サモナー | 星霊の連唱 | 攻撃 ×2（10秒）＋自分のモンスターがすぐ技を出す |
| アルケミスト | 七彩の祝福 | 攻撃 ×2（12秒）＋協力フィーバーゲージ +30 |

- 仲間の秘術は自分と仲間のモンスターに効く（カットインなし）。強化中のモンスターは金色に光る。

### 4.2 クラス

街（または待機中のルーム）でいつでも無料で変更可。**戦闘中は変更不可**。

| ClassId | 名称 | 役割 | 出撃モンスター補正 | テイマー自身の特性 |
|---|---|---|---|---|
| `BeastTamer` | ビーストテイマー | 攻撃・手懐け | 攻撃力 +30%、クリダメ +25% | 手懐け成功率 +10% |
| `Guardian` | ガーディアン | 耐久・防衛 | 最大HP +40%、被ダメ軽減 +30% | 味方全体の被ダメ軽減 +10% |
| `Summoner` | サモナー | 手数・スキル | 攻撃速度 +25%、スキル威力 +30% | 必殺ゲージ上昇 +15% |
| `Alchemist` | アルケミスト | 支援・報酬 | 全ステータス +10%、属性有利倍率 +20% | ドロップ率・獲得コイン +20% |

- 補正は `Config/Classes.luau` に定義し、`StatCalculator` が乗算で適用する。

---

## 5. モンスター（属性・レアリティ・手懐け・編成・融合）

### 5.1 属性

- `Fire` / `Water` / `Grass` / `Light` / `Dark`
- 三すくみ：火 → 草 → 水 → 火（矢印の先に有利）。光 ⇄ 闇は互いに有利。
- **属性倍率**：有利 ×1.5、不利 ×0.75、その他 ×1.0（アルケミスト時の有利倍率は ×1.5 × 1.2 = ×1.8）

### 5.2 レアリティ

| Rarity | 基礎ステ倍率 | 手懐け基礎率 | 初期ランク上限 |
|---|---|---|---|
| Common | 1.0 | 40% | ★3 |
| Rare | 1.3 | 25% | ★4 |
| Epic | 1.7 | 12% | ★5 |
| Legendary | 2.2 | 5% | ★5 |
| Mythic | 3.0 | 2% | ★5 |

### 5.3 モンスターステータス

```
Stat = BaseStat(マスタ) × RarityMult × (1 + 0.08 × (Lv − 1)) × (1 + 0.15 × (Rank − 1)) × ClassMod
レベル上限 = 10 + 10 × Rank（★1=20 … ★5=60）
```

### 5.4 編成

- 初期3枠 → アップグレードで4枠 → 5枠。
- **マップに出すモンスターは常に1体**（街でもダンジョンでも、編成の1体目＝リーダー）。残りは控えとして、攻撃力の20%をリーダーに加算する（仮の値）。
- バトル中は画面左下の編成アイコンから**リーダーを交代**できる（3秒に1回）。
- モンスターBOX 初期30体、アップグレードで拡張（+10/段階、最大150）。

### 5.5 手懐け（餌）

- **発生条件**：①手懐け可能な敵のHPが30%以下になった時、②レア個体（光る・色違い）出現時、③ボス撃破後の「残り火」個体（ボスの子供版、Rare以上）。
- **捕獲チャンス**：12秒間。ターゲットは戦闘から離脱（攻撃されない）。
- 各プレイヤーは1チャンスにつき最大3回まで餌を投げられる。判定は**プレイヤーごとに独立**（成功したプレイヤー全員がその個体を獲得。奪い合いなし）。
- **成功率**

```
成功率 = 手懐け基礎率(レアリティ)
       × 餌倍率
       × (1 + 0.5 × (1 − 残りHP割合))
       × クラス補正 × レベル補正
       × 難易度補正(Normal 1.0 / Hard 1.2)
       + 仲間の投擲ボーナス（他メンバーが投げるたび +5%、最大 +20%）
上限 95%
```

| BaitId | 名称 | 倍率 | 対象 |
|---|---|---|---|
| `NormalBait` | 通常の木の実 | ×1.0 | Common〜Rare（それ以上には無効） |
| `GoodBait` | 上質な霜降り肉 | ×1.5 | Common〜Epic |
| `SuperBait` | 黄金の秘薬 | ×2.5 | 全レアリティ |
| `FireBait` 等（属性ごと5種） | 属性の結晶エサ | 一致属性 ×2.0 / 不一致 ×1.0 | Common〜Legendary |

- 手懐けた個体はリザルトで確定し BOX に入る。BOX満杯時は「受け取り待ち」に最大20体まで保留。

### 5.6 融合

| 種類 | 素材 | コスト | 結果 |
|---|---|---|---|
| 同種ランクアップ（限界突破） | 同じ `MonsterId` を ★n→★n+1 で **n体**（★1→★2は1体、★2→★3は2体…） | `100 × n²` コイン | ランク+1、レベル上限+10。素材のレベルの20%を経験値として継承 |
| 特殊レシピ融合（新種誕生） | `Config/FusionRecipes.luau` の組み合わせ（2体） | レシピごと | 上位レアリティの新モンスター（★1・Lv1）。図鑑登録 |

- 成功率は初期実装では **100%**（子どもでも損をしない設計）。**10%で「大成功」**（ランク+1おまけ）。成功率は Config で変更可能にしておく。
- 融合前にプレビュー（融合後ステータス・見た目・必要コイン・大成功率）を表示。
- 編成中・お気に入りロック中のモンスターは素材にできない。

### 5.7 固有スキル・技・奥義

すべてのモンスターが3つの固有能力を持つ（`Config/MonsterSkills.luau`）。

- **決まり方（100匹ぶん）**
  - スキル＝属性で決まる：火「闘争本能」クリティカル+12%／水「水のまもり」主人の被ダメージ−12%／草「ねばねば」敵の移動速度−30%（3秒）／光「光のめぐみ」10秒ごとに味方HP4%回復／闇「いたずら」8%で敵を2秒しびれ。
  - 技＝種族で決まる（例：ウルフ＝近くの敵3体に牙、タートル＝3連射、ゴーレム＝範囲の落石）。名前は属性の接頭語＋技名（例：フレイムファング）。
  - 奥義＝属性×種族（例：紅蓮の大咆哮、深淵の門）。威力はレア度が高いほど大きい（コモン×5 〜 レジェンド×11）。
  - 下の表は初期の手描き版（旧ID）の例。キメラとユニコーンは固有のまま。

| 種類 | 発動条件 | 内容 |
|---|---|---|
| スキル | 常に発動（パッシブ） | 能力の底上げや状態異常など |
| 技 | **通常攻撃5回ごとに1回** | 名前つきの強い攻撃。頭上に技名を表示 |
| 奥義 | **技5回ごとに1回**（＝通常攻撃25回ごと） | 画面内の敵全体への大技。自分のモンスターは**カットイン（モンスターの拡大絵と奥義名）→白フラッシュ→画面の大きな揺れ（2段）→属性色の衝撃波の輪×3→画面全体に光の粒が降る→敵に順番に大ダメージ**。仲間のモンスターの奥義はカットインなしで揺れと衝撃波のみ |

- 技・奥義の回数はバトル画面左下（交代ボタンの横）に「技 ●●●○○／奥義 ◆◆◇◇◇」で表示する。
- 交代するとカウントは新しく出たモンスターのものになる。
- 図鑑でモンスターを選ぶと、スキル・技・奥義の説明を表示する。

| モンスター | スキル | 技（攻撃力×倍率） | 奥義（攻撃力×倍率） |
|---|---|---|---|
| リーフスライム | ねばねば：攻撃した敵の移動速度を3秒間 −30% | リーフカッター：近くの敵3体 ×2.0 | 森の大合唱：画面中の敵 ×6、味方HP 20%回復 |
| プチフレイムウルフ | 闘争本能：クリティカル率 +15% | 火炎ブレス：近くの敵5体 ×2.2 | 紅蓮の大咆哮：画面中の敵 ×7 |
| バブルタートル | 甲羅の守り：主人の被ダメージ −15% | バブルショット：3連射 ×1.6 | 大海嘯：画面中の敵 ×6、敵を押し流す |
| スターグリフォン雛 | 星のまもり：主人の必殺ゲージ +20% | スターダイブ：単体 ×4.5 | 流星群：画面中の敵 ×7 |
| シャドウインプ | いたずら：攻撃の10%で敵を2秒しびれさせる | シャドウボール：着弾地点の周り ×2.5 | 深淵の門：敵を吸い寄せて ×8 |
| エレメンタル・キメラ | 二つの属性：火と草の有利な方で攻撃 | キメラファング：2連撃 ×3.0 | エレメンタル・ノヴァ：画面中の敵 ×9 |
| ユニコーン・レクス | 聖なる癒し：10秒ごとに味方全員のHP 5%回復 | ホーリーランス：直線上を貫く ×3.0 | レクス・ジャッジメント：画面中の敵 ×10、味方HP 30%回復 |

---

## 6. 街（Town）と7施設

ログイン時は必ず街から開始。街は**見下ろし型のタイルマップ（1280×720）**で、地面をタップするとマイキャラが歩き、カメラが追従する。建物（各施設）は看板アイコン付きの家として配置し、建物をタップするとモーダルウィンドウを開く。北の中央にダンジョン入口（洞窟の門）、中央に噴水広場。編成1体目のモンスターがマイキャラについて歩く。

| # | 施設 | 主な機能 |
|---|---|---|
| ① | アップグレード | 基礎攻撃力／放置効率（オフライン上限時間・獲得率）／編成枠（3→4→5）／BOX拡張 |
| ② | 餌のショップ | 1個・10個まとめ買い。ダンジョン進行度で上位餌が並ぶ |
| ③ | 魔導書ショップ | 魔導書の購入と持ち替え（4.3）。武器・防具は扱わない。旧：テイマー戦闘力＋モンスター指揮ボーナスに加算 |
| ④ | 服屋 | 衣装・マント・帽子の購入と着せ替え。試着プレビュー。購入品はクローゼットに保存 |
| ⑤ | 美容院 | 髪型（前髪＋後ろ髪セット）と髪色（プリセット12色） |
| ⑥ | 整形外科 | 顔パーツ（目・眉・口）と瞳色。肌色もここで変更 |
| ⑦ | 融合 | 5.6の融合UI |
| ＋ | ダンジョン入口 | 7章のルーム一覧・作成 |
| ＋ | 図鑑・ステータス | 図鑑、クラス変更、編成 |

### 6.1 オフライン（放置）報酬

```
放置時間 = min(現在時刻 − LastLogoutTime, 上限時間)
上限時間 = 2時間 + 1時間 × (IdleEfficiencyLv − 1)（最大12時間）
獲得コイン = 放置分数 × (5 + 2 × 最高クリアステージ合計) × (1 + 0.1 × (IdleEfficiencyLv − 1))
```

- ログイン時に受け取りポップアップを表示。

---

## 7. ダンジョン＆協力マルチルーム

### 7.1 5つのダンジョン

| DungeonId | 名称 | 主属性 | 雑魚（手懐け可） | ボス | 主なドロップ |
|---|---|---|---|---|---|
| `Grassland` | 始まりの緑風草原 | 草 | リーフスライム | エルダー・トレント | 基本餌、入門装備素材 |
| `Volcano` | 灼熱の溶岩洞窟 | 火 | プチフレイムウルフ | マグマ・イフリート | 武器強化素材 |
| `AbyssTemple` | 深海の珊瑚神殿 | 水 | バブルタートル | リヴァイアサン・ドラゴン | 防具素材 |
| `SkyRuins` | 雷鳴の天空遺跡 | 光 | スターグリフォン雛 | セラフィム・ガーディアン | 融合レシピ素材 |
| `DemonCitadel` | 終焉の魔王城 | 闇（全属性混在） | シャドウインプ | 終焉の魔王バハムート | Mythic・最上位装備素材 |

- 解放条件：前のダンジョンの Stage 5 をクリア（Grassland は最初から）。
- 各ダンジョン Stage 1〜10。Stage n をクリアすると n+1 が解放。
- 敵ステータス倍率：`1 + 0.25 × (Stage − 1)`、ダンジョン倍率 `1 / 2 / 4 / 8 / 16`。

### 7.2 ルーム作成（ホスト設定）

| 項目 | 選択肢 |
|---|---|
| ダンジョン | 5種から1つ（解放済みのみ） |
| 難易度 | `Normal` / `Hard`（Hard：敵HP×2.5・攻撃×1.8、レア素材ドロップ×1.5、手懐け補正×1.2、レア個体出現率×2） |
| ステージ | Stage 1〜10（ホストの解放済みまで） |
| 最大人数 | 1〜4人（Config で最大6人まで拡張可） |
| 公開設定 | 公開 / フレンドのみ |

- **ルームの範囲**：初期実装では**同一サーバー内**でルームを管理する（ロビー兼バトルサーバー）。サーバーをまたぐマッチング（`MemoryStoreService` ＋ `TeleportService:ReserveServer`）は将来拡張。
- 参加者はステージ未解放でも参加可（ホストの設定で遊べる。クリアしても本人の解放はそのステージまで）。
- 全員「準備完了」でホストが開始。ホストが抜けたら次に古い参加者がホストに昇格。
- 戦闘中の途中参加は不可。途中退出者には進行度に応じた報酬（7.4と同じ計算）を付与。

### 7.3 戦闘進行（1試合 3〜5分標準・最長10分）

| ウェーブ | 内容 | 目安 |
|---|---|---|
| Wave 1〜4 | 雑魚の群れが**画面の四方から押し寄せる**（10／14／18／24体を順に出現、同時最大32体）。途中で手懐けチャンス | 各30〜60秒 |
| Wave 5 | ボスが画面端から現れ、取り巻き（16体）も続けて出現 | 60〜120秒 |

- **バトル画面（見下ろし型）**：ダンジョンのマップは **1920×1100（画面約9枚分）**。外周は森・岩などの壁で閉じる。マップは256pxのブロック単位で、**歩いて近づいた場所から順に描かれていく**（ポケモンの道路のように、曲がった道・池・茂み・岩・宝箱が出てくる。配置はダンジョンごとに固定のパターン）。
  - **移動**：地面タップ（PCは矢印キー/WASD）で自分のテイマーが歩き、カメラが追従。自分のモンスターは自分のまわりについてくる。
  - **離れすぎ防止**：各プレイヤーは**仲間の中心から180px以内**しか動けない（それ以上は「仲間から離れすぎ！」と表示して止める）。広すぎて合流できない・狭すぎて動けない、の両方を避けるための値で、調整可能。
  - **戦闘**：テイマーとモンスターは自動で一番近い敵へ攻撃（弾・魔法が飛ぶ）。敵はプレイヤーの周囲・画面の外から現れて近づき、接触すると攻撃。
  - **宝箱**：近づくと自動で開き、コインか餌が手に入る。
  - 右上にミニマップ（マップ全体。自分＝白、仲間＝青、敵＝赤、ボス＝紫、手懐けチャンス・宝箱＝金）。

- **制限時間 600秒**をサーバーで管理（クライアントは表示のみ）。
- ウェーブごとに背景の色調・BGMを切り替えて「奥へ進む感」を出す。
- **ボスギミック**
  - **大技チャージ**：HP 70%/40%/15% で5秒チャージ。チャージ中に一定ダメージ（ボス最大HPの5% × 人数）を与えると**ブレイク**。
  - **ブレイク**：8秒間 被ダメ×2・行動停止。
  - ブレイク失敗時：全体大ダメージ（ガーディアンのバリアで軽減可）。
  - **属性バリア**（Stage 6以上）：特定属性以外のダメージ×0.5。弱点属性で攻撃すると割れる。

### 7.4 バトル中のアクション

| アクション | 内容 | 初期値 |
|---|---|---|
| 半自動バトル | テイマーと編成モンスターが自動で通常攻撃・スキル | 攻撃間隔 1.0秒（攻撃速度で短縮） |
| タップ指示（テイマーは攻撃しない） | 敵をタップすると自分のモンスターに「ねらえ！」と指示し、その敵を4秒間優先して攻撃させる（攻撃の待ち時間も短縮）＋魔導書ゲージ加速（敵のいない地面のタップは移動） | 1タップ = ATK×0.3。サーバー集計は**毎秒10回まで** |
| 魔導書の秘術 | 魔導書ゲージ100%でボタン解放。カットイン演出（4.3） | ゲージ：毎秒+1.2、自分のモンスターの攻撃+2、タップ+0.5 |
| 餌投げ | 捕獲チャンス中に餌トレイから選択して投げる | 5.5参照 |
| 協力フィーバー | 共有ゲージ100%で全員に20秒の強化 | 攻撃力×3、ドロップ率×2、スキルCT −50%。フィーバー中はゲージ増加なし |

- 共有ゲージ増加：自動攻撃+0.3、スキル+3、タップ+0.1、ブレイク成功+15（人数で割って調整：`× 2 / (人数 + 1)`）。

### 7.5 ダメージ計算

```
与ダメージ = ATK × スキル倍率 × 属性倍率 × クリ倍率 × フィーバー倍率 × 乱数(0.95〜1.05)
被ダメージ = 与ダメージ × 100 / (100 + DEF) × (1 − 被ダメ軽減合計)   ※軽減合計は最大 60%
```

- テイマー本人もHPを持ち、戦闘不能になると10秒後に自動復活（HP50%）。全員同時に倒れたら敗北（進行度報酬で終了）。

### 7.6 決着とリザルト

- **クリア**：Wave 5 のボス撃破。満額報酬＋クリアボーナス。
- **タイムアップ／全滅**：`進行度 = (クリア済みウェーブ数 + 現ウェーブ敵HP削り割合) / 5`。報酬 × 進行度。**手懐けたモンスターは必ず持ち帰れる**。
- リザルト表示：クリアタイム、各プレイヤーの貢献度（与ダメ・支援回数・ブレイク回数）、獲得コイン、獲得EXP、ドロップ、手懐けたモンスター一覧。
- ボタン：「街へ戻る」／「同じメンバーで再戦」（全員が押すと同じ設定で再開）。

---

## 8. セーブデータ（DataStore）

- `DataStoreService` の1キー（`Player_<UserId>`）に保存。`UpdateAsync` ＋ セッションロック（`SessionLock = { JobId, Time }`）で多重ログインの上書きを防ぐ。
- 保存タイミング：60秒ごとの自動保存、施設での購入・融合直後、退出時（`PlayerRemoving`）、`game:BindToClose`。
- 失敗時は指数バックオフで最大5回リトライ。
- `SchemaVersion` を持ち、`Migrations.luau` で旧データを変換する。

```lua
PlayerDataSchema = {
    SchemaVersion = 1,

    -- 基本・育成
    Level = 1,
    Exp = 0,
    Coins = 100,
    Gems = 0,
    CurrentClass = "BeastTamer", -- "BeastTamer" | "Guardian" | "Summoner" | "Alchemist"

    -- 2Dアバター（おしゃれ専用・ステータス影響なし）
    Avatar = {
        SkinColor = "Skin_03",     -- プリセットID（Config/Palettes.luau）
        HairStyle = "Hair_Short",  -- 前髪＋後ろ髪のセットID
        HairColor = "HairCol_02",
        FaceStyle = "Face_Cheerful",
        EyeColor = "EyeCol_01",
        Top = "Outfit_Apprentice",   -- Top + Sleeve を含む
        Bottom = "Outfit_Apprentice",
        OutfitTint = "Tint_None",
        Cape = "None",
        Hat = "None",
        UnlockedCosmetics = { "Hair_Short", "Hair_Spiky", "Hair_Twin",
                              "Face_Cheerful", "Face_Cool", "Face_Smile",
                              "Outfit_Apprentice" },
    },

    -- 装備
    Book = "novice",            -- 持っている魔導書（1冊だけ）
    OwnedBooks = { "novice" },

    Upgrades = {
        BaseAttackLv = 1,
        IdleEfficiencyLv = 1,
        PartySlotCount = 3, -- 最大 5
        BoxCapacity = 30,   -- 最大 150
    },

    Items = {
        Baits = { NormalBait = 5, GoodBait = 0, SuperBait = 0,
                  FireBait = 0, WaterBait = 0, GrassBait = 0, LightBait = 0, DarkBait = 0 },
        Materials = {}, -- { [MaterialId] = 個数 }
    },

    Monsters = {
        -- { UID = "uuid", MonsterId = "M_LeafSlime", Level = 1, Exp = 0, Rank = 1,
        --   Variant = "Normal" | "Shiny", Locked = false }
    },
    PendingMonsters = {},     -- BOX満杯時の受け取り待ち（最大20）
    EquippedMonsterUIDs = {}, -- 最大 PartySlotCount
    MonsterDex = {},          -- { [MonsterId] = true }

    UnlockedStages = {
        Grassland = 1, Volcano = 0, AbyssTemple = 0, SkyRuins = 0, DemonCitadel = 0,
    }, -- 0 = ダンジョン未解放
    UnlockedStagesHard = {
        Grassland = 0, Volcano = 0, AbyssTemple = 0, SkyRuins = 0, DemonCitadel = 0,
    },

    Stats = { TotalClears = 0, TotalTamed = 0, TotalFusions = 0 },
    LastLogoutTime = 0, -- os.time()
}
```

> 旧版からの変更点：ダンジョンの初期値を「Grasslandのみ解放」に修正、Hard進行度・保留BOX・バージョン番号・セッションロックを追加。`Avatar` を64pxレイヤー構造（前髪/後ろ髪・上下衣装・マント）に合わせて再定義。

---

## 9. 技術構成（Rojo）

```
mythic-tamer-raid/
├─ SPEC.md                      ← 本書
├─ CLAUDE.md                    ← AI向け開発ルール（Phase 1開始時に作成）
├─ default.project.json
├─ src/
│  ├─ shared/                   → ReplicatedStorage.Shared
│  │  ├─ Config/                  マスタデータ（数値はすべてここ）
│  │  │  ├─ Classes.luau  Monsters.luau  Elements.luau  Rarities.luau
│  │  │  ├─ Baits.luau  Equipment.luau  Cosmetics.luau  Palettes.luau
│  │  │  ├─ Dungeons.luau  Waves.luau  FusionRecipes.luau  Upgrades.luau
│  │  │  ├─ Balance.luau            （EXP曲線・倍率・タイマー等の共通定数）
│  │  │  └─ AssetIds.luau           （rbxassetid とアトラス座標の対応表）
│  │  ├─ Formulas.luau             （ダメージ・手懐け率・EXP等の純関数）
│  │  ├─ StatCalculator.luau
│  │  ├─ PixelTemplate.luau        （2.2 の座標・ピボット定義）
│  │  └─ Remotes.luau              （RemoteEvent/Function 名の一元定義）
│  ├─ server/                   → ServerScriptService.Server
│  │  ├─ Services/
│  │  │  ├─ PlayerDataService.luau   Migrations.luau
│  │  │  ├─ ShopService.luau  UpgradeService.luau  CosmeticService.luau
│  │  │  ├─ ClassService.luau  MonsterService.luau  FusionService.luau
│  │  │  ├─ RoomService.luau          （ルーム作成・参加・準備・開始）
│  │  │  ├─ BattleService.luau        （ウェーブ・タイマー・AI・ダメージ）
│  │  │  ├─ TamingService.luau  FeverService.luau  RewardService.luau
│  │  │  └─ RateLimiter.luau
│  │  └─ init.server.luau
│  └─ client/                   → StarterPlayer.StarterPlayerScripts.Client
│     ├─ UI/
│     │  ├─ PixelScreen.luau          （論理解像度640×360と整数倍スケール）
│     │  ├─ Avatar2D.luau             （レイヤー描画・ピボット回転・コード駆動アニメ）
│     │  ├─ Town/  Facilities/  Rooms/  Battle/  Result/
│     │  └─ Fx/ （Shake, Flash, Particles, DamagePopup, CutIn）
│     └─ init.client.luau
├─ assets/
│  ├─ palette/master64.png
│  ├─ raw/          ← AI生成の元画像
│  ├─ pixel/        ← 64px化・減色・透過済みPNG
│  └─ atlas/        ← アップロード用アトラス（512×512）
└─ tools/
   ├─ pixelize.py   ← 縮小・ゴミ消し・減色・色トレス輪郭・部位分割・左右反転・パレット差し替え
   └─ pack_atlas.py ← アトラス化＋ AssetIds.luau 用座標出力
```

- **Remote通信規約**：クライアント→サーバーは「意図」だけ送る（例：`BuyBait(baitId, count)`、`ThrowBait(targetId, baitId)`、`Tap()`）。サーバーは引数を型・範囲・所持数・状態で必ず検証し、`RateLimiter` で連打を制限する。
- **アセット**：64pxパーツを **512×512アトラス（8×8=64セル）** にまとめてアップロードし、`ImageRectOffset` / `ImageRectSize` で切り出す。アップロード枚数を大幅に減らせる。
- 画像が未用意の間は `AssetIds` が空のとき**プレースホルダー（単色の四角＋ID文字）**を表示し、ロジック開発を止めない。

---

## 10. 素材制作パイプライン（64pxドット絵・混合スタイル）

参考記事の**混合スタイル**（イラストでラフ → 64×64に縮小 → 下地にしてドットを打つ）を、AI生成＋スクリプトで再現する。AIに「ドット絵」を描かせると、ドット風だがグリッドがそろわない絵になりやすい。そこで**AIにはフラット塗りのイラスト（ラフ）を描かせ、ドット化は縮小とその後の手作業で行う**。

| 手順 | 作業 | 記事との対応 | 担当 |
|---|---|---|---|
| 1. ラフ生成 | AIで 1024×1024 の正方形に****2頭身・頭と瞳が大きい**・太い輪郭線・フラット塗り**のイラストを生成。背景はマゼンタ。アバター素材は**必ず素体（A-01）を参照画像に付け**、「素体に着せた全身」で生成する | ラフを描く（正方形に収める・デフォルメ強め・描き込みすぎない） | AI |
| 2. 縮小 | 64×64（ボス128×128、アイコン32×32）へ縮小。**面積平均で縮小**し、足裏ライン y=60・中心 x=32 に位置合わせ | 64×64サイズに縮小する | `pixelize.py` |
| 3. ゴミ消し・減色 | マゼンタと縁の半端な色（マゼンタ混じり・白っぽいジャギ）を透明化、孤立ドットを除去。**素材ごとに16〜24色程度へ減色**し、各色を基準パレット `master64.png` の最も近い色に寄せる（ディザなし）。外周に**1pxの色トレス輪郭**を自動で付ける。インデックスPNGで出力 | 周囲のゴミを消す／256色モード・インデックスモードで開く／カードワース式の縁取り | `pixelize.py` →ここまでで**Lv1完成** |
| 4. 線画 | EDGE2 / Aseprite で線画レイヤーを新規作成し、下地を見ながら内側の線（髪の分け目・服のしわ・目）を1pxで引き直す | 縮小したラフを下地に線を描く | 手作業 |
| 5. 塗り（引き算） | 1素材ごとに**ベース1色＋影1〜2色**を選び、スポイトで塗りつぶして色を絞る。元絵（1024px）を横に置いてバランスを確認。終わったら**下地を消し、未使用色をパレットから削除** | 下地をベースに色を塗っていく | 手作業 |
| 6. 仕上げ4工程 | ①**色味の調整**（パレット色を直して全体を一括調整。赤みを足す・陰影を濃くする等）②**ドット線の整え**（ガタつき・二重線・不自然な段差を直す）③**線の色トレス**（輪郭を隣の塗りの最暗色に。髪→茶）④**アンチエイリアスの整え**（内側の角にだけ中間色を1〜2ドット） | 形や色を整えていく | 手作業 →**Lv2完成** |
| 7. 部位分割 | アバター素材を **2.2 の領域マスクで分割**（Head/Torso/ArmL/LegL…、衣装は Top/Sleeve/Bottom、髪は HairFront/HairBack）、腕・脚の左右反転コピーを生成。**素体（A-01）との差分**から追加パーツだけを抜き出す | — | `pixelize.py` |
| 8. 色違い | Shiny・属性違いは**パレットだけ差し替えて**書き出す | パレット変更で画面の色が連動 | `pixelize.py` |
| 9. アトラス化 | `pack_atlas.py` で 512×512 アトラスに配置し、セル座標を出力 | — | スクリプト |
| 10. アップロード | Roblox Studio のアセットマネージャー（Asset Manager）で一括アップロード → `rbxassetid://` を `AssetIds.luau` に記入 | — | 手作業 |

- **全素材を並べて確認**：仕上げの最後に、同じダンジョンの素材とマイキャラを1枚に並べ、色味・明るさ・線の濃さがそろっているかを見る。
- AIの出力がすでにきれいなドット絵（グリッドがそろっている）場合は、手順2を**最近傍法（Nearest）**に切り替える（`pixelize.py --mode nearest`）。

### 10.1 共通固定プロンプト（ラフ用イラスト：全素材の末尾に付ける）

縮小で潰れないよう、**描き込みを少なく、輪郭を太く、塗りをフラットに**する指定にしている。

```
cute chibi fantasy RPG character illustration, super deformed chibi proportions exactly 2 heads tall, very large head and big sparkling anime eyes,
simple readable silhouette, very bold thick dark outlines, flat cel shading with only one base color
and one or two shadow colors per material, light source from the top left, minimal small details,
large clear shapes that stay readable when shrunk to 64x64 pixels, front facing symmetrical view,
full body centered in a square canvas, feet touching the same baseline near the bottom,
isolated on solid flat magenta background #FF00FF, no ground shadow, no text, no border
```

### 10.2 共通ネガティブプロンプト

```
3d render, realistic, painterly, soft gradient, airbrush, glow, texture, fine detail, thin lines,
sketchy lines, noise, jpeg artifacts, background scenery, floor shadow, cropped,
multiple characters, text, watermark, signature, frame, white background
```

### 10.3 （予備）ドット絵として直接生成する場合

```
64x64 pixel art game sprite, 16-bit era fantasy JRPG style, chibi exactly 2 heads tall with a very large head and big eyes,
1-pixel outline colored with the darkest shade of each adjacent area (no pure black lines),
one base color and one or two shadow colors per material, light from the top left,
no blur, no gradients, no dithering, every pixel aligned to a strict grid where one pixel is
a 16x16 block on a 1024x1024 canvas, front facing symmetrical view, centered,
isolated on solid flat magenta background #FF00FF, no ground shadow, no text
```

---

## 11. 素材リストと個別プロンプト（初期最小セット）

### カテゴリA：マイキャラ（素体参照で生成 → ツールで部位分割）

**生成ルール**：A-01 を最初に作って保存。A-02以降は**必ず A-01 を参照画像に添付**し、「素体と同じポーズ・同じ位置・同じ大きさ」で生成する。

| ID | 種別 | 内容 | 染色 | 個別プロンプト（＋共通固定プロンプト） |
|---|---|---|---|---|
| A-01 | 素体 | 男女兼用マネキン（頭・胴・両腕・両脚） | 肌色 | `gender-neutral chibi base mannequin, bald round head with small ears, completely blank face with no eyes and no mouth, wearing a plain light gray sleeveless tank top and light gray shorts, arms hanging straight down slightly apart from the torso with a clear 1-pixel gap between arm and body, legs slightly apart with a gap between them, skin in light neutral gray tones for color tinting` |
| A-02 | 顔 | 元気な瞳 | 瞳色 | `the same mannequin as the reference image, add ONLY large cheerful eyes, eyebrows and a happy open mouth on the blank face, keep everything else exactly the same` |
| A-03 | 顔 | クールな瞳 | 瞳色 | `the same mannequin as the reference image, add ONLY sharp cool eyes, angled eyebrows and a small smirk, keep everything else exactly the same` |
| A-04 | 顔 | にっこり笑顔 | 瞳色 | `the same mannequin as the reference image, add ONLY happy closed curved eyes, gentle eyebrows and a cute cat-like smile, keep everything else exactly the same` |
| A-05 | 髪 | ショート | 髪色 | `the same mannequin as the reference image wearing ONLY a neat short fluffy hairstyle, hair in light gray grayscale tones for color tinting, keep body and pose exactly the same` |
| A-06 | 髪 | ツンツン勇者 | 髪色 | `the same mannequin as the reference image wearing ONLY a spiky energetic hero hairstyle, hair in light gray grayscale tones for color tinting, keep body and pose exactly the same` |
| A-07 | 髪 | ロング＋ツインテール | 髪色 | `the same mannequin as the reference image wearing ONLY long hair with two side twin tails hanging behind the shoulders, hair in light gray grayscale tones for color tinting, keep body and pose exactly the same` |
| A-08 | 衣装 | 見習いテイマー服 | 一部 | `the same mannequin as the reference image wearing a cute adventurer tunic vest with short sleeves, belt with pouches, shorts and boots, light gray base with gold trim, keep pose exactly the same` |
| A-09 | 衣装 | ナイトの軽鎧 | 固定 | `the same mannequin as the reference image wearing shiny silver and royal blue knight armor with shoulder guards and armored boots, keep pose exactly the same` |
| A-10 | 衣装 | 召喚士のローブ | 固定 | `the same mannequin as the reference image wearing a purple and gold wizard summoner robe with star patterns and wide sleeves, keep pose exactly the same` |
| A-11 | 衣装 | カジュアルパーカー | 衣装色 | `the same mannequin as the reference image wearing an oversized hoodie with long sleeves, pants and sneakers, light gray tones for color tinting, keep pose exactly the same` |
| A-12 | 帽子 | 冒険者の羽根帽子 | 固定 | `the same mannequin as the reference image wearing ONLY a fantasy adventurer hat with a feather, keep everything else exactly the same` |
| A-13 | 帽子 | 王冠 | 固定 | `the same mannequin as the reference image wearing ONLY a small golden crown with red gems, keep everything else exactly the same` |
| A-14 | マント | 勇者のマント | 一部 | `the same mannequin as the reference image wearing ONLY a red hero cape visible behind the body and below the arms, keep everything else exactly the same` |
| A-15 | 魔導書 | 見習いの魔導書（手持ち） | 本ごとに色違い | `the same mannequin as the reference image holding ONLY a small thick magic book in the screen-right hand, no weapon, keep everything else exactly the same` |
| （旧A-15） | 武器 | 廃止 | — | `holding ONLY a simple wooden sword in the screen-right hand pointing down, keep everything else exactly the same` |

- 生成後、`pixelize.py` が **素体（A-01）との差分**から追加パーツだけを抽出し、2.2/2.3 のレイヤーに分割する（例：A-08 → Top / Sleeve / Bottom、A-07 → HairFront / HairBack）。

### カテゴリB：モンスター＆ボス

**モンスターは全100匹（図鑑 No.001〜100）**：20種族 × 5属性。うち2枠（ドラゴンの火・光）は融合限定のエレメンタル・キメラとユニコーン・レクス。

- 種族（20）：スライム／ラビット／マッシュ／バット／フィッシュ／フラワー（基本コモン）、ウルフ／タートル／キャット／クラブ／ビートル／オウル（コモン〜レア）、インプ／スネーク／フェアリー／ゴースト／ベア（レア）、グリフォン／ゴーレム（エピック）、ドラゴン（レジェンド）。光・闇の個体はレア度が1段上がる。
- 名前は「属性の接頭語＋種族名」（フレイム／アクア／リーフ／ルミナ／シャドウ＋ウルフ等）。
- 画像は**種族ごとに1枚の形**を作り、**属性は体の色だけで描き分ける**（頭の上の飾り＝エンブレムは付けない。統一感のため・2026-12-03 決定）。属性はUIの属性バッジでも示す → 必要な原画は種族20枚＋融合限定2枚＋ボス5枚。
- 固有スキルは属性で、技は種族で、奥義は属性×種族で決まる（5.7）。
- 各ダンジョンの出現：草原＝草（スライム・ラビット・マッシュ・フラワー、まれにフェアリー）、溶岩＝火（ウルフ・バット・クラブ・ビートル、まれにインプ）、神殿＝水（タートル・フィッシュ・クラブ・スライム、まれにスネーク）、遺跡＝光（オウル・ラビット・キャット・フィッシュ、まれにグリフォン）、魔王城＝闇（バット・ゴースト・キャット・マッシュ、まれにインプ）。

以下は初期の手描き指定（参考）。

| ID | 登場・属性 | 名称 | サイズ | 個別プロンプト（＋共通固定プロンプト） |
|---|---|---|---|---|
| M-01 | 草原・草・雑魚 | リーフスライム | 64 | `cute round green leaf slime monster with a small sprout on top and big shiny eyes` |
| M-02 | 草原・草・ボス | エルダー・トレント | 128 | `giant ancient tree spirit boss with glowing green runes, mossy bark armor and a crown of leaves, charming but imposing` |
| M-03 | 洞窟・火・雑魚 | プチフレイムウルフ | 64 | `cute small red and orange fire wolf pup with a flaming tail and fierce cute eyes` |
| M-04 | 洞窟・火・ボス | マグマ・イフリート | 128 | `powerful lava golem demon boss made of dark volcanic rock with glowing molten cracks and horns` |
| M-05 | 神殿・水・雑魚 | バブルタートル | 64 | `cute small blue turtle with a glowing coral shell and floating water bubbles` |
| M-06 | 神殿・水・ボス | リヴァイアサン・ドラゴン | 128 | `majestic sea serpent dragon boss with sapphire scales, coral fins and an aqua aura` |
| M-07 | 遺跡・光・雑魚 | スターグリフォン雛 | 64 | `cute small white and gold baby griffin with tiny wings and a sparkling star crest` |
| M-08 | 遺跡・光・ボス | セラフィム・ガーディアン | 128 | `celestial angel knight boss with six golden wings, white marble armor and a radiant halo` |
| M-09 | 魔王城・闇・雑魚 | シャドウインプ | 64 | `cute mischievous purple and black bat imp with tiny horns and glowing yellow eyes` |
| M-10 | 魔王城・闇・ボス | 終焉の魔王バハムート | 128 | `epic dark dragon lord final boss with huge black and crimson wings, a glowing violet core and a crown of horns` |
| M-11 | 融合限定 | エレメンタル・キメラ（火＋草） | 64 | `fusion chimera beast with a blazing lion mane and emerald dragon wings` |
| M-12 | 融合限定（最上位） | 神聖幻獣ユニコーン・レクス（光＋水） | 64 | `mythical holy unicorn dragon with a rainbow crystal horn, flowing water mane and golden armor plates` |

- ボス・モンスターは共通プロンプトの `chibi fantasy RPG character` を `chibi fantasy RPG monster` に、ボスは `64x64` を `128x128` に置き換える（ボスはやや描き込みを増やしてよい）。
- 色違い（Shiny）は `pixelize.py` のパレットスワップで生成（追加生成しない）。

### カテゴリC：アイテム・UI・背景

| ID | 用途 | 名称 | サイズ | 個別プロンプト |
|---|---|---|---|---|
| I-01 | 餌 | 通常の木の実 | 32 | `item icon of a red and green fantasy berry with a small leaf` |
| I-02 | 餌 | 上質な霜降り肉 | 32 | `item icon of a cartoon bone-in roasted meat` |
| I-03 | 餌 | 黄金の秘薬 | 32 | `item icon of a glowing golden heart-shaped potion bottle with tiny wings` |
| I-04 | 通貨 | ゴールドコイン | 32 | `item icon of a thick gold coin with a paw print emblem` |
| I-05 | 通貨 | 幻獣ジェム | 32 | `item icon of a sparkling rainbow magic crystal gem` |
| I-06 | 装備 | 勇者の剣 | 32 | `item icon of a silver broadsword with a blue and gold hilt, tilted 45 degrees` |
| I-07 | 装備 | 守護の盾 | 32 | `item icon of a heater shield with gold trim and a crest` |
| I-08 | 演出 | 斬撃・爆発 | 64×4コマ | `4-frame horizontal sprite sheet of an anime slash and star burst explosion in white and yellow, each frame 64x64` |
| I-09 | 演出 | 魔法陣 | 64×4コマ | `4-frame horizontal sprite sheet of a rotating cyan magic circle with runes, each frame 64x64` |
| I-10 | 背景 | 街のタイル一式 | 32×32／枚 | `top-down 2D RPG tileset, 32x32 tiles, grass, sand path, flowers, trees seen from above, cozy fantasy houses with colorful roofs seen from a 3/4 top-down view, 16-bit JRPG style, no characters` |
| I-11〜15 | 背景 | 各ダンジョンのアリーナ | 640×360 | `top-down 640x360 pixel art battle arena with a round stone platform in the center, ` ＋各ダンジョンの景色（草原・溶岩・珊瑚の神殿・天空の遺跡・魔王城） |

- アイコンは共通プロンプトの人物向け指定（chibi / 3 heads tall / full body / feet）を外し、`64x64` を `32x32` にする。
- 演出（I-08/09）は背景をマゼンタでなく**黒 `#000000`** にし、Roblox側で明るく重ねる。
- 背景（I-10〜15）は共通プロンプトのキャラ用指定（chibi / front facing / magenta）を外す。

### 11.1 最初のテスト（4枚）

`A-01（素体）` `A-05（ショート髪）` `A-08（見習い服）` `M-01（スライム）` を生成 → `pixelize.py` で Lv1 化 → 重ねて、頭身（2頭身）・位置・輪郭・色味がそろうか確認 → A-01 だけ Lv2 まで仕上げて 2.2 の座標を確定してから量産する。

---

## 12. 開発フェーズ

| Phase | 内容 | 完了条件 |
|---|---|---|
| **1. 基盤・データ・街** | Rojo構成、`PlayerDataService`（ロック・リトライ・移行）、オフライン報酬、`PixelScreen`（640×360整数倍）、街HUDと7施設の空ウィンドウ、`Avatar2D`（プレースホルダーでレイヤー描画＋Idle/Walk） | 再ログインでデータが保持され、街で全施設が開閉でき、マイキャラが呼吸・歩行する |
| **2. 着せ替え・クラス・ショップ** | 服屋・美容院・整形外科のリアルタイム変更と試着、プリセット染色、クラス切替と `StatCalculator`、アップグレード・餌・装備の購入（サーバー検証） | 見た目変更が保存・反映され、クラスで編成モンスターの表示ステータスが変わる |
| **3. ルーム＆協力バトル** | ルーム作成／参加／準備／開始、サーバー主導のウェーブ・600秒タイマー、半自動バトル、タップ、必殺技、フィーバー、手懐け、ボスギミック、リザルト・再戦、演出（シェイク・フラッシュ・パーティクル・数値・カットイン） | 2人以上で Grassland Stage 1 を3〜5分でクリアでき、タイムアップ時も進行度報酬で終了する |
| **4. 融合・図鑑・仕上げ** | 融合UIとロジック、図鑑とコンプリートボーナス、効果音・BGM、ドット素材への差し替え、スプライトシート（主役・ボス）、バランス調整 | 5ダンジョンすべてが遊べ、全素材がドット絵に置き換わっている |

---

## 13. 未決事項（ユーザー確認待ち）

0. **キャラの向き**：右向き3/4＋左右反転に決定。上方向へ歩くときの後ろ姿を追加するかは未定（追加すると着せ替えパーツが2倍）。

1. 参考記事の後半（「ドット線の整え」「アンチエイリアスの整え」の具体例、完成図）は未確認。分かれば 2.0 と 10章 手順6 を補足する。
2. 基準パレット（64色）の採用元：公開パレットを使うか、A-01 と M-01 を Lv2 で仕上げた色から自作するか。
3. 課金（Gems / Developer Products）の範囲と、Gemsで買えるもの。
4. ルームの最大人数を4人で固定するか、6人まで開放するか。
5. サーバーをまたぐマッチングを入れる時期。
