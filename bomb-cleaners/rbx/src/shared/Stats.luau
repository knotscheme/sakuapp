--!strict
-- キャラの強さ（Lv で伸びる）。サーバーとクライアントで同じ計算をする
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
local R, PR = Config.Rule, Config.Progress

local M = {}

local function ch(ci: number): any
	return Config.Characters[ci] or Config.Characters[1]
end

function M.tier(lv: number): number
	local t = 1
	for i, at in PR.TIER_AT do
		if lv >= at then
			t = i
		end
	end
	return t
end

function M.maxHp(lv: number): number
	return R.HP + (M.tier(lv) - 1) * PR.HP_PER_TIER
end

function M.speed(ci: number, lv: number): number
	local c = ch(ci)
	return (c.speed or 1) + (c.growSpeed or 0) * (lv - 1)
end

function M.blast(ci: number, lv: number): number
	local c = ch(ci)
	return (c.blast or 0) + (if c.blastAt and lv >= c.blastAt then 1 else 0)
end

function M.fuse(ci: number, lv: number): number
	local c = ch(ci)
	return (c.fuse or R.FUSE) + (c.growFuse or 0) * (lv - 1)
end

function M.itemRate(ci: number, lv: number): number
	local c = ch(ci)
	return (c.itemRate or 1) + (c.growItem or 0) * (lv - 1)
end

-- 画面に出す一言（今の Lv の持ち味）
function M.traitText(ci: number, lv: number): string
	local c = ch(ci)
	if c.id == "minato" then
		return string.format("移動 ×%.2f", M.speed(ci, lv))
	elseif c.id == "chloe" then
		return string.format("爆風 +%d", M.blast(ci, lv))
	elseif c.id == "rin" then
		return string.format("導火線 %.2f秒", M.fuse(ci, lv))
	elseif c.id == "sanen" then
		return string.format("移動 ×%.2f　導火線 %.2f秒", M.speed(ci, lv), M.fuse(ci, lv))
	elseif c.id == "surao" then
		return string.format("爆風 +%d　導火線 %.2f秒", M.blast(ci, lv), M.fuse(ci, lv))
	elseif c.id == "hanachan" then
		return string.format("移動 ×%.2f　アイテム ×%.2f", M.speed(ci, lv), M.itemRate(ci, lv))
	end
	return string.format("アイテム ×%.2f", M.itemRate(ci, lv))
end

-- 強化ボード：開けたマス（{[id]=true}）の合計。versus なら対戦の上限をかける
local BNODE: { [number]: any } = {}
for _, nd in Config.Board.NODES do
	BNODE[nd.id] = nd
end
M.BNODE = BNODE
function M.board(owned: { [any]: any }?, versus: boolean): { [string]: any }
	local t: { [string]: any } = { spd = 0, fuse = 0, gauge = 0, item = 0, inv = 0, blast = 0, bomb = 0, hp = 0, gstart = 0, sp = false }
	if not owned then
		return t
	end
	for id in owned do
		local nd = BNODE[tonumber(id) or 0]
		if nd then
			if nd.k == "sp" then
				t.sp = true
			elseif t[nd.k] ~= nil then
				t[nd.k] += nd.v
			end
		end
	end
	if versus then
		for k, cap in Config.Board.CAP do
			t[k] = math.min(t[k], cap)
		end
	end
	return t
end
-- となりのマス（六角形）
function M.bAdj(a: any, b: any): boolean
	local dq, dr = b.q - a.q, b.r - a.r
	return (math.abs(dq) + math.abs(dr) + math.abs(dq + dr)) == 2
end
-- そのマスを開けられるか（まん中とつながっている）
function M.bOpen(owned: { [any]: any }?, id: number): boolean
	local nd = BNODE[id]
	if not nd then
		return false
	end
	if nd.k == "start" then
		return true
	end
	for oid in owned or {} do
		local o = BNODE[tonumber(oid) or 0]
		if o and M.bAdj(o, nd) then
			return true
		end
	end
	-- まん中はいつも開いている
	return M.bAdj(BNODE[1], nd)
end

function M.charIndex(id: string): number?
	for i, c in Config.Characters do
		if c.id == id then
			return i
		end
	end
	return nil
end

return M
