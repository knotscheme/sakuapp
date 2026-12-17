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

-- 強化ボード。M.bNodes(キャラID) でそのキャラのマスの一覧（id・q・r・ring・k・v・big・cost・lv・ic・n・desc）
local BD = Config.Board
local nodeCache: { [string]: { any } } = {}
function M.bNodes(cid: string): { any }
	if nodeCache[cid] then
		return nodeCache[cid]
	end
	local kinds = BD.CH[cid] or BD.CH.minato
	local icons = BD.ICON[cid] or {}
	local sp = BD.SP[cid] or BD.SP.minato
	local list = {}
	for id, pos in BD.POS do
		local ring = pos[3]
		local nd: any = { id = id, q = pos[1], r = pos[2], ring = ring, big = ring == 3 }
		if id == 1 then
			nd.k, nd.v, nd.cost, nd.lv, nd.ic, nd.n, nd.desc = "start", 0, 0, 1, "", "スタート", "ここから となりのマスへ進もう"
		else
			local k = kinds[id - 1] or "spd"
			local rg = BD.RING[ring]
			nd.k, nd.cost, nd.lv = k, rg.cost, rg.lv
			if k == "sp" then
				nd.v, nd.cost, nd.ic, nd.n, nd.desc = 0, BD.SP_COST, sp.ic, sp.n, sp.desc
			elseif k == "o1" or k == "o2" then
				local ou = (BD.OU[cid] or BD.OU.minato)[k]
				nd.v, nd.cost, nd.ic, nd.n, nd.desc = 0, BD.OUGI_COST, ou.ic, ou.n, "奥義：" .. ou.desc
			else
				local kd = BD.KIND[k]
				nd.v = if nd.big then kd.b else kd.s
				nd.ic = icons[k] or kd.ic
				nd.n = kd.n
				nd.desc = string.format(kd.fmt, if kd.pct then math.floor(nd.v * 100 + 0.5) else nd.v)
			end
		end
		list[id] = nd
	end
	nodeCache[cid] = list
	return list
end
-- 開けたマス（{["2"]=true,...}）の合計。versus なら対戦の上限をかける
-- 奥義のマス（o1・o2）は t.o1 / t.o2。対戦では first（先に開けた方 "o1"/"o2"）だけ
function M.board(cid: string, owned: { [any]: any }?, versus: boolean, first: string?): { [string]: any }
	local t: { [string]: any } = { spd = 0, fuse = 0, gauge = 0, item = 0, irate = 0, inv = 0, blast = 0, bomb = 0, hp = 0, gstart = 0, sp = nil, o1 = false, o2 = false }
	if not owned then
		return t
	end
	local L = M.bNodes(cid)
	for id in owned do
		local nd = L[tonumber(id) or 0]
		if nd then
			if nd.k == "sp" then
				t.sp = (BD.SP[cid] or BD.SP.minato).id
			elseif nd.k == "o1" or nd.k == "o2" then
				t[nd.k] = true
			elseif t[nd.k] ~= nil then
				t[nd.k] += nd.v
			end
		end
	end
	if versus then
		for k, cap in BD.CAP do
			t[k] = math.min(t[k], cap)
		end
		if t.o1 and t.o2 then
			local keep = if first == "o2" then "o2" else "o1"
			t.o1, t.o2 = keep == "o1", keep == "o2"
		end
	end
	return t
end
-- となりのマス（六角形）
function M.bAdj(a: any, b: any): boolean
	local dq, dr = b.q - a.q, b.r - a.r
	return (math.abs(dq) + math.abs(dr) + math.abs(dq + dr)) == 2
end
-- そのマスがとなりにあるか（まん中はいつも開いている）
function M.bOpen(cid: string, owned: { [any]: any }?, id: number): boolean
	local L = M.bNodes(cid)
	local nd = L[id]
	if not nd or id == 1 then
		return false
	end
	if M.bAdj(L[1], nd) then
		return true
	end
	for oid in owned or {} do
		local o = L[tonumber(oid) or 0]
		if o and M.bAdj(o, nd) then
			return true
		end
	end
	return false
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
