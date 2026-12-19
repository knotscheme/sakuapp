# みんなで巨大コイン落とし！（Co-op Coin Pusher）

Roblox 用の協力型コイン落とし。Rojo プロジェクト（`rbx/`）。

- ユニバース ID: 10790665378 / プレイス ID: 119962593460690
- 公開：`rojo build . -o CoinPusher.rbxl` のあと Open Cloud の places/versions API に送る（versionType=Published）

## つくり

| ファイル | 役目 |
|---|---|
| `rbx/src/shared/Cfg.luau` | 台の寸法・確率・強化の値段など 数字ぜんぶ |
| `rbx/src/shared/Snd.luau` / `Img.luau` | 寿司飛ばしで上げた音と絵の流用（同じアカウント） |
| `rbx/src/server/Machine.luau` | 台・押し台・受け皿・アーチ看板・観客デッキ・発射台のモデリング |
| `rbx/src/server/Data.luau` | DataStore 保存（2分ごと・退出時・BindToClose、読込失敗時は上書きしない） |
| `rbx/src/server/init.server.luau` | 押し台の制御、コインの生成と回収、分配、ゲージ、強化、転生 |
| `rbx/src/client/init.client.luau` | 画面、カメラ、ねらい（タップした列へ飛ばす）、演出、音 |
| `rbx/src/client/Monitor.luau` | 背面パネルの大モニター演出（回収数・ゲージ・協力ミッション・カットイン・大なだれ・お知らせ帯） |

## 決めごと（Roblox の規約に合わせて）

- 賭けごとにしない：コインを落とすのはタダ（クールダウンのみ）。Robux でコインや確率を売らない。ルーレット・スロット・「JACKPOT」の言葉は使わない（ゲージ名は「大なだれゲージ」）。
- 押し台は物理で動かす：PrismaticConstraint のサーボで往復。コインと押し台の持ち主はサーバー（SetNetworkOwner(nil)）。
- 分け方：回収したコインは 落とした人に 70%、のこり 30% は その場の全員で山分け。最初に並んでいるコインと大なだれで降るコインは全員で山分け。
- 台の上は最大 220 枚。こえたら一番古いコインをその場で回収（なくならない）。

## 試し方（3ステップ）

1. `cd coin-pusher/rbx && rojo build . -o CoinPusher.rbxl`（ビルド済みの .rbxl も配布）
2. Studio で開き、「ゲームの設定 → セキュリティ → Studio から API サービスへのアクセス」を ON にして ▶ プレイ
3. 台をクリック（長押しで連射）→ 右の「強化」で らくらく発射 / コインみがき / 自動発射 を買う → ゲージ 100% で大なだれ

## 次にやりたいこと

- 専用の効果音（コインのジャラジャラ、押し台のガコン）と BGM を作って上げる
- 台の飾りの 3D モデル（MeshPart）、コインの刻印
- 協力ミッション（「みんなで 1000 枚落とそう」）、日替わりの台
