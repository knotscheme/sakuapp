-- 街の窓（施設・ステータス・バッグ・たまご・図鑑・ダンジョン入口・ルーム・リザルト）
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared.Config.Game)
local Monsters = require(Shared.Config.Monsters)
local Skills = require(Shared.Config.Skills)
local Dungeons = require(Shared.Config.Dungeons)
local Eggs = require(Shared.Config.Eggs)
local F = require(Shared.Formulas)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Hatch = require(script.Parent.Hatch)

local P = {}
local ctx -- init から渡される
P.current = nil :: string?
local redraw: (() -> ())? = nil

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local function fmt(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
P.fmt = fmt

local function avKey(av, weapon)
	return table.concat({ av.skin, av.hair, av.hc, av.face, av.eye, av.outfit, av.ot, av.hat, av.cape, weapon }, ",")
end
P.avKey = avKey

-- 窓を開く。draw はプロフィールが変わるたびに呼び直す
local function open(name: string, title: string, w: number, h: number, draw: (body: Frame) -> ())
	local _, body = ctx.open(title, w, h, function()
		if P.current == name then
			P.current = nil
			redraw = nil
		end
	end)
	P.current = name
	redraw = function()
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		draw(body)
	end
	redraw()
end

function P.refresh()
	if redraw then
		redraw()
	end
end

local function T(parent: Instance, text: string, size: number?, col: Color3?, props)
	local t = UI.text({ Text = text, TextSize = size or 14, TextColor3 = col or UI.C.text, TextWrapped = true, Size = UDim2.new(1, -8, 0, (size or 14) + 6), Parent = parent })
	if props then
		for k, v in props do
			(t :: any)[k] = v
		end
	end
	return t
end

-- モンスターの小さな箱
local function monCell(parent: Instance, m, sel: boolean, onClick, order: number?, extra: string?)
	local v = Monsters[m.id] or { n = m.id, r = "Common" }
	local c = UI.cell({ LayoutOrder = order or 0, Parent = parent }, onClick)
	UI.stroke(c, UI.RARITY[v.r or "Common"] or Color3.new(1, 1, 1), 1.5, 0.3)
	UI.select(c, sel)
	local img = Sprite.new("Mon/" .. m.id, false, m.shiny)
	img.Size = UDim2.fromOffset(44, 44)
	img.AnchorPoint = Vector2.new(0.5, 0)
	img.Position = UDim2.new(0.5, 0, 0, 2)
	img.Parent = c
	UI.text({ Text = v.n, TextSize = 10, TextWrapped = true, Size = UDim2.new(1, -4, 0, 22), Position = UDim2.fromOffset(2, 46), Parent = c })
	UI.text({ Text = "Lv" .. (m.lv or 1) .. " ★" .. (m.rank or 1) .. (if m.shiny then " ✨" else ""), TextSize = 10, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 68), Parent = c })
	if extra then
		UI.text({ Text = extra, TextSize = 10, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 80), Parent = c })
	end
	return c
end
P.monCell = monCell

local function bottomRow(body: Frame, h: number?): Frame
	local r = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, h or 44), Parent = body })
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 8)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = r
	return r
end

--------------------------------------------------------------------------------
-- アップグレード
local UPG = {
	{ "atk", "モンスター強化", "全モンスターの攻撃 +3% / Lv", function(l) return math.floor(200 * l ^ 1.5 + 0.5) end, 10 },
	{ "idle", "放置効率", "放置上限 +1時間・獲得 +10%", function(l) return math.floor(300 * l ^ 1.6 + 0.5) end, 10 },
	{ "slot", "モンスター編成枠", "3 → 4 → 5 枠", function(l) return if l == 3 then 1000 else 3000 end, 5 },
	{ "box", "モンスターBOX", "+10 体", function(l) return 200 + (l - 30) * 20 end, 150 },
}
function P.upgrade()
	open("upgrade", "アップグレード", 620, 330, function(body)
		local d = ctx.prof()
		local sf = UI.scroll(body, UDim2.fromScale(1, 1))
		UI.grid(sf, 2, 120)
		for i, u in UPG do
			local k, n, desc, cost, max = u[1], u[2], u[3], u[4], u[5]
			local lv = d.up[k]
			local done = lv >= max
			local c = UI.cell({ LayoutOrder = i, Parent = sf })
			local lvt = if k == "slot" then lv .. "枠" elseif k == "box" then lv .. "体" else "Lv." .. lv
			T(c, n .. "  " .. lvt, 17, nil, { Position = UDim2.fromOffset(4, 8), TextXAlignment = Enum.TextXAlignment.Left })
			T(c, desc, 12, UI.C.sub, { Position = UDim2.fromOffset(4, 34), TextXAlignment = Enum.TextXAlignment.Left })
			UI.button({ Text = if done then "最大" else "強化 " .. fmt(cost(lv)), TextSize = 15, Size = UDim2.fromOffset(150, 38), Position = UDim2.fromOffset(10, 70), BackgroundColor3 = if done then UI.C.panel else UI.C.green, Parent = c }, function()
				if not done then
					ctx.act("upgrade", k)
				end
			end)
		end
	end)
end

--------------------------------------------------------------------------------
-- 餌のショップ・バッグ
local BAIT_ORDER = { "normal", "good", "super", "Fire", "Water", "Grass", "Light", "Dark" }
function P.bait()
	open("bait", "餌のショップ", 760, 400, function(body)
		local d = ctx.prof()
		local sf = UI.scroll(body, UDim2.fromScale(1, 1))
		UI.grid(sf, 4, 176)
		for i, k in BAIT_ORDER do
			local v = G.BAITS[k]
			local c = UI.cell({ LayoutOrder = i, Parent = sf })
			local ic = Sprite.new("Icon/bait_" .. k)
			ic.Size = UDim2.fromOffset(40, 40)
			ic.AnchorPoint = Vector2.new(0.5, 0)
			ic.Position = UDim2.new(0.5, 0, 0, 4)
			ic.Parent = c
			T(c, v.n, 13, nil, { Position = UDim2.fromOffset(4, 46) })
			T(c, v.d, 10, UI.C.sub, { Position = UDim2.fromOffset(4, 66), Size = UDim2.new(1, -8, 0, 40) })
			T(c, "所持 " .. (d.baits[k] or 0), 12, UI.C.gold, { Position = UDim2.fromOffset(4, 108) })
			UI.button({ Text = "1個 " .. v.price, TextSize = 12, Size = UDim2.new(0.5, -6, 0, 32), Position = UDim2.new(0, 4, 0, 136), Parent = c }, function()
				ctx.act("buyBait", k, 1)
			end)
			UI.button({ Text = "10個 " .. v.price * 10, TextSize = 12, Size = UDim2.new(0.5, -6, 0, 32), Position = UDim2.new(0.5, 2, 0, 136), Parent = c }, function()
				ctx.act("buyBait", k, 10)
			end)
		end
	end)
end

function P.bag()
	open("bag", "バッグ", 640, 300, function(body)
		local d = ctx.prof()
		T(body, "餌（バトル中に下のボタンで使えます）", 13, UI.C.sub, { TextXAlignment = Enum.TextXAlignment.Left })
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -24), UDim2.fromOffset(0, 24))
		UI.grid(sf, 4, 96)
		for i, k in BAIT_ORDER do
			local v = G.BAITS[k]
			local c = UI.cell({ LayoutOrder = i, Parent = sf })
			local ic = Sprite.new("Icon/bait_" .. k)
			ic.Size = UDim2.fromOffset(40, 40)
			ic.AnchorPoint = Vector2.new(0.5, 0)
			ic.Position = UDim2.new(0.5, 0, 0, 4)
			ic.Parent = c
			T(c, v.n, 12, nil, { Position = UDim2.fromOffset(4, 46) })
			T(c, "×" .. (d.baits[k] or 0), 16, UI.C.gold, { Position = UDim2.fromOffset(4, 66) })
		end
	end)
end

--------------------------------------------------------------------------------
-- 魔導書ショップ
local BOOK_ORDER = { "novice", "beast", "wind", "star", "fire", "water", "grass", "light", "dark", "sage" }
function P.equip()
	open("equip", "魔導書ショップ", 760, 400, function(body)
		local d = ctx.prof()
		local left = UI.cell({ Size = UDim2.new(0, 170, 1, 0), Parent = body })
		local av = Instance.new("ImageLabel")
		av.BackgroundTransparency = 1
		av.Size = UDim2.fromOffset(128, 128)
		av.AnchorPoint = Vector2.new(0.5, 0)
		av.Position = UDim2.new(0.5, 0, 0, 0)
		av.Parent = left
		Sprite.applyAvatar(av, avKey(d.av, d.weapon))
		T(left, "テイマーは攻撃しません。魔導書で連れているモンスターを強化します。", 11, UI.C.sub, { Position = UDim2.fromOffset(4, 128), Size = UDim2.new(1, -8, 0, 60) })
		local lead
		for _, m in d.mons do
			if m.uid == d.party[1] then
				lead = m
			end
		end
		if lead then
			T(left, (Monsters[lead.id] and Monsters[lead.id].n or "") .. "\n攻撃 " .. fmt(F.mAtk(lead, d.cls, d.weapon, d.up.atk)), 13, UI.C.gold, { Position = UDim2.fromOffset(4, 192), Size = UDim2.new(1, -8, 0, 40) })
		end
		local sf = UI.scroll(body, UDim2.new(1, -180, 1, 0), UDim2.fromOffset(180, 0))
		UI.grid(sf, 3, 150)
		for i, k in BOOK_ORDER do
			local v = G.BOOKS[k]
			local own, eq = d.ownBook[k], d.weapon == k
			local c = UI.cell({ LayoutOrder = i, Parent = sf })
			UI.select(c, eq)
			local ic = Sprite.new("Icon/book_" .. k)
			ic.Size = UDim2.fromOffset(36, 36)
			ic.AnchorPoint = Vector2.new(0.5, 0)
			ic.Position = UDim2.new(0.5, 0, 0, 4)
			ic.Parent = c
			T(c, v.n, 13, hex(v.c):Lerp(Color3.new(1, 1, 1), 0.4), { Position = UDim2.fromOffset(4, 42) })
			T(c, v.d, 10, UI.C.sub, { Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 40) })
			UI.button({ Text = if eq then "装備中" elseif own then "持つ" else "購入 " .. fmt(v.price), TextSize = 13, Size = UDim2.new(1, -16, 0, 32), Position = UDim2.fromOffset(8, 108), BackgroundColor3 = if eq then UI.C.panel else UI.C.blue, Parent = c }, function()
				if not eq then
					ctx.act("book", k)
				end
			end)
		end
	end)
end

--------------------------------------------------------------------------------
-- 着せかえ（服屋・美容院・整形外科）：左に試着の絵、右でえらぶ
local function keysSorted(t, priceKey: boolean?)
	local o = {}
	for k in t do
		table.insert(o, k)
	end
	table.sort(o, function(a, b)
		if priceKey then
			local pa, pb = t[a].price or 0, t[b].price or 0
			if pa ~= pb then
				return pa < pb
			end
		end
		local na, nb = tonumber(a:match("%d+")), tonumber(b:match("%d+"))
		if na and nb and na ~= nb then
			return na < nb
		end
		return a < b
	end)
	return o
end

local function dressRoom(name: string, title: string, build)
	local cfg = nil
	open(name, title, 760, 400, function(body)
		local d = ctx.prof()
		cfg = cfg or table.clone(d.av)
		local left = UI.cell({ Size = UDim2.new(0, 200, 1, 0), Parent = body })
		local av = Instance.new("ImageLabel")
		av.BackgroundTransparency = 1
		av.Size = UDim2.fromOffset(192, 192)
		av.AnchorPoint = Vector2.new(0.5, 0)
		av.Position = UDim2.new(0.5, 0, 0, 10)
		av.Parent = left
		Sprite.applyAvatar(av, avKey(cfg, d.weapon))
		local sf = UI.scroll(body, UDim2.new(1, -210, 1, -50), UDim2.fromOffset(210, 0))
		UI.vlist(sf, 4)
		local btnText, onBuy = build(sf, cfg, function()
			P.refresh()
		end)
		local row = bottomRow(body)
		row.Position = UDim2.new(0, 210, 1, 0)
		row.Size = UDim2.new(1, -210, 0, 44)
		UI.button({ Text = btnText, TextSize = 16, Size = UDim2.fromOffset(240, 40), BackgroundColor3 = UI.C.green, Parent = row }, onBuy)
		UI.button({ Text = "もとに戻す", TextSize = 14, Size = UDim2.fromOffset(120, 40), BackgroundColor3 = UI.C.panel, Parent = row }, function()
			cfg = table.clone(ctx.prof().av)
			P.refresh()
		end)
	end)
	return function()
		return cfg
	end
end

local function buyAvatar(cfg)
	local res = ctx.act("avatar", cfg)
	if res and res.ok then
		ctx.toast(if (res.cost or 0) > 0 then "購入して着替えました！" else "着替えました！")
		ctx.close()
	end
end

function P.cloth()
	dressRoom("cloth", "服屋（試着できます）", function(sf, cfg, pick)
		local d = ctx.prof()
		local function price(k)
			return (G.OUTFITS[k] or G.HATS[k] or G.CAPES[k]).price
		end
		local function lab(k)
			if k == "none" then
				return ""
			end
			return if d.own[k] then "所持" else fmt(price(k)) .. "G"
		end
		local o = {}
		for _, k in keysSorted(G.OUTFITS, true) do
			table.insert(o, { k, G.OUTFITS[k].n, lab(k) })
		end
		UI.chips(sf, 1, "衣装", o, cfg.outfit, function(k)
			cfg.outfit = k
			pick()
		end)
		if G.OUTFITS[cfg.outfit].tint then
			UI.swatches(sf, 2, "衣装の色", G.TINTC, cfg.ot, function(i)
				cfg.ot = i
				pick()
			end)
		end
		local hats = {}
		for _, k in keysSorted(G.HATS, true) do
			table.insert(hats, { k, G.HATS[k].n, lab(k) })
		end
		UI.chips(sf, 3, "帽子", hats, cfg.hat, function(k)
			cfg.hat = k
			pick()
		end)
		local capes = {}
		for _, k in keysSorted(G.CAPES, true) do
			table.insert(capes, { k, G.CAPES[k].n, lab(k) })
		end
		UI.chips(sf, 4, "背中（マント・羽・しっぽ）", capes, cfg.cape, function(k)
			cfg.cape = k
			pick()
		end)
		local cost = 0
		for _, k in { cfg.outfit, cfg.hat, cfg.cape } do
			if not d.own[k] then
				cost += price(k)
			end
		end
		return (if cost > 0 then "購入して着る（" .. fmt(cost) .. "G）" else "この服にする"), function()
			buyAvatar(cfg)
		end
	end)
end

function P.hair()
	dressRoom("hair", "美容院", function(sf, cfg, pick)
		local o = {}
		for _, k in keysSorted(G.HAIRS) do
			table.insert(o, { k, G.HAIRS[k].n })
		end
		UI.chips(sf, 1, "髪型", o, cfg.hair, function(k)
			cfg.hair = k
			pick()
		end)
		UI.swatches(sf, 2, "髪色", G.HAIRC, cfg.hc, function(i)
			cfg.hc = i
			pick()
		end)
		return "この髪型にする", function()
			buyAvatar(cfg)
		end
	end)
end

function P.clinic()
	dressRoom("clinic", "整形外科", function(sf, cfg, pick)
		local o = {}
		for _, k in keysSorted(G.FACES) do
			table.insert(o, { k, G.FACES[k] })
		end
		UI.chips(sf, 1, "顔パーツ", o, cfg.face, function(k)
			cfg.face = k
			pick()
		end)
		UI.swatches(sf, 2, "瞳の色", G.EYEC, cfg.eye, function(i)
			cfg.eye = i
			pick()
		end)
		UI.swatches(sf, 3, "肌の色", G.SKINS, cfg.skin, function(i)
			cfg.skin = i
			pick()
		end)
		return "この顔にする", function()
			buyAvatar(cfg)
		end
	end)
end

--------------------------------------------------------------------------------
-- 融合
function P.fusion()
	local sel = {}
	open("fusion", "融合", 760, 400, function(body)
		local d = ctx.prof()
		local alive = {}
		for _, u in sel do
			for _, m in d.mons do
				if m.uid == u then
					table.insert(alive, u)
				end
			end
		end
		sel = alive
		local sf = UI.scroll(body, UDim2.new(1, -230, 1, 0))
		UI.grid(sf, 5, 84)
		for i, m in d.mons do
			monCell(sf, m, table.find(sel, m.uid) ~= nil, function()
				local j = table.find(sel, m.uid)
				if j then
					table.remove(sel, j)
				else
					table.insert(sel, m.uid)
					if #sel > 2 then
						table.remove(sel, 1)
					end
				end
				P.refresh()
			end, i)
		end
		local pv = UI.cell({ Size = UDim2.new(0, 220, 1, 0), Position = UDim2.new(1, -220, 0, 0), Parent = body })
		T(pv, "融合プレビュー", 14, UI.C.gold, { Position = UDim2.fromOffset(4, 6) })
		local res = nil
		if #sel == 2 then
			local a, b
			for _, m in d.mons do
				if m.uid == sel[1] then
					a = m
				elseif m.uid == sel[2] then
					b = m
				end
			end
			if a and b then
				if a.id == b.id then
					local base = if (a.rank or 1) >= (b.rank or 1) then a else b
					local n = base.rank or 1
					res = { kind = "同種ランクアップ", id = base.id, rank = n + 1, cost = 100 * n * n, shiny = base.shiny }
				else
					for _, r in G.RECIPE do
						if (r[1][1] == a.id and r[1][2] == b.id) or (r[1][1] == b.id and r[1][2] == a.id) then
							res = { kind = "特殊レシピ融合", id = r[2], rank = 1, cost = 1500 }
						end
					end
				end
			end
		end
		if res then
			T(pv, res.kind, 12, UI.C.sub, { Position = UDim2.fromOffset(4, 28) })
			local img = Sprite.new("Mon/" .. res.id, false, res.shiny)
			img.Size = UDim2.fromOffset(110, 110)
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0, 50)
			img.Parent = pv
			T(pv, (Monsters[res.id] and Monsters[res.id].n or res.id) .. " ★" .. res.rank, 15, nil, { Position = UDim2.fromOffset(4, 164) })
			T(pv, "成功率 100%（大成功 10%）\n必要 " .. fmt(res.cost) .. "G", 12, UI.C.sub, { Position = UDim2.fromOffset(4, 188), Size = UDim2.new(1, -8, 0, 36) })
			UI.button({ Text = "融合する", Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -50), BackgroundColor3 = Color3.fromRGB(150, 90, 230), Parent = pv }, function()
				local r = ctx.act("fuse", sel[1], sel[2])
				if r and r.ok then
					sel = {}
					ctx.banner(if r.big then "大成功！！" else "融合成功！", (Monsters[r.id] and Monsters[r.id].n or "") .. " ★" .. r.rank)
					P.refresh()
				end
			end)
		else
			T(pv, "BOXから2体えらんでください。\n・同じモンスター2体 → ランクアップ\n・ウルフ＋スライム → キメラ\n・グリフォン＋タートル → ユニコーン", 12, UI.C.sub, { Position = UDim2.fromOffset(4, 30), Size = UDim2.new(1, -8, 0, 120), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
		end
	end)
end

--------------------------------------------------------------------------------
-- ステータス（クラス・編成）
local CL_ORDER = { "BeastTamer", "Guardian", "Summoner", "Alchemist", "Hunter", "Elementalist", "TreasureHunter" }

-- クラスの館：ここでだけクラスを買う・切りかえる（買ったクラスには無料で切りかえ）
function P.classShop()
	open("classShop", "クラスの館", 780, 410, function(body)
		local d = ctx.prof()
		T(body, "クラスはここでだけ購入・変更できます。一度買ったクラスには、いつでも無料で切りかえられます。", 12, UI.C.sub, { TextXAlignment = Enum.TextXAlignment.Left })
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -24), UDim2.fromOffset(0, 24))
		UI.grid(sf, 4, 196)
		for i, k in ipairs(CL_ORDER) do
			local v = G.CL[k]
			local sp = G.SPELL[k]
			local own, cur = d.ownCls[k], d.cls == k
			local c = UI.cell({ LayoutOrder = i, Parent = sf })
			UI.select(c, cur, Color3.fromRGB(122, 224, 106))
			T(c, v.n, 15, hex(v.c), { Position = UDim2.fromOffset(4, 4), TextXAlignment = Enum.TextXAlignment.Left })
			T(c, v.d, 10, UI.C.sub, { Position = UDim2.fromOffset(4, 26), Size = UDim2.new(1, -8, 0, 54), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
			T(c, "秘術「" .. sp.n .. "」：" .. sp.d, 10, Color3.fromRGB(255, 229, 138), { Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 64), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
			UI.button({ Text = if cur then "使用中" elseif own then "切りかえる" else "購入 " .. fmt(v.price or 0), TextSize = 14, Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 1, -42), BackgroundColor3 = if cur then UI.C.panel elseif own then UI.C.blue else Color3.fromRGB(230, 160, 40), Parent = c }, function()
				if cur then
					return
				end
				local res = ctx.act("class", k)
				if res and res.ok and res.bought then
					ctx.banner("クラス獲得！", v.n)
				end
			end)
		end
	end)
end
function P.status()
	open("status", "ステータス・クラス・編成", 760, 400, function(body)
		local d = ctx.prof()
		local sf = UI.scroll(body, UDim2.fromScale(1, 1))
		UI.vlist(sf, 6)
		do
			local v = G.CL[d.cls] or G.CL.BeastTamer
			local sp = G.SPELL[d.cls] or G.SPELL.BeastTamer
			local top = UI.cell({ Size = UDim2.new(1, -4, 0, 66), LayoutOrder = 1, Parent = sf })
			T(top, v.n, 17, hex(v.c), { Position = UDim2.fromOffset(6, 4), TextXAlignment = Enum.TextXAlignment.Left })
			T(top, v.d, 12, UI.C.sub, { Position = UDim2.fromOffset(6, 26), TextXAlignment = Enum.TextXAlignment.Left })
			T(top, "秘術「" .. sp.n .. "」：" .. sp.d .. "　｜　クラスは街の「クラスの館」で購入・変更できます", 11, Color3.fromRGB(255, 229, 138), { Position = UDim2.fromOffset(6, 44), TextXAlignment = Enum.TextXAlignment.Left })
		end
		local bk = G.BOOKS[d.weapon] or G.BOOKS.novice
		T(sf, "編成（" .. #d.party .. "/" .. d.up.slot .. "）タップで出し入れ。マップに出るのは1体目だけ（残りは控え：攻撃力の20%を加算、バトル中に交代可）　魔導書：" .. bk.n, 12, UI.C.sub, { LayoutOrder = 2, Size = UDim2.new(1, -8, 0, 32), TextXAlignment = Enum.TextXAlignment.Left })
		local g = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = sf })
		UI.grid(g, 6, 96)
		local list = {}
		for _, m in d.mons do
			table.insert(list, m)
		end
		table.sort(list, function(a, b)
			local ia, ib = table.find(d.party, a.uid) or 99, table.find(d.party, b.uid) or 99
			if ia ~= ib then
				return ia < ib
			end
			return F.mAtk(a, d.cls, d.weapon, d.up.atk) > F.mAtk(b, d.cls, d.weapon, d.up.atk)
		end)
		for i, m in list do
			local pi = table.find(d.party, m.uid)
			monCell(g, m, pi ~= nil, function()
				local np = table.clone(d.party)
				local j = table.find(np, m.uid)
				if j then
					if #np <= 1 then
						ctx.toast("1体はえらんでください")
						return
					end
					table.remove(np, j)
				elseif #np < d.up.slot then
					table.insert(np, m.uid)
				else
					ctx.toast("編成枠がいっぱいです")
					return
				end
				ctx.act("party", np)
			end, i, (if pi then "#" .. pi .. " " else "") .. "攻撃 " .. F.mAtk(m, d.cls, d.weapon, d.up.atk))
		end
	end)
end

--------------------------------------------------------------------------------
-- 図鑑
local WZT = { multi = "近くの敵%d体", volley = "%d連射", single = "単体に大ダメージ", aoe = "着弾地点の周り", line = "直線上を貫く" }
function P.dex()
	local picked = nil
	open("dex", "モンスター図鑑", 760, 400, function(body)
		local d = ctx.prof()
		local ids = {}
		for k, v in Monsters do
			if not v.boss then
				table.insert(ids, k)
			end
		end
		table.sort(ids, function(a, b)
			return (Monsters[a].no or 0) < (Monsters[b].no or 0)
		end)
		local got = 0
		for _ in d.dex do
			got += 1
		end
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -130))
		UI.grid(sf, 10, 62, 4)
		for i, k in ids do
			local v = Monsters[k]
			local c = UI.cell({ LayoutOrder = i, Parent = sf }, function()
				picked = k
				P.refresh()
			end)
			UI.stroke(c, UI.RARITY[v.r or "Common"], 1, 0.4)
			UI.select(c, picked == k)
			local img = Sprite.new("Mon/" .. k)
			img.Size = UDim2.fromOffset(40, 40)
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0, 2)
			if not d.dex[k] then
				img.ImageColor3 = Color3.new(0, 0, 0)
			end
			img.Parent = c
			UI.text({ Text = string.format("No.%03d", v.no or 0), TextSize = 9, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 46), Parent = c })
		end
		local info = UI.cell({ Size = UDim2.new(1, 0, 0, 122), Position = UDim2.new(0, 0, 1, -122), Parent = body })
		local txt
		if not picked then
			txt = "モンスターをえらぶと、スキル・技・奥義を表示します　　登録 " .. got .. " / " .. #ids
		else
			local v = Monsters[picked]
			local rn = G.RAR[v.r or "Common"].n
			local en = G.EL[v.el].n
			if not d.dex[picked] then
				txt = string.format("No.%03d　まだ出会っていないモンスターです（%s・%s属性）", v.no or 0, rn, en)
			else
				local M = Skills[picked]
				txt = v.n .. "　" .. en .. "属性　" .. rn
				if M then
					local wz = string.format(WZT[M.wz.t] or "", M.wz.k or 0)
					txt ..= "\nスキル（常に発動）　" .. M.sk[1] .. "：" .. M.sk[2]
					txt ..= "\n技（通常攻撃5回ごと）　" .. M.wz.n .. "：攻撃力×" .. M.wz.m .. "（" .. wz .. "）"
					txt ..= "\n奥義（技5回ごと）　" .. M.ou.n .. "：" .. M.ou.d .. "（攻撃力×" .. M.ou.m .. "）"
				end
			end
		end
		T(info, txt, 13, nil, { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	end)
end

--------------------------------------------------------------------------------
-- たまご
local eggRows = {}
local function eggLeft(e): number?
	if not e.t0 or e.t0 == 0 then
		return nil
	end
	return Eggs.def[e.r].t - (ctx.now() - e.t0)
end
P.eggLeft = eggLeft

function P.eggs()
	open("eggs", "たまご", 520, 420, function(body)
		local d = ctx.prof()
		eggRows = {}
		T(body, "持っている数 " .. #d.eggs .. "/" .. Eggs.MAX .. "　孵化器 " .. Eggs.INCUBATORS .. "つ（空くと自動で次が入ります）", 12, UI.C.sub, { TextXAlignment = Enum.TextXAlignment.Left })
		-- 孵化器：台（クッション）→ たまご → ガラスのドーム の順に重ねる
		local incRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), Position = UDim2.fromOffset(0, 22), Parent = body })
		local hl = Instance.new("UIListLayout")
		hl.FillDirection = Enum.FillDirection.Horizontal
		hl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		hl.Padding = UDim.new(0, 18)
		hl.Parent = incRow
		local inInc = {}
		for _, e in d.eggs do
			if eggLeft(e) ~= nil then
				table.insert(inInc, e)
			end
		end
		for k = 1, Eggs.INCUBATORS do
			local slot = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(88, 92), LayoutOrder = k, Parent = incRow })
			local back = Sprite.new("Icon/inc_back")
			back.Size = UDim2.fromOffset(88, 88)
			back.Parent = slot
			local e = inInc[k]
			if e then
				local eg = Sprite.new("Misc/egg_" .. e.r)
				eg.Size = UDim2.fromOffset(30, 34)
				eg.Position = UDim2.fromOffset(29, 21)
				eg.ZIndex = 2
				eg.Parent = slot
			else
				back.ImageTransparency = 0.25
			end
			local front = Sprite.new("Icon/inc_front")
			front.Size = UDim2.fromOffset(88, 88)
			front.ZIndex = 3
			front.Parent = slot
			if not e then
				UI.text({ Text = "空き", TextSize = 11, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 80), ZIndex = 4, Parent = slot })
			end
		end
		local list = UI.scroll(body, UDim2.new(1, 0, 1, -120), UDim2.fromOffset(0, 120))
		UI.vlist(list, 6)
		if #d.eggs == 0 then
			T(list, "たまごはまだないよ。出撃して進みぐあい60%以上かボスを倒そう！", 14, UI.C.sub, { Size = UDim2.new(1, 0, 0, 60) })
			return
		end
		local sorted = table.clone(d.eggs)
		table.sort(sorted, function(a, b)
			local la, lb = eggLeft(a), eggLeft(b)
			if (la == nil) ~= (lb == nil) then
				return la ~= nil
			end
			return (la or 0) < (lb or 0)
		end)
		for i, e in sorted do
			local row = UI.frame({ Size = UDim2.new(1, -4, 0, 62), BackgroundColor3 = UI.C.panel2, LayoutOrder = i, Parent = list })
			UI.corner(row, 10)
			UI.stroke(row, Hatch.RANK_COL[e.r], 1.5, 0.5)
			local img = Sprite.new("Misc/egg_" .. e.r)
			img.Size = UDim2.fromOffset(42, 48)
			img.Position = UDim2.fromOffset(8, 7)
			img.Parent = row
			UI.text({ Text = Eggs.def[e.r].n .. "（" .. G.EL[e.el].n .. "）", TextSize = 15, TextColor3 = Hatch.RANK_COL[e.r], TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(220, 20), Position = UDim2.fromOffset(58, 9), Parent = row })
			local st = UI.text({ Text = "", TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(58, 33), Parent = row })
			local btn = UI.button({ Text = "", TextSize = 14, Size = UDim2.fromOffset(120, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Parent = row }, function()
				local left = eggLeft(e)
				if left == nil then
					ctx.toast("孵化器が空くのを待っています")
					return
				end
				local res = ctx.act("hatch", e.uid, left > 0)
				if res and res.ok then
					ctx.close()
					Hatch.show(e.r, res)
				end
			end)
			table.insert(eggRows, { e = e, st = st, btn = btn })
		end
		P.tick()
	end)
end

function P.tick()
	for _, r in eggRows do
		if r.btn.Parent then
			local left = eggLeft(r.e)
			if left == nil then
				r.st.Text = "孵化器の空き待ち"
				r.btn.Text = "待機中"
				r.btn.BackgroundColor3 = UI.C.panel
			elseif left <= 0 then
				r.st.Text = "孵せるよ！"
				r.btn.Text = "孵す"
				r.btn.BackgroundColor3 = UI.C.green
			else
				r.st.Text = "あと " .. UI.fmtTime(left)
				r.btn.Text = "💎" .. math.max(1, math.ceil(left / 600)) .. " で孵す"
				r.btn.BackgroundColor3 = Color3.fromRGB(60, 120, 200)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- ダンジョン入口（ルームを作る・公開ルームに入る）
local RS = { d = 1, diff = "Normal", stage = 1, max = 4 }
function P.gate()
	open("gate", "ダンジョン入口", 780, 410, function(body)
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -52))
		UI.vlist(sf, 6)
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 118), LayoutOrder = 1, Parent = sf })
		UI.grid(row, 5, 118)
		for i, dn in Dungeons do
			local c = UI.cell({ LayoutOrder = i, Parent = row }, function()
				RS.d = i
				P.refresh()
			end)
			UI.select(c, RS.d == i)
			local img = Sprite.new("Mon/" .. dn.boss)
			img.Size = UDim2.fromOffset(64, 64)
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0, 2)
			img.Parent = c
			T(c, dn.n, 12, nil, { Position = UDim2.fromOffset(4, 68), Size = UDim2.new(1, -8, 0, 30) })
			T(c, G.EL[dn.el].n .. "属性", 11, hex(G.EL[dn.el].c), { Position = UDim2.fromOffset(4, 98) })
		end
		UI.chips(sf, 2, "難易度", { { "Normal", "ノーマル" }, { "Hard", "ハード", "HP×2.5／レア×1.5" } }, RS.diff, function(k)
			RS.diff = k
			P.refresh()
		end)
		local st = {}
		for i = 1, 10 do
			table.insert(st, { i, tostring(i) })
		end
		UI.chips(sf, 3, "ステージ", st, RS.stage, function(k)
			RS.stage = k
			P.refresh()
		end)
		UI.chips(sf, 4, "最大人数", { { 1, "1人" }, { 2, "2人" }, { 3, "3人" }, { 4, "4人" } }, RS.max, function(k)
			RS.max = k
			P.refresh()
		end)
		-- 公開ルーム
		local rv = ctx.rooms()
		local open_ = {}
		for _, r in (rv and rv.list) or {} do
			if r.st == "wait" and r.n < r.max then
				table.insert(open_, r)
			end
		end
		T(sf, "公開ルーム（" .. #open_ .. "）", 13, UI.C.sub, { LayoutOrder = 5, TextXAlignment = Enum.TextXAlignment.Left })
		for i, r in open_ do
			local dn = Dungeons[r.d]
			UI.button({ Text = r.host .. " の部屋：" .. dn.n .. "　" .. (if r.diff == "Hard" then "ハード" else "ノーマル") .. "　St." .. r.stage .. "（" .. r.n .. "/" .. r.max .. "）", TextSize = 14, Size = UDim2.new(1, -8, 0, 36), BackgroundColor3 = UI.C.panel, LayoutOrder = 5 + i, Parent = sf }, function()
				local res = ctx.room("join", r.id)
				if res and res.ok then
					P.room()
				end
			end)
		end
		if #open_ == 0 then
			T(sf, "いまは誰もルームを作っていません", 12, UI.C.sub, { LayoutOrder = 6, TextXAlignment = Enum.TextXAlignment.Left })
		end
		local br = bottomRow(body)
		UI.button({ Text = "ルームを作成", TextSize = 17, Size = UDim2.fromOffset(200, 42), BackgroundColor3 = UI.C.red, Parent = br }, function()
			local res = ctx.room("create", RS.d, RS.diff, RS.stage, RS.max)
			if res and res.ok then
				P.room()
			end
		end)
		T(br, "ひとりでも出撃できます", 12, UI.C.sub, { Size = UDim2.fromOffset(200, 20), AutomaticSize = Enum.AutomaticSize.X })
	end)
end

-- ルーム（待合室）
function P.room()
	open("room", "ルーム", 760, 400, function(body)
		local rv = ctx.rooms()
		local r = rv and rv.mine
		if not r then
			T(body, "ルームから抜けました", 15, UI.C.sub)
			return
		end
		local dn = Dungeons[r.d]
		T(body, dn.n .. "　難易度 " .. (if r.diff == "Hard" then "ハード" else "ノーマル") .. "　ステージ " .. r.stage .. "　最大 " .. r.max .. "人　制限時間 10:00　全5ウェーブ", 13, UI.C.sub, { TextXAlignment = Enum.TextXAlignment.Left })
		local g = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -80), Parent = body })
		UI.grid(g, 4, 250)
		local me, all = nil, true
		for i = 1, 4 do
			local m = r.mem[i]
			local c = UI.cell({ LayoutOrder = i, Parent = g, BackgroundTransparency = if i > r.max then 0.7 else 0 })
			if m then
				if m.u == ctx.myId then
					me = m
				end
				all = all and m.ready
				local av = Instance.new("ImageLabel")
				av.BackgroundTransparency = 1
				av.Size = UDim2.fromOffset(120, 120)
				av.AnchorPoint = Vector2.new(0.5, 0)
				av.Position = UDim2.new(0.5, 0, 0, 2)
				av.Parent = c
				if m.av then
					Sprite.applyAvatar(av, m.av)
				end
				T(c, m.n .. (if m.host then "（ホスト）" else ""), 13, nil, { Position = UDim2.fromOffset(4, 122) })
				local C = G.CL[m.c or "BeastTamer"] or G.CL.BeastTamer
				T(c, C.n, 12, hex(C.c), { Position = UDim2.fromOffset(4, 144) })
				local tag = UI.text({ Text = if m.ready then "準備OK" else "準備中", TextSize = 13, TextColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BackgroundColor3 = if m.ready then Color3.fromRGB(122, 224, 106) else Color3.fromRGB(200, 200, 200), Size = UDim2.new(1, -30, 0, 26), Position = UDim2.fromOffset(15, 172), Parent = c })
				UI.corner(tag, 8)
			else
				T(c, if i <= r.max then "参加待ち…" else "—", 13, UI.C.sub, { Position = UDim2.fromOffset(4, 110) })
			end
		end
		local br = bottomRow(body)
		if me then
			UI.button({ Text = if me.ready then "準備完了！" else "準備する", TextSize = 16, Size = UDim2.fromOffset(150, 42), BackgroundColor3 = if me.ready then UI.C.green else UI.C.blue, Parent = br }, function()
				ctx.room("ready", not me.ready)
			end)
			if me.host then
				UI.button({ Text = if r.st ~= "wait" then "バトル中の人がいます" elseif all then "出撃！" else "全員の準備を待つ", TextSize = 16, Size = UDim2.fromOffset(200, 42), BackgroundColor3 = if all and r.st == "wait" then UI.C.red else UI.C.panel, Parent = br }, function()
					ctx.room("start")
				end)
			else
				T(br, "ホストの出撃を待っています", 13, UI.C.sub, { Size = UDim2.fromOffset(200, 20) })
			end
		end
		UI.button({ Text = "抜ける", TextSize = 14, Size = UDim2.fromOffset(100, 42), BackgroundColor3 = UI.C.panel, Parent = br }, function()
			ctx.room("leave")
			ctx.close()
		end)
	end)
end

function P.onRooms()
	if P.current == "room" or P.current == "gate" then
		P.refresh()
	end
end

--------------------------------------------------------------------------------
-- リザルト
function P.result(res)
	local title = if res.clear then "ダンジョンクリア！" elseif res.wipe then "全滅…（ここまでの報酬は持ち帰れます）" else "タイムアップ"
	open("result", title, 720, 340, function(body)
		local tm = math.floor(res.time or 0)
		T(body, string.format("クリアタイム %d:%02d　進行度 %d%%", tm // 60, tm % 60, math.floor(res.prog * 100)), 16, nil, { TextXAlignment = Enum.TextXAlignment.Left })
		T(body, "貢献度（与ダメージ）", 12, UI.C.sub, { Position = UDim2.fromOffset(0, 26), TextXAlignment = Enum.TextXAlignment.Left })
		local tot = 0
		for _, x in res.dmg do
			tot += x.v
		end
		tot = math.max(tot, 1)
		for i, x in res.dmg do
			local y = 46 + (i - 1) * 22
			UI.text({ Text = x.n, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(110, 20), Position = UDim2.fromOffset(0, y), TextTruncate = Enum.TextTruncate.AtEnd, Parent = body })
			local _, fill = UI.bar(body, { Size = UDim2.fromOffset(220, 10), Position = UDim2.fromOffset(114, y + 5) }, hex(x.c))
			fill.Size = UDim2.fromScale(x.v / tot, 1)
			UI.text({ Text = fmt(x.v), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(80, 20), Position = UDim2.fromOffset(340, y), Parent = body })
		end
		local y2 = 46 + #res.dmg * 22 + 8
		T(body, "獲得 " .. fmt(res.coins) .. " コイン　EXP " .. fmt(res.exp) .. (if (res.lvup or 0) > 0 then "　レベルアップ！ Lv." .. res.lv else ""), 16, UI.C.gold, { Position = UDim2.fromOffset(0, y2), Size = UDim2.new(1, -240, 0, 22), TextXAlignment = Enum.TextXAlignment.Left })
		local eg = UI.cell({ Size = UDim2.new(0, 220, 0, 150), Position = UDim2.new(1, -220, 0, 26), Parent = body })
		T(eg, "ドロップしたたまご", 13, nil, { Position = UDim2.fromOffset(4, 4) })
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 28), Parent = eg })
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		l.Padding = UDim.new(0, 10)
		l.Parent = row
		local names = {}
		for _, r in res.eggs do
			local img = Sprite.new("Misc/egg_" .. r)
			img.Size = UDim2.fromOffset(42, 48)
			img.Parent = row
			UI.pop(img)
			table.insert(names, Eggs.def[r].n)
		end
		T(eg, if #res.eggs == 0 then "なし（進行度60%以上でドロップ）" else table.concat(names, "・") .. (if (res.over or 0) > 0 then "（いっぱいで" .. res.over .. "個はコインに）" else "\n街の「たまご」で孵化"), 11, UI.C.sub, { Position = UDim2.fromOffset(4, 90), Size = UDim2.new(1, -8, 0, 50) })
		local br = bottomRow(body)
		UI.button({ Text = "街へ戻る", Size = UDim2.fromOffset(160, 42), BackgroundColor3 = UI.C.green, Parent = br }, function()
			ctx.close()
			ctx.returnTown(nil)
		end)
		UI.button({ Text = "同じルームで再戦", Size = UDim2.fromOffset(200, 42), BackgroundColor3 = UI.C.blue, Parent = br }, function()
			ctx.close()
			ctx.returnTown("room")
		end)
	end)
end

-- 放置報酬
function P.idle(c: number, hours: number)
	open("idle", "おかえりなさい！", 440, 200, function(body)
		T(body, string.format("放置中にモンスターたちが\n%s コイン を集めてくれました（%.1f時間分）。", fmt(c), hours), 17, UI.C.gold, { Size = UDim2.new(1, 0, 0, 60) })
		local br = bottomRow(body)
		UI.button({ Text = "受け取る", Size = UDim2.fromOffset(160, 42), BackgroundColor3 = UI.C.green, Parent = br }, function()
			ctx.close()
		end)
	end)
end

function P.init(c)
	ctx = c
end

return P
