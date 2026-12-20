-- セーブ（DataStore）。Studio で API が 使えないときは 保存せずに 遊べる
local DSS = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))

local D = {}
local store = nil
pcall(function()
	store = DSS:GetDataStore("LeatherFactory_v1")
end)

local profs = {}
local loaded = {}

--[[ 1人ぶんの データ
	Money   いまの お金
	Earned  これまでの 合計かせぎ
	Made    作った 製品の 数
	Inventory { [キー] = 数 }   原皮 H_ / 鞣し革 L_ / 完成革 F_ / 製品 P_
	Upgrades  { gun, tub, dye, knife, machine, shelf, ad, belt1, belt2, belt3, appr }
	ShopDisplay { [棚の番号] = 製品キー }
	DyeSel / ProdSel  最後に 選んだ 色と 製品（自動化で 使う）
	Tut  チュートリアルの 進み
	Guns { [銃キー] = true }  持っている 武器 / Gun  そうび中の 武器
	Rebirth  再生した 回数
	Dex { [動物] = 狩った数 } / DexM { [動物] = true }（変異を 見た）
]]
local function fresh()
	local up = {}
	for _, k in Cfg.UP_ORDER do
		up[k] = 0
	end
	return {
		Money = 0,
		Earned = 0,
		Made = 0,
		Likes = 0,
		Cash = 0, -- レジに たまった お金（お金置き場で 回収）
		Inventory = {},
		Upgrades = up,
		ShopDisplay = {},
		DyeSel = "br",
		ProdSel = "kc",
		Tut = 0,
		Guns = { fluff = true },
		Gun = "fluff",
		Rebirth = 0,
		Dex = {},
		DexM = {},
		PDex = {}, -- 製品図鑑 { ["kc_1"] = 作った数 }
		PBest = {}, -- 製品ごとの いちばん 高い 売値
	}
end

local function num(x, hi)
	if type(x) == "number" and x == x and x >= 0 and x < (hi or 1e15) then
		return math.floor(x)
	end
	return 0
end

local function fix(v)
	local p = fresh()
	if type(v) ~= "table" then
		return p
	end
	p.Money = num(v.Money)
	p.Earned = num(v.Earned)
	p.Made = num(v.Made)
	p.Likes = num(v.Likes)
	p.Cash = num(v.Cash)
	p.Tut = num(v.Tut, 100)
	if type(v.Inventory) == "table" then
		for k, n in v.Inventory do
			if type(k) == "string" and Cfg.parse(k) then
				local c = num(n, 1e9)
				if c > 0 then
					p.Inventory[k] = c
				end
			end
		end
	end
	if type(v.Upgrades) == "table" then
		for _, k in Cfg.UP_ORDER do
			p.Upgrades[k] = math.min(num(v.Upgrades[k], 1000), Cfg.UP[k].max)
		end
	end
	if type(v.ShopDisplay) == "table" then
		for i = 1, Cfg.SLOTS_MAX do
			local k = v.ShopDisplay[tostring(i)] or v.ShopDisplay[i]
			if type(k) == "string" then
				local q = Cfg.parse(k)
				if q and q.s == "P" then
					p.ShopDisplay[tostring(i)] = k
				end
			end
		end
	end
	if type(v.DyeSel) == "string" and Cfg.COLOR[v.DyeSel] then
		p.DyeSel = v.DyeSel
	end
	if type(v.ProdSel) == "string" and Cfg.PROD[v.ProdSel] then
		p.ProdSel = v.ProdSel
	end
	if type(v.Guns) == "table" then
		for k, on in v.Guns do
			if on == true and Cfg.GUN[k] then
				p.Guns[k] = true
			end
		end
	end
	-- 前の「銃の 強化」を 武器に おきかえる（強化の ぶんだけ 銃を プレゼント）
	if type(v.Upgrades) == "table" and type(v.Upgrades.gun) == "number" and not v.Guns then
		local lv = v.Upgrades.gun
		for _, t in { { 2, "bubble" }, { 6, "twin" }, { 10, "net" }, { 14, "cannon" } } do
			if lv >= t[1] then
				p.Guns[t[2]] = true
				p.Gun = t[2]
			end
		end
	end
	if type(v.Gun) == "string" and p.Guns[v.Gun] then
		p.Gun = v.Gun
	end
	p.Rebirth = num(v.Rebirth, 1000)
	if type(v.Dex) == "table" then
		for _, k in Cfg.DEX_ORDER do
			local c = num(v.Dex[k], 1e9)
			if c > 0 then
				p.Dex[k] = c
			end
		end
	end
	if type(v.PDex) == "table" then
		for _, pr in Cfg.PRODUCTS do
			for r = 1, #Cfg.RANKS do
				local key = Cfg.pdexKey(pr.k, r)
				local c = num(v.PDex[key], 1e9)
				if c > 0 then
					p.PDex[key] = c
				end
			end
		end
	end
	if type(v.PBest) == "table" then
		for _, pr in Cfg.PRODUCTS do
			local c = num(v.PBest[pr.k], 1e12)
			if c > 0 then
				p.PBest[pr.k] = c
			end
		end
	end
	if type(v.DexM) == "table" then
		for _, k in Cfg.DEX_ORDER do
			if v.DexM[k] == true then
				p.DexM[k] = true
			end
		end
	end
	return p
end

function D.load(plr)
	local key = "u_" .. plr.UserId
	local p = nil
	local s = store
	if s then
		for i = 1, 3 do
			local ok, v = pcall(function()
				return s:GetAsync(key)
			end)
			if ok then
				p = fix(v)
				loaded[plr] = true
				break
			end
			task.wait(i)
		end
	end
	local prof = p or fresh()
	profs[plr] = prof
	return prof
end

function D.get(plr)
	return profs[plr]
end

-- 持ちものの 増減（へらせないときは false）
function D.add(plr, key, n)
	local p = profs[plr]
	if not p then
		return false
	end
	local c = (p.Inventory[key] or 0) + n
	if c < 0 then
		return false
	end
	p.Inventory[key] = c > 0 and c or nil
	return true
end

function D.count(plr, key)
	local p = profs[plr]
	return p and (p.Inventory[key] or 0) or 0
end

function D.save(plr)
	local p = profs[plr]
	local s = store
	if not p or not s or not loaded[plr] then
		return -- 読みこみに 失敗した人は 上書きしない（データを 消さないため）
	end
	local key = "u_" .. plr.UserId
	for i = 1, 3 do
		local ok = pcall(function()
			s:SetAsync(key, p, { plr.UserId })
		end)
		if ok then
			return
		end
		task.wait(i)
	end
end

function D.drop(plr)
	D.save(plr)
	profs[plr] = nil
	loaded[plr] = nil
end

-- 2分ごとに 保存
task.spawn(function()
	while true do
		task.wait(120)
		for _, plr in Players:GetPlayers() do
			task.spawn(D.save, plr)
		end
	end
end)

-- サーバーが 閉じるときも 保存（退出の 処理を 先に 走らせる）
D.beforeClose = nil
game:BindToClose(function()
	if D.beforeClose then
		pcall(D.beforeClose)
	end
	local left = 0
	for _, plr in Players:GetPlayers() do
		left += 1
		task.spawn(function()
			D.save(plr)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do
		task.wait(0.2)
	end
end)

return D
