# 宣伝の素材（2026-12-29 に用意）

## 2026-12/（そのまま使う物）
- `icon_kyubi_512.png`：新しいアイコン
- `thumb1_kyubi.jpg`〜`thumb5_musou.jpg`：サムネイル。1920×1080、並べる順。`thumb4_sato` は正月の旗が写るので 1 月 11 日より後は外す
- `movie_hajimari_24s.mp4`：冒頭の物語
- `pv_yoko.mp4`・`pv_tate.mp4`：紹介動画 約29秒（横 1920×1080、縦 1080×1920）。SNS・攻略サイト用

## sozai/（文字の無い元の素材）
- `kyubi_*.jpg`・`oni_shikaku.jpg`：利用者が Gemini で作った絵。`oni_shikaku` は角の根元のひび・垂れた黒が傷や血に見えるので、Roblox へは出さない
- `ougi_*.mp4`：奥義（文字なし、30 コマ/秒）。九尾だけ 720p
- `play_ch1/`：実機の画面（1600×739）。番号は「場面の切り出し」の番号

作り方は `tools/promo/`（`S`＝作業の置き場。`og1080.sh` は先に `tools/ougi_dump.py` が要る。作業の置き場にあった書体・コマの場所は中の道筋を直して使う）。

## Roblox の決まり（公式の頁で 2026-12-29 に確かめた）
- 広告（Ads Manager）の絵は**サムネイル**。動画は選べない。25 枚まで試せる
- ゲームの頁に載せる動画は、本物の遊ぶ画面だけ。**足した語り・声・歌詞のある曲は不可**、宣伝の文句（「無料」など）も不可。月 3 本まで、落ちても数に入る。上の pv と movie は**そのまま出さない**
- サムネイルとアイコンは広い年齢向け：流血、暴力の当たる瞬間、恐ろしい姿は不可。下の方に大事な字を置かない
- `thumb2_kiru`・`thumb3_ougi` は「暴力の当たる瞬間」と見られるおそれがある。先に `thumb1`・`thumb4` だけを出す
- https://create.roblox.com/docs/production/publishing/thumbnails ／ https://create.roblox.com/docs/production/promotion/ads-manager
