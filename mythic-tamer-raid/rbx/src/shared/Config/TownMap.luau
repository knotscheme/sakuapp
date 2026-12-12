-- 街の当たり判定（サーバーのプレイヤーの移動と、クライアントのペットの動きで同じものを使う）：建物（屋根）・噴水・看板・木の列などの上には立てない
local Game = require(script.Parent.Game)
local Lounge = require(script.Parent.Lounge)
local M = {}
local BLOCK = {}
M.BLOCK = BLOCK
for _, f in Game.FAC do
	-- 建物の絵は斜め（左上と右上のすみは空いている）ので、四角いっぱいではなく、壁（下）と屋根のまん中（上）の2つにする
	local r = f.r
	-- 見えない壁に感じないよう、絵より少し内側にする（左右16・下30。2026-12-11）
	table.insert(BLOCK, { r[1] + 16, r[2] + 62, r[1] + r[3] - 16, r[2] + r[4] - 30 }) -- 壁
	table.insert(BLOCK, { r[1] + 44, r[2] + 30, r[1] + r[3] - 28, r[2] + 62 }) -- 屋根
end
-- ランキングボード（足もと 722,612・幅80×高さ86。クライアントの RANK_BOARD と同じ）の上にも立てない
table.insert(BLOCK, { 722 - 44, 612 - 92, 722 + 44, 612 + 6 })
-- ガチャの看板（足もと 420,410・幅93。クライアントと同じ）：足の柱のあたりには立てない。看板より奥に立つと看板の後ろに隠れる
table.insert(BLOCK, { 420 - 50, 410 - 30, 420 + 50, 410 + 6 })
-- 顔ハメパネル（足もと 1015,985・幅400。クライアントと同じ）：手前のふちには立てない（後ろにはまわれる＝顔を入れる所）
table.insert(BLOCK, { 1015 - 196, 985 - 34, 1015 + 196, 985 + 6 })
-- 街と訓練場のあいだの木の列（x=0 あたり）：道（y=226〜302）のところだけ通れる
table.insert(BLOCK, { -26, 0, 40, 226 })
table.insert(BLOCK, { -26, 330, 40, 768 }) -- 下（y>768）は雪合戦の広場につながる
-- 街とレイドの門の広場のあいだの木の列（x=1262 あたり）も、道のところだけ通れる
table.insert(BLOCK, { 1236, 0, 1300, 226 })
table.insert(BLOCK, { 1236, 330, 1300, 745 }) -- 下（y>745）は館の広場につながる
-- 街の下の木の列（y=690〜725）：まん中の道のあたり（x=550〜750）だけ通れる。訓練場とレイドの門の広場の下は森
table.insert(BLOCK, { 40, 690, 550, 725 })
table.insert(BLOCK, { 750, 690, 1236, 725 })
table.insert(BLOCK, { -700, 690, -445, 1100 }) -- 訓練場の下の森（右側は雪合戦の広場に切りひらいた。tools/extend_town.py の SNOW_X0）
table.insert(BLOCK, { -445, 690, 40, 768 })
-- 顔ハメパネルの右は館の広場（tools/extend_home.py で森を切りひらいた）。上の木の列と右はしの木だけ
table.insert(BLOCK, { 1236, 690, 1806, 745 })
table.insert(BLOCK, { 1806, 690, 1960, 1100 })
-- 館（Config/Home の MANSION：足もと 1590,1000・幅380）：建物には入れない。ドアの前の階段（x=1540〜1600）には立てる
table.insert(BLOCK, { 1406, 760, 1774, 968 })
-- ストーリーの門の柱（門の絵の足もと x=640, y=1045。柱は x=640±85）
table.insert(BLOCK, { 527, 965, 585, 1016 }) -- 柱の根もとまで（手前の 1016〜は立てる＝柱の前に見える）
table.insert(BLOCK, { 699, 965, 757, 1016 })
-- レイドの門（クライアントの RAID_GATE と同じ：中心 x=1640・足もと y=330・300×293）。階段の前に立てる
table.insert(BLOCK, { 1500, 60, 1790, 285 })
-- 訓練場のダミー（クライアントの TRAIN_DUMMY と同じ場所）の上には立てない
for _, d in { { -415, 458, 14 }, { -340, 440, 30 }, { -265, 458, 14 } } do
	table.insert(BLOCK, { d[1] - d[3], d[2] - 14, d[1] + d[3], d[2] + 6 })
end
local FOUNT = Vector2.new(640, 418)

function M.walkable(x: number, y: number): boolean
	-- 館のラウンジ（街の右の外）は、ラウンジの床だけ
	if Lounge.inLounge(x) then
		return Lounge.walkable(x, y)
	end
	local dx, dy = x - FOUNT.X, y - FOUNT.Y
	if (dx / 72) ^ 2 + (dy / 42) ^ 2 < 1 then
		return false
	end
	for _, b in BLOCK do
		if x > b[1] and x < b[3] and y > b[2] and y < b[4] then
			return false
		end
	end
	return true
end

return M
