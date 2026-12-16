--!strict
-- BOMB CLEANERS の設定値（すべて仮。あとから変える数値はここにまとめる）
local M = {}

-- 盤面
M.Board = {
	W = 15, -- 内側の横マス数（外壁込みは W+2）
	H = 13, -- 内側の縦マス数（外壁込みは H+2）
	TILE = 4, -- 1マスの大きさ（スタッド）
	BOX_RATE = 0.6, -- 空きマスに壊せる箱を置く割合
	-- 初期位置（内側の座標、1始まり）。左チーム3か所・右チーム3か所
	SPAWNS = {
		{ 1, 1 }, { 1, 7 }, { 1, 13 },
		{ 15, 1 }, { 15, 7 }, { 15, 13 },
	},
}

-- 基本ルール
M.Rule = {
	HP = 3,
	SPEED = 4, -- 毎秒のマス数
	MAX_BOMBS = 1, -- 同時に置ける爆弾
	FUSE = 2.5, -- 爆発までの秒数
	RED_AT = 0.5, -- 爆発の何秒前から赤くするか
	BLAST_LEN = 2, -- 爆風の長さ（中心から）
	BLAST_TIME = 0.5, -- 爆風の持続
	HIT_INVULN = 1.5, -- 被弾後の無敵
	RESPAWN_INVULN = 2, -- 再出現後の無敵
	CORNER = 0.6, -- 曲がり角の自動合わせ：となりの通路までこれ以内なら、そちらへよせて曲がる（マス単位）
}

-- サーバーでの移動の検証
M.Net = {
	SEND_HZ = 20, -- クライアントが位置を送る回数（毎秒）
	SLACK = 1.35, -- 速さの許容倍率（通信のゆらぎ分）
	SLACK_ADD = 0.25, -- 1回あたりの許容マス（通信のゆらぎ分）
}

-- カメラ（斜め上からの固定）
M.Camera = {
	PITCH = 58, -- 見下ろす角度（度）
	FOV = 30,
	MARGIN = 1.06, -- 盤面のまわりの余白（倍率）
	HUD_TOP = 0.08, -- 画面上部のHUD分（割合）
}

-- 仮パーツの色（素材ができたら Assets で差しかえ）
M.Colors = {
	FloorA = Color3.fromRGB(58, 46, 92),
	FloorB = Color3.fromRGB(66, 53, 104),
	Wall = Color3.fromRGB(27, 31, 59),
	Hard = Color3.fromRGB(120, 116, 140),
	Box = Color3.fromRGB(176, 118, 62),
	Bomb = Color3.fromRGB(30, 30, 40),
	BombRed = Color3.fromRGB(232, 48, 58),
	Blast = Color3.fromRGB(245, 185, 66),
	BlastCore = Color3.fromRGB(255, 241, 201),
	Minato = Color3.fromRGB(242, 118, 46),
	RingRed = Color3.fromRGB(232, 48, 58),
}

-- 画像ID（素材をアップロードしたらここに入れる。0 のあいだは仮パーツ）
M.Assets = {
	CharacterSheet = 0,
	Floor = 0,
	HardBlock = 0,
	SoftBlock = 0,
	BombSheet = 0,
	BlastSheet = 0,
}

return M
