import re
def ed(f,*rs):
    s=open(f).read()
    for a,b in rs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(f,'w').write(s)
ed('shared/Stage.luau',
("-- 章を選ぶ。二度呼んでもよい","""-- 催しの討伐の舞台。章とは別の番号に置き、章の並び（ids）には入れない
Stage.raid = 20
do
	local n = Stage.raid
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "正月の討伐", "大獅子" }, "雪の参道へ", "load_sando"
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "shishi" }, "shishi", ""
	Stage.steps[n] = { start = { 0, -166 }, boss = { 0, -36 }, purge = { 0, -14 }, gates = {} }
end
-- 終えた印の名。章は章の名、討伐は催しの名
function Stage.key(n: number): string return n == Stage.raid and "raid_shishi" or Stage.ids[n] end
-- 章を選ぶ。二度呼んでもよい"""),
("function Stage.of(id: any): number return table.find","function Stage.of(id: any): number return id == \"raid_shishi\" and Stage.raid or table.find"),
)
ed('shared/Set.luau',
("} :: { any }\nfunction Set.sky","""} :: { any }
Set.air[20] = { 0.30, Color3.fromRGB(92, 108, 140), Color3.fromRGB(34, 42, 66), 4.6, 1.5, Color3.fromRGB(52, 60, 82), Color3.fromRGB(88, 102, 138) } -- 夜明け前の、澄んだ雪の山。明けていく所は、各自の画面が動かす
function Set.sky"""),
)
ed('shared/Config.luau',
("-- 村の門：集まれる人数","""-- 催しの討伐：大獅子。高さ十六メートル。数字は、本当の大きさでのメートル（上の倍率は掛けない）
-- limbs: 刃が届く所 { 骨, 骨, 太さ, 下げる, 前へ }、turn: 向き直る速さ（ラジアン/秒）、view: 画面を引く時の大きさ、sight: 追ってくる距離、out: 縁の外へも出てくる余地
-- room: 前へ走る長さ（場の外へは走り出さない）、back: 後ろにいる相手へも使う、far: 遠くの一人を狙う
C.size.shishi = 8
;(C.mobs :: any).shishi = { name = "大獅子", hp = 12500, size = 8, view = 6, body = 4.2, reach = 12, sight = 90, out = 14, turn = 1.5, giant = true, move = "walk", v = 4.6, near = 8.6, gain = 90, flinch = 1e9, big = true, boss = true, rest = 2.4, area = { 0, 0, 33 },
	limbs = {
		{ "FLowerL", "FPawL", 1.15, 1.2, 0 }, { "FLowerR", "FPawR", 1.15, 1.2, 0 }, { "HMetaL", "HPawL", 1.15, 1.2, 0 }, { "HMetaR", "HPawR", 1.15, 1.2, 0 },
		{ "Head", "Jaw", 2.3, 1.2, 2.0 }, { "Chest", "Hips", 2.1, 3.4, 0 },
	},
	react = { parry = { "hit", 1.05, 1 }, kneel = { "kneel", 4.8, 1 } },
	attacks = {
		{ clip = "bite", speed = 1, lock = 0.62, stop = 2.15, range = { 5, 13 }, w = 4, clack = { 1.0, 1.28 }, hits = { { kind = "circle", at = 8.6, from = 0.95, to = 1.08, r = 3.3, dmg = 17, parry = true }, { kind = "circle", at = 8.6, from = 1.23, to = 1.36, r = 3.3, dmg = 13, parry = true } } },
		{ clip = "claw", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 9.5 }, w = 4, hits = { { kind = "circle", at = 5.6, from = 0.94, to = 1.12, r = 4.0, dmg = 16, parry = true } } },
		{ clip = "stomp", speed = 1, lock = 0.80, stop = 2.7, range = { 0, 14 }, w = 3, cry = 0.4, hits = { { kind = "circle", at = 5.4, from = 1.38, to = 1.50, r = 4.0, dmg = 20 }, { kind = "ring", at = 5.4, from = 1.44, to = 2.60, r = 16, speed = 13, dmg = 11, slam = 3.0 } } },
		{ clip = "whirl", speed = 1, lock = 0.70, stop = 4.2, range = { 4, 14 }, w = 3, mane = true, hits = { { kind = "arc", from = 1.28, to = 1.42, r = 12.5, ang = 58, dmg = 9, parry = true }, { kind = "arc", from = 1.88, to = 2.02, r = 12.5, ang = 58, dmg = 9, parry = true }, { kind = "arc", from = 2.48, to = 2.62, r = 12.5, ang = 58, dmg = 9, parry = true }, { kind = "arc", from = 3.16, to = 3.34, r = 13, ang = 50, dmg = 15, parry = true } } },
		{ clip = "ram", speed = 1, lock = 1.05, stop = 3.2, range = { 13, 34 }, w = 3, room = 22, hits = { { kind = "body", from = 1.28, to = 2.40, r = 4.6, at = 4, dmg = 22 } } },
		{ clip = "spin", speed = 1, lock = 0.10, stop = 2.4, range = { 0, 8 }, w = 2, back = true, hits = { { kind = "body", from = 0.86, to = 1.46, r = 8.6, dmg = 15 } } },
		{ clip = "leap", speed = 1, lock = 0.95, stop = 3.2, range = { 14, 30 }, w = 3, room = 16, high = { 1.05, 1.92 }, hits = { { kind = "body", from = 1.93, to = 2.10, r = 6.2, dmg = 24 }, { kind = "ring", from = 2.0, to = 3.1, r = 17, speed = 14, dmg = 11, slam = 3.6 } } },
		{ clip = "breath", speed = 1, lock = 1.2, stop = 5.4, range = { 14, 60 }, w = 0, far = true, breath = { 0.15, 2.30, 4.35 }, hits = { { kind = "beam", from = 2.36, to = 4.30, a0 = 30, a1 = -30, t0 = 2.45, t1 = 4.20, r = 1.7, near = 15, far = 38, dmg = 26 } } },
	} }
C.foe.shishi = { every = 17, first = 9 } -- 溜め光線の間（秒）
-- 村の門：集まれる人数"""),
)
ed('shared/Rules.luau',
("-- 広がる攻撃が、いま当たるか","""-- 口からの光線。左から右へ薙ぐ間の、光の向き（ラジアン。左が正）と、地に着く所までの距離(m)
function Rules.beamAt(h: any, e: number): number
	local u = math.clamp((e - h.t0) / (h.t1 - h.t0), 0, 1)
	return math.rad(h.a0 + (h.a1 - h.a0) * u)
end
function Rules.beamLen(h: any, p: any, M: number): number
	local d = p.tx and math.sqrt((p.tx - p.x) ^ 2 + (p.tz - p.z) ^ 2) / M or 20
	return math.clamp(d, h.near, h.far)
end
-- 光が身の丈まで下りてくるのは、着く所の手前だけ。その内側は、下をくぐれる
function Rules.beamLow(len: number): number return 8.6 + (len - 8.6) * 0.6 end
-- 広がる攻撃が、いま当たるか"""),
("function Rules.areaHit(h: any, e: number, dx: number, dz: number, yaw: number): boolean","function Rules.areaHit(h: any, e: number, dx: number, dz: number, yaw: number, len: number?): boolean"),
("	if h.kind == \"ring\" then\n		local front","""	if h.kind == "beam" then
		local lx, lz = Rules.dir(yaw + Rules.beamAt(h, e))
		local along, side = dx * lx + dz * lz, math.abs(dx * lz - dz * lx)
		local l = len or 20
		return side < h.r and along > Rules.beamLow(l) and along < l + 2.4
	end
	if h.kind == "ring" then
		local front"""),
)
ed('shared/Raid.luau',
('	blade = "hatsuhi",','	party = 8, -- 一緒に行ける人数\n	blade = "hatsuhi",'),
)
