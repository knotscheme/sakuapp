-- 街の窓（施設・ステータス・バッグ・たまご・図鑑・ダンジョン入口・ルーム・リザルト）
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared.Config.Game)
local LOOKP = require(Shared.Config.Looks).PRICE
local Monsters = require(Shared.Config.Monsters)
local Skills = require(Shared.Config.Skills)
local Dungeons = require(Shared.Config.Dungeons)
local Raid = require(Shared.Config.Raid)
local Story = require(Shared.Config.Story)
local Eggs = require(Shared.Config.Eggs)
local F = require(Shared.Formulas)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Hatch = require(script.Parent.Hatch)
local Tutorial = require(script.Parent.Tutorial)
local Fx = require(script.Parent.Fx)
local Daily = require(Shared.Config.Daily)
local MQ = require(Shared.Config.MainQuest)
local Balance = require(Shared.Config.Balance)
local FuseAll = require(Shared.Config.FuseAll)
local Shop = require(Shared.Config.Shop)
local Fountain = require(Shared.Config.Fountain)
local Sell = require(Shared.Config.Sell)
local Audio = require(script.Parent.Audio)
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local P = {}
local gachaInfo
local ctx -- init から渡される
P.current = nil :: string?
local redraw: (() -> ())? = nil
local achList: (Frame) -> () -- イベントの「実績」タブ（ストーリーのところで作る）
local shopPacks, shopPasses -- ショップの「お得パック」「ゲームパス」タブ（ダイヤショップのあと）
local SS = { ch = 1, st = 1, max = 1, tab = "st" }
-- セーブデータのストーリー（まだ遊んでいないときは空）
local function storyOf(d)
	local s = (d and d.story) or {}
	return { st = s.st or {}, read = s.read or {}, chest = s.chest or {}, ach = s.ach or {}, cnt = s.cnt or {} }
end
local function starText(n: number): string
	return "<font color=\"#ffd84a\">" .. string.rep("★", n) .. "</font><font color=\"#5a5070\">" .. string.rep("★", 3 - n) .. "</font>"
end
P.starText = starText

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
local BW, BH = 600, 300
-- まとめた窓（たまご⇔図鑑、ストーリー⇔遊び方）：タイトルの帯にタブを出して切りかえる
local GROUPS = {}
local function groupTabs(box: Frame, name: string)
	local g = GROUPS[name]
	if not g then
		return
	end
	local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 30), Position = UDim2.fromOffset(12, 8), ZIndex = 3, Parent = box })
	UI.hlist(row, 6)
	for i, t in g do
		local on = t[1] == name
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = not on
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.Size = UDim2.fromOffset(110, 28)
		b.LayoutOrder = i
		b.ZIndex = 3
		b.Parent = row
		UI.corner(b, 6)
		if on then
			UI.grad(b, Color3.fromRGB(255, 226, 120), Color3.fromRGB(222, 160, 40))
		else
			UI.grad(b, Color3.fromRGB(52, 62, 110), Color3.fromRGB(28, 34, 66))
		end
		UI.stroke(b, Color3.fromRGB(6, 8, 18), 2, 0)
		local ic = Sprite.new(t[3])
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Size = UDim2.fromOffset(20, 20)
		ic.Position = UDim2.fromOffset(8, 4)
		ic.ZIndex = 4
		ic.Parent = b
		local lt = UI.text({ Text = t[2], TextSize = 14, TextColor3 = if on then Color3.fromRGB(74, 42, 8) else UI.C.lav, Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(30, 0), ZIndex = 4, Parent = b })
		if not on then
			local ts = Instance.new("UIStroke")
			ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			ts.Thickness = 1.5
			ts.Parent = lt
		end
		b.Activated:Connect(function()
			if not on then
				UI.click()
				t[4]()
			end
		end)
	end
end

local function open(name: string, title: string, w: number, h: number, draw: (body: Frame) -> ())
	if GROUPS[name] then
		title = "" -- タイトルのかわりにタブ
		w, h = 740, 340 -- タブで切りかえる窓は同じ大きさ（切りかえても窓がガタつかない）
	end
	local box, body, bw, bh = ctx.open(title, w, h, function()
		if P.current == name then
			P.current = nil
			redraw = nil
		end
	end)
	P.current = name
	BW, BH = bw, bh
	groupTabs(box, name)
	redraw = function()
		-- 描き直してもスクロールの位置を保つ（下の方を選んでも上に戻らないように）
		local keep = {}
		for _, c in body:GetDescendants() do
			if c:IsA("ScrollingFrame") then
				table.insert(keep, c.CanvasPosition)
			end
		end
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		draw(body)
		if #keep > 0 then
			local sfs = {}
			for _, c in body:GetDescendants() do
				if c:IsA("ScrollingFrame") then
					table.insert(sfs, c)
				end
			end
			local function put()
				for i, sf in sfs do
					if keep[i] and sf.Parent then
						sf.CanvasPosition = keep[i]
					end
				end
			end
			put()
			task.defer(put) -- 中身の大きさが決まってからもう一度
			task.delay(0.05, put)
		end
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

--------------------------------------------------------------------------------
-- 窓の型（試作と同じ）：左＝一覧、右＝くわしく見る板。窓の中の大きさ（UI単位）は BW, BH
local function rgb(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

-- 絵を真ん中に置く
-- 大きく出すモンスター（ふだんの絵の2倍より大きい）は、細かく描いた MonHD を使う（tools/make_monsters_hd.py）。色違いはふだんの絵のまま
local function monHD(name: string, px: number, shiny: boolean?): string
	if shiny or string.sub(name, 1, 4) ~= "Mon/" then
		return name
	end
	local hd = "MonHD/" .. string.sub(name, 5)
	local rc = Sprite.rectOf(name)
	if rc and Sprite.rectOf(hd) and px > math.max(rc.w, rc.h) * 2 then
		return hd
	end
	return name
end

local function artSprite(name: string, sz: number, shiny: boolean?, black: boolean?)
	return function(f: Frame)
		local img = Sprite.new(monHD(name, sz, shiny), false, shiny)
		img.Size = UDim2.fromOffset(sz, sz)
		if string.sub(name, 1, 5) == "Raid/" then
			img.ScaleType = Enum.ScaleType.Fit -- レイドのボスは横長
		end
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		if black then
			img.ImageColor3 = Color3.new(0, 0, 0)
			img.ImageTransparency = 0.45
		end
		img.Parent = f
		return img
	end
end

-- 主人公の絵をパーツの重ねで作る（試着の候補を何枚出しても絵が増えすぎない）。crop=true で顔のアップ
local function avLayers(parent: Instance, key: string, size: number, crop: (boolean | string)?)
	local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = parent })
	for i, n in Sprite.layerNames(key) do
		local l = Sprite.new(n)
		l.Size = UDim2.fromScale(1, 1)
		l.ZIndex = 1 + i
		-- 切り出しはアトラスの中の位置（パーツの左上）に足す
		local rc = Sprite.rectOf(n)
		local ox, oy = if rc then rc.x else 0, if rc then rc.y else 0
		local rx, ry, rs = 0, 0, 128
		if crop == "hat" then
			-- 帽子は上に出るので、少し広く・上から切り出す
			rx, ry, rs = 30, 12, 62
		elseif crop then
			rx, ry, rs = 33, 26, 56
		end
		if crop then
			l.ImageRectOffset = Vector2.new(ox + rx, oy + ry)
			l.ImageRectSize = Vector2.new(rs, rs)
		end
		-- 着ぐるみの髪：フードの顔の穴の四角で切りぬく（前髪だけ見える）
		local kg = if string.match(n, "^Av/hair_") then Sprite.KIGU[string.split(key, ",")[6] or ""] else nil
		if kg then
			local w, h = kg[3] - kg[1], kg[4] - kg[2]
			local clip = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1 + i, Position = UDim2.fromScale((kg[1] - rx) / rs, (kg[2] - ry) / rs), Size = UDim2.fromScale(w / rs, h / rs), Parent = f })
			l.Size = UDim2.fromScale(rs / w, rs / h)
			l.Position = UDim2.fromScale(-(kg[1] - rx) / w, -(kg[2] - ry) / h)
			l.Parent = clip
		else
			l.Parent = f
		end
	end
	return f
end
local function artAv(key: string, size: number, crop: (boolean | string)?)
	return function(f: Frame)
		avLayers(f, key, size, crop)
	end
end

-- 左右に分ける。rw＝右の板の幅
local function mdL(body: Frame, rw: number): (Frame, Frame, number, number)
	rw = math.min(rw, math.floor(BW * 0.44))
	local L = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -rw - 12, 1, 0), Parent = body })
	local R = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, rw, 1, 0), Position = UDim2.new(1, -rw, 0, 0), Parent = body })
	UI.grad(R, UI.C.det, UI.C.det2)
	UI.corner(R, 10)
	UI.stroke(R, UI.C.edge, 1, 0.6)
	UI.pad(R, 10)
	return L, R, BW - rw - 12, rw - 20
end

-- カードを並べるスクロール。y＝上からの位置、lw＝左の幅
local function cardScroll(L: Frame, y: number, lw: number, minW: number, cellH: number, bottom: number?): ScrollingFrame
	local sf = UI.scroll(L, UDim2.new(1, 0, 1, -y - (bottom or 0)), UDim2.fromOffset(0, y))
	local w = lw - 10
	local cols = math.max(1, math.floor((w + 8) / (minW + 8)))
	UI.grid(sf, cols, cellH, 8)
	return sf
end

-- 右の板の中身。o = { hero = function(frame), heroH, glow, title, titleCol, small, chips = {{文字, 色}}, desc, kv = {{名前, 値 | {"coin", n}, 色}}, note, cta = { {ボタン}, ... } }
local function detail(R: Frame, o)
	local ctaH = 0
	if o.cta and #o.cta > 0 then
		ctaH = #o.cta * 34 + (#o.cta - 1) * 6
		local cf = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, ctaH), Parent = R })
		UI.vlist(cf, 6)
		for i, b in o.cta do
			b.order = i
			UI.btn(cf, b, b.fn)
		end
		ctaH += 8
	end
	local sf = UI.scroll(R, UDim2.new(1, 0, 1, -ctaH))
	sf.ScrollBarThickness = 3
	local pd = sf:FindFirstChildOfClass("UIPadding")
	if pd then
		pd.PaddingRight = UDim.new(0, 2)
	end
	UI.vlist(sf, 4)
	local n = 0
	local function nx()
		n += 1
		return n
	end
	if o.hero then
		local h = UI.frame({ BackgroundColor3 = o.glow or UI.C.edge, BackgroundTransparency = 0.78, Size = UDim2.new(1, 0, 0, o.heroH or 110), LayoutOrder = nx(), Parent = sf })
		UI.corner(h, 8)
		local gg = Instance.new("UIGradient")
		gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.9) })
		gg.Rotation = 90
		gg.Parent = h
		o.hero(h)
	end
	if o.title then
		local t = UI.text({ Text = o.title .. (if o.small then "  <font size=\"11\" color=\"#a99cc8\">" .. o.small .. "</font>" else ""), RichText = true, TextSize = 16, TextColor3 = o.titleCol or UI.C.text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nx(), Parent = sf })
		t.TextTruncate = Enum.TextTruncate.None
	end
	if o.chips and #o.chips > 0 then
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = nx(), Parent = sf })
		UI.hlist(row, 5)
		for i, c in o.chips do
			UI.chip(row, c[1], c[2], i)
		end
	end
	if o.desc and o.desc ~= "" then
		UI.text({ Text = o.desc, TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = nx(), Parent = sf })
	end
	if o.kv and #o.kv > 0 then
		local box = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.5, Size = UDim2.new(1, 0, 0, #o.kv * 22 + 4), LayoutOrder = nx(), Parent = sf })
		UI.corner(box, 8)
		for i, kv in o.kv do
			local y = 2 + (i - 1) * 22
			if i > 1 then
				UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, Size = UDim2.new(1, -16, 0, 1), Position = UDim2.fromOffset(8, y), Parent = box })
			end
			UI.text({ Text = kv[1], TextSize = 11, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, -8, 0, 22), Position = UDim2.fromOffset(8, y), Parent = box })
			if type(kv[2]) == "table" then
				UI.price(box, kv[2][1], kv[2][2], 12, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y + 3) })
			else
				UI.text({ Text = kv[2], RichText = true, TextSize = 12, TextColor3 = kv[3] or UI.C.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.6, -8, 0, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y), Parent = box })
			end
		end
	end
	if o.note and o.note ~= "" then
		local nb = UI.text({ Text = o.note, RichText = true, TextSize = 11, TextColor3 = Color3.fromRGB(255, 229, 138), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0.82, BackgroundColor3 = UI.C.on, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nx(), Parent = sf })
		UI.corner(nb, 8)
		UI.pad(nb, 8, 6)
	end
	return sf, nx
end

local function emptyNote(parent: Instance, txt: string)
	return UI.text({ Text = txt, TextSize = 12, TextColor3 = UI.C.mute, TextWrapped = true, Size = UDim2.new(1, -20, 0, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Parent = parent })
end

-- モンスターのカード
local function monCard(parent: Instance, m, on: boolean, onClick, order: number?, badge: string?, bcol: Color3?)
	local v = Monsters[m.id] or { n = m.id, r = "Common", el = "Grass" }
	local el = G.EL[v.el] or G.EL.Grass
	local rr = G.RAR[v.r or "Common"] or G.RAR.Common
	return UI.card(parent, {
		order = order,
		art = artSprite("Mon/" .. m.id, 48, m.shiny),
		artH = 48,
		name = v.n,
		foot = "<font color=\"" .. el.c .. "\">" .. el.n .. "</font> Lv." .. (m.lv or 1),
		rc = hex(rr.c),
		tl = string.rep("★", m.rank or 1),
		on = on,
		badge = badge or (if m.shiny then "色違い" else nil),
		bcol = if badge then bcol else Color3.fromRGB(200, 90, 200),
	}, onClick)
end
P.monCell = function(parent, m, sel, onClick, order)
	return monCard(parent, m, sel, onClick, order)
end

local function bottomRow(body: Frame, h: number?): Frame
	local r = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, h or 40), Parent = body })
	UI.hlist(r, 8)
	return r
end

local function townLead(d): number
	local lead, rest = nil, 0
	for i, u in d.party do
		for _, m in d.mons do
			if m.uid == u then
				local a = F.mAtk(m, d.cls, d.weapon, d.up.atk)
				if i == 1 then
					lead = a
				else
					rest += a
				end
			end
		end
	end
	return math.floor((lead or 0) + 0.2 * rest + 0.5)
end

--------------------------------------------------------------------------------
-- アップグレード：六角形のツリー。まん中の「スタート」のまわりに分野（バトル・放置・モンスター・たまご）。
-- 分野を押すと、その枝（I・II・III…の六角形）が開く。六角形を押すと右に説明のカード（強化するボタン／取得済み！）
-- 攻撃・体力・防御・放置は 1マス＝10レベル（今までの Lv1〜100 と同じ値段・効果。マスの中で1レベルずつ強化）
-- 絵：Icon/hex_*（六角形の色）、Icon/up_*（アイコン）、Fx/up_rays（後ろでゆっくり回る光。分野の色をのせる）
do
	local RS = game:GetService("RunService")
	local ROM = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }
	local pc = function(v: number): string
		local t = math.floor(v * 1000 + 0.5) / 10
		return (if t % 1 == 0 then string.format("%d", t) else string.format("%.1f", t)) .. "%"
	end
	-- 1レベルずつの項目（k＝d.up のキー）：名前・アイコン・説明・今の効果
	local LV = {
		atk = { "攻撃", "up_atk", "連れているモンスター全員の攻撃力が上がる", function(l) return "攻撃 +" .. 3 * (l - 1) .. "%" end },
		hp = { "体力", "up_hp", "テイマーの最大HPが上がる（敵のダメージは増えない）", function(l) return "最大HP +" .. pc(F.hpUp(l) - 1) end },
		def = { "防御", "up_def", "テイマーが受けるダメージが減る", function(l) return "ダメージ -" .. pc(F.defUp(l)) end },
		crit = { "会心", "up_crit", "モンスターの攻撃がクリティカルになりやすい", function(l) return "会心率 +" .. pc(F.critUp(l)) end },
		ougi = { "奥義", "up_ougi", "モンスターの奥義のダメージが上がる", function(l) return "奥義 +" .. pc(F.ougiUp(l) - 1) end },
		dspd = { "スピード", "up_dspd", "ダッシュの速さが上がる", function(l) return "ダッシュ ×" .. string.format("%.2f", 1.8 + 0.007 * (l - 1)) end },
		dlen = { "走る時間", "up_dlen", "ダッシュで長く走れる", function(l) return "走れる時間 " .. string.format("%.1f", 4 * F.dashLen(l)) .. "秒" end },
		dreg = { "回復", "up_dreg", "ダッシュのゲージがはやく満タンに戻る", function(l) return "満タンまで " .. string.format("%.1f", 3 / F.dashReg(l)) .. "秒" end },
		bcoin = { "バトルコイン", "up_bcoin", "バトルでもらえるコインが増える", function(l) return "コイン +" .. pc(F.coinUp(l) - 1) end },
		mexp = { "経験値", "up_mexp", "バトルで編成のモンスターがもらえる経験値が増える", function(l) return "経験値 +" .. pc(F.mexpUp(l) - 1) end },
		edrop = { "ドロップ率", "up_edrop", "ふつうの敵がたまごを落としやすくなる", function(l) return "ドロップ率 ×" .. string.format("%.2f", F.eggDrop(l)) end },
		hspd = { "孵化スピード", "up_hspd", "たまごが孵るまでの時間が短くなる", function(l) return "孵化の時間 -" .. pc(0.003 * (l - 1)) end },
		idle = { "放置", "up_idle", "街にいない間にたまるコインが増える", function(l) return "上限 " .. F.idleH(l) .. "時間・+" .. math.floor((F.idleR(l) - 1) * 100 + 0.5) .. "%" end },
	}
	-- 1回強化したときに増えるぶん（マスの上に浮かぶ文字）
	local GAIN = {
		atk = function() return "攻撃 +3%" end,
		hp = function() return "最大HP +2%" end,
		def = function() return "ダメージ -0.5%" end,
		crit = function() return "会心率 +0.1%" end,
		ougi = function() return "奥義 +2%" end,
		dlen = function() return "走れる時間 +0.08秒" end,
		dreg = function() return "回復の速さ +2%" end,
		dspd = function() return "ダッシュ +0.007倍" end,
		bcoin = function() return "コイン +1%" end,
		mexp = function() return "経験値 +1%" end,
		edrop = function() return "ドロップ率 +1%" end,
		hspd = function() return "孵化の時間 -0.3%" end,
		idle = function(l)
			local g = math.floor((F.idleR(l + 1) - F.idleR(l)) * 1000 + 0.5) / 10
			return if g > 0 then "コイン +" .. g .. "%" else "放置 UP" end,
	}
	local CATS = {
		{ k = "battle", n = "バトル", hex = "red", ic = "up_battle", col = Color3.fromRGB(255, 90, 90), rows = { "atk", "crit", "ougi" } },
		{ k = "guard", n = "守り", hex = "green", ic = "up_def", col = Color3.fromRGB(90, 220, 120), rows = { "hp", "def" } },
		{ k = "idle", n = "放置", hex = "gold", ic = "up_idle", col = Color3.fromRGB(255, 205, 70), rows = { "idle", "bcoin" } },
		{ k = "mon", n = "モンスター", hex = "purple", ic = "up_mon", col = Color3.fromRGB(190, 120, 255) },
		{ k = "egg", n = "たまご", hex = "blue", ic = "up_egg", col = Color3.fromRGB(90, 170, 255) },
		{ k = "adv", n = "冒険", hex = "orange", ic = "up_adv", col = Color3.fromRGB(255, 150, 60), rows = { "dspd", "dlen", "dreg" } },
	}
	-- 分野のマスの一覧：{ n, ic, k（強化のキー）, own, open, cur, lo, hi（レベルのはば）, gem, desc, now, nxt, price }
	local function nodes(c, d)
		local L = {}
		local up = d.up
		-- レベルの行（攻撃・放置など）：10マス。ri＝行の番号
		local function lvRow(k, ri)
			local X = LV[k]
			local lv = up[k] or 1
			for j = 1, 10 do
				local lo, hi = (j - 1) * 10, math.min(F.UP_MAX, j * 10)
				table.insert(L, { n = X[1] .. ROM[j], ic = X[2], k = k, row = ri, own = lv >= hi, open = lv >= lo, lv = lv, lo = lo, hi = hi, desc = X[3], now = X[4](lv), nxt = if lv < F.UP_MAX then X[4](lv + 1) else nil, price = F.upCost(if k == "idle" or k == "dlen" or k == "dreg" or k == "dspd" or k == "edrop" or k == "hspd" then "idle" else "atk", lv) })
			end
		end
		if c.rows then
			for ri, k in c.rows do
				local X = LV[k]
				local lv = up[k] or 1
				for j = 1, 10 do
					local lo, hi = (j - 1) * 10, math.min(F.UP_MAX, j * 10)
					table.insert(L, { n = X[1] .. ROM[j], ic = X[2], k = k, row = ri, own = lv >= hi, open = lv >= lo, lv = lv, lo = lo, hi = hi, desc = X[3], now = X[4](lv), nxt = if lv < F.UP_MAX then X[4](lv + 1) else nil, price = F.upCost(if k == "idle" or k == "dlen" or k == "dreg" or k == "dspd" or k == "edrop" or k == "hspd" then "idle" else "atk", lv) })
				end
			end
		elseif c.k == "mon" then
			local sl = up.slot
			table.insert(L, { n = "編成枠 4", ic = "up_mon", k = "slot", row = 1, own = sl >= 4, open = true, desc = "一緒に連れていけるモンスターの数が4体になる", now = sl .. "枠", nxt = if sl < 5 then sl + 1 .. "枠" else nil, price = if sl == 3 then 1000 else 3000 })
			table.insert(L, { n = "編成枠 5", ic = "up_mon", k = "slot", row = 1, own = sl >= 5, open = sl >= 4, desc = "一緒に連れていけるモンスターの数が5体になる", now = sl .. "枠", nxt = if sl < 5 then sl + 1 .. "枠" else nil, price = 3000 })
			local bx = up.box
			table.insert(L, { n = "モンスターBOX", ic = "up_box", k = "box", row = 2, own = bx >= 1000, open = true, gem = true, rep = true, desc = "持っておけるモンスターの数。ダイヤ100で50体ふやせる（最大1000体）", now = bx .. "体", nxt = math.min(1000, bx + 50) .. "体", price = 100 })
			lvRow("mexp", 3)
		else
			local eg = up.egg
			table.insert(L, { n = "たまごBOX", ic = "up_egg", k = "egg", row = 1, own = eg >= 1000, open = true, gem = true, rep = true, desc = "持っておけるたまごの数（孵化器の分もふくむ）。ダイヤ100で50個ふやせる（最大1000個）", now = eg .. "個", nxt = math.min(1000, eg + 50) .. "個", price = 100 })
			lvRow("edrop", 2)
			lvRow("hspd", 3)
		end
		return L
	end
	-- すすみぐあい（強化した回数／全部）
	local function steps(c, d)
		local up = d.up
		if c.rows then
			local a, t = 0, 0
			for _, k in c.rows do
				a += (up[k] or 1) - 1
				t += F.UP_MAX - 1
			end
			return a, t
		elseif c.k == "mon" then
			return (up.slot - 3) + math.ceil((up.box - 30) / 50) + (up.mexp or 1) - 1, 2 + math.ceil(970 / 50) + F.UP_MAX - 1
		end
		return math.ceil((up.egg - 12) / 50) + (up.edrop or 1) - 1 + (up.hspd or 1) - 1, math.ceil(988 / 50) + 2 * (F.UP_MAX - 1)
	end
	local view, sel = nil :: string?, nil :: number? -- view：開いている分野（nil＝まん中）、sel：えらんでいるマス
	local lastView = nil :: string? -- スクロールの位置を合わせた分野（開き直したときだけ合わせる）
	local nodeRef = {} :: { [number]: GuiObject } -- いま描いているマス（強化の演出をのせる先）
	-- 強化できたとき：マスが白く光り、光の輪が広がり、増えたぶんの文字が上に浮かぶ
	local function burst(i: number, txt: string, col: Color3)
		local b = nodeRef[i]
		if not (b and b.Parent) then
			return
		end
		local sf = b.Parent :: GuiObject
		local x, y = b.Position.X.Offset, b.Position.Y.Offset
		local h = b.Size.Y.Offset
		Audio.sfx("fanfare")
		-- 白い光（マスと同じ形）
		local wf = b:Clone()
		for _, c in wf:GetChildren() do
			c:Destroy()
		end
		wf.Active = false
		wf.ImageColor3 = Color3.new(1, 1, 1)
		wf.ImageTransparency = 0.1
		wf.ZIndex = 20
		wf.Parent = sf
		TweenService:Create(wf, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { ImageTransparency = 1, Size = UDim2.fromOffset(math.floor(b.Size.X.Offset * 1.25), math.floor(h * 1.25)) }):Play()
		-- 広がる光の輪
		local rg = Sprite.new("Fx/ougi_ring")
		rg.ResampleMode = Enum.ResamplerMode.Default
		rg.AnchorPoint = Vector2.new(0.5, 0.5)
		rg.Size = UDim2.fromOffset(h, h)
		rg.Position = UDim2.fromOffset(x, y)
		rg.ImageColor3 = col
		rg.ZIndex = 19
		rg.Parent = sf
		TweenService:Create(rg, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(h * 2.4, h * 2.4), ImageTransparency = 1, Rotation = 60 }):Play()
		-- 増えたぶんの文字
		local t = UI.text({ Text = txt, TextSize = 22, TextColor3 = Color3.fromRGB(120, 255, 140), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(220, 26), Position = UDim2.fromOffset(x, y - h * 0.45), ZIndex = 21, Parent = sf })
		local sk = t:FindFirstChildOfClass("UIStroke")
		if sk then
			sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			sk.Thickness = 2
			sk.Color = Color3.fromRGB(20, 40, 20)
		end
		local sc = Instance.new("UIScale")
		sc.Scale = 0.4
		sc.Parent = t
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x, y - h * 0.45 - 46) }):Play()
		task.delay(0.7, function()
			if t.Parent then
				TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
				if sk then
					TweenService:Create(sk, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				end
			end
		end)
		task.delay(1.2, function()
			wf:Destroy()
			rg:Destroy()
			t:Destroy()
		end)
	end
	-- 六角形を1つ置く（x, y＝まん中）
	local function hex(parent, x, y, h, color, icon, label, sub, dim, onClick)
		local w = math.floor(h * 0.86)
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
		b.ZIndex = 3
		Sprite.apply(b :: any, "Icon/hex_" .. color)
		if dim then
			b.ImageColor3 = Color3.fromRGB(150, 150, 160)
		end
		b.Parent = parent
		-- まだ絵がないアイコンは、似た絵で代わりに出す
		local ALT = { up_bcoin = "up_idle", up_mexp = "up_mon", up_edrop = "up_egg", up_hspd = "up_egg", up_crit = "up_atk", up_ougi = "btn_ougi", up_dlen = "btn_dash", up_dreg = "btn_dash_on", up_adv = "btn_dash" }
		if not Sprite.rectOf("Icon/" .. icon) and ALT[icon] then
			icon = ALT[icon]
		end
		local im = Sprite.new("Icon/" .. icon)
		im.ScaleType = Enum.ScaleType.Fit
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(h * 0.5, h * 0.5)
		im.Position = UDim2.fromScale(0.5, 0.4)
		im.ZIndex = 4
		if dim then
			im.ImageColor3 = Color3.fromRGB(150, 150, 160)
		end
		im.Parent = b
		local function lbl(t, ts, yy, col)
			local l = UI.text({ Text = t, TextSize = ts, TextColor3 = col, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w + 16, ts + 2), Position = UDim2.new(0.5, 0, yy, 0), ZIndex = 5, Parent = b })
			local sk = l:FindFirstChildOfClass("UIStroke")
			if sk then
				sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
				sk.Thickness = 1.5
				sk.Transparency = 0
			end
		end
		lbl(label, math.max(12, math.floor(h * 0.16)), 0.72, Color3.new(1, 1, 1))
		if sub then
			lbl(sub, math.max(11, math.floor(h * 0.13)), 0.88, UI.C.gold)
		end
		b.Activated:Connect(function()
			UI.click()
			onClick()
		end)
		return b
	end
	function P.upgrade()
		lastView = nil
		open("upgrade", "アップグレード", 860, 400, function(body)
			local d = ctx.prof()
			local W, H = BW, BH
			local bg = UI.frame({ BackgroundColor3 = Color3.fromRGB(12, 10, 34), Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = body })
			UI.corner(bg, 10)
			local cat
			for _, c in CATS do
				if c.k == view then
					cat = c
				end
			end
			-- 後ろの光（分野の色）：ゆっくり回る
			local rays = Sprite.new("Fx/up_rays")
			rays.ResampleMode = Enum.ResamplerMode.Default
			rays.AnchorPoint = Vector2.new(0.5, 0.5)
			rays.Size = UDim2.fromOffset(H * 1.6, H * 1.6)
			rays.ImageColor3 = if cat then cat.col else Color3.fromRGB(255, 240, 200)
			rays.ImageTransparency = 0.82
			rays.ZIndex = 1
			rays.Parent = bg
			local spin = {} -- いっしょに回す光の輪（次に強化できるマス）
			local con
			con = RS.Heartbeat:Connect(function()
				if not rays.Parent then
					con:Disconnect()
					return
				end
				rays.Rotation = (os.clock() * 6) % 360
				for _, r in spin do
					r.Rotation = (os.clock() * 30) % 360
				end
			end)
			local cardW = 250
			local treeW = W - cardW - 12
			local ax, ay = 0, 0 -- 光の中心
			-- 全体のすすみぐあい
			local ta, tt = 0, 0
			for _, c in CATS do
				local a, t = steps(c, d)
				ta += a
				tt += t
			end
			if not cat then
				-- まん中（はちの巣）：スタートのまわり1周目＝各分野の「次に強化するマス」、2周目＝分野そのもの（同じ向きの外がわ）
				-- 押すと：1周目はそのマスをえらんだ状態で、2周目はその分野の枝を開く
				local HS = math.min(96, math.floor((H - 70) / 4))
				local w = math.floor(HS * 0.86)
				local gp = 5
				local cx, cy = math.floor(W / 2), math.floor((H - 50) / 2)
				ax, ay = cx, cy
				local DX, DY = w + gp, math.floor(HS * 0.75) + gp
				-- 向き（左上・右上・右・右下・左下・左）
				local DIRS = { battle = { -0.5, -1 }, idle = { 0.5, -1 }, adv = { 1, 0 }, egg = { 0.5, 1 }, mon = { -0.5, 1 }, guard = { -1, 0 } }
				for _, c in CATS do
					local a, t = steps(c, d)
					local dd = DIRS[c.k] or { 0, 0 }
					-- 2周目：分野
					hex(bg, cx + dd[1] * DX * 2, cy + dd[2] * DY * 2, HS, c.hex, c.ic, c.n, a .. "/" .. t, false, function()
						view, sel = c.k, nil
						P.refresh()
					end)
					-- 1周目：次に強化するマス（全部取ったら最後のマス）
					local L2 = nodes(c, d)
					-- ダイヤで広げるBOXより、レベルのマスを先に（分野と同じ絵が並ばないように）
					-- 分野と同じ絵のマスは後回し（放置の分野と「放置II」が並ぶと同じに見えるので）
					local ni
					for i, nd in L2 do
						if nd.open and not nd.own and not nd.gem and nd.ic ~= c.ic then
							ni = i
							break
						end
					end
					if not ni then
						for i, nd in L2 do
							if nd.open and not nd.own and not nd.gem then
								ni = i
								break
							end
						end
					end
					if not ni then
						for i, nd in L2 do
							if nd.open and not nd.own then
								ni = i
								break
							end
						end
					end
					local nd = L2[ni or #L2]
					local can = ni ~= nil and (if nd.gem then d.gems >= nd.price else d.coins >= nd.price)
					local sub = if ni == nil then "MAX" elseif nd.lo then "Lv." .. nd.lv else tostring(nd.now)
					hex(bg, cx + dd[1] * DX, cy + dd[2] * DY, math.floor(HS * 0.92), if ni == nil then "gold" else c.hex, nd.ic, nd.n, sub, not can and ni ~= nil, function()
						view, sel = c.k, ni or #L2
						P.refresh()
					end)
				end
				hex(bg, cx, cy, HS, "gold", "up_start", "スタート", nil, false, function() end)
			else
				-- 枝：分野の六角形から、行ごとに別の向きへマスがのびる（1行目＝右、2行目＝左下、3行目＝左上）。となりのマスはすき間をあけて並べる
				-- はみ出す分はスクロール（上下左右）。はじめて開いたときは、えらんでいるマスが見えるところへ
				local L = nodes(cat, d)
				local HS = 68
				local w = math.floor(HS * 0.86)
				local g = 6
				local DIR = { { w + g, 0 }, { -(w + g) / 2, HS * 0.75 + g }, { -(w + g) / 2, -(HS * 0.75 + g) }, { (w + g) / 2, HS * 0.75 + g }, { (w + g) / 2, -(HS * 0.75 + g) } }
				-- 次に強化できるマス：行（攻撃・体力・防御…）ごとに1つずつ光らせる
				local nextI, nextOf = nil, {}
				for i, nd in L do
					if not nextOf[nd.row] and nd.open and not nd.own then
						nextOf[nd.row] = i
						nextI = nextI or i
					end
				end
				local isNext = {}
				for _, i in nextOf do
					isNext[i] = true
				end
				sel = sel or nextI or 1
				-- 位置（分野の六角形が 0,0）
				local pos, cnt = {}, {}
				local x0, y0, x1, y1 = -w, -HS, w, HS
				for i, nd in L do
					cnt[nd.row] = (cnt[nd.row] or 0) + 1
					local dd = DIR[nd.row] or DIR[1]
					local x, y = dd[1] * (cnt[nd.row] + 0.15), dd[2] * (cnt[nd.row] + 0.15)
					pos[i] = { x, y }
					x0, y0, x1, y1 = math.min(x0, x - w), math.min(y0, y - HS), math.max(x1, x + w), math.max(y1, y + HS)
				end
				local sf = Instance.new("ScrollingFrame")
				sf.BackgroundTransparency = 1
				sf.BorderSizePixel = 0
				sf.Size = UDim2.fromOffset(treeW, H - 48)
				sf.ScrollingDirection = Enum.ScrollingDirection.XY
				sf.ScrollBarThickness = 4
				sf.ZIndex = 2
				local M = 24
				local cw, ch = math.max(treeW, x1 - x0 + M * 2), math.max(H - 48, y1 - y0 + M * 2)
				sf.CanvasSize = UDim2.fromOffset(cw, ch)
				sf.Parent = bg
				local ox, oy = -x0 + M + math.max(0, (treeW - (x1 - x0 + M * 2)) / 2), -y0 + M + math.max(0, (H - 48 - (y1 - y0 + M * 2)) / 2)
				rays.Parent = sf
				rays.Size = UDim2.fromOffset(900, 900)
				ax, ay = ox, oy
				local a, t = steps(cat, d)
				hex(sf, ox, oy, math.floor(HS * 1.1), cat.hex, cat.ic, cat.n, "戻る", false, function()
					view, sel, lastView = nil, nil, nil
					P.refresh()
				end)
				table.clear(nodeRef)
				for i, nd in L do
					local x, y = ox + pos[i][1], oy + pos[i][2]
					local locked = not nd.open
					local sub = if nd.own then "取得済み" elseif nd.lo and nd.open then "Lv." .. nd.lv elseif locked then nil else nil
					if isNext[i] then
						-- 次に強化できるマス：後ろで光の輪がゆっくり回る
						local rg = Sprite.new("Fx/ougi_ring")
						rg.ResampleMode = Enum.ResamplerMode.Default
						rg.AnchorPoint = Vector2.new(0.5, 0.5)
						rg.Size = UDim2.fromOffset(HS * 1.45, HS * 1.45)
						rg.Position = UDim2.fromOffset(x, y)
						rg.ImageTransparency = 0.25
						rg.ZIndex = 2
						rg.Parent = sf
						table.insert(spin, rg)
					end
					local b = hex(sf, x, y, HS, if locked then "lock" else cat.hex, if locked then "up_lock" else nd.ic, nd.n, sub, not nd.own and not locked and not isNext[i], function()
						sel = i
						P.refresh()
					end)
					nodeRef[i] = b
					if sel == i then
						local k = 1.12
						b.Size = UDim2.fromOffset(math.floor(w * k), math.floor(HS * k))
						for _, c in b:GetDescendants() do
							if c:IsA("GuiObject") then
								c.ZIndex += 3
							end
						end
						b.ZIndex += 3
					end
				end
				-- はじめて開いたとき：分野の六角形（枝の出発点）がまん中に見えるように
				-- CanvasPosition は画面の実際のピクセル（UI の拡大後）なので、AbsoluteCanvasSize との比でなおす
				if lastView ~= view then
					lastView = view
					local function center()
						if not sf.Parent then
							return
						end
						local k = sf.AbsoluteCanvasSize.X / cw
						local win = sf.AbsoluteWindowSize
						local mx, my = math.max(0, sf.AbsoluteCanvasSize.X - win.X), math.max(0, sf.AbsoluteCanvasSize.Y - win.Y)
						sf.CanvasPosition = Vector2.new(math.clamp(ox * k - win.X / 2, 0, mx), math.clamp(oy * k - win.Y / 2, 0, my))
					end
					task.defer(center)
					task.delay(0.06, center) -- 窓を作り直したときのスクロールの戻し（open）より後に
				end
				-- 右：説明のカード
				local nd = L[sel]
				if nd then
					local card = UI.frame({ BackgroundColor3 = Color3.fromRGB(245, 242, 255), AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(cardW, H - 72), Position = UDim2.new(1, -8, 0, 8), ZIndex = 8, Parent = bg })
					UI.corner(card, 12)
					local DK = Color3.fromRGB(40, 36, 60)
					UI.text({ Text = nd.n, TextSize = 20, TextColor3 = DK, Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 8), ZIndex = 9, Parent = card })
					UI.frame({ BackgroundColor3 = Color3.fromRGB(200, 196, 220), Size = UDim2.new(1, -24, 0, 2), Position = UDim2.fromOffset(12, 38), ZIndex = 9, Parent = card })
					UI.text({ Text = nd.desc, TextSize = 12, TextColor3 = Color3.fromRGB(90, 86, 110), TextWrapped = true, Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 44), ZIndex = 9, Parent = card })
					local line = if nd.nxt and not nd.own then nd.now .. "  →  " .. nd.nxt else nd.now
					UI.text({ Text = line, TextSize = 14, TextColor3 = DK, TextWrapped = true, Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 80), ZIndex = 9, Parent = card })
					if nd.lo then
						UI.text({ Text = "このマス：Lv." .. nd.lo + 1 .. "〜" .. nd.hi .. "（いま Lv." .. nd.lv .. "）", TextSize = 11, TextColor3 = Color3.fromRGB(80, 76, 100), Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 116), ZIndex = 9, Parent = card })
						local pb = UI.frame({ BackgroundColor3 = Color3.fromRGB(210, 206, 230), Size = UDim2.new(1, -24, 0, 8), Position = UDim2.fromOffset(12, 134), ZIndex = 9, Parent = card })
						UI.corner(pb, 4)
						local f = UI.frame({ BackgroundColor3 = cat.col, Size = UDim2.fromScale(math.clamp((nd.lv - nd.lo) / (nd.hi - nd.lo), 0, 1), 1), ZIndex = 10, Parent = pb })
						UI.corner(f, 4)
					end
					local bh = UDim2.new(1, -20, 0, 46)
					local bp = UDim2.new(0, 10, 1, -10)
					if nd.own then
						UI.text({ Text = "取得済み！", TextSize = 28, TextColor3 = Color3.fromRGB(90, 220, 90), AnchorPoint = Vector2.new(0, 1), Size = bh, Position = bp, ZIndex = 9, Parent = card })
					elseif not nd.open then
						UI.text({ Text = "前のマスを取ると開きます", TextSize = 14, TextColor3 = Color3.fromRGB(80, 76, 100), AnchorPoint = Vector2.new(0, 1), Size = bh, Position = bp, ZIndex = 9, Parent = card })
					else
						local c = nd.price
						local nb = UI.btn(card, { text = if nd.gem then "拡張する" else "強化する", kind = "green", ts = 17, price = { if nd.gem then "gem" else "coin", c }, dis = if nd.gem then d.gems < c else d.coins < c, size = bh, anchor = Vector2.new(0, 1), pos = bp }, function()
							if nd.gem then
								ctx.confirm(nd.n .. "を拡張しますか？", nd.now .. " → " .. tostring(nd.nxt), "拡張する", function()
									local res = ctx.act("upgrade", nd.k)
									if res and res.ok then
										ctx.toast(nd.n .. "を" .. tostring(nd.nxt) .. "にふやした！")
										local si = sel
										task.delay(0.08, function()
											burst(si :: number, "+50", cat.col)
										end)
									end
								end, { price = { "gem", c } })
								return
							end
							local res = ctx.act("upgrade", nd.k)
							if res and res.ok then
								ctx.toast(nd.n .. "を強化した！")
								local si, g = sel, GAIN[nd.k]
								task.delay(0.08, function()
									burst(si :: number, if g then g(nd.lv) else "UP!", cat.col)
								end)
							end
						end)
						nb.ZIndex = 9
						for _, ch in nb:GetDescendants() do
							if ch:IsA("GuiObject") then
								ch.ZIndex += 9
							end
						end
						-- コインの代わりにダイヤでも強化できる（コインの値段 ÷300）
						if not nd.gem then
							local gc = F.upGem(c)
							local gb = UI.btn(card, { text = "ダイヤで強化", kind = "sub", ts = 14, price = { "gem", gc }, dis = d.gems < gc, size = UDim2.new(1, -20, 0, 38), anchor = Vector2.new(0, 1), pos = UDim2.new(0, 10, 1, -62) }, function()
								ctx.confirm(nd.n .. "をダイヤで強化しますか？", nd.now .. " → " .. tostring(nd.nxt), "強化する", function()
									local res = ctx.act("upgrade", nd.k, "gem")
									if res and res.ok then
										ctx.toast(nd.n .. "を強化した！")
										local si, g = sel, GAIN[nd.k]
										task.delay(0.08, function()
											burst(si :: number, if g then g(nd.lv) else "UP!", cat.col)
										end)
									end
								end, { price = { "gem", gc } })
							end)
							gb.ZIndex = 9
							for _, ch in gb:GetDescendants() do
								if ch:IsA("GuiObject") then
									ch.ZIndex += 9
								end
							end
						end
					end
				end
				ta, tt = a, t
			end
			rays.Position = UDim2.fromOffset(ax, ay)
			-- 枝を開いているとき：左下に「戻る」（まん中の画面へ）
			if cat then
				local rb = UI.btn(bg, { text = "戻る", kind = "sub", ts = 16, size = UDim2.fromOffset(110, 40), anchor = Vector2.new(0, 1), pos = UDim2.new(0, 10, 1, -6) }, function()
					view, sel, lastView = nil, nil, nil
					P.refresh()
				end)
				rb.ZIndex = 9
				for _, ch in rb:GetDescendants() do
					if ch:IsA("GuiObject") then
						ch.ZIndex += 9
					end
				end
			end
			-- 下：すすみぐあい
			-- 枝のときは「戻る」の右から、説明のカードの左までのまん中
			local pbW = if cat then math.min(380, W - cardW - 12 - 140) else math.min(380, W - 40)
			local pcx = if cat then math.floor((130 + W - cardW - 12) / 2) else math.floor(W / 2)
			local pb = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 26, 56), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(pbW, 24), Position = UDim2.new(0, pcx, 1, -12), ZIndex = 7, Parent = bg })
			UI.corner(pb, 12)
			UI.stroke(pb, Color3.fromRGB(6, 6, 16), 2, 0)
			local fill = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 196, 50), Size = UDim2.fromScale(math.clamp(ta / math.max(1, tt), 0, 1), 1), ZIndex = 8, Parent = pb })
			UI.corner(fill, 12)
			local pt = UI.text({ Text = ta .. "/" .. tt .. " 完了", TextSize = 14, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = pb })
			local sk = pt:FindFirstChildOfClass("UIStroke")
			if sk then
				sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			end
		end)
	end
end

--------------------------------------------------------------------------------
-- 餌のショップ・バッグ
local BAIT_ORDER = { "normal", "good", "super", "Fire", "Water", "Grass", "Light", "Dark" }
local rsSel, rsMat = nil, nil -- レイドメダル交換所で選んでいる品とボス
local BOOK_ORDER = { "novice", "beast", "wind", "star", "fire", "water", "grass", "light", "dark", "sage", "raid_sun", "raid_moon", "raid_lava", "raid_sea", "raid_tree", "raid_gold", "origin" }
local baitSel = "normal"
function P.bait()
	open("bait", "餌のショップ", 740, 330, function(body)
		local d = ctx.prof()
		local L, R, lw = mdL(body, 240)
		UI.lhd(L, "バトル中に使える餌。6秒に1回まで投げられます")
		local sf = cardScroll(L, 20, lw, 100, 100)
		for i, k in BAIT_ORDER do
			local v = G.BAITS[k]
			local cnt = d.baits[k] or 0
			UI.card(sf, { order = i, art = artSprite("Icon/bait_" .. k, 40), artH = 44, name = v.n, foot = { "coin", v.price }, badge = "×" .. cnt, bcol = if cnt > 0 then UI.C.ok else UI.C.dim, on = baitSel == k }, function()
				baitSel = k
				P.refresh()
			end)
		end
		local v = G.BAITS[baitSel]
		detail(R, {
			hero = artSprite("Icon/bait_" .. baitSel, 72),
			heroH = 96,
			title = v.n,
			desc = v.d,
			kv = { { "持っている数", (d.baits[baitSel] or 0) .. "個" }, { "1個の値段", { "coin", v.price } } },
			cta = {
				{ text = "1個買う", kind = "sub", price = { "coin", v.price }, dis = d.coins < v.price, fn = function()
					local k = baitSel
					ctx.confirm("餌を買いますか？", v.n .. " ×1", "購入する", function() ctx.act("buyBait", k, 1) end, { price = { "coin", v.price } })
				end },
				{ text = "10個買う", price = { "coin", v.price * 10 }, dis = d.coins < v.price * 10, fn = function()
					local k = baitSel
					ctx.confirm("餌を買いますか？", v.n .. " ×10", "購入する", function() ctx.act("buyBait", k, 10) end, { price = { "coin", v.price * 10 } })
				end },
			},
		})
	end)
end

local bagTab, bagSel = "bait", nil
function P.bag()
	open("bag", "バッグ", 700, 320, function(body)
		local d = ctx.prof()
		local L, R, lw = mdL(body, 230)
		UI.tabs(L, { { "bait", "餌" }, { "book", "魔導書" }, { "egg", "たまご" } }, bagTab, function(k)
			bagTab = k
			bagSel = nil
			P.refresh()
		end)
		local items = {}
		if bagTab == "bait" then
			for _, k in BAIT_ORDER do
				local v = G.BAITS[k]
				table.insert(items, { k = k, art = artSprite("Icon/bait_" .. k, 40), big = artSprite("Icon/bait_" .. k, 72), n = v.n, c = d.baits[k] or 0, d = v.d })
			end
		elseif bagTab == "book" then
			for _, k in BOOK_ORDER do
				local v = G.BOOKS[k]
				if d.ownBook[k] then
					table.insert(items, { k = k, art = artSprite("Icon/book_" .. k, 40), big = artSprite("Icon/book_" .. k, 72), n = v.n, c = if d.weapon == k then "装備中" else "", d = v.d })
				end
			end
		else
			local cnt = {}
			for _, e in d.eggs do
				cnt[e.r] = (cnt[e.r] or 0) + 1
			end
			for r, def in Eggs.def do
				if cnt[r] then
					table.insert(items, { k = r, art = artSprite("Misc/egg_" .. r, 38), big = artSprite("Misc/egg_" .. r, 64), n = def.n, c = cnt[r], d = "孵化 " .. UI.fmtTime(def.t) .. "。街の「たまご」で孵化器に入れて孵します", t = def.t })
				end
			end
			table.sort(items, function(a, b)
				return a.t < b.t
			end)
		end
		if not bagSel and #items > 0 then
			bagSel = items[1].k
		end
		local sf = cardScroll(L, 32, lw, 96, 96)
		local it = nil
		for i, x in items do
			local num = type(x.c) == "number"
			UI.card(sf, { order = i, art = x.art, artH = 44, name = x.n, badge = if num then "×" .. x.c else x.c, bcol = if num then (if x.c > 0 then UI.C.ok else UI.C.dim) else UI.C.eq, on = bagSel == x.k }, function()
				bagSel = x.k
				P.refresh()
			end)
			if x.k == bagSel then
				it = x
			end
		end
		if #items == 0 then
			emptyNote(L, "まだ何もありません")
		end
		if it then
			detail(R, { hero = it.big, heroH = 96, title = it.n, desc = it.d, kv = if type(it.c) == "number" then { { "持っている数", tostring(it.c) } } else {} })
		else
			emptyNote(R, "アイテムをえらんでください")
		end
	end)
end

--------------------------------------------------------------------------------
-- 魔導書ショップ
local bookSel = nil
function P.equip()
	open("equip", "魔導書ショップ", 740, 330, function(body)
		local d = ctx.prof()
		bookSel = bookSel or d.weapon
		local L, R, lw = mdL(body, 250)
		UI.lhd(L, "テイマーは戦わず、魔導書で連れているモンスターを強くします")
		local sf = cardScroll(L, 20, lw, 100, 100)
		for i, k in BOOK_ORDER do
			local v = G.BOOKS[k]
			local own, eq = d.ownBook[k], d.weapon == k
			if v.mem and not own then
				continue -- 始原の魔導書は、記憶のかけらを7つ集めるまでかくす
			end
			UI.card(sf, { order = i, art = artSprite("Icon/book_" .. k, 40), artH = 44, name = v.n, nameCol = hex(v.c):Lerp(Color3.new(1, 1, 1), 0.45), foot = if own then nil elseif v.raid then "レイド交換" else { "coin", v.price }, badge = if eq then "装備中" elseif own then "所持" elseif v.raid then "限定" else nil, bcol = if eq then UI.C.eq elseif own then UI.C.ok else Color3.fromRGB(200, 40, 60), dim = v.raid ~= nil and not own, on = bookSel == k }, function()
				bookSel = k
				P.refresh()
			end)
		end
		local k = bookSel
		local v = G.BOOKS[k]
		local own, eq = d.ownBook[k], d.weapon == k
		local lead
		for _, m in d.mons do
			if m.uid == d.party[1] then
				lead = m
			end
		end
		local kv = {}
		if lead then
			local a0 = F.mAtk(lead, d.cls, d.weapon, d.up.atk)
			local a1 = F.mAtk(lead, d.cls, k, d.up.atk)
			local col = if a1 > a0 then "#7ae06a" elseif a1 < a0 then "#ff7a7a" else "#ffffff"
			table.insert(kv, { "リーダー", Monsters[lead.id] and Monsters[lead.id].n or "" })
			table.insert(kv, { "攻撃力", fmt(a0) .. "  →  <font color=\"" .. col .. "\">" .. fmt(a1) .. "</font>" })
		end
		detail(R, {
			hero = artSprite("Icon/book_" .. k, 72),
			heroH = 96,
			glow = hex(v.c),
			title = v.n,
			desc = v.d,
			kv = kv,
			cta = { if eq then { text = "装備中", dis = true } elseif own then { text = "装備する", kind = "sub", fn = function() ctx.act("book", k) end } elseif v.raid then { text = "メダル交換所で手に入る", kind = "red", fn = function()
				rsSel, rsMat = "book", v.raid
				P.raidShop()
			end } else { text = "購入して装備", price = { "coin", v.price }, dis = d.coins < v.price, fn = function()
				ctx.confirm("魔導書を買いますか？", v.n .. "を購入して、そのまま装備します", "購入する", function() ctx.act("book", k) end, { price = { "coin", v.price } })
			end } },
		})
	end)
end

--------------------------------------------------------------------------------
-- 着せかえ（服屋・美容院・整形外科）：左に試着ステージ、右にタブとカード
local function keysSorted(t, priceKey: boolean?)
	local o = {}
	for k in t do
		table.insert(o, k)
	end
	table.sort(o, function(a, b)
		if priceKey and (t[a].new ~= nil) ~= (t[b].new ~= nil) then
			return t[a].new ~= nil -- 新しいものを先に
		end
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

local function buyAvatar(cfg)
	local res = ctx.act("avatar", cfg)
	if res and res.ok then
		ctx.toast(if (res.cost or 0) > 0 then "購入して着替えました！" else "着替えました！")
		ctx.close()
	end
end

local function idxList(t)
	local o = {}
	for i = 1, #t do
		o[i] = i - 1
	end
	return o
end

local function withK(cfg, k, v)
	local c = table.clone(cfg)
	c[k] = v
	return c
end

-- 試着できる店（全画面）：左＝タブ（アイコン）、真ん中＝大きなキャラと ◀ ▶、右＝えらぶ一覧
-- spec = { tabs = {{key, 表示}}, list = function(tab) -> 値の配列, cost = function(cfg) -> number, info = function(cfg) -> string, body = function(tab, sf, cfg, pick, lw) }
local DIC = { outfit = "shirt", hat = "crown", cape = "flag", hair = "scissor", hc = "swirl", face = "mirror", eye = "gem", skin = "paw" }
local function dressRoom(name: string, title: string, spec)
	local cfg = nil
	local tab = spec.tabs[1][1]
	open(name, title, 2000, 2000, function(body)
		local d = ctx.prof()
		cfg = cfg or table.clone(d.av)
		-- 左：タブ
		local tw = 84
		local tf = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, tw, 1, 0), Parent = body })
		UI.vlist(tf, 8)
		for i, t in spec.tabs do
			local on = t[1] == tab
			local b = Instance.new("TextButton")
			b.Text = ""
			b.AutoButtonColor = not on
			b.BorderSizePixel = 0
			b.BackgroundColor3 = Color3.new(1, 1, 1)
			b.Size = UDim2.fromOffset(tw, 70)
			b.LayoutOrder = i
			b.Parent = tf
			UI.grad(b, if on then Color3.fromRGB(255, 226, 122) else UI.C.card, if on then Color3.fromRGB(240, 168, 40) else UI.C.card2)
			UI.corner(b, 10)
			UI.stroke(b, Color3.fromRGB(6, 8, 18), 2, 0.2)
			local ic = Sprite.new("Icon/" .. (DIC[t[1]] or "shirt"))
			ic.Size = UDim2.fromOffset(34, 34)
			ic.AnchorPoint = Vector2.new(0.5, 0)
			ic.Position = UDim2.new(0.5, 0, 0, 6)
			ic.Parent = b
			UI.text({ Text = t[2], TextSize = 12, TextColor3 = if on then Color3.fromRGB(74, 42, 8) else UI.C.text, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 46), Parent = b })
			b.Activated:Connect(function()
				UI.click()
				tab = t[1]
				P.refresh()
			end)
		end
		-- 右：一覧
		local rw = math.floor(BW * 0.42)
		local R = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, rw, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Parent = body })
		UI.grad(R, UI.C.det, UI.C.det2)
		UI.corner(R, 10)
		UI.stroke(R, UI.C.edge, 1, 0.6)
		UI.pad(R, 8)
		for _, t in spec.tabs do
			if t[1] == tab then
				UI.lhd(R, t[2])
			end
		end
		local RB = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -20), Position = UDim2.fromOffset(0, 20), Parent = R })
		spec.body(tab, RB, cfg, function()
			P.refresh()
		end, rw - 16, d)
		-- 真ん中：キャラ
		local C = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -tw - rw - 24, 1, 0), Position = UDim2.fromOffset(tw + 12, 0), Parent = body })
		local cw = BW - tw - rw - 24
		local av = math.clamp(math.min(cw - 90, BH - 130), 120, 260)
		local glow = UI.frame({ BackgroundColor3 = Color3.fromRGB(106, 138, 255), BackgroundTransparency = 0.5, Size = UDim2.fromOffset(av * 0.9, av * 0.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, av / 2 + 4), Parent = C })
		UI.corner(glow, math.floor(av))
		local gg = Instance.new("UIGradient")
		gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 1) })
		gg.Parent = glow
		local ped = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65, Size = UDim2.fromOffset(av * 0.45, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, av * 0.9), Parent = C })
		UI.corner(ped, 6)
		local avf = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, av), Position = UDim2.fromOffset(0, 4), ZIndex = 2, Parent = C })
		avLayers(avf, avKey(cfg, d.weapon), av)
		-- ◀ ▶ で順番に切りかえ
		local Ls = spec.list(tab)
		local i0 = 1
		for ii, v in Ls do
			if v == cfg[tab] then
				i0 = ii
			end
		end
		for _, dd in { -1, 1 } do
			local b = UI.button({ Text = if dd < 0 then "◀" else "▶", TextSize = 18, Size = UDim2.fromOffset(36, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, dd * (av / 2 + 10), 0, av / 2 + 4), BackgroundColor3 = UI.C.card, ZIndex = 3, Parent = C }, function()
				cfg[tab] = Ls[(i0 - 1 + dd) % #Ls + 1]
				P.refresh()
			end)
			UI.corner(b, 8)
		end
		local need, needG = 0, 0
		if spec.cost then
			need, needG = spec.cost(cfg)
			needG = needG or 0
		end
		UI.text({ Text = if spec.info then spec.info(cfg) else "", RichText = true, TextSize = 15, TextWrapped = true, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, av + 8), Parent = C })
		if need > 0 or needG > 0 then
			local tt = UI.frame({ BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, av + 46), Parent = C })
			UI.hlist(tt, 4)
			UI.text({ Text = "合計", TextSize = 12, TextColor3 = UI.C.mute, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), Parent = tt }).LayoutOrder = 0
			if need > 0 then
				UI.price(tt, "coin", need, 14).LayoutOrder = 1
			end
			if needG > 0 then
				UI.price(tt, "gem", needG, 14).LayoutOrder = 2
			end
		else
			UI.text({ Text = "費用はかかりません", TextSize = 11, TextColor3 = UI.C.mute, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, av + 46), Parent = C })
		end
		local br = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, math.min(300, cw), 0, 40), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Parent = C })
		UI.btn(br, { text = "もとに戻す", kind = "sub", ts = 13, size = UDim2.new(0.4, -3, 1, 0) }, function()
			cfg = table.clone(ctx.prof().av)
			P.refresh()
		end)
		UI.btn(br, { text = if need > 0 or needG > 0 then "購入して決定" else "決定", kind = "green", ts = 15, dis = need > d.coins or needG > (d.gems or 0), size = UDim2.new(0.6, -3, 1, 0), pos = UDim2.new(0.4, 3, 0, 0) }, function()
			local c = table.clone(cfg)
			if need > 0 or needG > 0 then
				ctx.confirm("購入して着がえますか？", if spec.info then spec.info(c) else nil, "購入して決定", function() buyAvatar(c) end, { price = if needG > 0 and need == 0 then { "gem", needG } else { "coin", need } })
			else
				buyAvatar(c)
			end
		end)
	end)
end

-- 色えらびの丸（タブの上に並べる）
local function swatchLine(parent: Instance, y: number, label: string, cols, cur: number, onPick)
	UI.lhd(parent, label, y)
	for i, h in cols do
		local b = UI.cell({ Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset((i - 1) * 30, y + 16), BackgroundColor3 = Color3.fromHex(h), Parent = parent }, function()
			onPick(i - 1)
		end)
		UI.corner(b, 12)
		UI.stroke(b, if i - 1 == cur then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), if i - 1 == cur then 2.5 else 1, if i - 1 == cur then 0 else 0.5)
	end
end

function P.cloth()
	local function price(k)
		local it = G.OUTFITS[k] or G.HATS[k] or G.CAPES[k]
		if it and it.gems then
			return 0, it.gems
		end
		return it and it.price or 0, 0
	end
	dressRoom("cloth", "服屋", {
		tabs = { { "outfit", "衣装" }, { "hat", "帽子" }, { "cape", "背中" } },
		list = function(t)
			return keysSorted(if t == "outfit" then G.OUTFITS elseif t == "hat" then G.HATS else G.CAPES, true)
		end,
		cost = function(cfg)
			local d = ctx.prof()
			local c, g = 0, 0
			for _, k in { cfg.outfit, cfg.hat, cfg.cape } do
				if not d.own[k] and k ~= "none" then
					local a, b = price(k)
					c += a
					g += b
				end
			end
			return c, g
		end,
		info = function(cfg)
			return G.OUTFITS[cfg.outfit].n .. "\n<font size=\"10\" color=\"#a99cc8\">" .. (if G.OUTFITS[cfg.outfit].kigu then "フード" else G.HATS[cfg.hat].n) .. "・" .. G.CAPES[cfg.cape].n .. "</font>"
		end,
		body = function(tab, R, cfg, pick, lw, d)
			local D = if tab == "outfit" then G.OUTFITS elseif tab == "hat" then G.HATS else G.CAPES
			local y = 0
			if tab == "outfit" and G.OUTFITS[cfg.outfit].tint then
				swatchLine(R, 0, "衣装の色", G.TINTC, cfg.ot, function(i)
					cfg.ot = i
					pick()
				end)
				y = 46
			end
			local sf = cardScroll(R, y, lw, 92, if tab == "hat" then 96 else 118)
			for i, k in keysSorted(D, true) do
				local own = d.own[k] or k == "none"
				local wear = d.av[tab] == k
				UI.card(sf, {
					order = i,
					art = if tab == "hat" then artAv(avKey(withK(cfg, tab, k), d.weapon), 56, "hat") else artAv(avKey(withK(cfg, tab, k), d.weapon), 80),
					artH = if tab == "hat" then 52 else 74,
					name = D[k].n,
					foot = if own then nil elseif D[k].gems then { "gem", D[k].gems } else { "coin", D[k].price },
					badge = if wear then "着用中" elseif own and k ~= "none" then "所持" elseif D[k].new then "NEW" else nil,
					bcol = if wear then UI.C.eq elseif own then UI.C.ok else Color3.fromRGB(200, 40, 60),
					on = cfg[tab] == k,
				}, function()
					cfg[tab] = k
					pick()
				end)
			end
		end,
	})
end

-- 髪型・顔：持っている（いま使っている・無料のものも）か
local function lookOwn(d, k)
	return (LOOKP[k] or 0) <= 0 or d.own[k] or d.av.hair == k or d.av.face == k
end
local function lookCost(cfg)
	local d = ctx.prof()
	local c = 0
	for _, k in { cfg.hair, cfg.face } do
		if not lookOwn(d, k) then
			c += LOOKP[k] or 0
		end
	end
	return c, 0
end

function P.hair()
	dressRoom("hair", "美容院", {
		cost = lookCost,
		tabs = { { "hair", "髪型" }, { "hc", "髪色" } },
		list = function(t)
			return if t == "hair" then keysSorted(G.HAIRS) else idxList(G.HAIRC)
		end,
		info = function(cfg)
			return G.HAIRS[cfg.hair].n
		end,
		body = function(tab, R, cfg, pick, lw, d)
			local sf = cardScroll(R, 0, lw, 80, 88)
			if tab == "hair" then
				for i, k in keysSorted(G.HAIRS) do
					UI.card(sf, { order = i, art = artAv(avKey(withK(cfg, "hair", k), d.weapon), 56, true), artH = 52, name = G.HAIRS[k].n, foot = if lookOwn(d, k) then nil else { "coin", LOOKP[k] }, badge = if d.av.hair == k then "いま" elseif d.own[k] then "所持" else nil, bcol = if d.av.hair == k then UI.C.eq else UI.C.ok, on = cfg.hair == k }, function()
						cfg.hair = k
						pick()
					end)
				end
			else
				for i, h in G.HAIRC do
					UI.card(sf, { order = i, art = artAv(avKey(withK(cfg, "hc", i - 1), d.weapon), 56, true), artH = 52, name = "<font color=\"" .. h .. "\">●</font> 色" .. i, on = cfg.hc == i - 1 }, function()
						cfg.hc = i - 1
						pick()
					end)
				end
			end
			for _, c in sf:GetDescendants() do
				if c:IsA("TextLabel") then
					c.RichText = true
				end
			end
		end,
	})
end

function P.clinic()
	dressRoom("clinic", "整形外科", {
		cost = lookCost,
		tabs = { { "face", "顔" }, { "eye", "瞳の色" }, { "skin", "肌の色" } },
		list = function(t)
			return if t == "face" then keysSorted(G.FACES) elseif t == "eye" then idxList(G.EYEC) else idxList(G.SKINS)
		end,
		info = function(cfg)
			return G.FACES[cfg.face]
		end,
		body = function(tab, R, cfg, pick, lw, d)
			local sf = cardScroll(R, 0, lw, 80, 88)
			if tab == "face" then
				for i, k in keysSorted(G.FACES) do
					UI.card(sf, { order = i, art = artAv(avKey(withK(cfg, "face", k), d.weapon), 56, true), artH = 52, name = G.FACES[k], foot = if lookOwn(d, k) then nil else { "coin", LOOKP[k] }, badge = if d.av.face == k then "いま" elseif d.own[k] then "所持" else nil, bcol = if d.av.face == k then UI.C.eq else UI.C.ok, on = cfg.face == k }, function()
						cfg.face = k
						pick()
					end)
				end
			else
				local L = if tab == "eye" then G.EYEC else G.SKINS
				for i, h in L do
					UI.card(sf, { order = i, art = artAv(avKey(withK(cfg, tab, i - 1), d.weapon), 56, true), artH = 52, name = "<font color=\"" .. h .. "\">●</font> " .. i, on = cfg[tab] == i - 1 }, function()
						cfg[tab] = i - 1
						pick()
					end)
				end
			end
			for _, c in sf:GetDescendants() do
				if c:IsA("TextLabel") then
					c.RichText = true
				end
			end
		end,
	})
end

--------------------------------------------------------------------------------
-- 融合：左にBOX、右に「素材1＋素材2 → 結果」
function P.fusion()
	local sel = {}
	open("fusion", "融合", 740, 330, function(body)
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
		local L, R, lw = mdL(body, 250)
		UI.lhd(L, "BOX（" .. #d.mons .. "体）— 素材を2体えらんでください")
		local sf = cardScroll(L, 20, lw, 86, 96)
		-- 同じモンスターが並ぶように：図鑑の番号 → ランクの高い順 → レベルの高い順
		local list = table.clone(d.mons)
		table.sort(list, function(a, b)
			local na, nb = Monsters[a.id] and Monsters[a.id].no or 999, Monsters[b.id] and Monsters[b.id].no or 999
			if na ~= nb then
				return na < nb
			end
			if a.id ~= b.id then
				return a.id < b.id
			end
			if (a.rank or 1) ~= (b.rank or 1) then
				return (a.rank or 1) > (b.rank or 1)
			end
			if (a.lv or 1) ~= (b.lv or 1) then
				return (a.lv or 1) > (b.lv or 1)
			end
			return a.uid < b.uid
		end)
		for i, m in list do
			local j = table.find(sel, m.uid)
			monCard(sf, m, j ~= nil, function()
				local jj = table.find(sel, m.uid)
				if jj then
					table.remove(sel, jj)
				else
					table.insert(sel, m.uid)
					if #sel > 2 then
						table.remove(sel, 1)
					end
				end
				P.refresh()
			end, i, if j then tostring(j) else nil, UI.C.eq)
		end
		local ms = {}
		for _, u in sel do
			for _, m in d.mons do
				if m.uid == u then
					table.insert(ms, m)
				end
			end
		end
		local res = nil
		if #ms == 2 then
			local a, b = ms[1], ms[2]
			if a.id == b.id then
				local base = if (a.rank or 1) >= (b.rank or 1) then a else b
				local n = base.rank or 1
				res = { kind = "同種ランクアップ", id = base.id, rank = n + 1, cost = 100 * n * n, shiny = base.shiny }
				if (a.rank or 1) >= FuseAll.MAX or (b.rank or 1) >= FuseAll.MAX then
					res = { kind = "★" .. FuseAll.MAX .. "が最大ランクです", id = base.id, rank = FuseAll.MAX, cost = 0, shiny = base.shiny, maxed = true }
				end
			else
				for _, r in G.RECIPE do
					if (r[1][1] == a.id and r[1][2] == b.id) or (r[1][1] == b.id and r[1][2] == a.id) then
						res = { kind = "特殊レシピ融合", id = r[2], rank = 1, cost = 1500 }
					end
				end
			end
		end
		-- 素材の台
		local forge = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), Parent = R })
		for i = 1, 2 do
			local s = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.4, Size = UDim2.fromOffset(58, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(if i == 1 then 0.27 else 0.73, 0, 0, 0), Parent = forge })
			UI.corner(s, 10)
			UI.stroke(s, UI.C.edge, 1, 0.5)
			if ms[i] then
				artSprite("Mon/" .. ms[i].id, 48, ms[i].shiny)(s)
			else
				UI.text({ Text = "素材" .. i, TextSize = 11, TextColor3 = UI.C.mute, Size = UDim2.fromScale(1, 1), Parent = s })
			end
		end
		UI.text({ Text = "＋", TextSize = 18, TextColor3 = UI.C.mute, Size = UDim2.new(1, 0, 0, 58), Parent = forge })
		UI.text({ Text = "▼", TextSize = 12, TextColor3 = UI.C.on, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 60), Parent = R })
		local inner = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -76), Position = UDim2.fromOffset(0, 76), Parent = R })
		-- このモンスターをまとめて融合（えらんだモンスターと同じ種類の、同じランク2体ずつ）
		local bid = if #ms > 0 then ms[#ms].id else nil
		local bn, bcost, bby = 0, 0, {}
		if bid then
			bn, bcost, bby = FuseAll.plan(d, bid)
		end
		local bname = bid and Monsters[bid] and Monsters[bid].n or ""
		local function bulk()
			ctx.confirm(bname .. "を一括融合しますか？", "同じランクの2体ずつを " .. bn .. "回 融合して、最高★" .. (bby[bid] and bby[bid][2] or 1) .. " にします\n（編成中・色違いは使いません）", "一括融合", function()
				local r = ctx.act("fuseAll", bid)
				if r and r.ok then
					sel = {}
					ctx.banner(if r.big > 0 then "大成功 ×" .. r.big .. "！" else "一括融合 完了！", bname .. "　" .. r.n .. "回 融合しました")
					P.refresh()
				end
			end, { price = { "coin", bcost } })
		end
		local bulkBtn = if bn > 0 then { text = bname .. "を一括融合（" .. bn .. "回）", kind = "gold", dis = d.coins < FuseAll.cost(1), fn = bulk } else nil
		if res then
			detail(inner, {
				hero = artSprite("Mon/" .. res.id, 72, res.shiny),
				heroH = 76,
				glow = Color3.fromRGB(166, 92, 255),
				title = (Monsters[res.id] and Monsters[res.id].n or res.id),
				small = string.rep("★", res.rank),
				desc = res.kind,
				kv = if res.maxed then { { "ランク", "★" .. FuseAll.MAX .. "（最大）" } } else { { "成功率", "100%（大成功 10%）" }, { "費用", { "coin", res.cost } } },
				cta = { { text = if res.maxed then "最大ランク" else "融合する", dis = res.maxed or d.coins < res.cost, fn = function()
					ctx.confirm("融合しますか？", "素材の2体はいなくなり、" .. (Monsters[res.id] and Monsters[res.id].n or "") .. " ★" .. res.rank .. " になります", "融合する", function()
						local r = ctx.act("fuse", sel[1], sel[2])
						if r and r.ok then
							sel = {}
							ctx.banner(if r.big then "大成功！！" else "融合成功！", (Monsters[r.id] and Monsters[r.id].n or "") .. " ★" .. r.rank)
							P.refresh()
						end
					end, { price = { "coin", res.cost } })
				end }, bulkBtn },
			})
		elseif #ms == 1 and bn > 0 then
			detail(inner, {
				hero = artSprite("Mon/" .. bid, 72),
				heroH = 76,
				glow = Color3.fromRGB(255, 190, 60),
				title = bname .. "を一括融合",
				desc = "同じランクの2体ずつをまとめてランクアップ。できたものがそろえば続けて融合します（編成中・色違いは使いません）",
				kv = { { "融合の回数", bn .. "回" }, { "最高ランク", "★" .. (bby[bid] and bby[bid][2] or 1) }, { "費用", { "coin", bcost } } },
				cta = { bulkBtn },
			})
		else
			detail(inner, { cta = { bulkBtn }, note = (if #ms == 2 then "この組み合わせでは融合できません。\n" else "") .. "<b>融合のルール</b>\n・1体えらぶと、そのモンスターの一括融合ができます\n・同じモンスター2体 → ランクアップ（★" .. FuseAll.MAX .. "まで）\n・フレイムウルフ＋リーフスライム → キメラ\n・グリフォン＋タートル → ユニコーン" })
		end
	end)
end

--------------------------------------------------------------------------------
-- クラスの館：左にクラスの行、右にくわしく
local CL_ORDER = { "BeastTamer", "Guardian", "Summoner", "Alchemist", "Hunter", "Elementalist", "TreasureHunter" }
local function splitDesc(s: string): (string, string)
	local a, b = s:match("^(.-。)(.*)$")
	if a then
		return a, b
	end
	return s, ""
end
local clsSel = nil
-- クラスロールの結果：名前がくるくる回って止まる
local function classReveal(res)
	local shade, close = ctx.overlay()
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, UI.C.win, UI.C.win2)
	UI.corner(box, 14)
	UI.stroke(box, Color3.fromRGB(138, 116, 208), 1.5, 0.3)
	UI.pad(box, 18, 16)
	local l = UI.vlist(box, 10)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UI.text({ Text = "クラスロール", TextSize = 16, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, Parent = box })
	local slot = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 2, Parent = box })
	UI.corner(slot, 10)
	local sg = UI.grad(slot, UI.C.card, UI.C.card2, 0)
	local sst = UI.stroke(slot, UI.C.edge, 2, 0)
	local bar = UI.frame({ BackgroundColor3 = UI.C.gold, Size = UDim2.new(0, 5, 1, -16), Position = UDim2.fromOffset(10, 8), Parent = slot })
	UI.corner(bar, 3)
	local nm = UI.text({ Text = "", TextSize = 22, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(22, 0), Parent = slot })
	local msg = UI.text({ Text = " ", RichText = true, TextSize = 13, TextColor3 = UI.C.lav, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3, Parent = box })
	local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 4, Visible = false, Parent = box })
	UI.pop(box)
	local keys = {}
	for _, k in CL_ORDER do
		if (G.CL[k].w or 0) > 0 then
			table.insert(keys, k)
		end
	end
	local function show(k)
		local v = G.CL[k]
		nm.Text = v.n .. "の心"
		nm.TextColor3 = hex(v.c):Lerp(Color3.new(1, 1, 1), 0.3)
		bar.BackgroundColor3 = hex(v.c)
		sg.Color = ColorSequence.new(hex(v.c):Lerp(UI.C.card2, 0.6), UI.C.card2)
	end
	task.spawn(function()
		-- だんだんゆっくりになって、結果で止まる
		local i = math.random(1, #keys)
		local wait_ = 0.045
		local t0 = os.clock()
		while os.clock() - t0 < 1.3 do
			i = i % #keys + 1
			show(keys[i])
			task.wait(wait_)
			wait_ = math.min(0.2, wait_ * 1.12)
		end
		if not box.Parent then
			return
		end
		show(res.k)
		local v = G.CL[res.k]
		sst.Color = hex(v.c)
		UI.pop(slot)
		if res.new then
			msg.Text = "<font color=\"#ffd84a\"><b>NEW!</b></font>  " .. v.n .. "の心を授かった！\n秘術「" .. G.SPELL[res.k].n .. "」"
			ctx.banner("心を授かった！", v.n .. "の心")
		else
			msg.Text = "もう持っている心でした…\n<font color=\"#ffd84a\">コイン +" .. UI.fmt(res.dup or 0) .. "</font> に変わりました"
		end
		row.Visible = true
		local d = ctx.prof()
		if res.new and d.cls ~= res.k then
			UI.btn(row, { text = "閉じる", kind = "sub", ts = 13, size = UDim2.new(0.4, -4, 1, 0) }, close)
			UI.btn(row, { text = "この心を宿す", ts = 13, size = UDim2.new(0.6, -4, 1, 0), pos = UDim2.new(0.4, 4, 0, 0) }, function()
				close()
				clsSel = res.k
				ctx.act("class", res.k)
			end)
		else
			UI.btn(row, { text = "OK", ts = 14, size = UDim2.new(0.6, 0, 1, 0), pos = UDim2.new(0.2, 0, 0, 0) }, close)
		end
	end)
end

local CLROLL = 10
function P.classShop()
	open("classShop", "クラス", 2000, 2000, function(body)
		local d = ctx.prof()
		clsSel = clsSel or d.cls
		-- 全画面：左＝一覧、真ん中＝大きなキャラ、右＝くわしく
		-- 背景の絵（大広間）を窓いっぱいに
		if Sprite.content("ClassBg/bg") then
			local bgi = Sprite.new("ClassBg/bg")
			-- 見出し（タイトル・お金・✕）の上にかぶらないよう、本文の範囲だけ
			bgi.Size = UDim2.new(1, 24, 1, 11)
			bgi.Position = UDim2.fromOffset(-12, 0)
			bgi.ScaleType = Enum.ScaleType.Crop
			bgi.ResampleMode = Enum.ResamplerMode.Default
			bgi.ImageTransparency = 0.15
			bgi.ZIndex = 0
			bgi.Parent = body
		end
		local lw0 = math.floor(BW * 0.3)
		local rw0 = math.floor(BW * 0.32)
		local L = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, lw0, 1, 0), Parent = body })
		local R = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, rw0, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Parent = body })
		UI.grad(R, UI.C.det, UI.C.det2)
		UI.corner(R, 10)
		UI.stroke(R, UI.C.edge, 1, 0.6)
		UI.pad(R, 10)
		local Cn = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -lw0 - rw0 - 24, 1, 0), Position = UDim2.fromOffset(lw0 + 12, 0), Parent = body })
		local cw = BW - lw0 - rw0 - 24
		local cv = G.CL[clsSel]
		local av = math.clamp(math.min(cw, BH - 40), 120, 280)
		local glow = UI.frame({ BackgroundColor3 = hex(cv.c), BackgroundTransparency = 0.35, Size = UDim2.fromOffset(av, av), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -14), Parent = Cn })
		UI.corner(glow, math.floor(av))
		local gg = Instance.new("UIGradient")
		gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 1) })
		gg.Parent = glow
		local artC, aw, ah = Sprite.content("Class/art_" .. clsSel)
		if artC then
			-- クラスの立ち絵（ないクラスは主人公の絵）
			local hh = math.min(BH - 40, 300)
			local art = Sprite.new("Class/art_" .. clsSel)
			art.ResampleMode = Enum.ResamplerMode.Default
			art.Size = UDim2.fromOffset(math.floor(hh * aw / ah), hh)
			art.AnchorPoint = Vector2.new(0.5, 1)
			art.Position = UDim2.new(0.5, 0, 1, -30)
			art.ZIndex = 2
			art.Parent = Cn
		else
			local avf = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(av, av), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -14), ZIndex = 2, Parent = Cn })
			avLayers(avf, avKey(d.av, d.weapon), av)
		end
		UI.text({ Text = cv.n .. "の心", TextSize = 22, TextColor3 = hex(cv.c):Lerp(Color3.new(1, 1, 1), 0.2), Size = UDim2.new(1, 0, 0, 28), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = Cn })
		UI.lhd(L, "クラスロール：1回 ダイヤ" .. CLROLL .. "個。心を宿すと、その力（能力・秘術）が使える。持っている心はコインに変わる")
		local sf = UI.scroll(L, UDim2.new(1, 0, 1, -20), UDim2.fromOffset(0, 20))
		UI.vlist(sf, 6)
		for i, k in ipairs(CL_ORDER) do
			local v = G.CL[k]
			local own, cur = d.ownCls[k], d.cls == k
			local on = clsSel == k
			local row = Instance.new("TextButton")
			row.Text = ""
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.BackgroundColor3 = Color3.new(1, 1, 1)
			row.Size = UDim2.new(1, 0, 0, 44)
			row.LayoutOrder = i
			row.Parent = sf
			UI.grad(row, hex(v.c):Lerp(UI.C.card2, if own then 0.72 else 0.88), UI.C.card2, 0)
			UI.corner(row, 9)
			UI.stroke(row, if on then UI.C.on else UI.C.edge, if on then 2 else 1, if on then 0 else 0.55)
			local ix = 16
			if Sprite.content("Class/icon_" .. k) then
				local ic = Sprite.new("Class/icon_" .. k)
				ic.ResampleMode = Enum.ResamplerMode.Default
				ic.Size = UDim2.fromOffset(34, 34)
				ic.Position = UDim2.fromOffset(6, 5)
				ic.Parent = row
				ix = 46
			else
				local bar = UI.frame({ BackgroundColor3 = hex(v.c), Size = UDim2.new(0, 3, 1, -14), Position = UDim2.fromOffset(6, 7), Parent = row })
				UI.corner(bar, 2)
			end
			UI.text({ Text = v.n .. "の心", TextSize = 14, TextColor3 = if own then Color3.new(1, 1, 1) else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -ix - 94, 0, 18), Position = UDim2.fromOffset(ix, 4), Parent = row })
			UI.text({ Text = (splitDesc(v.d)), TextSize = 10, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -ix - 94, 0, 14), Position = UDim2.fromOffset(ix, 24), Parent = row })
			if cur or own then
				local b = UI.badge(row, if cur then "宿している" else "所持", if cur then UI.C.eq else UI.C.ok)
				b.AnchorPoint = Vector2.new(1, 0.5)
				b.Position = UDim2.new(1, -10, 0.5, 0)
			else
				UI.text({ Text = "出る確率 " .. (v.w or 0) .. "%", TextSize = 10, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 14), Parent = row })
			end
			row.Activated:Connect(function()
				clsSel = k
				P.refresh()
			end)
		end
		local k = clsSel
		local v = G.CL[k]
		local sp = G.SPELL[k]
		local own, cur = d.ownCls[k], d.cls == k
		local _, rest = splitDesc(v.d)
		local kv = {}
		if (v.w or 0) > 0 then
			table.insert(kv, { "ロールで出る確率", (v.w or 0) .. "%" })
			table.insert(kv, { "もう持っていたら", { "coin", v.dup or 0 } })
		else
			table.insert(kv, { "入手", "最初から持っている" })
		end
		detail(R, {
			title = v.n .. "の心",
			titleCol = hex(v.c):Lerp(Color3.new(1, 1, 1), 0.25),
			desc = if rest ~= "" then rest else v.d,
			note = "<b>秘術「" .. sp.n .. "」</b>\n" .. sp.d,
			kv = kv,
			cta = {
				if cur then { text = "宿している", dis = true } elseif own then { text = "この心を宿す", kind = "sub", fn = function()
					ctx.act("class", k)
				end } else { text = "まだ持っていません", dis = true },
				{ text = "クラスロールを回す", price = { "gem", CLROLL }, dis = (d.gems or 0) < CLROLL, fn = function()
					ctx.confirm("クラスロールを回しますか？", "ダイヤ" .. CLROLL .. "個で、ランダムに1つの英雄の心を授かります。\nもう持っている心が出たらコインに変わります", "回す", function()
						local res = ctx.act("classRoll")
						if res and res.ok then
							classReveal(res)
						end
					end, { price = { "gem", CLROLL } })
				end },
			},
		})
	end)
end

--------------------------------------------------------------------------------
-- ドラッグ＆ドロップ：マウスは少し動かすと、指は少し長押し（0.25秒）してからつかむ。すぐ動かすとBOXのスクロール
-- btn をつかんで離した場所を targets（{ gui, key }）から探し、onDrop(key) を呼ぶ。つかんでいる間は scroller のスクロールを止める
local UIS = game:GetService("UserInputService")
-- チュートリアル中の最初の1個は、ダイヤなしで今すぐ孵せる（サーバーも同じ条件で確かめる）
local function tutFree(): boolean
	local d = ctx and ctx.prof()
	return d ~= nil and d.tut ~= 99 and not d.tutHatch
end
local dragState = { moved = false }
-- ghostSrc：つかんだときに指についてくる見た目（省略すると btn まるごと）。たまごの行は卵の絵だけ動かす
local function makeDrag(btn: GuiButton, holdT: number, targets, scroller: ScrollingFrame?, onDrop, ghostSrc: GuiObject?)
	btn.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		local touch = t == Enum.UserInputType.Touch
		local p0 = Vector2.new(input.Position.X, input.Position.Y)
		local t0 = os.clock()
		local ghost, hot = nil, nil
		local cons = {}
		local bt0 = btn.BackgroundTransparency -- 透明な枠（孵化器）は透明のままもどす
		dragState.moved = false
		local function stop()
			for _, c in cons do
				c:Disconnect()
			end
			if ghost then
				ghost:Destroy()
			end
			if scroller then
				scroller.ScrollingEnabled = true
			end
			btn.BackgroundTransparency = bt0
			if ghostSrc and ghostSrc:IsA("ImageLabel") then
				ghostSrc.ImageTransparency = 0
			end
			task.defer(function()
				dragState.moved = false
			end)
		end
		local function find(p: Vector2)
			for _, tg in targets do
				local g = tg[1]
				local a, z = g.AbsolutePosition, g.AbsoluteSize
				if p.X >= a.X and p.X <= a.X + z.X and p.Y >= a.Y and p.Y <= a.Y + z.Y then
					return tg
				end
			end
			return nil
		end
		local function start(p: Vector2)
			dragState.moved = true
			if scroller then
				scroller.ScrollingEnabled = false
			end
			local sg = btn:FindFirstAncestorOfClass("ScreenGui")
			local src = ghostSrc or btn
			ghost = src:Clone()
			local gk = if ghostSrc then 1.5 else 1.08
			ghost.Size = UDim2.fromOffset(src.AbsoluteSize.X * gk, src.AbsoluteSize.Y * gk)
			ghost.AnchorPoint = Vector2.new(0.5, 0.5)
			ghost.Position = UDim2.fromOffset(p.X, p.Y)
			ghost.Rotation = -3
			ghost.ZIndex = 200
			for _, d in ghost:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 200 + d.ZIndex
				end
			end
			ghost.Parent = sg
			if ghostSrc and ghostSrc:IsA("ImageLabel") then
				ghostSrc.ImageTransparency = 0.7 -- 元の場所は薄く（持ち上げた感じ）
			else
				btn.BackgroundTransparency = if bt0 < 1 then 0.6 else 1
			end
		end
		local function at(i): Vector2
			return Vector2.new(i.Position.X, i.Position.Y)
		end
		table.insert(cons, UIS.InputChanged:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local p = at(i)
			if not ghost then
				if (p - p0).Magnitude > 8 then
					if touch and os.clock() - t0 < holdT then
						stop() -- すぐ動かした：スクロールにまかせる
						return
					end
					start(p)
				else
					return
				end
			end
			ghost.Position = UDim2.fromOffset(p.X, p.Y)
			local tg = find(p)
			if hot and hot ~= tg then
				local st = hot[1]:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color, st.Thickness = hot.c0, hot.t0
				end
			end
			if tg and tg ~= hot then
				local st = tg[1]:FindFirstChildOfClass("UIStroke")
				if st then
					tg.c0, tg.t0 = st.Color, st.Thickness
					st.Color, st.Thickness = UI.C.gold, 3
				end
			end
			hot = tg
		end))
		if touch and holdT > 0 then
			task.delay(holdT, function()
				if not ghost and not dragState.moved and #cons > 0 and cons[1].Connected then
					start(p0)
				end
			end)
		end
		table.insert(cons, UIS.InputEnded:Connect(function(i)
			if i.UserInputType ~= t then
				return
			end
			local tg = ghost and find(at(i))
			local was = ghost ~= nil
			stop()
			if was and tg then
				onDrop(tg[2])
			end
		end))
	end)
end

-- ステータス・編成：上に編成の枠、下にBOX、右にテイマー。ドラッグで入れる・入れ替える・外す
-- 「売る」を押すと売るモード：BOXをタップしてえらび、右の板で確認してからコインにする
local WZT = { multi = "近くの敵%d体", volley = "%d連射", single = "単体に大ダメージ", aoe = "着弾地点の周り", line = "直線上を貫く", field = "まわりの敵まとめて", all = "画面中の敵ぜんぶ" }
-- テイマーのステータス（編成画面の「テイマー」タブ）
local function heroStatus(body: Frame, d)
	local v = G.CL[d.cls] or G.CL.BeastTamer
	local sp = G.SPELL[d.cls] or G.SPELL.BeastTamer
	local bk = G.BOOKS[d.weapon] or G.BOOKS.novice
	local L, R = mdL(body, 330)
	local h = UI.frame({ BackgroundColor3 = hex(v.c), BackgroundTransparency = 0.8, Size = UDim2.new(1, 0, 1, 0), Parent = L })
	UI.corner(h, 10)
	artAv(avKey(d.av, d.weapon), 200)(h)
	UI.text({ Text = "テイマー Lv." .. d.lv, TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 8), Parent = h })
	local pt = {}
	for _, u in d.party do
		for _, m in d.mons do
			if m.uid == u then
				table.insert(pt, m)
			end
		end
	end
	local hp, bhp = F.heroHp(d.lv, pt, d.cls, nil, d.up.hp)
	detail(R, {
		title = v.n .. "の心",
		chips = { { "宿している心", hex(v.c) } },
		desc = v.d,
		kv = {
			{ "レベル", "Lv." .. d.lv .. "（EXP " .. fmt(d.exp) .. " / " .. fmt(Balance.expNext(d.lv)) .. "）" },
			{ "最大HP", fmt(hp) .. "（レベル " .. fmt(bhp) .. "＋モンスターと強化 " .. fmt(hp - bhp) .. "）" },
			{ "リーダーの攻撃力", if #d.party > 0 then fmt(townLead(d)) else "—", UI.C.on },
			{ "魔導書", bk.n },
			{ "魔導書の効果", bk.d },
			{ "秘術", sp.n },
			{ "秘術の効果", sp.d },
			{ "モンスター", #d.mons .. " / " .. d.up.box .. "体" },
			{ "図鑑", (function()
				local n = 0
				for _ in d.dex do
					n += 1
				end
				return n .. "種類"
			end)() },
		},
		note = "心は街の「クラスの館」、魔導書は「魔導書ショップ」で変えられます",
	})
end

-- モンスターのくわしいステータス（編成画面の右）。下に「チームに入れる」などのボタン
local function monStatus(R: Frame, d, m, setParty: ({ number }) -> ())
	local v = Monsters[m.id] or { n = m.id, r = "Common", el = "Grass", atk = 0 }
	local rr = G.RAR[v.r or "Common"]
	local el = G.EL[v.el] or G.EL.Grass
	local M = Skills[m.id]
	local bk = F.bookOf(d.weapon, m.id)
	local inP = table.find(d.party, m.uid)
	local cta = {}
	if inP then
		if inP ~= 1 then
			table.insert(cta, { text = "リーダーにする", kind = "gold", ts = 13, fn = function()
				local np = table.clone(d.party)
				table.remove(np, inP)
				table.insert(np, 1, m.uid)
				setParty(np)
			end })
		end
		table.insert(cta, { text = "チームから外す", kind = "red", ts = 13, dis = #d.party <= 1, fn = function()
			if #d.party <= 1 then
				ctx.toast("リーダーは外せません（1体は必要です）")
				return
			end
			local np = table.clone(d.party)
			table.remove(np, inP)
			setParty(np)
		end })
	else
		local full = #d.party >= d.up.slot
		table.insert(cta, { text = if full then "いちばん弱い子と入れかえる" else "チームに入れる", kind = "green", ts = 13, fn = function()
			local np = table.clone(d.party)
			if #np < d.up.slot then
				table.insert(np, m.uid)
			else
				-- 枠がいっぱい：リーダー以外でいちばん攻撃力の低い子と入れかえる
				local wi, wa = nil, math.huge
				for i = 2, #np do
					for _, x in d.mons do
						if x.uid == np[i] then
							local a = F.mAtk(x, d.cls, d.weapon, d.up.atk)
							if a < wa then
								wi, wa = i, a
							end
						end
					end
				end
				if not wi then
					ctx.toast("編成枠がいっぱいです")
					return
				end
				np[wi] = m.uid
			end
			setParty(np)
		end })
	end
	if v.rd and Raid.B[v.rd] then
		-- レイド限定キャラ：ボスの魂＋素材で限界突破（ランク+1）
		local rr0 = if type(d.raid) == "table" then d.raid else {}
		rr0 = { soul = rr0.soul or {}, mat = rr0.mat or {} }
		local k = v.rd
		local rk = m.rank or 1
		local mx = rk >= Raid.LB.max
		local ok = (rr0.soul[k] or 0) >= Raid.LB.souls and (rr0.mat[k] or 0) >= Raid.LB.mats
		table.insert(cta, 1, { text = if mx then "限界突破 最大" else "限界突破（魂" .. (rr0.soul[k] or 0) .. "/" .. Raid.LB.souls .. "・素材" .. (rr0.mat[k] or 0) .. "/" .. Raid.LB.mats .. "）", kind = "gold", ts = 12, dis = mx or not ok, fn = function()
			ctx.confirm("限界突破しますか？", v.n .. " のランクを★" .. (rk + 1) .. " にします。\nボスの魂 " .. Raid.LB.souls .. " 個と" .. Raid.B[k].mat .. " " .. Raid.LB.mats .. " 個を使います", "突破する", function()
				local res = ctx.act("raidLB", m.uid)
				if res and res.ok then
					ctx.toast("限界突破！ ランク★" .. res.rank)
					P.refresh()
				end
			end)
		end })
	end
	local lv = m.lv or 1
	local nxt = if lv >= MQ.MON_MAX then "最大" else fmt(m.exp or 0) .. " / " .. fmt(MQ.monNext(lv))
	local crit = (M and M.p and M.p.crit or 0) + bk.crit
	local kv = {
		{ "攻撃力", fmt(F.mAtk(m, d.cls, d.weapon, d.up.atk)), UI.C.on },
		{ "リーダーにしたとき", fmt((function()
			local np = { m }
			for _, u in d.party do
				if u ~= m.uid then
					for _, x in d.mons do
						if x.uid == u and #np < d.up.slot then
							table.insert(np, x)
						end
					end
				end
			end
			return F.leadAtk(np, 1, d.cls, d.weapon, d.up.atk)
		end)()) },
		{ "レベル", "Lv." .. lv .. " / " .. MQ.MON_MAX },
		{ "次のLvまで", nxt },
		{ "ランク", string.rep("★", m.rank or 1) .. "（攻撃×" .. string.format("%.2f", 1.25 ^ ((m.rank or 1) - 1)) .. "）", UI.C.gold },
		{ "攻撃速度", "×" .. string.format("%.2f", bk.spd) },
		{ "クリティカル率", math.floor(crit * 100 + 0.5) .. "%" },
		{ "技が出る", "通常攻撃" .. bk.wz .. "回ごと" },
	}
	if m.shiny then
		table.insert(kv, { "色違い", "あり", UI.C.gold })
	end
	local sf, nx = detail(R, {
		cta = cta,
		hero = artSprite("Mon/" .. m.id, 84, m.shiny),
		heroH = 92,
		glow = hex(el.c),
		title = v.n,
		small = if inP == 1 then "リーダー" elseif inP then "控え" else nil,
		chips = { { if v.sec then "シークレット" else rr.n, hex(rr.c) }, { el.n .. "属性", hex(el.c) } },
		kv = kv,
	})
	if M then
		local wz = string.format(WZT[M.wz.t] or "", M.wz.k or 0)
		for _, bb in {
			{ "スキル", "常に発動", M.sk[1], M.sk[2], false },
			{ "技", "通常攻撃" .. bk.wz .. "回ごと", M.wz.n, "攻撃力×" .. M.wz.m .. (if wz ~= "" then "（" .. wz .. "）" else "") .. (if M.wz.d then "\n" .. M.wz.d else ""), false },
			{ "奥義", "技5回ごと", M.ou.n, M.ou.d .. "（攻撃力×" .. M.ou.m .. "）", true },
		} do
			local f = UI.frame({ BackgroundColor3 = if bb[5] then UI.C.on else UI.C.well, BackgroundTransparency = if bb[5] then 0.86 else 0.5, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nx(), Parent = sf })
			UI.corner(f, 8)
			UI.pad(f, 8, 5)
			UI.vlist(f, 1)
			UI.text({ Text = bb[1] .. "  <font size=\"9\" color=\"#a99cc8\">" .. bb[2] .. "</font>", RichText = true, TextSize = 10, TextColor3 = UI.C.on, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 13), LayoutOrder = 1, Parent = f })
			UI.text({ Text = bb[3], TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = 2, Parent = f })
			UI.text({ Text = bb[4], TextSize = 10, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 3, Parent = f })
		end
	end
end

local sellMode, sellSel = false, {}
local stTab = "party" -- party＝編成、hero＝テイマーのステータス
local stSel: number? = nil -- 右に詳しく出すモンスター（uid）
function P.status(tab: string?)
	sellMode, sellSel = false, {}
	stTab = tab or stTab
	open("status", "ステータス・編成", 740, 360, function(body0)
		local d = ctx.prof()
		UI.tabs(body0, { { "party", "編成" }, { "hero", "テイマー" } }, stTab, function(k)
			stTab = k
			P.refresh()
		end)
		local body = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -32), Position = UDim2.fromOffset(0, 32), Parent = body0 })
		if stTab == "hero" then
			heroStatus(body, d)
			return
		end
		-- えらんでいるモンスター（いなくなっていたらリーダー）
		local selM
		for _, x in d.mons do
			if x.uid == stSel then
				selM = x
			end
		end
		if not selM then
			for _, x in d.mons do
				if x.uid == d.party[1] then
					selM = x
				end
			end
			stSel = selM and selM.uid
		end
		local L, R, lw = mdL(body, 250)
		local function setParty(np)
			if #np == 0 then
				ctx.toast("1体はえらんでください")
				return
			end
			ctx.act("party", np)
		end
		local ph = UI.lhd(L, "編成（" .. #d.party .. "/" .. d.up.slot .. "）— 1体目がリーダー。控えは攻撃力の20%を足す。長押しでドラッグ")
		ph.Size = UDim2.new(1, -104, 0, 16)
		-- おすすめ編成：攻撃力の高い順に枠いっぱいまで（いちばん強い子がリーダー）
		UI.btn(L, { text = "おすすめ編成", kind = "gold", ts = 11, size = UDim2.fromOffset(100, 20), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, -3) }, function()
			Tutorial.flag.reco = true
			local all = table.clone(d.mons)
			table.sort(all, function(x, y)
				return F.mAtk(x, d.cls, d.weapon, d.up.atk) > F.mAtk(y, d.cls, d.weapon, d.up.atk)
			end)
			local np = {}
			for i = 1, math.min(d.up.slot, #all) do
				np[i] = all[i].uid
			end
			local same = #np == #d.party
			for i, u in np do
				if d.party[i] ~= u then
					same = false
				end
			end
			if same then
				ctx.toast("すでにいちばん強い編成です")
				return
			end
			setParty(np)
			ctx.toast("攻撃力の高い順に編成しました")
		end)
		local slots, drags = {}, {}
		-- 落とした先で編成を組みなおす（試作の drop と同じ）
		local function drop(uid, to)
			local np = table.clone(d.party)
			local j = table.find(np, uid)
			if to == "box" then
				if not j then
					return
				end
				if #np <= 1 then
					ctx.toast("リーダーは外せません（1体は必要です）")
					return
				end
				table.remove(np, j)
			else
				local i = to
				if j == i then
					return
				end
				if j then
					if i <= #np then
						np[i], np[j] = np[j], np[i]
					else
						table.remove(np, j)
						table.insert(np, uid)
					end
				elseif i <= #np then
					np[i] = uid
				elseif #np >= d.up.slot then
					ctx.toast("編成枠がいっぱいです")
					return
				else
					table.insert(np, uid)
				end
			end
			setParty(np)
		end
		local pr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), Position = UDim2.fromOffset(0, 18), Parent = L })
		UI.hlist(pr, 6)
		local sw = math.min(84, math.floor((lw - 6 * (d.up.slot - 1)) / d.up.slot))
		for i = 1, d.up.slot do
			local m
			for _, x in d.mons do
				if x.uid == d.party[i] then
					m = x
				end
			end
			local s = Instance.new("TextButton")
			s.Text = ""
			s.AutoButtonColor = false
			s.BorderSizePixel = 0
			s.BackgroundColor3 = Color3.new(1, 1, 1)
			s.BackgroundTransparency = if m then 0 else 1
			s.Size = UDim2.fromOffset(sw, 92)
			s.LayoutOrder = i
			s.Parent = pr
			UI.corner(s, 9)
			if m then
				UI.grad(s, if i == 1 then UI.C.cardOn else UI.C.card, UI.C.card2)
				UI.stroke(s, if i == 1 then UI.C.on else UI.C.edge, if i == 1 then 2 else 1, if i == 1 then 0 else 0.55)
				local a = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 14), Parent = s })
				artSprite("Mon/" .. m.id, 44, m.shiny)(a)
				UI.text({ Text = Monsters[m.id] and Monsters[m.id].n or "", TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -4, 0, 13), Position = UDim2.fromOffset(2, 62), Parent = s })
				UI.text({ Text = "攻撃 " .. fmt(if i == 1 then townLead(d) else F.mAtk(m, d.cls, d.weapon, d.up.atk)), TextSize = 10, TextColor3 = UI.C.on, Size = UDim2.new(1, 0, 0, 13), Position = UDim2.fromOffset(0, 75), Parent = s })
				if m.uid == stSel then
					UI.stroke(s, UI.C.gold, 3, 0)
				end
				s.Activated:Connect(function()
					if dragState.moved then
						return
					end
					stSel = m.uid
					P.refresh()
				end)
				table.insert(drags, { s, m.uid, 0.25, true })
			else
				UI.stroke(s, UI.C.edge, 1, 0.4)
				UI.text({ Text = "＋", TextSize = 22, TextColor3 = UI.C.dim, Size = UDim2.fromScale(1, 1), Parent = s })
			end
			UI.badge(s, if i == 1 then "リーダー" else "控え", if i == 1 then UI.C.eq else UI.C.dim, true)
			table.insert(slots, { s, i })
		end
		-- 売ったり外したりで消えたモンスターは、えらんだ中から外す
		do
			local alive = {}
			for _, m in d.mons do
				if sellSel[m.uid] and not table.find(d.party, m.uid) then
					alive[m.uid] = true
				end
			end
			sellSel = alive
		end
		local bh = UI.lhd(L, if sellMode then "売るモード — タップで売るモンスターをえらぶ（編成中は売れません）" else "BOX — タップでステータス・長押しでドラッグして枠へ", 114)
		bh.Size = UDim2.new(1, -78, 0, 16)
		bh.TextColor3 = if sellMode then UI.C.gold else UI.C.mute
		UI.btn(L, { text = if sellMode then "やめる" else "売る", kind = if sellMode then "sub" else "red", ts = 11, size = UDim2.fromOffset(72, 20), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 111) }, function()
			sellMode = not sellMode
			sellSel = {}
			P.refresh()
		end)
		local sf = cardScroll(L, 132, lw, 84, 96)
		local list = table.clone(d.mons)
		table.sort(list, function(a, b)
			return F.mAtk(a, d.cls, d.weapon, d.up.atk) > F.mAtk(b, d.cls, d.weapon, d.up.atk)
		end)
		for i, m in list do
			local inP = table.find(d.party, m.uid)
			if sellMode then
				monCard(sf, m, sellSel[m.uid] == true, function()
					if inP then
						ctx.toast("編成中のモンスターは売れません")
						return
					end
					sellSel[m.uid] = if sellSel[m.uid] then nil else true
					P.refresh()
				end, i, if inP then "編成中" elseif sellSel[m.uid] then Sell.price(m) .. "G" else nil, if sellSel[m.uid] then UI.C.gold else UI.C.eq)
				continue
			end
			local cb = monCard(sf, m, m.uid == stSel, function()
				if dragState.moved then
					return
				end
				stSel = m.uid
				P.refresh()
			end, i, if inP then "編成中" else nil, UI.C.eq)
			if cb then
				table.insert(drags, { cb, m.uid, 0.25 })
			end
		end
		local targets = table.clone(slots)
		table.insert(targets, { sf, "box" })
		for _, dg in drags do
			makeDrag(dg[1], dg[3], targets, if dg[4] then nil else sf, function(to)
				drop(dg[2], to)
			end)
		end
		if sellMode then
			local uids, total = {}, 0
			for _, m in d.mons do
				if sellSel[m.uid] then
					table.insert(uids, m.uid)
					total += Sell.price(m)
				end
			end
			detail(R, {
				title = "モンスターを売る",
				desc = "えらんだモンスターをコインに変えます。売ったモンスターはもどりません",
				kv = { { "えらんだ数", #uids .. "体" }, { "もらえるコイン", { "coin", total } } },
				note = "値段：コモン50・レア100・エピック300・レジェンド800・ミシック2000・ウルトラ5000 × ランク（色違いは3倍）",
				cta = { { text = if #uids > 0 then #uids .. "体を売る" else "モンスターをえらんでください", kind = "red", dis = #uids == 0, fn = function()
					ctx.confirm("本当に売りますか？", #uids .. "体のモンスターを売って " .. total .. "コイン にします。\n売ったモンスターはもどりません", "売る", function()
						local r = ctx.act("sell", uids)
						if r and r.ok then
							sellSel = {}
							ctx.toast(r.msg)
							P.refresh()
						end
					end, { kind = "red" })
				end } },
			})
			return
		end
		if not selM then
			emptyNote(R, "モンスターをタップすると\nステータスを表示します")
			return
		end
		monStatus(R, d, selM, function(np)
			setParty(np)
		end)
	end)
end

--------------------------------------------------------------------------------
-- 図鑑：上に登録の進みぐあい、属性タブ、No.カード。右にスキル・技・奥義
local dexTab, dexSel = "all", nil
function P.dex()
	open("dex", "モンスター図鑑", 740, 330, function(body)
		local d = ctx.prof()
		local ids = {}
		for k, v in Monsters do
			if not v.boss and not v.foe then
				table.insert(ids, k)
			end
		end
		table.sort(ids, function(a, b)
			return (Monsters[a].no or 0) < (Monsters[b].no or 0)
		end)
		local got = 0
		for _, k in ids do
			if d.dex[k] then
				got += 1
				dexSel = dexSel or k
			end
		end
		local L, R, lw = mdL(body, 260)
		UI.text({ Text = "登録 <font color=\"#ffcf4a\">" .. got .. "</font> / " .. #ids, RichText = true, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(110, 16), Parent = L })
		local _, fill = UI.bar(L, { Size = UDim2.new(1, -116, 0, 5), Position = UDim2.fromOffset(112, 6) }, UI.C.on)
		fill.Size = UDim2.fromScale(got / math.max(1, #ids), 1)
		-- 図鑑ボーナス：まとめて受け取る
		local rn, rg = Daily.dexReady(d, Monsters)
		if rn > 0 then
			fill.Parent.Size = UDim2.new(1, -116 - 128, 0, 5)
			UI.btn(L, { text = "ダイヤ" .. rg .. " 受け取る", kind = "gold", ts = 11, size = UDim2.fromOffset(124, 22), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, -3) }, function()
				local res = ctx.act("dex")
				if res and res.ok then
					ctx.toast(res.msg)
				end
			end)
		end
		local tl = { { "all", "すべて" } }
		for _, e in { "Fire", "Water", "Grass", "Light", "Dark" } do
			table.insert(tl, { e, G.EL[e].n })
		end
		UI.tabs(L, tl, dexTab, function(k)
			dexTab = k
			P.refresh()
		end, 20)
		local sf = cardScroll(L, 52, lw, 60, 72)
		for i, k in ids do
			local v = Monsters[k]
			if dexTab == "all" or v.el == dexTab then
				local has = d.dex[k]
				local rdy = has and not (d.dexGot or {})[k]
				UI.card(sf, { order = i, art = artSprite("Mon/" .. k, 42), artH = 42, dim = not has, badge = if rdy then "◆" .. Daily.dexGems(v) else nil, bcol = Color3.fromRGB(40, 150, 230), name = string.format("No.%03d", v.no or 0), nameCol = UI.C.on, rc = if has then hex(G.RAR[v.r or "Common"].c) else UI.C.dim, on = dexSel == k }, function()
					dexSel = k
					P.refresh()
				end)
			end
		end
		if not dexSel then
			emptyNote(R, "モンスターをえらぶと\nスキル・技・奥義を表示します")
			return
		end
		local v = Monsters[dexSel]
		local has = d.dex[dexSel]
		local rr = G.RAR[v.r or "Common"]
		local el = G.EL[v.el]
		local dg = Daily.dexGems(v)
		local cta = {}
		if has and not (d.dexGot or {})[dexSel] then
			table.insert(cta, { text = "図鑑ボーナス ダイヤ" .. dg .. " を受け取る", kind = "gold", ts = 13, fn = function()
				local res = ctx.act("dex", dexSel)
				if res and res.ok then
					ctx.toast(res.msg)
				end
			end })
		end
		local sfR, nx = detail(R, {
			cta = cta,
			hero = artSprite("Mon/" .. dexSel, 84, false, not has),
			heroH = 92,
			glow = if has then hex(el.c) else Color3.fromRGB(80, 80, 80),
			title = if has then v.n else "？？？",
			small = string.format("No.%03d", v.no or 0),
			chips = { { rr.n, hex(rr.c) }, { el.n .. "属性", hex(el.c) } },
		})
		local M = Skills[dexSel]
		if not has then
			UI.text({ Text = "まだ出会っていないモンスターです。\nたまごから生まれると登録されます（図鑑ボーナス ダイヤ" .. dg .. "）", TextSize = 11, TextColor3 = UI.C.mute, TextWrapped = true, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nx(), Parent = sfR })
		elseif M then
			local wz = string.format(WZT[M.wz.t] or "", M.wz.k or 0)
			local blocks = {
				{ "スキル", "常に発動", M.sk[1], M.sk[2], false },
				{ "技", "通常攻撃5回ごと", M.wz.n, "攻撃力×" .. M.wz.m .. "（" .. wz .. "）", false },
				{ "奥義", "技5回ごと", M.ou.n, M.ou.d .. "（攻撃力×" .. M.ou.m .. "）", true },
			}
			for _, b in blocks do
				local f = UI.frame({ BackgroundColor3 = if b[5] then UI.C.on else UI.C.well, BackgroundTransparency = if b[5] then 0.86 else 0.5, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nx(), Parent = sfR })
				UI.corner(f, 8)
				UI.pad(f, 8, 5)
				UI.vlist(f, 1)
				UI.text({ Text = b[1] .. "  <font size=\"9\" color=\"#a99cc8\">" .. b[2] .. "</font>", RichText = true, TextSize = 10, TextColor3 = UI.C.on, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 13), LayoutOrder = 1, Parent = f })
				UI.text({ Text = b[3], TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = 2, Parent = f })
				UI.text({ Text = b[4], TextSize = 10, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 3, Parent = f })
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- たまご
local eggRows = {}
local function eggLeft(e): number?
	if not e.t0 or e.t0 == 0 then
		return nil
	end
	return Eggs.time(ctx.prof(), e.r) - (ctx.now() - e.t0)
end
P.eggLeft = eggLeft

-- たまご：待っている卵は同じ種類（ランク＋属性）をまとめて1行（×個数）。売るモードでは行ごとにえらんで売る
local ES = { on = false, sel = {} }
local function eggGroups(d)
	local inc, groups, idx = {}, {}, {}
	for _, e in d.eggs do
		if eggLeft(e) ~= nil then
			table.insert(inc, e)
		else
			local key = e.r .. "|" .. e.el
			local g = idx[key]
			if not g then
				g = { key = key, list = {} }
				idx[key] = g
				table.insert(groups, g)
			end
			table.insert(g.list, e)
		end
	end
	table.sort(groups, function(a, b)
		local ra, rb = table.find(Eggs.order, a.list[1].r) or 0, table.find(Eggs.order, b.list[1].r) or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.key < b.key
	end)
	for _, g in groups do
		-- 途中まで温めた卵を先頭に（「温める」で先に入る）
		table.sort(g.list, function(a, b)
			return (a.p or 0) > (b.p or 0)
		end)
	end
	return inc, groups
end
function P.eggs()
	local _i, _g = eggGroups(ctx.prof())
	open("eggs", "たまご", 520, 124 + math.max(60, math.min(#_i + #_g, 4) * 68) + 34, function(body)
		local d = ctx.prof()
		eggRows = {}
		UI.lhd(body, "持っている数 " .. #d.eggs .. "/" .. Eggs.cap(d) .. "　孵化器 " .. Eggs.inc(d) .. "つ　— 卵をドラッグして孵化器へ（入れかえもできます）")
		-- 孵化器：台（クッション）→ たまご → ガラスのドーム の順に重ねる
		local incRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), Position = UDim2.fromOffset(0, 22), Parent = body })
		local hl = Instance.new("UIListLayout")
		hl.FillDirection = Enum.FillDirection.Horizontal
		hl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		hl.Padding = UDim.new(0, 6)
		hl.Parent = incRow
		local inInc, n = {}, 0
		for _, e in d.eggs do
			if eggLeft(e) ~= nil then
				n += 1
				inInc[e.s or n] = e
			end
		end
		local targets, drags = {}, {}
		for k = Eggs.inc(d) + 1, Eggs.INC_MAX do
			-- パスで開く孵化器：鍵つきで見せて、押すとショップのゲームパスへ
			local lk = UI.button({ Text = "", Size = UDim2.fromOffset(88, 92), LayoutOrder = 10 + k, BackgroundTransparency = 1, Parent = incRow }, function()
				P.gemShop("pass")
			end)
			UI.stroke(lk, UI.C.edge, 1, 0.6)
			UI.corner(lk, 12)
			local bk = Sprite.new("Icon/inc_back")
			bk.Size = UDim2.fromOffset(88, 88)
			bk.ImageTransparency = 0.6
			bk.Parent = lk
			local li = Sprite.new("Icon/lock")
			li.Size = UDim2.fromOffset(30, 30)
			li.AnchorPoint = Vector2.new(0.5, 0.5)
			li.Position = UDim2.fromOffset(44, 40)
			li.ZIndex = 2
			li.Parent = lk
			UI.text({ Text = "パスで開放", TextSize = 10, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 78), ZIndex = 3, Parent = lk })
		end
		for k = 1, Eggs.inc(d) do
			-- 孵化器はドロップ先。卵が入っていれば、つかんでほかの孵化器と入れかえもできる
			local slot = Instance.new("TextButton")
			slot.Text = ""
			slot.AutoButtonColor = false
			slot.BackgroundTransparency = 1
			slot.Size = UDim2.fromOffset(88, 92)
			slot.LayoutOrder = k
			slot.Parent = incRow
			UI.stroke(slot, UI.C.edge, 1, 0.35)
			UI.corner(slot, 12)
			table.insert(targets, { slot, k })
			local back = Sprite.new("Icon/inc_back")
			back.Size = UDim2.fromOffset(88, 88)
			back.Parent = slot
			local e = inInc[k]
			local eg
			if e then
				eg = Sprite.new("Misc/egg_" .. e.r)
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
			else
				table.insert(drags, { slot, e.uid, 0.2, nil, eg })
			end
		end
		local list = UI.scroll(body, UDim2.new(1, 0, 1, -156), UDim2.fromOffset(0, 120))
		UI.vlist(list, 6)
		-- いちばん下：売るモードの切りかえと、売るボタン
		local bar = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Parent = body })
		local inc, groups = eggGroups(d)
		local selUids, selCoins = {}, 0
		for _, g in groups do
			if ES.sel[g.key] then
				for _, e in g.list do
					table.insert(selUids, e.uid)
					selCoins += Eggs.price(e)
				end
			end
		end
		UI.btn(bar, { text = if ES.on then "やめる" else "たまごを売る", kind = if ES.on then "sub" else "red", ts = 12, size = UDim2.fromOffset(120, 28), pos = UDim2.fromOffset(0, 1) }, function()
			ES.on = not ES.on
			ES.sel = {}
			P.refresh()
		end)
		if ES.on then
			UI.text({ Text = "売るたまごの行をタップ（同じ種類まとめて）。孵化器の中の卵は売れません　値段：白100〜虹600", TextSize = 10, TextColor3 = UI.C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -300, 1, 0), Position = UDim2.fromOffset(126, 0), Parent = bar })
			UI.btn(bar, { text = if #selUids > 0 then #selUids .. "個を売る" else "えらんでください", kind = "red", ts = 12, dis = #selUids == 0, price = if #selUids > 0 then { "coin", selCoins } else nil, size = UDim2.fromOffset(170, 28), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 1) }, function()
				ctx.confirm("本当に売りますか？", "たまご" .. #selUids .. "個を売って " .. selCoins .. "コイン にします。\n売ったたまごはもどりません", "売る", function()
					local res = ctx.act("sellEggs", selUids)
					if res and res.ok then
						ES.sel = {}
						ctx.toast(res.msg)
						P.refresh()
					end
				end, { kind = "red" })
			end)
		end
		if #d.eggs == 0 then
			T(list, "たまごはまだないよ。出撃して進みぐあい60%以上かボスを倒そう！", 14, UI.C.sub, { Size = UDim2.new(1, 0, 0, 60) })
			return
		end
		table.sort(inc, function(a, b)
			return (eggLeft(a) or 0) < (eggLeft(b) or 0)
		end)
		local sorted, cnt, gk = {}, {}, {}
		for _, e in inc do
			table.insert(sorted, e)
		end
		for _, g in groups do
			table.insert(sorted, g.list[1])
			cnt[g.list[1]] = #g.list
			gk[g.list[1]] = g.key
		end
		for i, e in sorted do
			local row = Instance.new("TextButton")
			row.Text = ""
			row.AutoButtonColor = false
			row.Size = UDim2.new(1, -4, 0, 62)
			row.BackgroundColor3 = Color3.new(1, 1, 1)
			row.LayoutOrder = i
			row.Parent = list
			local dg = { row, e.uid, 0.25 }
			table.insert(drags, dg)
			UI.grad(row, UI.C.card, UI.C.card2, 0)
			UI.corner(row, 10)
			UI.stroke(row, Hatch.RANK_COL[e.r], 1.5, 0.5)
			local img = Sprite.new("Misc/egg_" .. e.r)
			img.Size = UDim2.fromOffset(42, 48)
			img.Position = UDim2.fromOffset(8, 7)
			img.Parent = row
			dg[5] = img
			local key = gk[e]
			if ES.on and key and ES.sel[key] then
				UI.stroke(row, UI.C.gold, 3, 0)
			end
			UI.text({ Text = Eggs.def[e.r].n .. "（" .. G.EL[e.el].n .. "）" .. (if (cnt[e] or 1) > 1 then "  ×" .. cnt[e] else ""), TextSize = 15, TextColor3 = Hatch.RANK_COL[e.r], TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(220, 20), Position = UDim2.fromOffset(58, 9), Parent = row })
			local st = UI.text({ Text = "", TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(58, 33), Parent = row })
			if ES.on then
				-- 売るモード：行をタップでえらぶ／はずす
				local function tog()
					if not key then
						ctx.toast("孵化器の中の卵は売れません")
						return
					end
					ES.sel[key] = if ES.sel[key] then nil else true
					P.refresh()
				end
				row.Activated:Connect(tog)
				UI.button({ Text = if not key then "温め中" elseif ES.sel[key] then "えらんだ" else "えらぶ", TextSize = 14, Size = UDim2.fromOffset(120, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = if key and ES.sel[key] then UI.C.gold else UI.C.panel, Parent = row }, tog)
				st.Text = if key then (cnt[e] or 1) * Eggs.price(e) .. "コイン（1個 " .. Eggs.price(e) .. "）" else "売れません"
				drags[#drags] = nil
				continue
			end
			local btn = UI.button({ Name = "tut_warm", Text = "", TextSize = 14, Size = UDim2.fromOffset(120, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Parent = row }, function()
				if dragState.moved then
					return
				end
				local left = eggLeft(e)
				if left == nil then
					-- 押しただけでも、空いている孵化器に入れる（いっぱいならドラッグで入れかえ）
					for k = 1, Eggs.inc(d) do
						if not inInc[k] then
							ctx.act("place", e.uid, k)
							return
						end
					end
					ctx.toast("孵化器がいっぱいです。上の孵化器へドラッグすると入れかえられます")
					return
				end
				local function go()
					local res = ctx.act("hatch", e.uid, left > 0)
					if res and res.ok then
						ctx.close()
						Hatch.show(e.r, res)
					end
				end
				if left > 0 and tutFree() then
					go() -- チュートリアル：最初の1個は無料
				elseif left > 0 then
					ctx.confirm("ダイヤで今すぐ孵しますか？", Eggs.def[e.r].n .. "（あと " .. UI.fmtTime(left) .. "）", "今すぐ孵す", go, { price = { "gem", math.max(1, math.ceil(left / 600)) } })
				else
					go()
				end
			end)
			table.insert(eggRows, { e = e, st = st, btn = btn, free = n < Eggs.inc(d) })
		end
		for _, dg in drags do
			makeDrag(dg[1], dg[3], targets, if dg[1].Parent == list then list else nil, function(slotK)
				ctx.act("place", dg[2], slotK)
			end, dg[5])
		end
		P.tick()
	end)
end

--------------------------------------------------------------------------------
-- イベント：デイリー報酬（7日）・デイリークエスト
local evTab = "daily"
local mqCh: number? = nil -- メインクエストでえらんでいる章
function P.event(tab: string?)
	evTab = tab or evTab
	open("event", "イベント", 780, 440, function(body)
		local d = ctx.prof()
		local q = Daily.fix(d)
		UI.tabs(body, { { "story", "ストーリー" .. (if P.achReady(d) > 0 then "（" .. P.achReady(d) .. "）" else "") }, { "main", "サブクエスト" }, { "daily", "デイリー報酬" }, { "quest", "デイリークエスト" }, { "code", "コード入力" } }, evTab, function(k)
			evTab = k
			P.refresh()
		end)
		local B = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34), Parent = body })
		if evTab == "main" then
			-- メインクエスト：左に章（7章）、右にえらんだ章のあらすじと10クエストを全部ならべる
			local q, p, ok = MQ.cur(d, Monsters)
			local curIdx = (d.mq or 0) + 1 -- 今のクエストの通し番号
			local curCh = if q then q.ch else #MQ.CH
			if not mqCh or mqCh > #MQ.CH then
				mqCh = curCh
			end
			local L = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, 150, 1, 0), Parent = B })
			UI.vlist(L, 4)
			for c, ch in MQ.CH do
				local doneN = math.clamp(curIdx - 1 - (c - 1) * 10, 0, 10)
				local sel = c == mqCh
				local bt = UI.button({ Text = "", Size = UDim2.new(1, 0, 0, 30), LayoutOrder = c, BackgroundColor3 = if sel then Color3.fromRGB(120, 80, 170) elseif c <= curCh then UI.C.panel else UI.C.well, Parent = L }, function()
					mqCh = c
					P.refresh()
				end)
				UI.text({ Text = "第" .. c .. "章", TextSize = 12, TextColor3 = if c <= curCh then UI.C.gold else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(50, 30), Position = UDim2.fromOffset(8, 0), Parent = bt })
				if c > curCh and doneN < 10 then
					local lk = Sprite.new("Icon/lock")
					lk.Size = UDim2.fromOffset(18, 18)
					lk.AnchorPoint = Vector2.new(1, 0.5)
					lk.Position = UDim2.new(1, -10, 0.5, 0)
					lk.Parent = bt
				end
				UI.text({ Text = if doneN >= 10 then "クリア" elseif c > curCh then "" else doneN .. "/10", TextSize = 11, TextColor3 = if doneN >= 10 then UI.C.green else UI.C.sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(60, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Parent = bt })
			end
			local ch = MQ.CH[mqCh]
			local Rr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -160, 1, 0), Position = UDim2.fromOffset(160, 0), Parent = B })
			UI.text({ Text = ch.n, TextSize = 17, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20), Parent = Rr })
			UI.text({ Text = ch.intro, TextSize = 11, TextColor3 = UI.C.lav, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -8, 0, 30), Position = UDim2.fromOffset(0, 22), Parent = Rr })
			local sf = UI.scroll(Rr, UDim2.new(1, 0, 1, -56), UDim2.fromOffset(0, 56))
			UI.vlist(sf, 6)
			local jump = 0
			for i, x in ch.q do
				local idx = (mqCh - 1) * 10 + i
				local isCur, isDone, isLock = idx == curIdx, idx < curIdx, idx > curIdx
				local pr = if isCur then p else (if isDone then x.goal else MQ.prog(d, Monsters, x.kind))
				local row = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 92), LayoutOrder = i, Parent = sf })
				if isCur then
					UI.grad(row, Color3.fromRGB(96, 60, 140), Color3.fromRGB(46, 28, 78), 0)
					UI.stroke(row, UI.C.gold, if ok then 3 else 2, 0)
					jump = (i - 1) * 98
				else
					UI.grad(row, UI.C.card, UI.C.card2, 0)
					UI.stroke(row, UI.C.edge, 1, 0.55)
					if isLock then
						row.BackgroundTransparency = 0.35
					end
				end
				UI.corner(row, 9)
				local tc = if isLock then UI.C.mute else Color3.new(1, 1, 1)
				UI.text({ Text = i .. ". " .. x.n, TextSize = 14, TextColor3 = if isCur then UI.C.gold else tc, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -150, 0, 18), Position = UDim2.fromOffset(10, 5), Parent = row })
				UI.text({ Text = x.s, TextSize = 10, TextColor3 = if isLock then UI.C.mute else UI.C.lav, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -150, 0, 26), Position = UDim2.fromOffset(10, 23), Parent = row })
				UI.text({ Text = "目標：" .. x.d, TextSize = 11, TextColor3 = tc, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -300, 0, 14), Position = UDim2.fromOffset(10, 50), Parent = row })
				local bg, fill = UI.bar(row, { Size = UDim2.fromOffset(130, 10), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 52) }, if isDone then UI.C.green else UI.C.gold)
				fill.Size = UDim2.fromScale(math.clamp(pr / x.goal, 0, 1), 1)
				UI.text({ Text = math.min(pr, x.goal) .. " / " .. x.goal, TextSize = 9, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = bg })
				P.rwChips(row, x.rw, 15, { Position = UDim2.fromOffset(10, 66) })
				if isCur then
					UI.btn(row, { text = if ok then "受け取る" else "挑戦中", kind = if ok then "green" else "sub", dis = not ok, ts = 14, size = UDim2.fromOffset(128, 40), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -10, 0.5, 0) }, function()
						local res = ctx.act("mq")
						if res and res.ok then
							mqCh = nil
							local nx = MQ.LIST[idx + 1]
							local story = if nx and nx.i == 1 then "【" .. MQ.CH[nx.ch].n .. "】\n" .. MQ.CH[nx.ch].intro elseif nx then nx.s else "すべてのメインクエストをクリアしました！"
							P.reward("「" .. x.n .. "」クリア！", P.rwItems(x.rw), story)
						end
					end)
				else
					UI.text({ Text = if isDone then "クリア済み" else "未開放", TextSize = 13, TextColor3 = if isDone then UI.C.green else UI.C.mute, Size = UDim2.fromOffset(128, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Parent = row })
				end
			end
			task.defer(function()
				sf.CanvasPosition = Vector2.new(0, jump)
			end)
			return
		end
		if evTab == "story" or evTab == "ach" then
			-- ストーリー：左に章のステージと★、右に実績（受け取るとダイヤと称号）
			local s = storyOf(d)
			local L = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, 230, 1, 0), Parent = B })
			if not SS.picked then
				-- はじめて開くときは、次に遊ぶステージの章
				local c, i = Story.next(s)
				if c and i then
					SS.ch, SS.st = c, i
				end
				SS.picked = true
			end
			local C = Story.CH[SS.ch]
			-- 章の切りかえ（＜ ＞）
			do
				local function go(dc: number)
					if Story.CH[SS.ch + dc] then
						SS.ch, SS.st = SS.ch + dc, 1
						P.refresh()
					end
				end
				UI.btn(L, { text = "＜", kind = if Story.CH[SS.ch - 1] then "sub" else "gray", dis = not Story.CH[SS.ch - 1], ts = 14, size = UDim2.fromOffset(30, 26), pos = UDim2.fromOffset(0, 0) }, function()
					go(-1)
				end)
				UI.text({ Text = C.n .. "\n<font color=\"#ffd84a\">★" .. Story.stars(s, SS.ch) .. "/" .. #C.st * 3 .. "</font>　（" .. SS.ch .. "/" .. #Story.CH .. "）", RichText = true, TextSize = 11, TextWrapped = true, Size = UDim2.new(1, -72, 0, 28), Position = UDim2.fromOffset(34, -1), Parent = L })
				UI.btn(L, { text = "＞", kind = if Story.CH[SS.ch + 1] then "sub" else "gray", dis = not Story.CH[SS.ch + 1], ts = 14, size = UDim2.fromOffset(30, 26), anchor = Vector2.new(1, 0), pos = UDim2.new(1, -4, 0, 0) }, function()
					go(1)
				end)
			end
			local ls = UI.scroll(L, UDim2.new(1, 0, 1, -30 - 42), UDim2.fromOffset(0, 30))
			UI.vlist(ls, 4)
			for i, sd in C.st do
				local k = Story.key(SS.ch, i)
				local op = Story.open(s, SS.ch, i)
				local r = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.3, Size = UDim2.new(1, -4, 0, 30), LayoutOrder = i, Parent = ls })
				UI.corner(r, 6)
				UI.text({ Text = k .. "　" .. (if op then sd.n else "？？？"), TextSize = 12, TextColor3 = if op then UI.C.text else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(8, 0), Parent = r })
				UI.text({ Text = if op then starText(s.st[k] or 0) else "", RichText = true, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(60, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Parent = r })
			end
			UI.btn(L, { text = "ストーリーへ", kind = "green", ts = 13, size = UDim2.new(1, -4, 0, 36), anchor = Vector2.new(0, 1), pos = UDim2.fromScale(0, 1) }, function()
				P.story(SS.ch, if Story.open(s, SS.ch, SS.st or 1) then SS.st or 1 else 1)
			end)
			local Rr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -240, 1, 0), Position = UDim2.fromOffset(240, 0), Parent = B })
			UI.text({ Text = "実績（受け取るとダイヤと称号。称号は街の右上「ストーリー」でつけられます）", TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 18), Parent = Rr })
			local Ra = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -22), Position = UDim2.fromOffset(0, 22), Parent = Rr })
			achList(Ra)
			return
		end
		if evTab == "code" then
			-- コード入力：1つのコードは1回だけ
			UI.text({ Text = "コード入力", TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 22), Parent = B })
			UI.text({ Text = "イベントやSNSで配られたコードを入れると、プレゼントがもらえます（1つのコードは1回だけ）", TextSize = 11, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 24), Parent = B })
			local box = Instance.new("TextBox")
			box.PlaceholderText = "コードを入力"
			box.Text = ""
			box.ClearTextOnFocus = false
			box.Font = Enum.Font.GothamBold
			box.TextSize = 22
			box.TextColor3 = Color3.fromRGB(30, 30, 40)
			box.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
			box.BackgroundColor3 = Color3.new(1, 1, 1)
			box.AnchorPoint = Vector2.new(0.5, 0)
			box.Size = UDim2.fromOffset(330, 46)
			box.Position = UDim2.new(0.5, -70, 0, 62)
			box.Parent = B
			UI.corner(box, 10)
			UI.stroke(box, Color3.fromRGB(18, 10, 34), 2, 0)
			UI.btn(B, { text = "入力", kind = "green", ts = 18, size = UDim2.fromOffset(120, 46), anchor = Vector2.new(0, 0), pos = UDim2.new(0.5, 105, 0, 62) }, function()
				if box.Text == "" then
					return
				end
				local res = ctx.act("code", box.Text)
				if res and res.ok then
					box.Text = ""
					if res.mon then
						-- 限定キャラつき：報酬の演出でキャラとコインを見せる
						local items = { { "Mon/" .. res.mon, (Monsters[res.mon] and Monsters[res.mon].n) or res.mon } }
						if (res.coins or 0) > 0 then
							table.insert(items, { "Icon/coin", fmt(res.coins) .. " コイン" })
						end
						if (res.gems or 0) > 0 then
							table.insert(items, { "Icon/gem", "ダイヤ ×" .. fmt(res.gems) })
						end
						P.reward("コードを使いました！", items, "限定キャラが仲間になりました！編成で使えます")
					else
						ctx.toast(res.msg .. " を受け取った！", "Icon/gift")
						ctx.banner("コードを使いました！", res.msg, UI.C.gold)
					end
				end
			end)
			-- 使ったコードの一覧は出さない（ほかの人に見られてもコードが広まらないように）
			return
		end
		if evTab == "daily" then
			local n = d.daily.n % 7
			local ok = Daily.canClaim(d)
			UI.text({ Text = "デイリー報酬", TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 22), Parent = B })
			UI.text({ Text = "毎日ログインして受け取ろう。7日目は金のたまご！", TextSize = 11, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 24), Parent = B })
			local gap = 8
			local cw = math.floor((BW - gap * 6) / 7)
			for i, r in Daily.REWARDS do
				local got, cur = i - 1 < n, i - 1 == n and ok
				local c = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(cw, 120), Position = UDim2.fromOffset((i - 1) * (cw + gap), 46), Parent = B })
				UI.grad(c, if i == 7 then Color3.fromRGB(120, 90, 30) else UI.C.card, if i == 7 then Color3.fromRGB(70, 50, 20) else UI.C.card2)
				UI.corner(c, 8)
				UI.stroke(c, if cur then UI.C.gold elseif i == 7 then Color3.fromRGB(255, 200, 80) else UI.C.edge, if cur then 3 else 1, if cur then 0 else 0.4)
				UI.text({ Text = i .. "日目" .. (if got then " ○" else ""), TextSize = 12, TextColor3 = if got then UI.C.green else UI.C.text, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 4), Parent = c })
				local well = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 22), Parent = c })
				if r[3] == "egg" then
					artSprite("Misc/egg_gold", 48)(well)
				else
					artSprite("Icon/" .. r[1], 40)(well)
				end
				UI.text({ Text = r[2], TextSize = 10, TextWrapped = true, Size = UDim2.new(1, -4, 0, 30), Position = UDim2.fromOffset(2, 82), Parent = c })
				if got then
					c.BackgroundTransparency = 0.4
				end
			end
			UI.btn(B, { text = if ok then "受け取る（" .. (n + 1) .. "日目）" else "今日は受け取り済み（また明日）", kind = "green", ts = 17, dis = not ok, size = UDim2.fromOffset(320, 46), anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 182) }, function()
				local r = Daily.REWARDS[n + 1]
				local res = ctx.act("daily")
				if res and res.ok then
					P.reward((n + 1) .. "日目のログインボーナス", { { if r[3] == "egg" then "Misc/egg_gold" else "Icon/" .. r[1], r[2] } })
				end
			end)
		else
			UI.text({ Text = "毎日0時（日本時間）にリセットされます", TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 14), Parent = B })
			-- クエストが増えても枠からはみ出さないようにスクロールの中へ
			local QS = UI.scroll(B, UDim2.new(1, 0, 1, -18), UDim2.fromOffset(0, 18))
			QS.ScrollBarThickness = 4
			for i, x in Daily.QUESTS do
				local k, t, need, rk, v, ic = table.unpack(x)
				local cur = math.min(need, q[k] or 0)
				local done, got = cur >= need, q.got[k]
				local row = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 2 + (i - 1) * 64), Parent = QS })
				UI.grad(row, UI.C.card, UI.C.card2, 0)
				UI.corner(row, 9)
				UI.stroke(row, if done and not got then UI.C.gold else UI.C.edge, if done and not got then 2 else 1, if done and not got then 0 else 0.55)
				local well = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.4, Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(8, 7), Parent = row })
				UI.corner(well, 8)
				artSprite(if string.find(ic, "/") then ic else "Icon/" .. ic, 34)(well)
				UI.text({ Text = t, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -320, 0, 18), Position = UDim2.fromOffset(64, 8), Parent = row })
				local bg, fill = UI.bar(row, { Size = UDim2.new(1, -330, 0, 12), Position = UDim2.fromOffset(64, 32) }, UI.C.green)
				fill.Size = UDim2.fromScale(cur / need, 1)
				UI.text({ Text = cur .. " / " .. need, TextSize = 10, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = bg })
				UI.price(row, rk, v, 14, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -150, 0.5, 0) })
				UI.btn(row, { text = if got then "受け取り済み" else "受け取る", kind = if got then "sub" else "green", dis = got or not done, ts = 13, size = UDim2.fromOffset(124, 36), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -10, 0.5, 0) }, function()
					local res = ctx.act("quest", k)
					if res and res.ok then
						P.reward("クエスト達成！", { { if rk == "coin" then "Icon/coin" else "Icon/gem", if rk == "coin" then fmt(v) .. " コイン" else "ダイヤ ×" .. v } })
					end
				end)
			end
		end
	end)
end

function P.tick()
	for _, r in eggRows do
		if r.btn.Parent then
			local left = eggLeft(r.e)
			if left == nil then
				local p = r.e.p or 0
				r.st.Text = if p > 0 then "途中まで温めた（あと " .. UI.fmtTime(math.max(0, Eggs.time(ctx.prof(), r.e.r) - p)) .. "）" else "ドラッグで孵化器へ"
				r.btn.Text = if r.free then "温める" else "待機中"
				r.btn.BackgroundColor3 = if r.free then Color3.fromRGB(230, 140, 60) else UI.C.panel
			elseif left <= 0 then
				r.st.Text = "孵せるよ！"
				r.btn.Text = "孵す"
				r.btn.BackgroundColor3 = UI.C.green
			else
				r.st.Text = "あと " .. UI.fmtTime(left)
				r.btn.Text = if tutFree() then "無料で孵す" else "ダイヤ" .. math.max(1, math.ceil(left / 600)) .. "で孵す"
				r.btn.BackgroundColor3 = Color3.fromRGB(60, 120, 200)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- ダンジョン入口：左に行き先と公開ルーム、右に大きなボス・難易度・人数（ステージはなし：WAVE 1 からのエンドレス）
local RS = { d = 1, diff = "Normal", max = 6 }
local gateTab = "dun" -- ダンジョン入口の左のタブ（行き先／公開ルーム）
-- ダンジョンの属性に有利な属性の札を先頭に足す（例：火のダンジョン →「有利：水属性」）
local function advChip(el: string, chips)
	local out = table.clone(chips)
	for k, v in G.BEAT do
		if v == el then
			table.insert(out, 1, { "有利：" .. G.EL[k].n .. "属性", hex(G.EL[k].c) })
			break
		end
	end
	return out
end

function P.gate()
	open("gate", "ダンジョン入口", 740, 340, function(body)
		local L, R = mdL(body, 290)
		-- 左はタブで切りかえ：「行き先」と「公開ルーム」（どちらも高さいっぱい使う）
		local rv = ctx.rooms()
		local open_ = {}
		for _, r in (rv and rv.list) or {} do
			if r.st == "wait" and r.n < r.max and not r.raid and not r.sk then
				table.insert(open_, r)
			end
		end
		UI.tabs(L, { { "dun", "行き先" }, { "pub", "公開ルーム（" .. #open_ .. "）" } }, gateTab, function(k)
			gateTab = k
			P.refresh()
		end)
		local sf = UI.scroll(L, UDim2.new(1, 0, 1, -32), UDim2.fromOffset(0, 32))
		UI.vlist(sf, 6)
		if gateTab == "pub" then
			if #open_ == 0 then
				UI.text({ Text = "いまは誰もルームを作っていません。\n右の「ルームを作成」で部屋を作ると、ここに出ます。", TextSize = 12, TextColor3 = UI.C.mute, TextWrapped = true, Size = UDim2.new(1, -8, 0, 40), Parent = sf })
			end
			for i, r in open_ do
				local dn = Dungeons[r.d]
				local ec = hex(G.EL[dn.el].c)
				local row = Instance.new("TextButton")
				row.Text = ""
				row.AutoButtonColor = true
				row.BorderSizePixel = 0
				row.BackgroundColor3 = Color3.new(1, 1, 1)
				row.Size = UDim2.new(1, -4, 0, 52)
				row.LayoutOrder = i
				row.Parent = sf
				UI.grad(row, ec:Lerp(UI.C.card2, 0.75), UI.C.card2, 0)
				UI.corner(row, 9)
				UI.stroke(row, UI.C.edge, 1, 0.55)
				local th = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.4, Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(5, 5), Parent = row })
				UI.corner(th, 7)
				artSprite("Mon/" .. dn.boss, 40)(th)
				UI.text({ Text = r.host .. "の部屋", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -130, 0, 18), Position = UDim2.fromOffset(54, 7), Parent = row })
				UI.text({ Text = dn.n .. "・" .. (if r.diff == "Hard" then "<font color=\"#ff8a6a\">ハード</font>" else "ノーマル"), RichText = true, TextSize = 10, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -130, 0, 14), Position = UDim2.fromOffset(54, 28), Parent = row })
				UI.text({ Text = r.n .. "/" .. r.max .. "人", TextSize = 12, TextColor3 = UI.C.gold, Size = UDim2.new(0, 40, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 0), Parent = row })
				local function join()
					local res = ctx.room("join", r.id)
					if res and res.ok then
						P.room()
					end
				end
				UI.btn(row, { text = "参加", kind = "green", ts = 13, size = UDim2.fromOffset(56, 30), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, join)
				row.Activated:Connect(join)
			end
		else
			-- 行き先：ボスの絵が大きいカードを3列に（すき間なく並べる）
			local d = ctx.prof()
			local cols = 3
			local ch = math.clamp(math.floor((BH - 32 - 8 - 6) / 2), 100, 140)
			sf:FindFirstChildOfClass("UIListLayout"):Destroy()
			UI.grid(sf, cols, ch, 6)
			for i, dn in Dungeons do
				local ec = hex(G.EL[dn.el].c)
				local on = RS.d == i
				local card = Instance.new("TextButton")
				card.Text = ""
				card.AutoButtonColor = false
				card.BorderSizePixel = 0
				card.BackgroundColor3 = Color3.new(1, 1, 1)
				card.LayoutOrder = i
				card.ClipsDescendants = true
				card.Parent = sf
				card.BackgroundColor3 = UI.C.card2
				-- 背景：そのダンジョンの地面を薄暗く。下は文字が読めるように黒くぼかす
				local bg = Sprite.new("DunBg/" .. dn.id)
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = if on then Color3.fromRGB(150, 150, 150) else Color3.fromRGB(105, 105, 115)
				bg.Parent = card
				UI.corner(bg, 9)
				local sh = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = card })
				UI.corner(sh, 9)
				local sg = Instance.new("UIGradient")
				sg.Rotation = 90
				sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
				sg.Parent = sh
				UI.corner(card, 9)
				UI.stroke(card, if on then UI.C.on else UI.C.edge, if on then 2.5 else 1, if on then 0 else 0.55)
				local art = artSprite("Mon/" .. dn.boss, ch - 44)(card)
				art.AnchorPoint = Vector2.new(0.5, 0)
				art.Position = UDim2.new(0.5, 0, 0, 4)
				UI.text({ Text = dn.n, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -8, 0, 16), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Parent = card })
				local best = math.max((d.best or {})[dn.id .. "Normal"] or 0, (d.best or {})[dn.id .. "Hard"] or 0)
				UI.text({ Text = "<font color=\"" .. G.EL[dn.el].c .. "\">" .. G.EL[dn.el].n .. "属性</font>" .. (if best > 0 then "　最高 W" .. best else ""), RichText = true, TextSize = 10, TextColor3 = UI.C.lav, Size = UDim2.new(1, -8, 0, 14), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Parent = card })
				if dn.xm then
					UI.badge(card, "期間限定", Color3.fromRGB(200, 40, 60))
				end
				-- おすすめ戦闘力（敵の強さの基準）。自分の戦闘力が届いていれば緑、足りなければ赤
				local rec = F.DBASE[dn.id] or 100
				local myPow = F.power(d)
				local rt = UI.text({ Text = "おすすめ " .. UI.fmt(rec), TextSize = 10, TextColor3 = if myPow >= rec then Color3.fromRGB(120, 240, 140) else Color3.fromRGB(255, 120, 110), BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(10, 8, 20), AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(84, 16), Position = UDim2.new(1, -4, 0, 4), ZIndex = 3, Parent = card })
				UI.corner(rt, 6)
				card.Activated:Connect(function()
					RS.d = i
					P.refresh()
				end)
			end
		end
		-- 右
		local dn = Dungeons[RS.d]
		local ec = hex(G.EL[dn.el].c)
		local sfR, nx = detail(R, {
			-- ボスは大きく、上をはみ出させて迫力を出す（出るときにズームイン）
			hero = function(h)
				h.ClipsDescendants = true
				local bg = Sprite.new("DunBg/" .. dn.id)
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = Color3.fromRGB(110, 110, 120)
				bg.Parent = h
				UI.corner(bg, 8)
				-- ボスの顔〜胸のアップ：絵の上から10〜60%（顔がまん中より少し上）が欄に入る大きさ
				local S = 170
				local img = artSprite("Mon/" .. dn.boss, S)(h)
				img.AnchorPoint = Vector2.new(0.5, 0.35)
				img.Position = UDim2.new(0.5, 0, 0.5, 0)
				img.Size = UDim2.fromOffset(S * 0.8, S * 0.8)
				game:GetService("TweenService"):Create(img, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(S, S) }):Play()
			end,
			heroH = 84,
			glow = ec,
			title = dn.n,
			chips = advChip(dn.el, if dn.xm then { { "クリスマス限定", Color3.fromRGB(200, 40, 60) }, { "ボスごとにガチャチケット×3", UI.C.dim }, { "プレゼントが降ってくる", UI.C.dim } } else { { G.EL[dn.el].n .. "属性", ec }, { "エンドレス・10WAVEごとにボス", UI.C.dim } }),
			cta = {
				{ text = "みんなで挑む（自動マッチ）", fn = function()
					local res = ctx.room("match", "dun", RS.d, RS.diff)
					if res and res.ok then
						P.room()
					end
				end },
				{ text = "ルームを作成（" .. RS.max .. "人まで）", kind = "sub", fn = function()
					local res = ctx.room("create", RS.d, RS.diff, 1, RS.max)
					if res and res.ok then
						P.room()
					end
				end },
			},
		})
		UI.lhd(sfR, "難易度", nil, nx())
		UI.seg(sfR, { { "Normal", "ノーマル" }, { "Hard", "ハード", "HP×2.5・レア×1.5" } }, RS.diff, function(k)
			RS.diff = k
			P.refresh()
		end, nil, nx())
		UI.lhd(sfR, "最大人数", nil, nx())
		UI.seg(sfR, { { 1, "1人" }, { 2, "2人" }, { 3, "3人" }, { 4, "4人" }, { 5, "5人" }, { 6, "6人" } }, RS.max, function(k)
			RS.max = k
			P.refresh()
		end, nil, nx())
		UI.text({ Text = "WAVE 1 から始まるエンドレス。10WAVEごとにボスが出て、だんだん強くなる。全員倒れたら終了。", TextSize = 11, TextWrapped = true, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = nx(), Parent = sfR })
	end)
end

-- レイドのボスの絵（幅 w。高さは絵に合わせる）。h をわたすと高さをそろえる（幅は w まで）
local function raidArt(parent: Instance, k: string, w: number, h: number?): ImageLabel
	local img = Sprite.new("Raid/" .. k)
	local _, iw, ih = Sprite.content("Raid/" .. k)
	iw, ih = math.max(iw or 1, 1), math.max(ih or 1, 1)
	if h then
		local ww = math.min(w, h * iw / ih)
		img.Size = UDim2.fromOffset(ww, ww * ih / iw)
	else
		img.Size = UDim2.fromOffset(w, w * ih / iw)
	end
	img.Parent = parent
	return img
end
-- 今日のレイドの記録（日付が変わっていたら回数・残りHPはリセット扱い）
local function raidRec(d)
	local r = d and d.raid
	local _, day = Raid.today(ctx.now())
	if type(r) ~= "table" then
		return { n = 0, bought = 0, hp = {}, first = {}, medals = 0, mat = {}, soul = {}, shop = { c = {} } }
	end
	local shop = r.shop
	if type(shop) ~= "table" or shop.m ~= string.sub(day, 1, 7) then
		shop = { c = {} }
	end
	if r.day ~= day then
		return { n = 0, bought = 0, hp = {}, first = r.first or {}, medals = r.medals or 0, mat = r.mat or {}, soul = r.soul or {}, shop = shop }
	end
	return { n = r.n or 0, bought = r.bought or 0, hp = r.hp or {}, first = r.first or {}, medals = r.medals or 0, mat = r.mat or {}, soul = r.soul or {}, shop = shop }
end
local function bestW(d): number
	local b = 0
	for _, v in (d and d.best) or {} do
		if typeof(v) == "number" and v > b then
			b = v
		end
	end
	return b
end

-- レイドの門：今日のボス・残り回数・報酬。「みんなで挑む」（自動で同じボスのルームに入る）／「ひとりで挑む」
local raidSel = nil
local raidDiff = "Normal"
function P.raid()
	open("raid", "レイドの門", 740, 340, function(body)
		local d = ctx.prof()
		local rr = raidRec(d)
		local list = Raid.todayList(ctx.now())
		if not raidSel or not table.find(list, raidSel) then
			raidSel = list[1]
		end
		local k = raidSel
		local B = Raid.B[k]
		local L, R = mdL(body, 300)
		-- 左：ボスを大きく（背景はレイドの戦場）
		local hero = UI.frame({ BackgroundColor3 = Color3.fromRGB(10, 8, 20), Size = UDim2.new(1, 0, 1, if #list > 1 then -86 else -30), ClipsDescendants = true, Parent = L })
		UI.corner(hero, 10)
		local bg = Sprite.new("RaidBg/bg")
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.fromRGB(120, 115, 140)
		bg.Parent = hero
		local hh = hero.AbsoluteSize.Y
		-- 絵の縦横の比がボスごとにちがうので、高さでそろえる（頭の位置が同じになる）
		-- 開いた直後は大きさがまだ決まっていない（0）ので、窓の高さから出す
		local H0 = if hh > 0 then hh else math.max(200, (BH or 340) - (if #list > 1 then 86 else 30))
		-- 大きめに出して、おなかから下は枠の外（上半身だけ見せる）
		hero.ClipsDescendants = true
		local art = raidArt(hero, k, math.max(320, math.min(720, H0 * 2.1)), H0 * 1.3)
		-- 頭（光の輪・角など）を枠の上にそろえる。おなかから下は枠の外
		art.AnchorPoint = Vector2.new(0.5, 0)
		art.Position = UDim2.new(0.5, 0, 0, 16)
		TweenService:Create(art, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 6) }):Play()
		UI.badge(hero, B.day .. "曜日のレイド", Color3.fromRGB(200, 40, 60), true)
		-- 土曜：今週の5体から選ぶ
		if #list > 1 then
			local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -30), Parent = L })
			UI.hlist(row, 6)
			for i, kk in list do
				local c = Instance.new("TextButton")
				c.Text = ""
				c.AutoButtonColor = true
				c.BorderSizePixel = 0
				c.BackgroundColor3 = if kk == k then UI.C.cardOn else UI.C.card2
				c.Size = UDim2.fromOffset(72, 52)
				c.LayoutOrder = i
				c.ClipsDescendants = true
				c.Parent = row
				UI.corner(c, 8)
				UI.stroke(c, if kk == k then UI.C.on else UI.C.edge, if kk == k then 2 else 1, 0.2)
				local a = raidArt(c, kk, 84)
				a.AnchorPoint = Vector2.new(0.5, 0)
				a.Position = UDim2.new(0.5, 0, 0, 2)
				c.Activated:Connect(function()
					raidSel = kk
					P.refresh()
				end)
			end
		end
		-- 曜日の予定
		local wk = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = L })
		UI.hlist(wk, 4)
		local wd = Raid.today(ctx.now())
		for i, kk in Raid.DAYS do
			-- 7つが1行に入るように「曜日：属性」だけ（ボスの名前は上に出ている）
			local e = Raid.B[kk].el
			UI.chip(wk, Raid.B[kk].day .. "：" .. (if e then G.EL[e].n else "コイン"), if i == wd then UI.C.on else UI.C.dim, i)
		end
		UI.chip(wk, "土：えらべる", if wd == 7 then UI.C.on else UI.C.dim, 7)
		-- 右：くわしく
		local weak = Raid.weak(k, G.BEAT)
		local left = Raid.left(rr)
		local DF = Raid.DIFF[raidDiff]
		local lock = Raid.unlocked(rr, raidDiff, bestW(d))
		local hp = if DF.reset then 1 else rr.hp[Raid.key(k, raidDiff)] or 1
		local chips = {}
		if B.el then
			table.insert(chips, { G.EL[B.el].n .. "属性", hex(G.EL[B.el].c) })
		end
		table.insert(chips, { if weak then "弱点：" .. G.EL[weak].n .. "属性" else "弱点なし", if weak then hex(G.EL[weak].c) else UI.C.dim })
		if B.coin then
			table.insert(chips, { "コイン×" .. B.coin, UI.C.gold })
		end
		local function go(solo: boolean)
			local res = ctx.room("raid", k, solo, raidDiff)
			if res and res.ok then
				P.room()
			end
		end
		local sfR, nx = detail(R, {
			title = B.n,
			chips = chips,
			kv = {
				{ "今日の挑戦", "のこり " .. left .. " 回", if left > 0 then UI.C.text else UI.C.red },
				{ "ボスの残りHP（今日）", if DF.reset then "毎回満タン" else string.format("%.1f%%", hp * 100), if hp < 1 then UI.C.gold else UI.C.text },
				{ "レイドメダル", fmt(rr.medals or 0) },
				{ B.mat, fmt(rr.mat[k] or 0) .. " 個" },
				{ "ボスの魂", fmt((rr.soul or {})[k] or 0) .. " 個", if ((rr.soul or {})[k] or 0) > 0 then UI.C.gold else UI.C.text },
			},
			cta = if left <= 0
				then {
					{ text = "挑戦回数を1回ふやす", price = { "gem", Raid.BUY.gems }, dis = (rr.bought or 0) >= Raid.BUY.max or (d.gems or 0) < Raid.BUY.gems, fn = function()
						ctx.confirm("挑戦回数をふやしますか？", "今日のレイドに1回多く挑めます（1日" .. Raid.BUY.max .. "回まで・のこり" .. (Raid.BUY.max - (rr.bought or 0)) .. "回）", "ふやす", function()
							ctx.act("raidBuy")
						end, { price = { "gem", Raid.BUY.gems } })
					end },
					{ text = "メダル交換所", kind = "sub", fn = function()
						P.raidShop()
					end },
				}
				else {
					{ text = if lock then DF.n .. "：" .. lock else "みんなで挑む（自動マッチ）", kind = "red", dis = lock ~= nil, fn = function()
						go(false)
					end },
					{ text = "ひとりで挑む", kind = "sub", dis = lock ~= nil, fn = function()
						go(true)
					end },
				},
		})
		-- 難易度
		local segList = {}
		for _, dk in Raid.DORDER do
			local D = Raid.DIFF[dk]
			table.insert(segList, { dk, D.n, if Raid.unlocked(rr, dk, bestW(d)) then "未解放" elseif dk == "Normal" then "報酬×1" else "報酬×" .. D.rew })
		end
		local sg = UI.seg(sfR, segList, raidDiff, function(v)
			raidDiff = v
			P.refresh()
		end, 3)
		sg.LayoutOrder = -1
		if raidDiff ~= "Normal" then
			UI.text({ Text = DF.n .. "：HP×" .. DF.hp .. "・攻撃×" .. DF.dm .. (if DF.reset then "・毎回HP満タン" else "") .. (if DF.egg == "red" then "・たまごは赤以上" else ""), TextSize = 10, TextColor3 = hex(DF.col), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = nx(), Parent = sfR })
		end
		-- メダル交換所：右の欄の下だと、ボタンの上で切れて見えるので、ボスの絵の右上に置く
		local shopB = UI.btn(hero, { text = "メダル交換所（" .. fmt(rr.medals or 0) .. "）", kind = "sub" }, function()
			P.raidShop()
		end)
		shopB.AnchorPoint = Vector2.new(1, 0)
		shopB.Position = UDim2.new(1, -8, 0, 8)
		shopB.Size = UDim2.fromOffset(170, 30)
		shopB.ZIndex = 5
		UI.lhd(sfR, "クリア報酬", nil, nx())
		local rwf = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nx(), Parent = sfR })
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.new(0.5, -3, 0, 24)
		gl.CellPadding = UDim2.fromOffset(6, 4)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = rwf
		local rw = DF.rew
		for i, x in { { "Icon/gem", "ダイヤ " .. fmt(math.floor(Raid.REW.gems * rw + 0.5)), UI.C.gem }, { "Icon/coin", "コイン " .. fmt(math.floor(Raid.REW.coins * rw * (B.coin or 1) + 0.5)), UI.C.gold }, { "Icon/medal_raid", "メダル " .. math.floor(Raid.REW.medals * rw + 0.5) .. "＋順位", UI.C.gold }, { "Misc/egg_" .. DF.egg, if DF.egg == "red" then "赤以上のたまご" else "金以上のたまご", UI.C.gold }, { "Icon/mat_" .. k, B.mat .. " " .. DF.mats[1] .. "〜" .. DF.mats[2], UI.C.text }, { "Icon/gem", "はじめて ダイヤ" .. fmt(DF.first) .. (if rr.first[Raid.key(k, raidDiff)] then "（済）" else ""), UI.C.gem } } do
			local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(12, 10, 26), BackgroundTransparency = 0.35, LayoutOrder = i, Parent = rwf })
			UI.corner(c, 12)
			local ic = Sprite.new(x[1])
			ic.Size = UDim2.fromOffset(20, 20)
			ic.Position = UDim2.fromOffset(4, 2)
			ic.ScaleType = Enum.ScaleType.Fit
			ic.Parent = c
			UI.text({ Text = x[2], TextSize = 10, TextColor3 = x[3], TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(28, 0), Parent = c })
		end
		UI.text({ Text = "制限時間3分。赤い範囲は1.5秒後に攻撃が来るのでよけよう。攻撃を当て続けるとブレイク（8秒・ダメージ2倍）。\n倒せなくても削った分の報酬がもらえて、ボスのHPはその日のうちは減ったまま。難易度ごとに、はじめてクリアするとダイヤ。\n報酬は1日" .. Raid.MAX .. "回まで（10%以上削ったら1回）。ダイヤで1日" .. Raid.BUY.max .. "回までふやせます。ハード・ヘルは難易度ごとにHPを覚えます（ヘルは毎回満タン）。\nクリアするとたまに「ボスの魂」（ノーマル5%・ハード8%・ヘル15%）。素材はメダル交換所でレイド限定の本と交換できます。", TextSize = 10, TextWrapped = true, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = nx(), Parent = sfR })
	end)
end

-- レイドメダル交換所：メダルで、たまご・チケット・ダイヤ・素材などと交換（月の上限つき）
-- 出撃先をえらぶ（街の右下の「出撃」ボタン）：ダンジョンかレイドか
function P.sortie()
	open("sortie", "出撃先をえらぶ", 760, 300, function(body)
		local list = Raid.todayList(ctx.now())
		local rk = list[1]
		local cards = {
			{ "ストーリー", "左から右へ進む物語のステージ。仲間と6人まで", function(card, ch)
				local bg = Sprite.new("DunBg/" .. Dungeons[1].id)
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = Color3.fromRGB(150, 160, 150)
				bg.Parent = card
				UI.corner(bg, 10)
				local ok, _, w, h = pcall(Sprite.content, "Icon/lumina_big")
				if ok and w and w > 0 then
					local img = Sprite.new("Icon/lumina_big")
					local k = (ch - 90) / h
					img.Size = UDim2.fromOffset(w * k, h * k)
					img.AnchorPoint = Vector2.new(0.5, 0)
					img.Position = UDim2.new(0.5, 0, 0, 8)
					img.Parent = card
				end
			end, function()
				P.story()
			end },
			{ "ダンジョン", "WAVEを進めてモンスター・装備・コインを集める", function(card, ch)
				-- 魔王城の床に、奥のボス（バハムート）と手前の雑魚たち
				local bg = Sprite.new("DunBg/DemonCitadel")
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = Color3.fromRGB(150, 145, 160)
				bg.Parent = card
				UI.corner(bg, 10)
				local function mon(id: string, x: number, y: number, sz: number, flip: boolean?)
					local m = Sprite.new("Mon/" .. id, flip)
					m.AnchorPoint = Vector2.new(0.5, 0.5)
					m.Size = UDim2.fromOffset(sz, sz)
					m.Position = UDim2.new(x, 0, 0, y)
					m.Parent = card
					return m
				end
				local bs = ch - 100
				mon("bahamut", 0.5, 8 + bs / 2, bs)
				mon("bat_Dark", 0.16, ch * 0.17, 60)
				mon("ghost_Dark", 0.85, ch * 0.2, 62, true)
				mon("imp_Dark", 0.18, ch * 0.6, 74)
				mon("cat_Dark", 0.83, ch * 0.62, 70, true)
				mon("slime_Dark", 0.5, ch * 0.69, 56)
			end, function()
				P.gate()
			end },
			{ "レイド", "今日のボス：" .. (if rk and Raid.B[rk] then Raid.B[rk].n else "なし"), function(card, ch)
				local bg = Sprite.new("RaidBg/bg")
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = Color3.fromRGB(130, 125, 150)
				bg.Parent = card
				UI.corner(bg, 10)
				if rk then
					local art = raidArt(card, rk, 260, (ch - 70) * 1.35)
					art.AnchorPoint = Vector2.new(0.5, 0)
					art.Position = UDim2.new(0.5, 0, 0, 4)
				end
			end, function()
				P.raid()
			end },
		}
		local bw = BW or body.AbsoluteSize.X
		local bh = BH or body.AbsoluteSize.Y
		local cw = math.floor((bw - 12 * (#cards - 1)) / #cards)
		for i, c in cards do
			local card = Instance.new("TextButton")
			card.Text = ""
			card.AutoButtonColor = false
			card.BorderSizePixel = 0
			card.BackgroundColor3 = UI.C.card2
			card.Name = "btn:" .. c[1] -- チュートリアルが指す名前
			card.ClipsDescendants = true
			card.Size = UDim2.fromOffset(cw, bh)
			card.Position = UDim2.fromOffset((i - 1) * (cw + 12), 0)
			card.Parent = body
			UI.corner(card, 10)
			c[3](card, bh)
			-- 下は文字が読めるように黒くぼかす
			local sh = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, 0, 86), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), ZIndex = 5, Parent = card })
			UI.corner(sh, 10)
			local sg = Instance.new("UIGradient")
			sg.Rotation = 90
			sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.25), NumberSequenceKeypoint.new(1, 0.1) })
			sg.Parent = sh
			local CC = ({ ["ダンジョン"] = { UI.C.gold, UI.C.gold }, ["レイド"] = { Color3.fromRGB(230, 170, 255), Color3.fromRGB(190, 120, 255) }, ["ストーリー"] = { Color3.fromRGB(150, 235, 140), Color3.fromRGB(110, 210, 100) } })[c[1]]
			UI.text({ Text = c[1], TextSize = 22, TextColor3 = CC[1], Size = UDim2.new(1, -16, 0, 26), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -30), ZIndex = 6, Parent = card })
			UI.text({ Text = c[2], TextSize = 11, TextColor3 = UI.C.lav, TextWrapped = true, Size = UDim2.new(1, -16, 0, 26), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), ZIndex = 6, Parent = card })
			UI.stroke(card, CC[2], 2, 0.2)
			card.MouseButton1Click:Connect(c[4])
		end
	end)
end

--------------------------------------------------------------------------------
-- ストーリー：ステージをえらぶ・会話・ストーリーの本・実績・★報酬

-- 会話：下に文の箱、左上に話す人の絵。タップで次へ、右上の「スキップ」で終わり
-- 会話：o＝{ ch, st, after }（ストーリーのステージ）なら、後ろにそのステージの景色を敷き、はじめに章とステージの名前、
-- 会話のあとに「目的」を出す。ルミナは左、モンスターは右に大きく。話している方を明るく、もう一方は暗く
-- 文は1文字ずつ出る（タップで全部→もう一度タップで次へ）
function P.talk(lines, onDone: (() -> ())?, o)
	local shade, close = ctx.overlay()
	P.talking = true -- チュートリアルが見る（会話のあいだはふきだしを出さない）
	shade.BackgroundTransparency = if o then 0 else 0.15
	local scr = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -800, 1, -800), ClipsDescendants = true, Parent = shade })
	local C = o and Story.CH[o.ch]
	local sd = C and C.st[o.st]
	if C then
		local bg = Sprite.new("StoryBg/" .. Dungeons[Story.dun(o.ch, o.st)].id) -- ストーリーの横スクロールの地面（台の無い道）
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.fromRGB(110, 115, 125)
		bg.ZIndex = 0
		bg.Parent = scr
	end
	-- まん中の列（横に広い画面でも、真ん中にまとめる）
	local col = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, -24, 1, 0), Parent = scr })
	local lim = Instance.new("UISizeConstraint")
	lim.MaxSize = Vector2.new(720, 9999)
	lim.Parent = col
	local box = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, 0, 0, 118), ZIndex = 3, Parent = col })
	UI.grad(box, UI.C.win, UI.C.win2)
	UI.corner(box, 12)
	UI.stroke(box, Color3.fromRGB(150, 230, 130), 3, 0)
	local who = UI.text({ Text = "", TextSize = 16, TextColor3 = UI.C.gold, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(30, 22, 58), Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(18, -15), ZIndex = 5, Parent = box })
	UI.pad(who, 12, 0)
	UI.corner(who, 8)
	UI.stroke(who, Color3.fromRGB(150, 230, 130), 2, 0)
	local txt = UI.text({ Text = "", TextSize = 19, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -40, 1, -42), Position = UDim2.fromOffset(20, 22), ZIndex = 4, Parent = box })
	local pg = UI.text({ Text = "", TextSize = 11, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(140, 16), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -6), ZIndex = 4, Parent = box })
	-- 左右の立ち絵
	local PH = 210
	local sideF = {}
	for k, ax in { L = 0, R = 1 } do
		sideF[k] = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(ax, 1), Position = UDim2.new(ax, if ax == 0 then 10 else -10, 1, -124), Size = UDim2.fromOffset(PH, PH), ZIndex = 2, Parent = col })
	end
	local cur = { L = nil, R = nil }
	local function portrait(side: string, key: string)
		if cur[side] == key then
			return
		end
		cur[side] = key
		for _, c in sideF[side]:GetChildren() do
			c:Destroy()
		end
		local mon = string.sub(key, 1, 4) == "Mon/"
		if mon then
			key = monHD(key, PH)
		end
		local ok, _, w, h = pcall(Sprite.content, key)
		if ok and w and w > 0 then
			local img = Sprite.new(key, mon) -- モンスターは左（ルミナの方）を向かせる
			local k = (if mon then PH * 0.85 else PH) / math.max(w, h)
			img.Size = UDim2.fromOffset(w * k, h * k)
			img.AnchorPoint = Vector2.new(0.5, 1)
			img.Position = UDim2.fromScale(0.5, 1)
			img.ZIndex = 2
			img.Parent = sideF[side]
			UI.pop(img)
		end
	end
	local i = 0
	local done = false
	local typing = false
	local phase = "talk"
	local title, goalF
	local function finish()
		if done then
			return
		end
		done = true
		close()
		P.talking = false
		if onDone then
			onDone()
		end
	end
	local function show()
		if typing then
			typing = false
			txt.MaxVisibleGraphemes = -1
			return
		end
		i += 1
		local ln = lines[i]
		if not ln then
			-- 会話のあと：ステージの目的
			if sd and sd.goal and not o.after and phase == "talk" then
				phase = "goal"
				box.Visible = false
				for _, f in sideF do
					f.Visible = false
				end
				goalF.Visible = true
				UI.pop(goalF)
				return
			end
			finish()
			return
		end
		local side = if ln[1] == "lumina" then "L" else "R"
		portrait(side, if ln[1] == "lumina" then "Icon/lumina_big" else ln[1])
		for k, f in sideF do
			for _, c in f:GetChildren() do
				if c:IsA("ImageLabel") then
					c.ImageColor3 = if k == side then Color3.new(1, 1, 1) else Color3.fromRGB(95, 95, 110)
				end
			end
		end
		who.Text = ln[2]
		who.AnchorPoint = Vector2.new(if side == "L" then 0 else 1, 0)
		who.Position = if side == "L" then UDim2.fromOffset(18, -15) else UDim2.new(1, -18, 0, -15)
		txt.Text = ln[3]
		pg.Text = i .. " / " .. #lines .. "　タップで次へ"
		-- 1文字ずつ
		typing = true
		txt.MaxVisibleGraphemes = 0
		local n = utf8.len(ln[3]) or #ln[3]
		local my = i
		task.spawn(function()
			for c = 1, n do
				if not typing or i ~= my or done then
					return
				end
				txt.MaxVisibleGraphemes = c
				task.wait(0.035)
			end
			if i == my then
				typing = false
				txt.MaxVisibleGraphemes = -1
			end
		end)
	end
	local function onTap()
		if phase == "title" then
			phase = "talk"
			title.Visible = false
			box.Visible = true
			show()
		elseif phase == "goal" then
			finish()
		else
			show()
		end
	end
	-- 目的のカード（会話のあと）
	goalF = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 14, 40), BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 120), Visible = false, ZIndex = 6, Parent = col })
	UI.corner(goalF, 12)
	UI.stroke(goalF, UI.C.gold, 2, 0.1)
	UI.text({ Text = "目的", TextSize = 16, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 16), ZIndex = 7, Parent = goalF })
	UI.text({ Text = (sd and sd.goal) or "", TextSize = 22, TextWrapped = true, Size = UDim2.new(1, -30, 0, 50), Position = UDim2.fromOffset(15, 42), ZIndex = 7, Parent = goalF })
	UI.text({ Text = "タップで出発", TextSize = 11, TextColor3 = UI.C.mute, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(200, 14), Position = UDim2.new(0.5, 0, 1, -6), ZIndex = 7, Parent = goalF })
	-- 画面のどこをタップしても次へ（スキップのボタンだけは上に）
	local tap = Instance.new("TextButton")
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 9
	tap.Parent = scr
	tap.Activated:Connect(onTap)
	UI.btn(scr, { text = "スキップ", kind = "sub", ts = 13, size = UDim2.fromOffset(110, 34), anchor = Vector2.new(1, 0), pos = UDim2.new(1, -16, 0, 16) }, finish).ZIndex = 12
	-- はじめに章とステージの名前（ボスのあとの会話は出さない）
	if C and not o.after then
		phase = "title"
		box.Visible = false
		title = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, 0, 0, 110), ZIndex = 6, Parent = col })
		UI.text({ Text = C.n, TextSize = 18, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 24), ZIndex = 7, Parent = title })
		local tt = UI.text({ Text = Story.key(o.ch, o.st) .. "　" .. sd.n, TextSize = 36, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 30), ZIndex = 7, Parent = title })
		UI.pop(tt)
		task.delay(1.8, function()
			if phase == "title" and not done then
				onTap()
			end
		end)
	else
		show()
	end
end

local function storyGo(ch: number, st: number, max: number?)
	-- max が nil なら自動マッチ（同じステージの待っているルームに入る。なければ6人のルームを作る）
	local res = if max then ctx.room("story", ch, st, max) else ctx.room("match", "story", ch, st)
	if not (res and res.ok) then
		return
	end
	P.room() -- ダンジョンと同じルームの画面（ひとりでも）
end

function P.story(ch: number?, st: number?)
	-- ch・st をわたすと、そのステージをえらんだ状態で開く（街のストーリークエストの札から）
	if ch and st then
		SS.ch, SS.st, SS.tab = ch, st, "st"
	elseif not SS.picked and ctx.prof() then
		-- はじめて開くときは、次に遊ぶステージの章
		local c, i = Story.next(storyOf(ctx.prof()))
		if c and i then
			SS.ch, SS.st = c, i
		end
	end
	SS.picked = true
	open("story", "ストーリー", 760, 340, function(body)
		local d = ctx.prof()
		local s = storyOf(d)
		local C = Story.CH[SS.ch]
		local L, R = mdL(body, 300)
		local rv = ctx.rooms()
		local pub = {}
		for _, r in (rv and rv.list) or {} do
			if r.sk and r.st == "wait" and r.n < r.max then
				table.insert(pub, r)
			end
		end
		UI.tabs(L, { { "st", C.n }, { "pub", "公開ルーム（" .. #pub .. "）" } }, SS.tab, function(k)
			SS.tab = k
			P.refresh()
		end)
		local sf = UI.scroll(L, UDim2.new(1, 0, 1, -32 - 44), UDim2.fromOffset(0, 32))
		UI.vlist(sf, 5)
		local function row(order: number, h: number): TextButton
			local b = Instance.new("TextButton")
			b.Text = ""
			b.AutoButtonColor = true
			b.BorderSizePixel = 0
			b.BackgroundColor3 = Color3.new(1, 1, 1)
			b.Size = UDim2.new(1, -4, 0, h)
			b.LayoutOrder = order
			b.Parent = sf
			UI.corner(b, 8)
			return b
		end
		if SS.tab == "pub" then
			if #pub == 0 then
				UI.text({ Text = "いまはストーリーのルームがありません。\n人数を2人以上にして出発すると、ここに出ます。", TextSize = 12, TextColor3 = UI.C.mute, TextWrapped = true, Size = UDim2.new(1, -8, 0, 40), Parent = sf })
			end
			for i, r in pub do
				local b = row(i, 46)
				UI.grad(b, UI.C.card, UI.C.card2)
				UI.stroke(b, UI.C.edge, 1, 0.55)
				local sch, sst = string.match(r.sk, "^(%d+)%-(%d+)$")
				local sd = Story.CH[tonumber(sch) or 1].st[tonumber(sst) or 1]
				UI.text({ Text = r.host .. "の部屋　" .. r.sk .. " " .. (if sd then sd.n else ""), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(10, 0), Parent = b })
				UI.text({ Text = r.n .. "/" .. r.max .. "人", TextSize = 12, TextColor3 = UI.C.gold, Size = UDim2.fromOffset(44, 46), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -70, 0, 0), Parent = b })
				local function join()
					local res = ctx.room("join", r.id)
					if res and res.ok then
						P.room()
					end
				end
				UI.btn(b, { text = "参加", kind = "green", ts = 13, size = UDim2.fromOffset(56, 30), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, join)
				b.Activated:Connect(join)
			end
		else
			-- 章の切りかえ（＜ 第N章 ＞）。まだ開いていない章も中身（？？？）は見られる
			do
				local nav = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 30), LayoutOrder = 0, Parent = sf })
				local function go(dc: number)
					local nc = SS.ch + dc
					if Story.CH[nc] then
						SS.ch, SS.st = nc, 1
						P.refresh()
					end
				end
				UI.btn(nav, { text = "＜", kind = if Story.CH[SS.ch - 1] then "sub" else "gray", dis = not Story.CH[SS.ch - 1], ts = 14, size = UDim2.fromOffset(36, 28), pos = UDim2.fromOffset(0, 1) }, function()
					go(-1)
				end)
				UI.text({ Text = "第" .. SS.ch .. "章 / 全" .. #Story.CH .. "章　<font color=\"#ffd84a\">★" .. Story.stars(s, SS.ch) .. "/" .. #C.st * 3 .. "</font>", RichText = true, TextSize = 13, Size = UDim2.new(1, -84, 1, 0), Position = UDim2.fromOffset(42, 0), Parent = nav })
				UI.btn(nav, { text = "＞", kind = if Story.CH[SS.ch + 1] then "sub" else "gray", dis = not Story.CH[SS.ch + 1], ts = 14, size = UDim2.fromOffset(36, 28), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 1) }, function()
					go(1)
				end)
			end
			for i, sd in C.st do
				local k = Story.key(SS.ch, i)
				local open_ = Story.open(s, SS.ch, i)
				local on = SS.st == i
				local b = row(i, 40)
				UI.grad(b, if on then UI.C.cardOn else UI.C.card, UI.C.card2)
				UI.stroke(b, if on then UI.C.on else UI.C.edge, if on then 2 else 1, if on then 0 else 0.55)
				local last = sd.scr[#sd.scr].boss
				UI.text({ Text = k, TextSize = 15, TextColor3 = if last then UI.C.red else UI.C.gold, Size = UDim2.fromOffset(44, 40), Position = UDim2.fromOffset(4, 0), Parent = b })
				UI.text({ Text = if open_ then sd.n .. (if last then "（ボス）" else "") else "？？？", TextSize = 13, TextColor3 = if open_ then UI.C.text else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(50, 0), Parent = b })
				UI.text({ Text = if open_ then starText(s.st[k] or 0) else "ロック", RichText = true, TextSize = 15, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Parent = b })
				b.Activated:Connect(function()
					SS.st = i
					P.refresh()
				end)
			end
		end
		-- 左の下：★報酬・実績・ストーリーの本
		local bar = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 38), Parent = L })
		UI.hlist(bar, 6)
		local total = Story.stars(s, SS.ch)
		local got = s.chest[tostring(SS.ch)] or 0
		local nextC = C.chest[got + 1]
		UI.btn(bar, { text = "★報酬 " .. total .. "/" .. #C.st * 3, kind = if nextC and total >= nextC.need then "gold" else "sub", ts = 11, size = UDim2.fromOffset(88, 36), order = 1 }, function()
			P.storyChest()
		end)
		local achN = 0
		for _, a in Story.ACH do
			if not s.ach[a.id] and Story.done(s, a) then
				achN += 1
			end
		end
		UI.btn(bar, { text = "実績" .. (if achN > 0 then "（" .. achN .. "）" else ""), kind = if achN > 0 then "gold" else "sub", ts = 11, size = UDim2.fromOffset(58, 36), order = 2 }, function()
			P.event("story")
		end)
		UI.btn(bar, { text = "本・称号", kind = "sub", ts = 11, size = UDim2.fromOffset(66, 36), order = 3 }, function()
			P.storyMenu()
		end)
		-- 記憶のかけら：集めた数と、回想をもう一度
		local memN = 0
		for _ in (d and d.mem) or {} do
			memN += 1
		end
		UI.btn(bar, { text = "かけら " .. memN .. "/7", kind = "sub", ts = 11, size = UDim2.fromOffset(70, 36), order = 4 }, function()
			P.memories()
		end)
		-- 右：えらんだステージ
		local sd = C.st[SS.st]
		local k = Story.key(SS.ch, SS.st)
		local open_ = Story.open(s, SS.ch, SS.st)
		local dn = Dungeons[Story.dun(SS.ch, SS.st)]
		local sc = sd.scr
		local big = nil
		local both = false
		for _, x in sc do
			if x.boss then
				big = sd.boss or dn.boss
			elseif x.el and not big then
				big = x.el[1]
			end
			both = both or x.both == true
		end
		local chips = { { "画面 " .. #sc, UI.C.dim } }
		if sc[#sc].boss then
			table.insert(chips, { "章のボス", UI.C.red })
		elseif big then
			table.insert(chips, { "中ボス", Color3.fromRGB(230, 130, 40) })
		end
		if both then
			table.insert(chips, { "はさみうち", UI.C.dim })
		end
		local best = s.st[k] or 0
		local rwT = MQ.rwText(sd.rw)
		local sfR, nx = detail(R, {
			hero = function(h)
				h.ClipsDescendants = true
				local bg = Sprite.new("DunBg/" .. dn.id)
				bg.Size = UDim2.fromScale(1, 1)
				bg.ScaleType = Enum.ScaleType.Crop
				bg.ImageColor3 = Color3.fromRGB(120, 120, 130)
				bg.Parent = h
				UI.corner(bg, 8)
				local art = artSprite("Mon/" .. (big or dn.mi[(SS.st - 1) % 4 + 1]), if big then 120 else 80)(h)
				art.AnchorPoint = Vector2.new(0.5, 0.5)
				art.Position = UDim2.fromScale(0.5, if big then 0.62 else 0.55)
			end,
			heroH = 64,
			glow = hex(G.EL[dn.el].c),
			title = k .. "　" .. (if open_ then sd.n else "？？？") .. "　" .. starText(best),
			chips = chips,
			-- 自動マッチ（同じステージの待っているルームに入る）か、人数を決めてルームを作る。どちらも先に会話
			cta = (function()
				local function go(mx: number?)
					if not open_ then
						return
					end
					local ch, st = SS.ch, SS.st
					ctx.close()
					P.talk(sd.talk, function()
						if not s.read[k] then
							ctx.act("story", "read", k)
						end
						storyGo(ch, st, mx)
					end, { ch = ch, st = st })
				end
				if not open_ then
					return { { text = "前のステージをクリアすると開きます", dis = true, fn = function() end } }
				end
				return {
					{ text = "みんなで挑む（自動マッチ）", fn = function()
						go(nil)
					end },
					{ text = "ルームを作成（" .. SS.max .. "人まで）", kind = "sub", fn = function()
						go(SS.max)
					end },
				}
			end)(),
		})
		-- 最大人数はすぐ見える位置に（ダンジョンと同じ）
		UI.lhd(sfR, "最大人数", nil, nx())
		UI.seg(sfR, { { 1, "1人" }, { 2, "2人" }, { 3, "3人" }, { 4, "4人" }, { 5, "5人" }, { 6, "6人" } }, SS.max, function(v)
			SS.max = v
			P.refresh()
		end, nil, nx())
		UI.text({ Text = "★1 クリア　★2 だれも倒れない　★3 " .. UI.fmtTime(sd.time) .. " 以内\n" .. "初回クリア報酬：" .. rwT .. (if best > 0 then "（受け取り済み）" else ""), TextSize = 11, TextWrapped = true, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = nx(), Parent = sfR })
	end)
end

-- 街の右上「ストーリー」：ストーリーの本（一度見たお話を読みかえす）と称号（つける・はずす）
local smTab = "book"
-- 記憶のかけら：章ボスをクリアすると1つずつもどる。集めたものは回想をもう一度見られる
function P.memories()
	local Memory = require(ReplicatedStorage:WaitForChild("Shared").Config.Memory)
	open("memory", "記憶のかけら", 560, 340, function(body)
		local d = ctx.prof()
		local got = (d and d.mem) or {}
		local n = 0
		for _ in got do
			n += 1
		end
		UI.text({ Text = "集めたかけら　<font color=\"#aee6ff\">" .. n .. " / " .. Memory.N .. "</font>　（ストーリーの各章のボスをクリアすると1つもどる）", RichText = true, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -110, 0, 28), Parent = body })
		UI.btn(body, { text = "ステージへ", kind = "green", ts = 12, size = UDim2.fromOffset(100, 28), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0) }, function()
			P.story()
		end)
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -34), UDim2.fromOffset(0, 34))
		UI.vlist(sf, 5)
		for i, M in Memory.LIST do
			local has = got["c" .. i] == true
			local r = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -4, 0, 44), LayoutOrder = i, Parent = sf })
			UI.grad(r, if has then UI.C.cardOn else UI.C.card, UI.C.card2)
			UI.corner(r, 8)
			UI.stroke(r, if has then Color3.fromRGB(140, 210, 255) else UI.C.edge, 1, if has then 0.2 else 0.55)
			local ic = Sprite.new("Prologue/shard")
			ic.Size = UDim2.fromOffset(32, 32)
			ic.Position = UDim2.fromOffset(8, 6)
			ic.ImageTransparency = if has then 0 else 0.75
			ic.Parent = r
			local rw = M.rw or {}
			local rt = {}
			if rw.mon and Monsters[rw.mon] then
				table.insert(rt, Monsters[rw.mon].n)
			end
			if rw.book then
				table.insert(rt, "魔導書")
			end
			if rw.gem then
				table.insert(rt, "ダイヤ" .. rw.gem)
			end
			local open_ = Story.CH[i] ~= nil
			local title = if has then "<font color=\"#aee6ff\">" .. i .. ".</font> " .. M.t else i .. ". ？？？"
			local sub = if has then "もどったもの：" .. table.concat(rt, "・") elseif open_ then "第" .. i .. "章のボスをクリアでもどる" else "第" .. i .. "章（準備中）"
			UI.text({ Text = title .. "\n<font size=\"11\" color=\"#a99cc8\">" .. sub .. "</font>", RichText = true, TextSize = 14, TextColor3 = if has then UI.C.text else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(48, 0), Parent = r })
			if has then
				UI.btn(r, { text = "回想を見る", kind = "sub", ts = 12, size = UDim2.fromOffset(100, 32), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, function()
					ctx.close()
					require(script.Parent.Prologue).memory(i)
				end)
			end
		end
	end)
end

function P.storyMenu(tab: string?)
	smTab = tab or smTab
	open("smenu", "ストーリー", 640, 340, function(body)
		local d = ctx.prof()
		local s = storyOf(d)
		UI.tabs(body, { { "book", "ストーリーの本" }, { "title", "称号" } }, smTab, function(k)
			smTab = k
			P.refresh()
		end)
		UI.btn(body, { text = "ステージへ", kind = "green", ts = 12, size = UDim2.fromOffset(100, 28), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0) }, function()
			P.story()
		end)
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -36), UDim2.fromOffset(0, 36))
		UI.vlist(sf, 5)
		local n = 0
		local function row(h: number): Frame
			n += 1
			local r = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -4, 0, h), LayoutOrder = n, Parent = sf })
			UI.grad(r, UI.C.card, UI.C.card2)
			UI.corner(r, 8)
			UI.stroke(r, UI.C.edge, 1, 0.55)
			return r
		end
		if smTab == "title" then
			local cur = Story.title(d and d.title)
			local r0 = row(40)
			UI.text({ Text = "いまの称号：" .. (if cur then "<font color=\"#ffd84a\">《" .. cur .. "》</font>" else "なし"), RichText = true, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(10, 0), Parent = r0 })
			if cur then
				UI.btn(r0, { text = "はずす", kind = "sub", ts = 12, size = UDim2.fromOffset(90, 30), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, function()
					ctx.act("story", "title", "")
				end)
			end
			local any = false
			for _, a in Story.ACH do
				if s.ach[a.id] then
					any = true
					local r = row(40)
					local on = d and d.title == a.id
					UI.text({ Text = "《" .. a.title .. "》　<font size=\"11\" color=\"#a99cc8\">" .. a.n .. "</font>", RichText = true, TextSize = 14, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(10, 0), Parent = r })
					UI.btn(r, { text = if on then "つけている" else "つける", kind = if on then "sub" else "green", dis = on, ts = 12, size = UDim2.fromOffset(100, 30), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, function()
						if not on then
							ctx.act("story", "title", a.id)
						end
					end)
				end
			end
			if not any then
				UI.text({ Text = "称号はまだありません。イベントの「実績」で受け取ると、ここでつけられます。", TextSize = 12, TextColor3 = UI.C.mute, TextWrapped = true, Size = UDim2.new(1, -8, 0, 40), LayoutOrder = 999, Parent = sf })
			end
			return
		end
		for ci, C in Story.CH do
			n += 1
			UI.text({ Text = C.n, TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = n, Parent = sf })
			for si, sd in C.st do
				for _, part in { "", "a" } do
					local lines = if part == "a" then sd.after else sd.talk
					if not lines then
						continue
					end
					local k = Story.key(ci, si) .. part
					local rd = s.read[k] == true
					local r = row(38)
					UI.text({ Text = Story.key(ci, si) .. "　" .. (if rd then sd.n .. (if part == "a" then "（そのあと）" else "") else "まだ読んでいません"), TextSize = 13, TextColor3 = if rd then UI.C.text else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -110, 1, 0), Position = UDim2.fromOffset(10, 0), Parent = r })
					if rd then
						UI.btn(r, { text = "読む", kind = "green", ts = 13, size = UDim2.fromOffset(80, 30), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }, function()
							P.talk(lines, nil, { ch = ci, st = si, after = part == "a" })
						end)
					end
				end
			end
		end
	end)
end

-- 実績のリスト（イベントの「実績」タブ）。受け取るとダイヤと称号（称号は街の右上「ストーリー」でつける）
achList = function(B: Frame)
	local d = ctx.prof()
	local s = storyOf(d)
	-- 受け取れるものが2つ以上なら、上に「まとめて受け取る」
	local ready, rg, rt = 0, 0, 0
	for _, a in Story.ACH do
		if not s.ach[a.id] and Story.done(s, a) then
			ready += 1
			rg += a.gem or 0
			rt += a.tix or 0
		end
	end
	local sum = Story.achRw({ gem = rg, tix = rt })
	local top = 0
	if ready >= 2 then
		top = 40
		UI.btn(B, { text = "まとめて受け取る（" .. ready .. "件・" .. sum .. "）", kind = "gold", ts = 13, size = UDim2.new(1, -4, 0, 34), pos = UDim2.fromOffset(0, 0) }, function()
			local res = ctx.act("story", "achAll")
			if res and res.ok then
				ctx.banner("実績を" .. res.n .. "件受け取りました", Story.achRw({ gem = res.gem, tix = res.tix }) .. "・称号" .. res.n .. "個（街の右上「ストーリー」でつけられます）", UI.C.gold)
			end
		end)
	end
	local sf = UI.scroll(B, UDim2.new(1, 0, 1, -top), UDim2.fromOffset(0, top))
	UI.vlist(sf, 5)
	-- 受け取れるもの → まだ → 受け取り済み の順
	local list = {}
	for i, a in Story.ACH do
		local v, g = Story.prog(s, a)
		local got = s.ach[a.id] ~= nil
		local done = v >= g
		table.insert(list, { a = a, v = v, g = g, got = got, done = done, o = (if done and not got then 0 elseif not got then 100 else 200) + i })
	end
	table.sort(list, function(x, y)
		return x.o < y.o
	end)
	for i, x in list do
		local a = x.a
		local hot = x.done and not x.got
		local r = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -4, 0, 48), LayoutOrder = i, Parent = sf })
		UI.grad(r, if hot then UI.C.cardOn else UI.C.card, UI.C.card2)
		UI.corner(r, 8)
		UI.stroke(r, if hot then UI.C.gold else UI.C.edge, if hot then 2 else 1, if hot then 0 else 0.55)
		UI.text({ Text = a.n .. "　<font size=\"11\" color=\"#a99cc8\">" .. a.d .. "</font>", RichText = true, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -150, 0, 20), Position = UDim2.fromOffset(10, 4), Parent = r })
		local pv = if x.g > 1 and a.kind ~= "speed" then "（" .. math.min(x.v, x.g) .. "/" .. x.g .. "）" else ""
		UI.text({ Text = Story.achRw(a) .. "・称号《" .. a.title .. "》" .. pv, TextSize = 11, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -150, 0, 16), Position = UDim2.fromOffset(10, 26), Parent = r })
		local bo = { ts = 12, size = UDim2.fromOffset(120, 32), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -8, 0.5, 0) }
		if x.got then
			bo.text, bo.kind, bo.dis = "受け取り済み", "sub", true
		elseif x.done then
			bo.text, bo.kind = "受け取る", "gold"
		else
			bo.text, bo.kind, bo.dis = "未達成", "sub", true
		end
		UI.btn(r, bo, function()
			if bo.dis then
				return
			end
			local res = ctx.act("story", "ach", a.id)
			if res and res.ok then
				ctx.banner("実績「" .. a.n .. "」", res.msg .. "（街の右上「ストーリー」でつけられます）", UI.C.gold)
			end
		end)
	end
end
P.achReady = function(d): number
	local s = storyOf(d)
	local n = 0
	for _, a in Story.ACH do
		if not s.ach[a.id] and Story.done(s, a) then
			n += 1
		end
	end
	return n
end

-- 章の★報酬（★の合計で3段階）
function P.storyChest()
	open("schest", "★報酬（" .. Story.CH[SS.ch].n .. "）", 460, 230, function(body)
		local s = storyOf(ctx.prof())
		local C = Story.CH[SS.ch]
		local total = Story.stars(s, SS.ch)
		local got = s.chest[tostring(SS.ch)] or 0
		UI.text({ Text = "いまの★ " .. total .. " / " .. #C.st * 3, TextSize = 14, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 22), Parent = body })
		UI.btn(body, { text = "もどる", kind = "sub", ts = 12, size = UDim2.fromOffset(90, 24), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0) }, function()
			P.story()
		end)
		for i, c in C.chest do
			local r = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 28 + (i - 1) * 50), Parent = body })
			UI.grad(r, UI.C.card, UI.C.card2)
			UI.corner(r, 8)
			UI.stroke(r, UI.C.edge, 1, 0.55)
			UI.text({ Text = "★" .. c.need .. "　" .. MQ.rwText(c.rw), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(10, 0), Parent = r })
			local bo = { ts = 12, size = UDim2.fromOffset(110, 32), anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -6, 0.5, 0) }
			if i <= got then
				bo.text, bo.kind, bo.dis = "受け取り済み", "sub", true
			elseif i == got + 1 and total >= c.need then
				bo.text, bo.kind = "受け取る", "gold"
			else
				bo.text, bo.kind, bo.dis = "あと★" .. math.max(0, c.need - total), "sub", true
			end
			UI.btn(r, bo, function()
				if bo.dis then
					return
				end
				local res = ctx.act("story", "chest", SS.ch)
				if res and res.ok then
					ctx.banner("★報酬を受け取った！", res.msg, UI.C.gold)
				end
			end)
		end
	end)
end

function P.raidShop()
	open("raidShop", "レイドメダル交換所", 740, 340, function(body)
		local d = ctx.prof()
		local rr = raidRec(d)
		local L, R, lw = mdL(body, 280)
		local top = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Parent = L })
		UI.hlist(top, 8)
		UI.price(top, "medal_raid", rr.medals or 0, 15, { LayoutOrder = 1 })
		UI.chip(top, "上限は毎月1日にもどります", UI.C.dim, 2)
		local sf = cardScroll(L, 32, lw, 104, 104)
		local it = Raid.SHOP[1]
		for _, x in Raid.SHOP do
			if x.id == rsSel then
				it = x
			end
		end
		rsSel = it.id
		if not rsMat or not Raid.B[rsMat] then
			rsMat = Raid.todayList(ctx.now())[1]
		end
		local function icon(x, k)
			return if x.mat then "Icon/mat_" .. k elseif x.book then "Icon/book_raid_" .. k elseif x.chr then "Mon/" .. Raid.chrKey(k) else x.ic
		end
		for i, x in Raid.SHOP do
			local used = rr.shop.c[x.id] or 0
			local out = x.lim and used >= x.lim
			UI.card(sf, {
				order = i,
				on = x.id == rsSel,
				art = artSprite(icon(x, rsMat), 46),
				artH = 50,
				name = x.n,
				foot = { "medal_raid", x.cost },
				badge = if x.lim then (if out then "売り切れ" else "のこり" .. (x.lim - used)) else "",
				bcol = if out then UI.C.dim else UI.C.ok,
				dim = out,
			}, function()
				rsSel = x.id
				P.refresh()
			end)
		end
		local used = rr.shop.c[it.id] or 0
		local out = it.lim ~= nil and used >= it.lim
		local short = (rr.medals or 0) < it.cost
		local bk = if it.book then G.BOOKS[Raid.bookKey(rsMat)] else nil
		local owned = bk ~= nil and d.ownBook[Raid.bookKey(rsMat)] == true
		local cm = if it.chr then Monsters[Raid.chrKey(rsMat)] else nil
		if cm then
			for _, m in d.mons or {} do
				if m.id == Raid.chrKey(rsMat) then
					owned = true
				end
			end
		end
		local matShort = (it.book or it.chr) and (rr.mat[rsMat] or 0) < it.mats
		local soulShort = it.chr and (rr.soul[rsMat] or 0) < it.souls
		local desc = if it.egg then "ふ化させるとモンスターが生まれます（属性はランダム）"
			elseif it.tix then "神竜祭ガチャを1回まわせるチケット"
			elseif it.bait then "いちばん強い餌。テイムしやすくなります"
			elseif it.mat then "レイドボスの素材。限定の本や限定キャラの交換に使います"
			elseif bk then bk.d .. "（魔導書ショップで装備）"
			elseif cm then (function()
				local SK = Skills[Raid.chrKey(rsMat)]
				return "ウルトラレア・" .. G.EL[cm.el].n .. "属性。" .. (if SK then "スキル「" .. SK.sk[1] .. "」" .. SK.sk[2] .. "／奥義「" .. SK.ou.n .. "」" else "") .. "。ボスの魂で限界突破できます"
			end)()
			else "そのまま受け取れます"
		local sfR = detail(R, {
			hero = function(h)
				local a = artSprite(icon(it, rsMat), 84)
				a(h)
			end,
			heroH = 100,
			title = if it.mat then Raid.B[rsMat].mat .. " ×1" elseif bk then bk.n elseif cm then cm.n else it.n,
			desc = desc,
			kv = {
				{ "必要なメダル", fmt(it.cost), if short then UI.C.red else UI.C.gold },
				{ "今月の交換", if it.lim then used .. " / " .. it.lim else "無制限" },
				if it.mat then { "持っている数", fmt(rr.mat[rsMat] or 0) .. " 個" } elseif bk or cm then { Raid.B[rsMat].mat, fmt(rr.mat[rsMat] or 0) .. " / " .. it.mats .. " 個", if matShort then UI.C.red else UI.C.text } else nil,
				if cm then { "ボスの魂", fmt(rr.soul[rsMat] or 0) .. " / " .. it.souls .. " 個", if soulShort then UI.C.red else UI.C.text } else nil,
			},
			cta = {
				{ text = if owned then "持っています" elseif out then "今月は売り切れ" elseif short then "メダルが足りません" elseif matShort then "素材が足りません" elseif soulShort then "魂が足りません" else "交換する", dis = owned or out or short or matShort or soulShort, fn = function()
					local nm = if it.mat then Raid.B[rsMat].mat elseif bk then bk.n elseif cm then cm.n else it.n
					ctx.confirm("交換しますか？", nm .. " を、メダル " .. it.cost .. " 枚" .. (if it.book or it.chr then "と" .. Raid.B[rsMat].mat .. " " .. it.mats .. " 個" else "") .. (if it.chr then "とボスの魂 " .. it.souls .. " 個" else "") .. "で交換します", "交換する", function()
						local res = ctx.act("raidShop", it.id, rsMat)
						if res and res.ok then
							P.reward("交換しました", { { icon(it, rsMat), nm } })
						end
					end)
				end },
			},
		})
		-- 素材・本：どのボスのものにするか
		if it.mat or it.book or it.chr then
			local list = {}
			for _, kk in Raid.ORDER do
				table.insert(list, { kk, Raid.B[kk].day .. "曜", string.match(Raid.B[kk].mat, "[^の]+$") })
			end
			UI.seg(sfR, list, rsMat, function(v)
				rsMat = v
				P.refresh()
			end, 3, 99)
		end
	end)
end

-- ルーム（待合室）
-- ルームのカードの上にふきだし（スタンプ・チャット）。ルームの窓が開いていないときは false
P.roomCards = {}
function P.roomBubble(uid: number, text: string, stamp: boolean?, si: number?): boolean
	local c = P.roomCards[uid]
	if not c or not c.Parent then
		return false
	end
	local old = c:FindFirstChild("Bubble")
	if old then
		old:Destroy()
	end
	local sk = if si then "Stamp/stamp_" .. si else nil
	if sk and Sprite.content(sk) then
		local im = Sprite.new(sk)
		im.Name = "Bubble"
		im.ScaleType = Enum.ScaleType.Fit
		im.ResampleMode = Enum.ResamplerMode.Default
		-- キャラに重ならないよう、カードの下の方（名前・職業のあたり、準備の札の上）に出す
		im.AnchorPoint = Vector2.new(0.5, 1)
		im.Position = UDim2.new(0.5, 0, 1, -32)
		im.Size = UDim2.fromOffset(72, 72)
		im.ZIndex = 10
		im.Parent = c
		UI.pop(im)
		task.delay(3.5, function()
			if im.Parent then
				im:Destroy()
			end
		end)
		return true
	end
	local b = UI.text({ Name = "Bubble", Text = text, TextSize = if stamp then 13 else 11, TextWrapped = true, TextColor3 = Color3.fromRGB(40, 30, 60), BackgroundTransparency = 0, BackgroundColor3 = if stamp then Color3.fromRGB(255, 244, 200) else Color3.new(1, 1, 1), AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -8, 0, 0), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), ZIndex = 10, Parent = c })
	UI.noStroke(b)
	UI.corner(b, 8)
	UI.stroke(b, if stamp then UI.C.gold else Color3.fromRGB(180, 170, 210), 2, 0)
	UI.pad(b, 4, 4)
	UI.pop(b)
	task.delay(4, function()
		if b.Parent then
			b:Destroy()
		end
	end)
	return true
end

function P.room()
	open("room", "ルーム", 740, 320, function(body)
		local rv = ctx.rooms()
		local r = rv and rv.mine
		if not r then
			emptyNote(body, "ルームから抜けました")
			return
		end
		local dn = Dungeons[r.d]
		local RB = r.raid and Raid.B[r.raid]
		local info = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Parent = body })
		UI.hlist(info, 5)
		local sch, sst = string.match(r.sk or "", "^(%d+)%-(%d+)$")
		local SD = sch and Story.CH[tonumber(sch)] and Story.CH[tonumber(sch)].st[tonumber(sst)]
		if SD then
			UI.chip(info, "ストーリー " .. r.sk .. " " .. SD.n, Color3.fromRGB(90, 170, 80), 1)
			UI.chip(info, "画面 " .. #SD.scr, UI.C.dim, 2)
			UI.chip(info, "最大 " .. r.max .. "人", UI.C.dim, 5)
		elseif RB then
			UI.chip(info, "レイド：" .. RB.n, Color3.fromRGB(200, 40, 60), 1)
			local RD = Raid.DIFF[r.rdiff or "Normal"]
			UI.chip(info, RD.n, hex(RD.col), 3)
			if RB.el then
				UI.chip(info, G.EL[RB.el].n .. "属性", hex(G.EL[RB.el].c), 2)
			end
			UI.chip(info, "最大 " .. r.max .. "人", UI.C.dim, 5)
			UI.chip(info, "制限時間3分・赤い範囲をよけよう", UI.C.dim, 6)
		else
			UI.chip(info, dn.n, UI.C.dim, 1)
			UI.chip(info, G.EL[dn.el].n .. "属性", hex(G.EL[dn.el].c), 2)
			UI.chip(info, if r.diff == "Hard" then "ハード" else "ノーマル", if r.diff == "Hard" then UI.C.red else UI.C.dim, 3)
			UI.chip(info, "最大 " .. r.max .. "人", UI.C.dim, 5)
			UI.chip(info, "エンドレス・10WAVEごとにボス", UI.C.dim, 6)
		end
		local g = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26 - 46), Parent = body })
		local gl = Instance.new("UIGridLayout")
		gl.CellPadding = UDim2.fromOffset(6, 0)
		gl.CellSize = UDim2.new(1 / 6, -5, 1, 0) -- 6人まで並べる
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = g
		local me, all = nil, true
		P.roomCards = {}
		for i = 1, 6 do
			local m = r.mem[i]
			local c = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if m then 0 else 1, LayoutOrder = i, Parent = g })
			UI.corner(c, 10)
			if m then
				local mine = m.u == ctx.myId
				if mine then
					me = m
				end
				if m.u then
					P.roomCards[m.u] = c
				end
				all = all and (m.ready or m.res == true) -- リザルトに残っている人は待たない（出撃のときルームから外れる）
				UI.grad(c, if mine then UI.C.cardOn else UI.C.card, UI.C.card2)
				UI.stroke(c, if mine then UI.C.on else UI.C.edge, if mine then 2 else 1, if mine then 0 else 0.55)
				-- キャラ・名前・職業のかたまりは、カードの「準備」札より上の空きの真ん中に置く（上に寄りすぎないように）
				local blk = UI.frame({ Name = "Blk", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 186), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, -18), Parent = c })
				local a = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 0), Parent = blk })
				if m.av then
					avLayers(a, m.av, 120)
				end
				-- キャラの下：Robloxのアバターの顔アイコン＋名前
				local nr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 124), Parent = blk })
				UI.hlist(nr, 3, true)
				if m.u then
					local hs = Instance.new("ImageLabel")
					hs.BackgroundColor3 = Color3.fromRGB(30, 36, 64)
					hs.Size = UDim2.fromOffset(20, 20)
					hs.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(m.u) .. "&w=48&h=48"
					hs.LayoutOrder = 1
					hs.Parent = nr
					UI.corner(hs, 10)
					UI.stroke(hs, if mine then UI.C.on else UI.C.edge, 1, 0)
				end
				local nl = UI.text({ Text = m.n, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), LayoutOrder = 2, Parent = nr })
				local nc = Instance.new("UISizeConstraint")
				nc.MaxSize = Vector2.new(80, 16)
				nc.Parent = nl
				local C = G.CL[m.c or "BeastTamer"] or G.CL.BeastTamer
				-- 6人並ぶと幅がせまいので、職業とホストは2段に分ける
				local cr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 148), Parent = blk })
				UI.hlist(cr, 4, true)
				UI.chip(cr, C.n, hex(C.c), 1)
				if m.host then
					local hr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 168), Parent = blk })
					UI.hlist(hr, 4, true)
					UI.chip(hr, "ホスト", UI.C.eq, 1)
				end
				local tag = UI.text({ Text = if m.res then "リザルト中" elseif m.ready then "準備OK" else "準備中", TextSize = 12, TextColor3 = if m.ready then Color3.fromRGB(20, 60, 20) else Color3.fromRGB(60, 56, 80), BackgroundTransparency = 0, BackgroundColor3 = if m.ready then Color3.fromRGB(122, 224, 106) else Color3.fromRGB(200, 196, 214), Size = UDim2.new(1, -12, 0, 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Parent = c })
				UI.noStroke(tag)
				UI.corner(tag, 11)
			else
				UI.stroke(c, UI.C.edge, 1, if i <= r.max then 0.4 else 0.8)
				UI.text({ Text = if i <= r.max then "参加待ち…" else "—", TextSize = 12, TextColor3 = UI.C.mute, Size = UDim2.fromScale(1, 1), Parent = c })
			end
		end
		local br = bottomRow(body, 38)
		if me then
			UI.btn(br, { text = if me.ready then "準備完了！" else "準備する", kind = if me.ready then "green" else "sub", size = UDim2.fromOffset(150, 38), order = 1 }, function()
				ctx.room("ready", not me.ready)
			end)
			if me.host then
				local can = all and r.st == "wait"
				UI.btn(br, { text = if r.st ~= "wait" then "バトル中の人がいます" elseif all then "出撃！" else "全員の準備を待つ", kind = "red", dis = not can, size = UDim2.fromOffset(210, 38), order = 2 }, function()
					local n = 0
					for _, m in r.mem do
						if not m.res then
							n += 1
						end
					end
					ctx.confirm("出撃しますか？", (if SD then "ストーリー " .. r.sk .. " " .. SD.n elseif RB then "レイド：" .. RB.n else dn.n .. "・" .. (if r.diff == "Hard" then "ハード" else "ノーマル")) .. "\n" .. n .. "人で出撃します", "出撃！", function()
						ctx.room("start")
					end, { kind = "red" })
				end)
			else
				UI.text({ Text = "ホストの出撃を待っています", TextSize = 12, TextColor3 = UI.C.mute, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 38), LayoutOrder = 2, Parent = br })
			end
		end
		UI.btn(br, { text = "スタンプ", kind = "sub", ts = 12, size = UDim2.fromOffset(90, 38), order = 4 }, function()
			ctx.stamp()
		end)
		UI.btn(br, { text = "抜ける", kind = "sub", ts = 12, size = UDim2.fromOffset(90, 38), order = 3 }, function()
			ctx.confirm("ルームから抜けますか？", if me and me.host then "ホストが抜けると、ほかの人がホストになります" else nil, "抜ける", function()
				ctx.room("leave")
				ctx.close()
			end, { kind = "red" })
		end)
	end)
end

function P.onRooms()
	if P.current == "room" or P.current == "gate" or P.current == "story" then
		P.refresh()
	elseif P.current == "result" and P.planDraw then
		P.planDraw()
	end
end

-- チームのオートの行き先が決まった（サーバーから）。key＝"2-1"／false＝今回はぬける。team＝みんなで行く
function P.planGo(key, team: boolean)
	if not key then
		if P.current == "result" and P.planDraw then
			P.planDraw()
		end
		return
	end
	local ch, st = string.match(key, "^(%d+)%-(%d+)$")
	ch, st = tonumber(ch), tonumber(st)
	if not ch or not st then
		return
	end
	SS.ch, SS.st, SS.picked = ch, st, true
	if P.current == "result" then
		ctx.close()
	end
	if team then
		ctx.autoStoryTeam(ch, st)
	else
		ctx.autoStory(ch, st)
	end
end

--------------------------------------------------------------------------------
-- リザルト
function P.result(res)
	if res.coop then
		P.lastCoop = true -- チュートリアルの「協力」の案内（一度だけ）
	end
	-- レベルはバトルの終わり（リザルト）でまとめて上がる。上がったら大きく知らせる
	if (res.lvup or 0) > 0 then
		task.delay(0.4, function()
			ctx.banner("レベルアップ！", "Lv " .. (res.lv - res.lvup) .. " → Lv " .. res.lv .. "　最大HP +" .. 40 * res.lvup, UI.C.gold)
		end)
	end
	if res.mup and #res.mup > 0 then
		task.delay(if (res.lvup or 0) > 0 then 2.6 else 0.4, function()
			local u = res.mup[1]
			ctx.banner("モンスターがレベルアップ！", ((Monsters[u.id] and Monsters[u.id].n) or "") .. " Lv" .. u.from .. " → Lv" .. u.to .. (if #res.mup > 1 then "　ほか" .. (#res.mup - 1) .. "体" else ""), UI.C.green)
		end)
	end
	-- 左：WAVEの見出し → 獲得報酬（アイコンの札）→ 編成モンスター（Lv）→ 貢献度。右：ボスのたまご。下の真ん中にボタン
	local nd = #res.dmg
	local RH = if nd > 3 then 15 else 18 -- 貢献度の1行の高さ（人数が多いときはつめる）
	local bodyH = 304 + nd * RH
	open("result", if res.raid then (if res.clear then "レイド結果（クリア！）" else "レイド結果") elseif res.story then "ストーリー " .. res.story .. "　" .. (res.sname or "") elseif res.quit then "リザルト（途中で帰還）" else "リザルト", 720, bodyH, function(body)
		local tm = math.floor(res.time or 0)
		local L = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -240, 1, -50), Parent = body })
		local function card(parent: Instance, h: number, y: number): Frame
			local c = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y), Parent = parent })
			UI.grad(c, UI.C.det, UI.C.det2)
			UI.corner(c, 10)
			UI.stroke(c, UI.C.edge, 1, 0.6)
			return c
		end
		local function label(parent: Instance, s: string, y: number)
			UI.text({ Text = s, TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 14), Position = UDim2.fromOffset(10, y), Parent = parent })
		end
		-- 見出し：到達WAVE（大きく）・ベスト・時間・ボス
		local hd = card(L, 50, 0)
		if res.raid then
			-- レイド：クリア／残りHP・削った割合・今日の残り回数
			local RB = Raid.B[res.raid]
			UI.text({ Text = if res.clear then "討伐！" else "残りHP " .. string.format("%.1f%%", (res.f1 or 0) * 100), TextSize = if res.clear then 28 else 22, TextColor3 = if res.clear then UI.C.gold else UI.C.red, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(190, 50), Position = UDim2.fromOffset(12, 0), Parent = hd })
			UI.text({ Text = (if RB then RB.n else "") .. "\n削った量 " .. string.format("%.1f%%", (res.dealt or 0) * 100) .. (if res.counted then "" else "（10%未満なので回数は減らない）") .. "\n貢献 " .. fmt(res.pts or 0) .. " pt" .. (if res.rdiff and res.rdiff ~= "Normal" and Raid.DIFF[res.rdiff] then "・" .. Raid.DIFF[res.rdiff].n else ""), TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(240, 50), Position = UDim2.fromOffset(170, 0), Parent = hd })
			UI.text({ Text = string.format("時間 %d:%02d\n今日の残り %d回", tm // 60, tm % 60, res.left or 0), TextSize = 12, TextColor3 = UI.C.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(110, 50), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Parent = hd })
		elseif res.story then
			-- ストーリー：クリア（★）／失敗
			UI.text({ Text = if res.clear then "CLEAR!" else (if res.quit then "帰還" else "失敗…"), TextSize = 26, TextColor3 = if res.clear then UI.C.gold else UI.C.red, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(120, 50), Position = UDim2.fromOffset(12, 0), Parent = hd })
			if res.clear then
				UI.text({ Text = starText(res.stars or 1), RichText = true, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(110, 50), Position = UDim2.fromOffset(124, 0), Parent = hd })
			end
			local nt = if res.clear then ((if (res.stars or 0) > (res.best or 0) and (res.best or 0) > 0 then "★更新！\n" else "") .. (if res.downs == 0 then "だれも倒れず" else "倒れた " .. (res.downs or 0) .. "回") .. "・" .. (if res.time <= (res.tlim or 0) then "タイム達成" else "タイム " .. UI.fmtTime(res.tlim or 0) .. " 以内で★3")) else "画面 " .. (res.scr or 0) .. " / " .. (res.scrN or 0) .. " まで"
			UI.text({ Text = nt, TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(220, 50), Position = UDim2.fromOffset(240, 0), Parent = hd })
			UI.text({ Text = string.format("時間 %d:%02d", tm // 60, tm % 60), TextSize = 12, TextColor3 = UI.C.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 50), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Parent = hd })
		end
		UI.text({ Text = "到達", TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(40, 50), Position = UDim2.fromOffset(12, 2), Visible = not res.raid and not res.story, Parent = hd })
		UI.text({ Text = "WAVE " .. res.wave, TextSize = 30, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(170, 50), Position = UDim2.fromOffset(46, 0), Visible = not res.raid and not res.story, Parent = hd })
		local bt = UI.text({ Visible = not res.raid and not res.story, Text = if res.newBest then "自己ベスト更新！" else "ベスト WAVE " .. (res.best or 0), TextSize = 12, TextColor3 = if res.newBest then Color3.fromRGB(20, 40, 10) else UI.C.lav, BackgroundTransparency = if res.newBest then 0 else 0.4, BackgroundColor3 = if res.newBest then UI.C.green else UI.C.well, Size = UDim2.fromOffset(120, 22), Position = UDim2.fromOffset(196, 14), Parent = hd })
		UI.corner(bt, 11)
		UI.text({ Visible = not res.raid and not res.story, Text = string.format("時間 %d:%02d\nボス %d体", tm // 60, tm % 60, res.bosses or 0), TextSize = 12, TextColor3 = UI.C.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(100, 50), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Parent = hd })
		-- 獲得報酬：アイコン＋数の札
		local rc = card(L, 72, 58)
		label(rc, "獲得報酬", 4)
		local tiles = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 48), Position = UDim2.fromOffset(8, 20), Parent = rc })
		UI.hlist(tiles, 6)
		local tn = 0
		-- 札は1枚ずつ「ポン」と出して、数はカウントアップ（もらった感を出す）
		local function tile(ic: string?, top: string, sub: string, col: Color3?, num: number?, pre: string?)
			tn += 1
			local f = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.35, Size = UDim2.fromOffset(if res.raid then 70 else 86, 46), LayoutOrder = tn, Parent = tiles })
			UI.corner(f, 8)
			local x = 6
			if ic then
				local w = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 46), Position = UDim2.fromOffset(4, 0), Parent = f })
				artSprite(ic, 28)(w)
				x = 36
			end
			-- 数が大きくて札に入らないときは文字を小さくする（はみ出して次の札に重なっていた）
			local tl = UI.text({ Text = if num then (pre or "") .. "0" else top, TextSize = 16, TextColor3 = col or UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Size = UDim2.new(1, -x - 4, 0, 22), Position = UDim2.fromOffset(x, 4), Parent = f })
			local tsc = Instance.new("UITextSizeConstraint")
			tsc.MaxTextSize = 16
			tsc.Parent = tl
			local vipT = string.find(sub, "VIP", 1, true) ~= nil -- VIP で2倍になった札は金色
			UI.text({ Text = sub, TextSize = if vipT then 9 else 10, TextColor3 = if vipT then UI.C.gold else UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -x - 4, 0, 14), Position = UDim2.fromOffset(x, 26), Parent = f })
			local sc = Instance.new("UIScale")
			sc.Scale = 0
			sc.Parent = f
			local d0 = 0.3 + (tn - 1) * 0.16
			task.delay(d0, function()
				if not f.Parent then
					return
				end
				TweenService:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				Audio.sfx("coin", 0, 0.35)
				if num and num > 0 then
					local t0 = os.clock()
					while f.Parent and os.clock() - t0 < 0.7 do
						local r = (os.clock() - t0) / 0.7
						tl.Text = (pre or "") .. fmt(math.floor(num * (1 - (1 - r) ^ 3)))
						task.wait()
					end
				end
				tl.Text = top
			end)
		end
		tile("Icon/coin", fmt(res.coins), if res.vip then "コイン VIP×2" else "コイン", nil, res.coins)
		if (res.gems or 0) > 0 then
			tile("Icon/gem", fmt(res.gems), "ダイヤ", Color3.fromRGB(140, 220, 255), res.gems)
		end
		if (res.tix or 0) > 0 then
			tile("Icon/ticket_xmas", "×" .. res.tix, "ガチャチケット")
		end
		if res.raid then
			tile("Icon/medal_raid", "×" .. (res.medals or 0), "レイドメダル")
			if (res.mats or 0) > 0 and Raid.B[res.raid] then
				tile("Icon/mat_" .. res.raid, "×" .. res.mats, Raid.B[res.raid].mat)
			end
			if (res.soul or 0) > 0 and Raid.B[res.raid] then
				tile("Icon/soul_" .. res.raid, "×" .. res.soul, "ボスの魂！", UI.C.gold)
			end
			if res.first then
				tile("Icon/gem", "+" .. res.first, "初クリア！", UI.C.green)
			end
		end
		if res.first then
			-- ストーリーの初回クリア報酬
			if res.first.gem then
				tile("Icon/gem", "+" .. res.first.gem, "初回クリア！", UI.C.green)
			end
			if res.first.egg and Eggs.def[res.first.egg] then
				tile("Misc/egg_" .. res.first.egg, "×1", "初回クリア！", UI.C.green)
			end
		end
		-- レイドには EXP がない（res.exp が nil）。nil のまま fmt するとエラーで、下のモンスター・貢献度・ボタンが出なかった
		if (res.exp or 0) > 0 then
			tile(nil, fmt(res.exp), if res.vip then "EXP VIP×2" else "EXP", Color3.fromRGB(150, 230, 255), res.exp)
		end
		if (res.lvup or 0) > 0 then
			tile("Icon/crown", "Lv." .. res.lv, "レベルアップ！", UI.C.green)
		end
		-- 札が多いときは、1行に入るように幅をそろえてつめる
		do
			-- 行の幅を札の数で割る（固定の数で計算すると、窓のふちの分だけはみ出していた）。広いときは 92 まで
			for _, f in tiles:GetChildren() do
				if f:IsA("Frame") then
					f.Size = UDim2.new(1 / math.max(1, tn), -math.ceil(6 * (tn - 1) / math.max(1, tn)), 0, 46)
					local lim = Instance.new("UISizeConstraint")
					lim.MaxSize = Vector2.new(92, 46)
					lim.Parent = f
				end
			end
		end
		-- 編成モンスター：絵とレベル（上がった子は緑で「5→7」）
		local pm = res.pm or res.mup or {}
		local mc = card(L, 84, 138)
		label(mc, "モンスター", 4)
		local mr = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 62), Position = UDim2.fromOffset(8, 20), Parent = mc })
		UI.hlist(mr, 6)
		-- 数が多いときは、枠の幅をつめて（絵の下にLv）全員が1行に入るようにする
		local npm = math.max(1, #pm)
		local compact = npm > 4
		for i, u in pm do
			local f = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.35, Size = UDim2.new(1 / npm, -math.ceil(6 * (npm - 1) / npm), 0, 60), LayoutOrder = i, Parent = mr })
			local lim = Instance.new("UISizeConstraint")
			lim.MaxSize = Vector2.new(98, 60)
			lim.Parent = f
			UI.corner(f, 8)
			local up = u.to > u.from
			if compact then
				local w = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = f })
				artSprite("Mon/" .. u.id, 38, u.shiny)(w)
				UI.text({ Text = "Lv" .. u.to .. (if up then " +" .. (u.to - u.from) else ""), TextSize = 11, TextColor3 = if up then UI.C.green else UI.C.text, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 41), Parent = f })
			else
				local w = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(46, 60), Parent = f })
				artSprite("Mon/" .. u.id, 44, u.shiny)(w)
				UI.text({ Text = "Lv" .. u.to, TextSize = 16, TextColor3 = if up then UI.C.green else UI.C.text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(50, 20), Position = UDim2.fromOffset(48, 10), Parent = f })
				UI.text({ Text = if up then "UP! +" .. (u.to - u.from) else "", TextSize = 10, TextColor3 = UI.C.green, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(50, 14), Position = UDim2.fromOffset(48, 32), Parent = f })
			end
		end
		-- 貢献度（与ダメージ）
		local tot = 0
		for _, x in res.dmg do
			tot += x.v
		end
		tot = math.max(tot, 1)
		local dc = card(L, 24 + nd * RH, 230)
		label(dc, "貢献度（与ダメージ）", 4)
		for i, x in res.dmg do
			local y = 20 + (i - 1) * RH
			UI.text({ Text = x.n, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromOffset(110, 16), Position = UDim2.fromOffset(10, y), Parent = dc })
			local _, fill = UI.bar(dc, { Size = UDim2.new(1, -230, 0, 8), Position = UDim2.fromOffset(124, y + 4) }, hex(x.c))
			fill.Size = UDim2.fromScale(x.v / tot, 1)
			UI.text({ Text = fmt(x.v) .. "（" .. math.floor(x.v / tot * 100 + 0.5) .. "%）", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(96, 16), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y), Parent = dc })
		end
		-- 右：ボスのたまご
		local teamPlan = res.story and res.coop
		local eg = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = if teamPlan then UDim2.fromOffset(228, 150) else UDim2.new(0, 228, 1, -50), Position = UDim2.new(1, -228, 0, 0), Parent = body })
		if teamPlan then
			-- チームのオート：だれがどの行き先にしているか。「合わせる」で同じ行き先に（今回だけ。オートの設定は変わらない）
			local pf = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, 228, 1, -50 - 156), Position = UDim2.new(1, -228, 0, 156), Parent = body })
			UI.grad(pf, UI.C.det, UI.C.det2)
			UI.corner(pf, 10)
			UI.stroke(pf, UI.C.edge, 1, 0.6)
			local inner = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Parent = pf })
			local PS = { next = "次へ進む", ["repeat"] = "くり返す", stop = "オート停止", off = "オートなし" }
			local draw
			draw = function()
				if not inner.Parent then
					return
				end
				local rv = ctx.rooms()
				local mine = rv and rv.mine
				local pl = mine and mine.pl
				local sig = "-"
				if pl then
					local t = { tostring(pl.ask), tostring(pl.ok) }
					for _, m in mine.mem do
						table.insert(t, tostring(m.u) .. tostring(m.pk) .. tostring(m.ps) .. tostring(m.fh) .. tostring(m.host))
					end
					sig = table.concat(t, "|")
				end
				if inner:GetAttribute("sig") == sig then
					return
				end
				inner:SetAttribute("sig", sig)
				for _, c in inner:GetChildren() do
					c:Destroy()
				end
				UI.text({ Text = "チームのオート", TextSize = 12, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), Parent = inner })
				if not pl then
					UI.text({ Text = "行き先は決まりました", TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 18), Parent = inner })
					return
				end
				local me
				local common
				for _, m in mine.mem do
					if m.u == ctx.myId then
						me = m
					end
					if m.pk then
						common = m.pk
					end
				end
				local myPk = me and me.pk or false
				-- 状況（のこり秒数）
				local t0 = os.clock()
				local stl = UI.text({ Text = "", TextSize = 11, TextColor3 = if pl.ok then UI.C.green else UI.C.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 17), Parent = inner })
				task.spawn(function()
					while stl.Parent do
						local left = math.max(0, math.ceil(pl.dl - (os.clock() - t0)))
						stl.Text = if pl.ok then "そろいました！ " .. left .. "秒後にみんなで " .. tostring(common) .. " へ" else "行き先がちがいます。" .. left .. "秒後に、多い方の行き先で出撃"
						task.wait(0.25)
					end
				end)
				local y = 46
				-- ホストのお願い（自分の行き先がちがうとき）
				if pl.ask and me and not me.host and myPk ~= pl.ask then
					UI.text({ Text = "ホストが " .. pl.ask .. " にそろえたいそうです", TextSize = 10, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, y), Parent = inner })
					UI.btn(inner, { text = "合わせる", kind = "green", ts = 10, size = UDim2.fromOffset(70, 20), pos = UDim2.fromOffset(0, y + 15) }, function()
						ctx.room("plan", pl.ask)
					end)
					UI.btn(inner, { text = "今回はぬける", kind = "gray", ts = 10, size = UDim2.fromOffset(84, 20), pos = UDim2.fromOffset(76, y + 15) }, function()
						ctx.room("plan", false)
					end)
					y += 38
				elseif me and me.host and not pl.ok and myPk then
					UI.btn(inner, { text = "みんなを " .. myPk .. " にそろえる", kind = "gold", ts = 10, size = UDim2.new(1, 0, 0, 20), pos = UDim2.fromOffset(0, y) }, function()
						ctx.room("planAsk", myPk)
					end)
					y += 24
				end
				-- メンバーの行
				for _, m in mine.mem do
					if m.pk == nil then
						continue
					end
					local isMe = m.u == ctx.myId
					UI.text({ Text = m.n, TextSize = 10, TextColor3 = if isMe then UI.C.gold else UI.C.text, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(62, 18), Position = UDim2.fromOffset(0, y), Parent = inner })
					UI.text({ Text = if m.fh then "ホストと一緒" else (PS[m.ps or "off"] or ""), TextScaled = true, TextSize = 9, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(50, 18), Position = UDim2.fromOffset(64, y), Parent = inner })
					UI.text({ Text = if m.pk then m.pk else "ぬける", TextSize = 11, TextColor3 = if m.pk then UI.C.gold else UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(44, 18), Position = UDim2.fromOffset(114, y), Parent = inner })
					if isMe and m.pk then
						UI.btn(inner, { text = "ぬける", kind = "gray", ts = 9, size = UDim2.fromOffset(56, 16), pos = UDim2.fromOffset(160, y + 1) }, function()
							ctx.room("plan", false)
						end)
					elseif not isMe and m.pk and m.pk ~= myPk then
						UI.btn(inner, { text = "合わせる", kind = "green", ts = 9, size = UDim2.fromOffset(56, 16), pos = UDim2.fromOffset(160, y + 1) }, function()
							ctx.room("plan", m.pk)
						end)
					end
					y += 18
				end
			end
			P.planDraw = draw
			draw()
		end
		UI.grad(eg, UI.C.det, UI.C.det2)
		UI.corner(eg, 10)
		UI.stroke(eg, if #res.eggs > 0 then UI.C.gold else UI.C.edge, if #res.eggs > 0 then 2 else 1, if #res.eggs > 0 then 0 else 0.6)
		T(eg, "手に入れたたまご" .. (if #res.eggs > 0 then "　" .. #res.eggs .. "個" else ""), 14, UI.C.gold, { Position = UDim2.fromOffset(4, 8) })
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.45, 0), Parent = eg })
		UI.hlist(row, 6, true)
		-- 同じランクはまとめて「×数」。全部のランクを出す（多いときは小さく）。報酬の札のあとに1つずつ跳ねて出る
		local names = {}
		local grp, gn = {}, {}
		for _, r in res.eggs do
			if not gn[r] then
				table.insert(grp, r)
			end
			gn[r] = (gn[r] or 0) + 1
		end
		local ord = {}
		for i, k in Eggs.order do
			ord[k] = i
		end
		table.sort(grp, function(p, q)
			return (ord[p] or 0) > (ord[q] or 0)
		end)
		local ew = if #grp > 4 then 34 else 44
		for k, r in grp do
			local img = Sprite.new("Misc/egg_" .. r)
			img.Size = UDim2.fromOffset(ew, ew * 52 / 44)
			img.LayoutOrder = k
			img.Parent = row
			if gn[r] > 1 then
				UI.text({ Text = "×" .. gn[r], TextSize = 14, TextColor3 = UI.C.gold, TextStrokeTransparency = 0, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(40, 16), Position = UDim2.new(1, 6, 1, 2), Parent = img })
			end
			local sc = Instance.new("UIScale")
			sc.Scale = 0
			sc.Parent = img
			task.delay(0.3 + tn * 0.16 + (k - 1) * 0.22, function()
				if not img.Parent then
					return
				end
				img.Rotation = -14
				TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(img, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
				Audio.sfx("g_drop", 0, 0.6)
			end)
			table.insert(names, Eggs.def[r].n .. (if gn[r] > 1 then "×" .. gn[r] else ""))
		end
		if #res.eggs == 0 then
			-- まだ無いときは、たまごの影（「？」つき）
			local img = Sprite.new("Misc/egg_white")
			img.Size = UDim2.fromOffset(44, 52)
			img.ImageColor3 = Color3.new(0, 0, 0)
			img.ImageTransparency = 0.55
			img.Parent = row
			UI.text({ Text = "？", TextSize = 22, TextColor3 = UI.C.sub, Size = UDim2.fromScale(1, 1), Parent = img })
		end
		T(eg, if #res.eggs == 0 then "なし\n敵を倒すとたまに出ます（ボスはレアなたまごが出やすい）" else table.concat(names, "・") .. (if (res.over or 0) > 0 then "\n（いっぱいで" .. res.over .. "個はコインに）" else "\n街の「たまご」で孵化"), 11, UI.C.sub, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -10), Size = UDim2.new(1, -8, 0, 40) })
		-- ボタン（真ん中）
		local br = bottomRow(body, 42)
		local bl = br:FindFirstChildOfClass("UIListLayout")
		if bl then
			bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
		UI.btn(br, { text = "街へ戻る", kind = "green", size = UDim2.fromOffset(200, 40), order = 1 }, function()
			ctx.close()
			ctx.returnTown(nil)
		end)
		UI.btn(br, { text = "同じルームで再戦", kind = "sub", size = UDim2.fromOffset(if res.story then 180 else 220, 40), order = 2 }, function()
			ctx.close()
			ctx.returnTown("room")
		end)
		if res.story then
			-- ストーリー：ステージをえらぶ画面へ（クリアしたら次のステージをえらんでおく）
			UI.btn(br, { text = if res.clear then "次のステージへ" else "ステージをえらぶ", kind = "gold", size = UDim2.fromOffset(180, 40), order = 3 }, function()
				if res.clear then
					local nc, ns = Story.after(res.sch, res.sst)
					if nc then
						SS.ch, SS.st, SS.picked = nc, ns, true
					end
				end
				ctx.close()
				ctx.returnTown("story")
			end)
			-- オート：ひとりのときは、数秒後にくり返す／次のステージへ（「とめる」で止まる）
			local A = ctx.prof() and ctx.prof().auto
			if type(A) == "table" and A.on and A.af ~= "stop" and not res.coop then -- 協力のときは、右の「チームのオート」でそろえる（サーバーが決めて P.planGo）。以前のメモ：協力のときは、全員がオートで同じステージなら、みんなで出撃（ctx.autoStoryTeam）
				local ch, st = res.sch, res.sst
				if A.af == "next" and res.clear then
					local nc, ns = Story.after(res.sch, res.sst) -- 章の最後（1-7）なら次の章の1（2-1）へ
					if nc then
						ch, st = nc, ns
					end
				end
				local key = Story.key(ch, st)
				local lbl = UI.text({ Text = "", TextSize = 12, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(300, 22), Position = UDim2.new(0.5, 50, 1, -48), Parent = body })
				local stopped = false
				local stopBtn
				stopBtn = UI.button({ Text = "とめる", TextSize = 12, Size = UDim2.fromOffset(80, 22), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 58, 1, -48), BackgroundColor3 = UI.C.red, Parent = body }, function()
					stopped = true
					lbl.Text = "オートの出撃をとめました"
					stopBtn.Visible = false
				end)
				task.spawn(function()
					for t = 6, 1, -1 do
						if stopped or not lbl.Parent then
							return
						end
						lbl.Text = "オート：" .. t .. " 秒後に " .. key .. " へ出撃"
						task.wait(1)
					end
					if stopped or not lbl.Parent then
						return
					end
					SS.ch, SS.st, SS.picked = ch, st, true
					ctx.close()
					if res.coop then
						ctx.autoStoryTeam(ch, st)
					else
						ctx.autoStory(ch, st)
					end
				end)
			end
		end
	end)
end

-- 放置報酬
-- 報酬を受け取った演出：暗い幕の上に、光の輪と、報酬のアイコンが1つずつ飛び出す。items＝{ { 絵の名前, 文字 } }
-- レイドをクリアしたとき：宝箱をタップすると、ゆれて開いて、中から報酬が飛び出す（そのあとリザルト）
-- リザルトの前のファンファーレ：★がドン・ドン・ドンと出て、タイムと与ダメージの順位。タップか7秒（オートは3秒）でリザルトへ
function P.fanfare(res, onDone: () -> ())
	local shade, close = ctx.overlay()
	shade.BackgroundTransparency = 0.2
	local A = ctx.prof() and ctx.prof().auto
	local wait = if type(A) == "table" and A.on then 3 else 7
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(600, 400), Parent = shade })
	local clear = res.clear == true or (not res.story and res.quit)
	local title = if res.story then (if res.clear then "STAGE CLEAR!" elseif res.quit then "帰還" else "失敗…") elseif res.quit then "帰還！" else "全滅…"
	local tl = UI.text({ Text = title, TextSize = 40, TextColor3 = if clear then UI.C.gold else UI.C.red, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 0), ZIndex = 3, Parent = stage })
	UI.pop(tl)
	local sub = if res.story then res.story .. "　" .. (res.sname or "") else (res.dname or "") .. "　WAVE " .. tostring(res.wave or 0) .. " まで到達"
	UI.text({ Text = sub, TextSize = 15, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 46), ZIndex = 3, Parent = stage })
	local y = 74
	local t0 = 0.5
	-- ★の列のまん中の高さ（上の翼が題の下に収まるように少し下げる）
	local sy = 150
	if res.story then
		-- ★：空の★を先に並べ、とれた★だけ順にドンと重ねる
		local tm = res.tlim or 0
		local conds = { "クリア", "だれも倒れない", string.format("%d:%02d 以内", tm // 60, tm % 60) }
		local got = { res.clear == true, res.clear == true and (res.downs or 0) == 0, res.clear == true and (res.time or 9999) <= tm }
		for i = 1, 3 do
			local cx = 300 + (i - 2) * 120
			local slot = Sprite.new("Icon/star_slot")
			slot.AnchorPoint = Vector2.new(0.5, 0.5)
			slot.Size = UDim2.fromOffset(68, 68)
			slot.Position = UDim2.fromOffset(cx, sy)
			slot.ZIndex = 3
			slot.Parent = stage
			UI.text({ Text = conds[i], TextSize = 11, TextColor3 = if got[i] then UI.C.gold else UI.C.lav, Size = UDim2.fromOffset(120, 14), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, sy + 42), ZIndex = 3, Parent = stage })
			if got[i] then
				local st = Sprite.new("Icon/star_big")
				st.AnchorPoint = Vector2.new(0.5, 0.5)
				st.Size = UDim2.fromOffset(0, 0)
				st.Position = UDim2.fromOffset(cx, sy)
				st.ZIndex = 4
				st.Parent = stage
				task.delay(t0, function()
					if not st.Parent then
						return
					end
					Audio.sfx("boom")
					st.Size = UDim2.fromOffset(150, 150)
					UI.tween(st, 0.22, { Size = UDim2.fromOffset(78, 78) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				end)
				t0 += 0.45
			end
		end
		-- ★がそろったら、★の列の後ろから翼がバサッと開く（★3は金、ほかは白。付け根が絵のまん中）
		if res.clear then
			local wn = if got[2] and got[3] then "Icon/wing_gold" else "Icon/wing_white"
			local ws = if got[2] and got[3] then 360 else 310
			for side = -1, 1, 2 do
				local w = Sprite.new(wn, side < 0)
				w.AnchorPoint = Vector2.new(0.5, 0.5)
				w.Size = UDim2.fromOffset(ws, ws)
				w.Position = UDim2.fromOffset(300 + side * 10, sy + 6)
				w.Rotation = side * 70
				w.ImageTransparency = 1
				w.ZIndex = 2
				w.Parent = stage
				task.delay(t0 + 0.1, function()
					if not w.Parent then
						return
					end
					UI.tween(w, 0.12, { ImageTransparency = 0 })
					UI.tween(w, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					task.wait(0.55)
					-- 1回だけ羽ばたく
					if w.Parent then
						UI.tween(w, 0.14, { Rotation = side * 14 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						task.wait(0.14)
						if w.Parent then
							UI.tween(w, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						end
					end
				end)
			end
			t0 += 0.5
		end
		y = sy + 66
	end
	-- タイム
	local tm = math.floor(res.time or 0)
	UI.text({ Text = "タイム　" .. string.format("%d:%02d", tm // 60, tm % 60), TextSize = 16, TextColor3 = UI.C.text, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, y), ZIndex = 3, Parent = stage })
	y += 28
	-- 与ダメージの順位（1位は王冠）
	local list = table.clone(res.dmg or {})
	table.sort(list, function(a, b)
		return a.v > b.v
	end)
	local top = math.max(1, (list[1] and list[1].v) or 1)
	local rowH = if #list > 4 then 24 else 32
	for i, d in list do
		if i > 6 then
			break
		end
		local ry = y + (i - 1) * rowH
		-- 街のランキングと同じ形：順位（1〜3位はメダル）・Roblox の顔・名前
		local h = rowH - 4
		local row = UI.frame({ BackgroundColor3 = Color3.fromRGB(24, 18, 46), BackgroundTransparency = 0.25, Size = UDim2.fromOffset(470, h), Position = UDim2.fromOffset(65, ry), ZIndex = 3, Parent = stage })
		UI.corner(row, 6)
		if i <= 3 then
			local md = Sprite.new("Icon/medal_" .. i)
			md.AnchorPoint = Vector2.new(0.5, 0.5)
			md.Size = UDim2.fromOffset(h, h)
			md.Position = UDim2.fromOffset(16, h / 2)
			md.ZIndex = 4
			md.Parent = row
		else
			UI.text({ Text = tostring(i), TextSize = 13, Size = UDim2.fromOffset(32, h), ZIndex = 4, Parent = row })
		end
		local hs = Instance.new("ImageLabel")
		hs.BackgroundColor3 = Color3.fromRGB(30, 36, 64)
		hs.Size = UDim2.fromOffset(h - 4, h - 4)
		hs.Position = UDim2.fromOffset(34, 2)
		hs.Image = if d.u then "rbxthumb://type=AvatarHeadShot&id=" .. tostring(d.u) .. "&w=48&h=48" else ""
		hs.ZIndex = 4
		hs.Parent = row
		UI.corner(hs, 100)
		UI.text({ Text = d.n, TextSize = 13, TextColor3 = if i == 1 then UI.C.gold else UI.C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromOffset(110, h), Position = UDim2.fromOffset(38 + h, 0), ZIndex = 4, Parent = row })
		local well = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 16, 40), BackgroundTransparency = 0.2, Size = UDim2.fromOffset(190, 10), Position = UDim2.fromOffset(186, (h - 10) / 2), ZIndex = 4, Parent = row })
		UI.corner(well, 5)
		local fill = UI.frame({ BackgroundColor3 = if type(d.c) == "string" then hex(d.c) else UI.C.gold, Size = UDim2.fromScale(0, 1), ZIndex = 5, Parent = well })
		UI.corner(fill, 5)
		UI.text({ Text = fmt(d.v), TextSize = 13, TextColor3 = if i == 1 then UI.C.gold else UI.C.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(80, h), Position = UDim2.fromOffset(380, 0), ZIndex = 4, Parent = row })
		task.delay(t0 + 0.1 * i, function()
			if fill.Parent then
				UI.tween(fill, 0.5, { Size = UDim2.fromScale(d.v / top, 1) })
			end
		end)
	end
	local hint = UI.text({ Text = "", TextSize = 12, TextColor3 = UI.C.lav, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(400, 16), Position = UDim2.new(0.5, 0, 1, 0), ZIndex = 3, Parent = stage })
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		close()
		onDone()
	end
	local tap = Instance.new("TextButton")
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 10
	tap.Parent = shade
	-- 戦いの最後に画面を連打していると、その1タップで飛ばしてしまうので、★と翼が出そろうまではタップを受けつけない
	local ready = os.clock() + t0 + 0.8
	tap.Activated:Connect(function()
		if os.clock() >= ready then
			finish()
		end
	end)
	task.spawn(function()
		-- ★と翼の演出が終わってから数えはじめる
		task.wait(t0 + 0.8)
		for t = wait, 1, -1 do
			if done then
				return
			end
			hint.Text = "タップでリザルトへ（" .. t .. "）"
			task.wait(1)
		end
		finish()
	end)
end

function P.raidChest(res, onDone)
	local shade, close = ctx.overlay()
	local RB = Raid.B[res.raid]
	local items = {}
	table.insert(items, { "Icon/medal_raid", "メダル ×" .. (res.medals or 0) })
	if (res.mats or 0) > 0 and RB then
		table.insert(items, { "Icon/mat_" .. res.raid, RB.mat .. " ×" .. res.mats })
	end
	if (res.soul or 0) > 0 then
		table.insert(items, { "Icon/soul_" .. res.raid, "ボスの魂！", true })
	end
	for _, e in res.eggs or {} do
		table.insert(items, { "Misc/egg_" .. (if type(e) == "table" then e.r or e[1] else e), "たまご" })
	end
	table.insert(items, { "Icon/gem", "ダイヤ ×" .. fmt(res.gems or 0) })
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 360), Parent = shade })
	UI.text({ Text = (if RB then RB.n else "") .. " 討伐！", TextSize = 24, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 0), ZIndex = 3, Parent = stage })
	local hint = UI.text({ Text = "宝箱をタップして開けよう", TextSize = 14, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 34), ZIndex = 3, Parent = stage })
	-- 後ろの光（開けると回りながら広がる）
	local rays = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(280, 190), Size = UDim2.fromOffset(300, 300), ZIndex = 1, Parent = stage })
	for i = 0, 5 do
		local r = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 230, 150), BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 300), Rotation = i * 30, ZIndex = 1, Parent = rays })
		UI.corner(r, 11)
	end
	local rs = Instance.new("UIScale")
	rs.Scale = 0.4
	rs.Parent = rays
	local chest = Sprite.new("Icon/chest")
	chest.AnchorPoint = Vector2.new(0.5, 0.5)
	chest.Position = UDim2.fromOffset(280, 190)
	chest.Size = UDim2.fromOffset(150, 150)
	chest.ScaleType = Enum.ScaleType.Fit
	chest.ZIndex = 3
	chest.Parent = stage
	local tap = Instance.new("TextButton")
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 10
	tap.Parent = stage
	local spin = true
	task.spawn(function()
		while spin and rays.Parent do
			rays.Rotation += 0.6
			task.wait(0.03)
		end
	end)
	-- 待っているあいだ、宝箱がぴょこぴょこ
	local idle = TweenService:Create(chest, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(280, 182) })
	idle:Play()
	local opened = false
	tap.Activated:Connect(function()
		if opened then
			return
		end
		opened = true
		idle:Cancel()
		hint.Text = ""
		tap:Destroy()
		task.spawn(function()
			-- ゆれる
			for i = 1, 6 do
				chest.Rotation = if i % 2 == 0 then -10 else 10
				Audio.sfx("hit")
				task.wait(0.07 + i * 0.01)
			end
			chest.Rotation = 0
			-- 開く：光って、ふたが開いた絵にかわる
			Sprite.apply(chest, "Icon/chest_open")
			Audio.sfx("fanfare")
			local fl = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = shade })
			TweenService:Create(fl, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			game:GetService("Debris"):AddItem(fl, 0.6)
			TweenService:Create(rs, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.3 }):Play()
			TweenService:Create(chest, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(280, 240), Size = UDim2.fromOffset(120, 120) }):Play()
			-- 報酬が宝箱から上に飛び出して、横に並ぶ
			local n = #items
			local gap = math.min(104, 540 / n)
			for i, it in items do
				local tx = 280 + (i - (n + 1) / 2) * gap
				local c = UI.frame({ BackgroundColor3 = if it[3] then Color3.fromRGB(120, 80, 20) else UI.C.well, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(280, 240), Size = UDim2.fromOffset(gap - 8, 92), ZIndex = 5, Parent = stage })
				UI.corner(c, 10)
				UI.stroke(c, if it[3] then UI.C.gold else Color3.fromRGB(255, 220, 120), if it[3] then 2.5 else 1.5, 0.2)
				local w = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 2), ZIndex = 6, Parent = c })
				local art = artSprite(it[1], 48)(w)
				art.ZIndex = 7
				UI.text({ Text = it[2], TextSize = 11, TextWrapped = true, TextColor3 = if it[3] then UI.C.gold else UI.C.text, Size = UDim2.new(1, -4, 0, 28), Position = UDim2.fromOffset(2, 62), ZIndex = 6, Parent = c })
				local sc = Instance.new("UIScale")
				sc.Scale = 0.2
				sc.Parent = c
				task.delay(0.15 + (i - 1) * 0.16, function()
					if not c.Parent then
						return
					end
					Audio.sfx(if it[3] then "fanfare" else "coin")
					TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(tx, 110) }):Play()
				end)
			end
			task.wait(0.5 + n * 0.16)
			UI.btn(stage, { text = "結果を見る", kind = "green", ts = 16, size = UDim2.fromOffset(180, 42), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, 0) }, function()
				spin = false
				close()
				if onDone then
					onDone()
				end
			end)
		end)
	end)
end

function P.reward(title: string, items, story: string?)
	local shade, close = ctx.overlay()
	Audio.sfx("fanfare")
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.max(360, #items * 116 + 60), 250), BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, Color3.fromRGB(96, 60, 140), Color3.fromRGB(40, 24, 70))
	UI.corner(box, 12)
	UI.stroke(box, UI.C.gold, 3, 0)
	-- 回る光（後ろ）
	local glow = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 230, 140), BackgroundTransparency = 0.75, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(#items * 116 + 40, 120), ZIndex = 1, Parent = box })
	UI.corner(glow, 60)
	UI.text({ Text = title, TextSize = 24, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 14), ZIndex = 3, Parent = box })
	UI.text({ Text = "報酬を受け取りました！", TextSize = 13, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 46), ZIndex = 3, Parent = box })
	if story then
		-- ストーリーの続き（次のクエストのせりふ・新しい章のあらすじ）
		box.Size = UDim2.fromOffset(box.Size.X.Offset, 250 + 64)
		local stt = UI.text({ Text = story, TextSize = 12, TextWrapped = true, TextColor3 = Color3.fromRGB(230, 220, 255), BackgroundTransparency = 0.5, BackgroundColor3 = Color3.fromRGB(12, 8, 30), Size = UDim2.new(1, -36, 0, 54), Position = UDim2.fromOffset(18, 190), ZIndex = 3, Parent = box })
		UI.corner(stt, 8)
		UI.pad(stt, 8, 4)
	end
	local row = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(#items * 116, 110), ZIndex = 3, Parent = box })
	for i, it in items do
		local c = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.3, Size = UDim2.fromOffset(104, 104), Position = UDim2.fromOffset((i - 1) * 116 + 6, 0), ZIndex = 3, Parent = row })
		UI.corner(c, 10)
		UI.stroke(c, Color3.fromRGB(255, 220, 120), 1.5, 0.3)
		-- 絵は上の枠（高さ72）の真ん中。モンスターは大きめ・アイコンは小さめにして見た目の大きさをそろえる
		local well = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), Position = UDim2.fromOffset(0, 4), ZIndex = 4, Parent = c })
		local isMon = string.sub(it[1], 1, 4) == "Mon/"
		local art = artSprite(it[1], if isMon then 76 else 50)(well)
		art.ZIndex = 5
		UI.text({ Text = it[2], TextSize = 12, TextWrapped = true, Size = UDim2.new(1, -6, 0, 26), Position = UDim2.fromOffset(3, 76), ZIndex = 4, Parent = c })
		local s = Instance.new("UIScale")
		s.Scale = 0
		s.Parent = c
		task.delay(0.25 + (i - 1) * 0.18, function()
			if c.Parent then
				Audio.sfx("coin")
				TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
	end
	UI.btn(box, { text = "OK", kind = "green", ts = 16, size = UDim2.fromOffset(160, 40), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -14) }, close)
	UI.pop(box)
	-- 光をゆらす
	task.spawn(function()
		local t0 = os.clock()
		while glow.Parent do
			local k = (math.sin((os.clock() - t0) * 3) + 1) / 2
			glow.BackgroundTransparency = 0.65 + k * 0.2
			task.wait(0.03)
		end
	end)
end
-- 報酬をアイコン＋個数で横にならべる（ダイヤ 150・銀のたまご ×1 など）。sz＝アイコンの大きさ
function P.rwChips(parent: Instance, rw, sz: number?, props)
	sz = sz or 18
	local f = UI.frame({ BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, sz + 6), Parent = parent })
	UI.hlist(f, 6)
	local list = {}
	if rw.gem then
		table.insert(list, { "Icon/gem", UI.fmt(rw.gem), UI.C.gem })
	end
	if rw.egg then
		table.insert(list, { "Misc/egg_" .. rw.egg, if sz < 16 then "×1" else (MQ.EGGN[rw.egg] or rw.egg) .. " ×1", Hatch.RANK_COL[rw.egg] or UI.C.gold })
	end
	if rw.tix then
		table.insert(list, { "Icon/ticket_any", (if sz < 16 then "×" else "共通チケット ×") .. rw.tix, Color3.fromRGB(130, 180, 255) })
	end
	if rw.coin then
		table.insert(list, { "Icon/coin", UI.fmt(rw.coin), UI.C.gold })
	end
	for i, x in list do
		local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(12, 10, 26), BackgroundTransparency = 0.35, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, sz + 6), LayoutOrder = i, Parent = f })
		UI.corner(c, (sz + 6) // 2)
		UI.pad(c, 6, 0)
		UI.hlist(c, 3)
		local ic = Sprite.new(x[1])
		ic.Size = UDim2.fromOffset(sz, sz)
		ic.Position = UDim2.fromOffset(0, 3)
		ic.LayoutOrder = 1
		ic.Parent = c
		UI.text({ Text = x[2], TextSize = math.floor(sz * 0.7), TextColor3 = x[3], AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, sz + 6), LayoutOrder = 2, Parent = c })
	end
	if props then
		for k, v in props do
			(f :: any)[k] = v
		end
	end
	return f
end
-- メインクエストの報酬 → アイコンの並び
function P.rwItems(rw)
	local it = {}
	if rw.gem then
		table.insert(it, { "Icon/gem", "ダイヤ ×" .. rw.gem })
	end
	if rw.egg then
		table.insert(it, { "Misc/egg_" .. rw.egg, MQ.EGGN[rw.egg] or rw.egg })
	end
	if rw.tix then
		table.insert(it, { "Icon/ticket_any", "共通チケット ×" .. rw.tix })
	end
	if rw.coin then
		table.insert(it, { "Icon/coin", fmt(rw.coin) .. " コイン" })
	end
	return it
end

function P.idle(c: number, hours: number, vip: boolean?)
	-- 真ん中に大きなコイン → 「+40 コイン」→ 説明（何時間分）→ 真ん中に受け取るボタン
	open("idle", "おかえりなさい！", 420, 190, function(body)
		local w = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Parent = body })
		local img = artSprite("Icon/coin", 60)(w)
		UI.pop(img)
		UI.text({ Text = "+" .. fmt(c) .. " コイン", TextSize = 26, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 66), Parent = body })
		local mins = math.floor(hours * 60 + 0.5)
		local span = if mins < 60 then mins .. "分" else string.format("%.1f時間", hours)
		UI.text({ Text = "放置中にモンスターたちが集めてくれました（" .. span .. "）", TextSize = 13, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 100), Parent = body })
		if vip then
			-- VIP：札と「2倍」を見せる
			local vb = Sprite.new("Icon/vip_badge")
			vb.Size = UDim2.fromOffset(53, 24)
			vb.AnchorPoint = Vector2.new(1, 0)
			vb.Position = UDim2.new(1, -4, 0, 4)
			vb.Parent = body
			UI.text({ Text = "放置報酬2倍！", TextSize = 12, TextColor3 = UI.C.gold, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(100, 14), Position = UDim2.new(1, -4, 0, 30), TextXAlignment = Enum.TextXAlignment.Right, Parent = body })
		end
		local br = bottomRow(body, 42)
		local bl = br:FindFirstChildOfClass("UIListLayout")
		if bl then
			bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
		UI.btn(br, { text = "受け取る", size = UDim2.fromOffset(200, 40) }, function()
			ctx.close()
		end)
	end)
end

--------------------------------------------------------------------------------
-- アップデートのお知らせ（バージョンが上がって最初に入ったときに1回）
function P.update()
	open("update", "アップデートのお知らせ", 520, 300, function(body)
		T(body, "Ver " .. Shop.VERSION, 24, UI.C.gold, { Size = UDim2.new(1, 0, 0, 30) })
		for i, n in Shop.NOTES do
			local t = if type(n) == "table" then n.t else n
			if type(n) == "table" and n.ic then
				local ni = Sprite.new(n.ic)
				ni.Size = UDim2.fromOffset(20, 20)
				ni.ResampleMode = Enum.ResamplerMode.Default
				ni.Position = UDim2.fromOffset(4, 36 + (i - 1) * 26)
				ni.Parent = body
			end
			UI.text({ Text = t, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -30, 0, 24), Position = UDim2.fromOffset(30, 34 + (i - 1) * 26), Parent = body })
		end
		UI.text({ Text = "※ 新しいバージョンが出たら、ゲームに入り直すと遊べます", TextSize = 11, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 40 + #Shop.NOTES * 26), Parent = body })
		local br = bottomRow(body)
		UI.btn(br, { text = "OK", kind = "green", size = UDim2.fromOffset(160, 38) }, function()
			ctx.act("seenVer")
			ctx.close()
		end)
	end)
end

-- ダイヤショップ（開発者製品。番号が 0 のパックは準備中）
local shopTab = "gem"
-- カードの角にかけるリボン（絵：Icon/rib_red・rib_gold・rib_purple）と、帯の上の文字
local function shopRibbon(card: Instance, kind: string, text: string)
	local r = Sprite.new("Icon/rib_" .. kind)
	r.Size = UDim2.fromOffset(112, 60)
	r.Position = UDim2.fromOffset(-12, -12)
	r.ZIndex = 8
	r.Parent = card
	local t = UI.text({ Text = text, TextSize = 12, TextColor3 = if kind == "gold" then Color3.fromRGB(80, 30, 10) else Color3.new(1, 1, 1), Size = UDim2.fromOffset(74, 26), Position = UDim2.fromOffset(14, 2), ZIndex = 9, Parent = r })
	if kind ~= "gold" then
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(40, 8, 20)
		st.Thickness = 1.5
		st.Parent = t
	end
	return r
end
-- 買ったもの：赤いスタンプ（Icon/stamp_done）を少し傾けて押す
local function shopStamp(card: Instance, x: number, y: number)
	local st = Sprite.new("Icon/stamp_done")
	st.Size = UDim2.fromOffset(70, 70)
	st.AnchorPoint = Vector2.new(0.5, 0.5)
	st.Position = UDim2.fromOffset(x, y)
	st.Rotation = -14
	st.ZIndex = 9
	st.Parent = card
	return st
end
-- アイコン＋数の札（ダイヤ×1000 など）を横にならべる
local function shopChips(parent: Instance, list, y: number, w: number)
	local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(10, y), Parent = parent })
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(math.floor((w - 6) / 2), 34)
	gl.CellPadding = UDim2.fromOffset(6, 6)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = f
	for i, x in list do
		local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(12, 8, 30), BackgroundTransparency = 0.25, LayoutOrder = i, Parent = f })
		UI.corner(c, 8)
		UI.stroke(c, x[3] or UI.C.edge, 1, 0.4)
		local ic = Sprite.new(x[1], false, x[4])
		ic.Size = UDim2.fromOffset(28, 28)
		ic.Position = UDim2.fromOffset(4, 3)
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Parent = c
		UI.text({ Text = x[2], TextSize = 14, TextColor3 = x[3] or UI.C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -38, 1, 0), Position = UDim2.fromOffset(36, 0), Parent = c })
	end
	return f
end
local RW = 600 -- 店員の右がわの幅（描くときに決まる）
function P.gemShop(tab: string?)
	shopTab = tab or shopTab
	open("gemShop", "ショップ", 860, 440, function(body0)
		local d = ctx.prof()
		-- 背景：お店の中（GachaBg/shop）。少し暗くしてカードを読みやすく
		local bg = Sprite.new("GachaBg/shop")
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.new(0.72, 0.72, 0.72)
		bg.Parent = body0
		-- 左：店員と吹き出し
		local LW = 150
		local girl = Sprite.new("GachaBg/girl")
		local _, gw, gh = Sprite.content("GachaBg/girl")
		local GH = math.min(BH - 70, 300)
		girl.Size = UDim2.fromOffset(math.floor(GH * (gw or 1) / (gh or 1)), GH)
		girl.AnchorPoint = Vector2.new(0.5, 1)
		girl.Position = UDim2.new(0, LW / 2, 1, 0)
		girl.ZIndex = 2
		girl.Parent = body0
		local allBought = true
		for _, p in Shop.PACKS do
			if Shop.packOpen(p) and not (d.bought and d.bought[p.key]) then
				allBought = false
			end
		end
		local say = if shopTab == "pack" then (if allBought then "いつもありがとう！\nまた来てね" else "今だけの限定パック、\n見ていってね！") elseif shopTab == "pass" then "一度買えば\nずっと効くよ！" else "まとめて買うほど\nお得だよ！"
		local bub = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 250, 236), Size = UDim2.fromOffset(LW - 6, 56), Position = UDim2.fromOffset(2, 0), ZIndex = 3, Parent = body0 })
		UI.corner(bub, 10)
		UI.stroke(bub, Color3.fromRGB(60, 34, 14), 2, 0)
		UI.text({ Text = say, TextSize = 13, TextWrapped = true, TextColor3 = Color3.fromRGB(70, 40, 16), Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(5, 0), ZIndex = 4, Parent = bub })
		-- 右：タブと中身
		RW = BW - LW - 8
		local right = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, RW, 1, 0), Position = UDim2.fromOffset(LW + 8, 0), ZIndex = 2, Parent = body0 })
		UI.tabs(right, { { "gem", "ダイヤ" }, { "pack", "お得パック" }, { "pass", "ゲームパス" } }, shopTab, function(k)
			shopTab = k
			P.refresh()
		end)
		local body = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40), Parent = right })
		if shopTab == "pack" then
			shopPacks(body, d)
			return
		elseif shopTab == "pass" then
			shopPasses(body, d)
			return
		end
		UI.text({ Text = "ダイヤはガチャ・クラスロール・たまごの即孵化・BOXの拡張に使えます", TextSize = 12, TextColor3 = UI.C.text, Size = UDim2.new(1, 0, 0, 16), Parent = body })
		local gap = 10
		local cw = math.floor((RW - gap * 2) / 3)
		for i, p in Shop.GEM_PACKS do
			local col, row = (i - 1) % 3, (i - 1) // 3
			local c = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(cw, 126), Position = UDim2.fromOffset(col * (cw + gap), 24 + row * 136), Parent = body })
			c.BackgroundTransparency = 0.15
			UI.grad(c, Color3.fromRGB(44, 36, 104), Color3.fromRGB(26, 20, 64))
			UI.corner(c, 10)
			UI.stroke(c, if p.best then UI.C.gold else UI.C.edge, if p.best then 3 else 1, if p.best then 0 else 0.4)
			if p.best then
				shopRibbon(c, "red", "いちばんお得")
			elseif i == 4 then
				shopRibbon(c, "gold", "人気")
			end
			-- パックの絵（tools/xmas_items.py の gp_1〜6）。無ければダイヤを積む
			local k = if Sprite.content("Icon/gp_" .. i) then 0 else (({ 1, 2, 3, 4, 6, 8 })[i] or 1)
			if k == 0 then
				local ic = Sprite.new("Icon/gp_" .. i)
				ic.Size = UDim2.fromOffset(50, 50)
				ic.AnchorPoint = Vector2.new(0.5, 0.5)
				ic.Position = UDim2.new(0.5, 0, 0, 26)
				ic.Parent = c
			end
			for j = 0, k - 1 do
				local ic = Sprite.new("Icon/gem")
				ic.Size = UDim2.fromOffset(26, 26)
				ic.AnchorPoint = Vector2.new(0.5, 0.5)
				ic.Position = UDim2.new(0.5, math.cos(j * 2.4) * j * 5, 0, 30 - math.sin(j * 2.4) * j * 3 - j * 2)
				ic.Parent = c
			end
			UI.text({ Text = fmt(p.gems + p.bonus), TextSize = 18, TextColor3 = UI.C.gem, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 50), Parent = c })
			UI.text({ Text = if p.bonus > 0 then "ボーナス +" .. fmt(p.bonus) else "", TextSize = 11, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 70), Parent = c })
			UI.btn(c, { text = if p.id ~= 0 then "R$ " .. fmt(p.rb) else "準備中", kind = if p.id ~= 0 then "green" else "gray", dis = p.id == 0, ts = 15, size = UDim2.new(1, -16, 0, 32), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -8) }, function()
				if p.id ~= 0 then
					MarketplaceService:PromptProductPurchase(game:GetService("Players").LocalPlayer, p.id)
				end
			end)
		end
	end)
end

-- お得パック：大きな絵・中身はアイコンの札・お得度・リボン。買ったものはスタンプ
shopPacks = function(body: Frame, d)
	local list = {}
	for _, p in Shop.PACKS do
		if Shop.packOpen(p) then
			table.insert(list, p)
		end
	end
	local gap = 12
	local n = math.max(#list, 2)
	local cw = math.floor((RW - gap * (n - 1)) / n)
	local EN = { white = "白", silver = "銀", gold = "金", red = "赤", pink = "ピンク", rainbow = "虹" }
	for i, p in list do
		local done = p.once and d.bought and (d.bought[p.key] or 0) > 0
		local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(40, 20, 70), BackgroundTransparency = 0.12, Size = UDim2.new(0, cw, 1, -4), Position = UDim2.fromOffset((i - 1) * (cw + gap), 2), Parent = body })
		UI.grad(c, Color3.fromRGB(120, 70, 170), Color3.fromRGB(40, 20, 70))
		UI.corner(c, 12)
		UI.stroke(c, UI.C.gold, 2.5, 0)
		shopRibbon(c, if p.till then "red" else "gold", if p.till then "限定" else "1回だけ")
		-- 絵
		local holder = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(104, 104), Position = UDim2.fromOffset(8, 22), Parent = c })
		artSprite(p.ic, 100)(holder)
		UI.text({ Text = p.n, TextSize = 17, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Size = UDim2.new(1, -124, 0, 40), Position = UDim2.fromOffset(116, 26), Parent = c })
		UI.text({ Text = if p.till then (p.tag or "") else "1人1回だけ", TextSize = 11, TextColor3 = Color3.fromRGB(255, 190, 190), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -124, 0, 14), Position = UDim2.fromOffset(116, 68), Parent = c })
		local v = Shop.packValue(p)
		if v >= 1.3 then
			local vb = UI.text({ Text = string.format("ダイヤ換算 約%.1f倍", v), TextSize = 12, TextColor3 = Color3.fromRGB(60, 30, 4), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(255, 214, 80), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(116, 88), Parent = c })
			UI.corner(vb, 10)
			UI.pad(vb, 8, 0)
		end
		if p.mon then
			local mh = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(70, 70), Position = UDim2.new(1, -4, 0, 4), ZIndex = 3, Parent = c })
			artSprite("Mon/" .. p.mon.id, 66, p.mon.shiny)(mh)
		end
		-- 中身の札
		local chips = {}
		if p.mon then
			table.insert(chips, { "Mon/" .. p.mon.id, "色違いノエル", Color3.fromRGB(255, 216, 74), p.mon.shiny })
		end
		if p.gems then
			table.insert(chips, { "Icon/gem", "×" .. fmt(p.gems), UI.C.gem })
		end
		if p.any then
			table.insert(chips, { "Icon/ticket_any", "×" .. p.any, Color3.fromRGB(150, 190, 255) })
		end
		for _, e in p.eggs or {} do
			table.insert(chips, { "Misc/egg_" .. e[1], (EN[e[1]] or "") .. "たまご×" .. e[2], Hatch.RANK_COL[e[1]] or UI.C.gold })
		end
		shopChips(c, chips, 130, cw - 20)
		UI.btn(c, { text = if done then "購入済み" elseif p.id ~= 0 then "R$ " .. fmt(p.rb) else "準備中", kind = if done or p.id == 0 then "gray" else "green", dis = done or p.id == 0, ts = 18, size = UDim2.new(1, -24, 0, 42), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -10) }, function()
			if p.id ~= 0 and not done then
				if p.pass then
					MarketplaceService:PromptGamePassPurchase(game:GetService("Players").LocalPlayer, p.id)
				else
					MarketplaceService:PromptProductPurchase(game:GetService("Players").LocalPlayer, p.id)
				end
			end
		end)
		if done then
			shopStamp(c, cw - 50, 120)
		end
	end
end

-- ゲームパス：買うとずっと効く。持っていれば「効果中」とスタンプ
shopPasses = function(body: Frame, d)
	local n = #Shop.PASSES
	local gap = 10
	local cw = math.floor((RW - gap * (n - 1)) / n)
	local RIB = { vip = { "red", "人気No.1" }, hatch = { "gold", "おすすめ" }, luck = { "purple", "お手ごろ" } }
	for i, p in Shop.PASSES do
		local has = Shop.has(d, p.key)
		local col = Color3.fromHex(p.col or "#ffd84a")
		local c = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.12, Size = UDim2.new(0, cw, 1, -4), Position = UDim2.fromOffset((i - 1) * (cw + gap), 2), Parent = body })
		UI.grad(c, Color3.fromRGB(60, 44, 120), Color3.fromRGB(24, 18, 60))
		UI.corner(c, 12)
		UI.stroke(c, col, 2.5, 0)
		local rb = RIB[p.key]
		if rb then
			shopRibbon(c, rb[1], rb[2])
		end
		local holder = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Parent = c })
		artSprite(p.ic, 80)(holder)
		UI.text({ Text = p.n, TextSize = 17, TextColor3 = col, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 100), Parent = c })
		UI.text({ Text = "ずっと効く", TextSize = 10, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 122), Parent = c })
		for j, line in p.d do
			UI.text({ Text = "・" .. line, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -16, 0, 32), Position = UDim2.fromOffset(10, 140 + (j - 1) * 32), Parent = c })
		end
		UI.btn(c, { text = if has then "効果中" elseif p.id ~= 0 then "R$ " .. fmt(p.rb) else "準備中", kind = if has then "sub" elseif p.id == 0 then "gray" else "green", dis = has or p.id == 0, ts = 17, size = UDim2.new(1, -20, 0, 40), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -8) }, function()
			if p.id ~= 0 and not has then
				MarketplaceService:PromptGamePassPurchase(game:GetService("Players").LocalPlayer, p.id)
			end
		end)
		if has then
			shopStamp(c, cw - 40, 50)
		end
	end
end

-- おすすめのパック（入ったときに1回）：大きな絵・中身・値段。「あとで」で閉じる
function P.offer(key: string)
	local p
	for _, x in Shop.PACKS do
		if x.key == key then
			p = x
		end
	end
	if not p or p.id == 0 then
		return
	end
	open("offer", p.n, 720, 340, function(body)
		local d = ctx.prof()
		local done = p.once and d.bought and (d.bought[p.key] or 0) > 0
		-- 背景：お店の中を少し暗く
		local bg = Sprite.new("GachaBg/shop")
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.new(0.6, 0.6, 0.6)
		bg.Parent = body
		-- 左：パックの絵。後ろで光の輪が回り、ふわふわ上下
		local LW = 250
		local au = Fx.sheetUI("hatch_aura", body, LW / 2, 150, 300, 2)
		au.keepAlpha = true
		au.l.ImageTransparency = 0.3
		au.loop(1.6)
		local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(210, 210), Position = UDim2.fromOffset(LW / 2, 150), ZIndex = 3, Parent = body })
		local art = artSprite(p.ic, 200)(holder)
		for _, c in holder:GetDescendants() do
			if c:IsA("GuiObject") then
				c.ZIndex = 3
			end
		end
		UI.pop(art)
		task.spawn(function()
			while holder.Parent do
				UI.tween(holder, 0.7, { Position = UDim2.fromOffset(LW / 2, 142) })
				task.wait(0.72)
				UI.tween(holder, 0.7, { Position = UDim2.fromOffset(LW / 2, 150) })
				task.wait(0.72)
			end
		end)
		-- 期限：赤い札で「あとN日」
		if p.till then
			local y, m, dd = string.match(p.till, "(%d+)-(%d+)-(%d+)")
			local endT = DateTime.fromUniversalTime(tonumber(y) :: number, tonumber(m) :: number, tonumber(dd) :: number, 14, 59, 59).UnixTimestamp
			local left = math.max(0, math.ceil((endT - os.time()) / 86400))
			local tg = UI.text({ Text = "12月31日まで　あと" .. left .. "日", TextSize = 14, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(LW / 2, 6), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, ZIndex = 5, Parent = body })
			if p.till ~= "2026-12-31" then
				tg.Text = "期間限定　あと" .. left .. "日"
			end
			UI.corner(tg, 8)
			UI.pad(tg, 10, 0)
			UI.stroke(tg, Color3.new(0, 0, 0), 2, 0)
		end
		-- 右：見出しのリボン → 中身 → 限定モンスター → ボタン
		local RW_ = BW - LW - 8
		local right = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, RW_, 1, 0), Position = UDim2.fromOffset(LW + 8, 0), ZIndex = 3, Parent = body })
		local rib = Sprite.new("Icon/rib_title")
		rib.Size = UDim2.fromOffset(310, 60)
		rib.AnchorPoint = Vector2.new(0.5, 0)
		rib.Position = UDim2.new(0.5, 0, 0, -4)
		rib.ZIndex = 3
		rib.Parent = right
		local rt = UI.text({ Text = if p.till then "期間限定！" else "おすすめ！", TextSize = 22, Size = UDim2.new(0.66, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), ZIndex = 4, Parent = rib })
		UI.stroke(rt, Color3.fromRGB(70, 8, 8), 2.5, 0)
		UI.pop(rib)
		-- お得度
		local val = Shop.packValue(p)
		if val >= 1.2 then
			local vt = UI.text({ Text = "お得度 約" .. string.format("%.1f", val) .. "倍", TextSize = 14, TextColor3 = Color3.fromRGB(60, 30, 6), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 60), BackgroundTransparency = 0, BackgroundColor3 = UI.C.gold, ZIndex = 5, Parent = right })
			UI.corner(vt, 8)
			UI.pad(vt, 8, 0)
			UI.stroke(vt, Color3.new(0, 0, 0), 2, 0)
		end
		local mx = if p.mon then RW_ - 130 else RW_ - 10
		for jj, line in Shop.packLines(p) do
			local lt = UI.text({ Text = "・" .. line, TextSize = 16, TextColor3 = if jj == 1 and p.mon then UI.C.gold else UI.C.text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(mx, 24), Position = UDim2.fromOffset(10, 64 + (jj - 1) * 30), ZIndex = 4, Parent = right })
			UI.stroke(lt, Color3.fromRGB(6, 8, 15), 1.5, 0)
			lt.TextTransparency = 1
			task.delay(0.15 * jj, function()
				if lt.Parent then
					UI.tween(lt, 0.3, { TextTransparency = 0 })
				end
			end)
		end
		-- 限定モンスター：光の輪の上で、ふわふわ
		if p.mon then
			local mcx, mcy = RW_ - 66, 160
			local au2 = Fx.sheetUI("hatch_aura", right, mcx, mcy, 170, 3)
			au2.keepAlpha = true
			au2.l.ImageTransparency = 0.25
			au2.loop(1.3)
			local mh = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(110, 110), Position = UDim2.fromOffset(mcx, mcy), ZIndex = 4, Parent = right })
			artSprite("Mon/" .. p.mon.id, 106, p.mon.shiny)(mh)
			for _, c in mh:GetDescendants() do
				if c:IsA("GuiObject") then
					c.ZIndex = 4
				end
			end
			local nt = UI.text({ Text = if p.mon.shiny then "色違い限定！" else "限定モンスター", TextSize = 12, TextColor3 = UI.C.gold, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(130, 16), Position = UDim2.fromOffset(mcx, mcy + 54), ZIndex = 5, Parent = right })
			UI.stroke(nt, Color3.fromRGB(6, 8, 15), 1.5, 0)
			task.spawn(function()
				while mh.Parent do
					UI.tween(mh, 0.6, { Position = UDim2.fromOffset(mcx, mcy - 8) })
					task.wait(0.62)
					UI.tween(mh, 0.6, { Position = UDim2.fromOffset(mcx, mcy) })
					task.wait(0.62)
				end
			end)
		end
		local br = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 1, -2), ZIndex = 4, Parent = right })
		UI.btn(br, { text = "あとで", kind = "sub", size = UDim2.fromOffset(110, 42), pos = UDim2.fromOffset(math.floor(RW_ / 2 - 180), 3) }, function()
			ctx.close()
		end)
		local go = UI.btn(br, { text = if done then "購入済み" else "R$ " .. fmt(p.rb) .. " で買う", kind = if done then "gray" else "green", dis = done, ts = 18, size = UDim2.fromOffset(240, 46), pos = UDim2.fromOffset(math.floor(RW_ / 2 - 60), 1) }, function()
			if done then
				return
			end
			if p.pass then
				MarketplaceService:PromptGamePassPurchase(game:GetService("Players").LocalPlayer, p.id)
			else
				MarketplaceService:PromptProductPurchase(game:GetService("Players").LocalPlayer, p.id)
			end
		end)
		if not done then
			-- 買うボタンは、どくどく大きくなったり小さくなったり
			local sc = Instance.new("UIScale")
			sc.Parent = go
			task.spawn(function()
				while go.Parent do
					UI.tween(sc, 0.45, { Scale = 1.06 })
					task.wait(0.5)
					UI.tween(sc, 0.45, { Scale = 1 })
					task.wait(0.5)
				end
			end)
		end
	end)
end

-- 公式コミュニティの参加特典（ショップの下のボタン・最初のバトルのあとに1回）
-- お知らせ（ベル）の一覧。items：{ n, sub, ic, k, open }。seen(k)＝今日見たか。pick(it)＝開く
function P.inbox(items, seen, pick)
	open("inbox", "お知らせ", 520, 340, function(body)
		local sf = UI.scroll(body, UDim2.fromScale(1, 1))
		local y = 0
		for _, it in items do
			local row = UI.button({ Text = "", Size = UDim2.new(1, -8, 0, 56), Position = UDim2.fromOffset(0, y), BackgroundColor3 = Color3.fromRGB(40, 30, 70), Parent = sf }, function()
				ctx.close()
				task.wait(0.2)
				pick(it)
			end)
			UI.corner(row, 10)
			if it.live then
				UI.stroke(row, UI.C.gold, 2, 0)
			end
			if it.ic and Sprite.content(it.ic) then
				local ic = Sprite.new(it.ic)
				ic.ScaleType = Enum.ScaleType.Fit
				ic.Size = UDim2.fromOffset(40, 40)
				ic.Position = UDim2.fromOffset(10, 8)
				ic.Parent = row
			end
			UI.text({ Text = it.n, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -150, 0, 20), Position = UDim2.fromOffset(60, 8), Parent = row })
			UI.text({ Text = it.sub or "", TextSize = 11, TextColor3 = if it.live then UI.C.gold else UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -150, 0, 16), Position = UDim2.fromOffset(60, 30), Parent = row })
			if not seen(it.k) and (it.k ~= "upd" or it.fresh) then
				local nw = UI.text({ Text = "NEW", TextSize = 10, BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(38, 16), Position = UDim2.new(1, -78, 0.5, 0), Parent = row })
				UI.corner(nw, 8)
			end
			UI.text({ Text = "見る ▶", TextSize = 12, TextColor3 = UI.C.gold, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(64, 20), Position = UDim2.new(1, -8, 0.5, 0), Parent = row })
			y += 62
		end
		if #items == 0 then
			UI.text({ Text = "お知らせはありません", TextSize = 13, TextColor3 = UI.C.mute, Size = UDim2.new(1, 0, 0, 40), Parent = sf })
		end
		UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 4), Position = UDim2.fromOffset(0, y), Parent = sf })
	end)
end

-- イベントの告知（shared/Config/News.luau）。左に絵、右に見出し・日時・あと何時間・説明
function P.news(ev, nowT: number)
	open("news", "イベントのお知らせ", 720, 410, function(body)
		local bg = Sprite.new("GachaBg/shop")
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.new(0.45, 0.45, 0.5)
		bg.Parent = body
		-- 左：絵（横長 2:1 をそのまま全部見せる）と、その下に説明。右：見出し・日時・あと何時間・ボタン
		local LW = 404
		local pic = Sprite.new(ev.img)
		pic.ScaleType = Enum.ScaleType.Fit
		pic.ResampleMode = Enum.ResamplerMode.Default
		pic.Size = UDim2.fromOffset(LW, LW / 2)
		pic.Position = UDim2.fromOffset(0, 4)
		pic.ZIndex = 2
		pic.Parent = body
		UI.corner(pic, 10)
		UI.stroke(pic, UI.C.gold, 2, 0)
		-- 絵がゆっくり大きくなる（にぎやかに）
		local sc = Instance.new("UIScale")
		sc.Parent = pic
		task.spawn(function()
			while pic.Parent do
				UI.tween(sc, 2.5, { Scale = 1.02 })
				task.wait(2.5)
				if not pic.Parent then
					break
				end
				UI.tween(sc, 2.5, { Scale = 1 })
				task.wait(2.5)
			end
		end)
		local right = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -LW - 14, 1, 0), Position = UDim2.fromOffset(LW + 14, 0), ZIndex = 2, Parent = body })
		local rib = Sprite.new("Icon/rib_title")
		rib.Size = UDim2.fromOffset(300, 56)
		rib.AnchorPoint = Vector2.new(0.5, 0)
		rib.Position = UDim2.new(0.5, 0, 0, -4)
		rib.ZIndex = 3
		rib.Parent = right
		local rt = UI.text({ Text = "イベント開催！", TextSize = 21, Size = UDim2.new(0.66, 0, 0, 32), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), ZIndex = 4, Parent = rib })
		UI.stroke(rt, Color3.fromRGB(70, 8, 8), 2.5, 0)
		UI.pop(rib)
		UI.text({ Text = ev.title, TextSize = 18, TextWrapped = true, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 54), ZIndex = 3, Parent = right })
		local tag = UI.text({ Text = ev.when, TextSize = 15, TextWrapped = true, TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(200, 40, 50), Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 110), ZIndex = 3, Parent = right })
		UI.noStroke(tag)
		UI.corner(tag, 12)
		local cd = UI.text({ Text = "", TextSize = 17, TextWrapped = true, TextColor3 = Color3.fromRGB(122, 224, 106), Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 166), ZIndex = 3, Parent = right })
		local t0 = os.clock()
		local function upd()
			local t = nowT + (os.clock() - t0)
			if t >= ev.t1 then
				cd.Text = "このイベントは終わりました"
			elseif t >= ev.t0 then
				cd.Text = "ただいま開催中！ 街に集まろう！"
			else
				local r = math.floor(ev.t0 - t)
				local d, h, m = math.floor(r / 86400), math.floor(r % 86400 / 3600), math.floor(r % 3600 / 60)
				cd.Text = "開始まで あと " .. (if d > 0 then d .. "日" else "") .. h .. "時間" .. m .. "分" .. (if d == 0 then (r % 60) .. "秒" else "")
			end
		end
		upd()
		task.spawn(function()
			while cd.Parent do
				task.wait(1)
				upd()
			end
		end)
		local desc = UI.text({ Text = ev.text, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UI.C.text, Size = UDim2.new(0, LW, 1, -(LW / 2 + 14)), Position = UDim2.fromOffset(0, LW / 2 + 12), ZIndex = 3, Parent = body })
		local dsz = Instance.new("UITextSizeConstraint")
		dsz.MinTextSize = 12
		dsz.MaxTextSize = 15
		dsz.Parent = desc
		desc.TextScaled = true -- 長い説明でも枠に収める（12〜15px）
		local okb = UI.btn(right, { text = "わかった！", kind = "gold", ts = 17, size = UDim2.new(1, 0, 0, 44), anchor = Vector2.new(0, 1), pos = UDim2.new(0, 0, 1, -4) }, function()
			ctx.close()
		end)
		if okb then
			okb.ZIndex = 3
		end
	end)
end

function P.grpOffer()
	local G = Shop.GROUP
	local d = ctx.prof()
	if not G or (d and d.grp) then
		return
	end
	open("grp", "公式コミュニティ 参加特典", 720, 340, function(body)
		-- 背景：お店の中を少し暗く。左に店員と吹き出し（ショップと同じ絵）
		local bg = Sprite.new("GachaBg/shop")
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = Color3.new(0.62, 0.62, 0.62)
		bg.Parent = body
		local LW = 150
		-- 左：神豹の姫はなちん（大きい絵 GachaBg/hana）。吹き出しのすぐ下に
		local hana = Sprite.new("GachaBg/hana")
		local _, hw, hh = Sprite.content("GachaBg/hana")
		local HH = math.min(BH - 62, 270)
		hana.Size = UDim2.fromOffset(math.floor(HH * (hw or 1) / (hh or 1)), HH)
		hana.AnchorPoint = Vector2.new(0.5, 0)
		hana.Position = UDim2.new(0, LW / 2, 0, 58)
		hana.ZIndex = 2
		hana.Parent = body
		local bub = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 250, 236), Size = UDim2.fromOffset(LW - 6, 56), Position = UDim2.fromOffset(2, 0), ZIndex = 3, Parent = body })
		UI.corner(bub, 10)
		UI.stroke(bub, Color3.fromRGB(60, 34, 14), 2, 0)
		UI.text({ Text = "参加してくれたら\nプレゼント！", TextSize = 13, TextWrapped = true, TextColor3 = Color3.fromRGB(70, 40, 16), Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(5, 0), ZIndex = 4, Parent = bub })
		-- 右：見出しのリボン → 3つの特典（後ろで光の輪が回る）→ ボタン
		local RW_ = BW - LW - 8
		local right = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(0, RW_, 1, 0), Position = UDim2.fromOffset(LW + 8, 0), ZIndex = 2, Parent = body })
		-- 見出し：横長の赤いリボン（Icon/rib_title）の上に文字
		local rib = Sprite.new("Icon/rib_title")
		rib.Size = UDim2.fromOffset(310, 60)
		rib.AnchorPoint = Vector2.new(0.5, 0)
		rib.Position = UDim2.new(0.5, 0, 0, -4)
		rib.ZIndex = 3
		rib.Parent = right
		local rt = UI.text({ Text = "無料プレゼント！", TextSize = 22, Size = UDim2.new(0.66, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), ZIndex = 4, Parent = rib })
		UI.stroke(rt, Color3.fromRGB(70, 8, 8), 2.5, 0)
		UI.pop(rib)
		UI.text({ Text = "コミュニティに参加するだけで、今すぐもらえる！", TextSize = 14, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 56), ZIndex = 3, Parent = right })
		local items = { { "Icon/gem", "ダイヤ ×" .. G.gems }, { "Icon/ticket_any", "共通チケット ×" .. G.any }, { "Misc/egg_rainbow", "虹のたまご ×1" } }
		local CW, GAP = 150, 12
		local x0 = (RW_ - (CW * 3 + GAP * 2)) / 2
		for i, it in items do
			local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(28, 22, 60), BackgroundTransparency = 0.1, Size = UDim2.fromOffset(CW, 136), Position = UDim2.fromOffset(x0 + (i - 1) * (CW + GAP), 80), ClipsDescendants = true, ZIndex = 3, Parent = right })
			UI.corner(c, 10)
			UI.stroke(c, UI.C.gold, 2.5, 0)
			-- 後ろで回る光（たまごの孵化と同じ絵）
			local au = Fx.sheetUI("hatch_aura", c, CW / 2, 52, 150, 3)
			au.keepAlpha = true
			au.l.ImageTransparency = 0.35
			au.loop(1.6)
			local im = Sprite.new(it[1])
			im.Size = UDim2.fromOffset(72, 72)
			im.AnchorPoint = Vector2.new(0.5, 0)
			im.Position = UDim2.new(0.5, 0, 0, 14)
			im.ZIndex = 5
			im.Parent = c
			local lt = UI.text({ Text = it[2], TextSize = 15, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -32), ZIndex = 5, Parent = c })
			UI.stroke(lt, Color3.fromRGB(6, 8, 15), 1.5, 0)
			task.delay(0.15 * i, function()
				if c.Parent then
					UI.pop(c)
				end
			end)
			-- ふわふわ上下（順番にずらす）
			task.spawn(function()
				task.wait(0.3 * i)
				while im.Parent do
					UI.tween(im, 0.6, { Position = UDim2.new(0.5, 0, 0, 8) })
					task.wait(0.62)
					UI.tween(im, 0.6, { Position = UDim2.new(0.5, 0, 0, 14) })
					task.wait(0.62)
				end
			end)
		end
		UI.text({ Text = "アップデートやイベントのお知らせも届きます（1人1回）", TextSize = 12, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 220), ZIndex = 3, Parent = right })
		-- うまくいかなかったときの理由（窓の下に出す。トーストは窓に隠れるので）
		local msg = UI.text({ Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(255, 140, 140), Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 240), ZIndex = 3, Parent = right })
		local br = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, 0, 0, 46), Position = UDim2.new(0, 0, 1, -2), ZIndex = 3, Parent = right })
		UI.btn(br, { text = "あとで", kind = "sub", size = UDim2.fromOffset(110, 42), pos = UDim2.fromOffset(math.floor(RW_ / 2 - 180), 2) }, function()
			ctx.close()
		end)
		local go = UI.btn(br, { text = "参加して受け取る", kind = "gold", ts = 18, size = UDim2.fromOffset(240, 46), pos = UDim2.fromOffset(math.floor(RW_ / 2 - 60), 0) }, function()
			msg.Text = "確認しています…"
			local ok, why = ctx.grpJoin()
			if ok then
				ctx.close()
			else
				msg.Text = why or "参加が確認できませんでした。もう一度押してね"
			end
		end)
		-- 受け取るボタンは、どくどく大きくなったり小さくなったり
		local sc = Instance.new("UIScale")
		sc.Parent = go
		task.spawn(function()
			while go.Parent do
				UI.tween(sc, 0.45, { Scale = 1.06 })
				task.wait(0.5)
				UI.tween(sc, 0.45, { Scale = 1 })
				task.wait(0.5)
			end
		end)
	end)
end

-- ガチャのモンスターを押したとき：スキル・技・奥義を窓の上に重ねて出す（シークレットは当てるまで秘密）
local GWZT = { multi = "近くの敵%d体", volley = "%d連射", single = "単体に大ダメージ", aoe = "着弾地点の周り", line = "直線上を貫く", field = "まわりの敵まとめて", all = "画面中の敵ぜんぶ" }
gachaInfo = function(body: Frame, id: string, hid: boolean)
	local old = body:FindFirstChild("GachaInfo")
	if old then
		old:Destroy()
	end
	local m = Monsters[id] or { n = id, r = "Common", el = "Light" }
	local M = Skills[id]
	local dim = Instance.new("TextButton")
	dim.Name = "GachaInfo"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.35
	dim.Size = UDim2.new(1, 0, 1, 0)
	dim.ZIndex = 50
	dim.Parent = body
	dim.Activated:Connect(function()
		dim:Destroy()
	end)
	local CH = math.min(BH - 60, 260)
	local card = UI.frame({ BackgroundColor3 = UI.C.card2, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(560, CH), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 51, Parent = dim })
	UI.corner(card, 12)
	UI.stroke(card, if m.sec then Color3.fromRGB(255, 224, 102) else UI.C.edge, 2, 0)
	local block = Instance.new("TextButton") -- カードの中を押しても閉じないように
	block.Text = ""
	block.BackgroundTransparency = 1
	block.Size = UDim2.fromScale(1, 1)
	block.Parent = card
	-- 左：技を見るステージ（モンスターと、的のスライム3体）
	local SW, SH = 250, CH - 66
	local stage = UI.frame({ BackgroundColor3 = Color3.fromRGB(14, 18, 40), Size = UDim2.fromOffset(SW, SH), Position = UDim2.fromOffset(10, 22), ClipsDescendants = true, Parent = card })
	UI.corner(stage, 10)
	UI.grad(stage, Color3.fromRGB(34, 40, 86), Color3.fromRGB(12, 14, 32))
	local floorY = SH - 26
	UI.frame({ BackgroundColor3 = Color3.fromRGB(60, 70, 130), BackgroundTransparency = 0.6, Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromOffset(0, floorY), Parent = stage })
	local _, mw, mh = Sprite.content("Mon/" .. id)
	local k = math.min(96 / math.max(mw, 1), (SH - 40) / math.max(mh, 1), 1.6)
	local me = Sprite.new("Mon/" .. id)
	me.Size = UDim2.fromOffset(mw * k, mh * k)
	me.AnchorPoint = Vector2.new(0.5, 0.97)
	local meX = 58
	me.Position = UDim2.fromOffset(meX, floorY)
	me.ZIndex = 3
	me.Parent = stage
	if hid then
		me.ImageColor3 = Color3.new(0, 0, 0)
	end
	local foes = {}
	local foeEl = ({ Fire = "Grass", Water = "Fire", Grass = "Water", Light = "Dark", Dark = "Light" })[m.el] or "Grass"
	for i = 1, 3 do
		local f = Sprite.new("Mon/slime_" .. foeEl, true)
		local _, fw, fh = Sprite.content("Mon/slime_" .. foeEl)
		f.Size = UDim2.fromOffset(fw * 0.75, fh * 0.75)
		f.AnchorPoint = Vector2.new(0.5, 0.97)
		local fx, fy = SW - 30 - (i - 1) % 2 * 34, floorY - (i - 1) * 16 + (if i == 3 then 26 else 0)
		f.Position = UDim2.fromOffset(fx, fy)
		f.ZIndex = 2
		f.Parent = stage
		foes[i] = { l = f, x = fx, y = fy - fh * 0.3 }
	end
	UI.text({ Text = (if hid then "？？？" else m.n), TextSize = 13, TextColor3 = if m.sec then Color3.fromRGB(255, 224, 102) else Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(SW - 12, 16), Position = UDim2.fromOffset(8, 4), ZIndex = 8, Parent = stage })
	local rr = G.RAR[m.r] and G.RAR[m.r].n or m.r
	local el = G.EL[m.el] and G.EL[m.el].n or ""
	UI.text({ Text = (if m.sec then "★シークレット" else rr) .. "・" .. (if hid then "？" else el) .. "属性", TextSize = 9, TextColor3 = if m.sec then Color3.fromRGB(255, 224, 102) else (UI.RARITY[m.r] or UI.C.sub), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(SW - 12, 12), Position = UDim2.fromOffset(8, 20), ZIndex = 8, Parent = stage })
	local cap = UI.text({ Text = "", TextSize = 15, TextColor3 = Color3.fromRGB(255, 236, 150), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 36), ZIndex = 9, TextTransparency = 1, Parent = stage })
	UI.noStroke(cap) -- UI.text の縁取りは消す（消し忘れると、字幕が消えたあとも黒い縁だけ残る）
	local cs = Instance.new("UIStroke")
	cs.Thickness = 2
	cs.Color = Color3.fromRGB(10, 8, 24)
	cs.Parent = cap
	local flash = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = stage })
	local ek = string.lower(m.el or "light")
	local secK = M and M.sec or (if m.sec then string.sub(id, 4) else nil)
	local function sheetName(kind: string): string
		local sn = if secK then "sec_" .. secK .. "_" .. kind else nil
		if sn and Fx.hasSheet(sn) then
			return sn
		end
		return (if kind == "waza" then "hit_" else "ult_") .. ek
	end
	local ELC = { fire = Color3.fromRGB(255, 120, 60), water = Color3.fromRGB(90, 170, 255), grass = Color3.fromRGB(110, 220, 100), light = Color3.fromRGB(255, 236, 140), dark = Color3.fromRGB(170, 90, 230) }
	local busy = false
	local function say(t: string)
		cap.Text = t
		cap.TextTransparency = 0
		cs.Transparency = 0
		task.delay(1.4, function()
			if cap.Parent and cap.Text == t then
				UI.tween(cap, 0.3, { TextTransparency = 1 })
				UI.tween(cs, 0.3, { Transparency = 1 })
			end
		end)
	end
	local function lunge()
		UI.tween(me, 0.12, { Position = UDim2.fromOffset(meX + 16, floorY - 6) })
		task.delay(0.14, function()
			if me.Parent then
				UI.tween(me, 0.2, { Position = UDim2.fromOffset(meX, floorY) })
			end
		end)
	end
	local function shake(f)
		local x0 = f.x
		for j = 1, 4 do
			task.delay(j * 0.04, function()
				if f.l.Parent then
					f.l.Position = UDim2.fromOffset(x0 + (if j % 2 == 0 then 3 else -3) * (if j == 4 then 0 else 1), f.l.Position.Y.Offset)
				end
			end)
		end
	end
	local function playWaza()
		if busy or not M then
			return
		end
		busy = true
		say("技：" .. M.wz.n)
		lunge()
		local sn = sheetName("waza")
		local t = M.wz.t
		local targets = if t == "single" then { foes[1] } elseif t == "aoe" or t == "field" then { foes[2] } else foes
		local n = if t == "volley" or t == "multi" then math.max(1, math.min(M.wz.k or 3, 6)) else #targets
		for j = 1, n do
			task.delay(0.15 + (j - 1) * 0.16, function()
				if not stage.Parent then
					return
				end
				local f = targets[(j - 1) % #targets + 1]
				local sz = if t == "field" then 230 elseif t == "aoe" then 170 elseif t == "single" then 140 else 100
				Fx.sheetUI(sn, stage, f.x, f.y, sz, 6).play(0, 8, 0.45, true)
				shake(f)
				if t == "aoe" or t == "field" then
					for _, g in foes do
						shake(g)
					end
				end
			end)
		end
		task.delay(0.15 + n * 0.16 + 0.4, function()
			busy = false
		end)
	end
	local function playOugi()
		if busy or not M then
			return
		end
		busy = true
		say("奥義：" .. M.ou.n)
		flash.BackgroundColor3 = ELC[ek] or Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0.3
		UI.tween(flash, 0.5, { BackgroundTransparency = 1 })
		Fx.sheetUI("charge", stage, meX, floorY, 120, 4, true).play(0, 8, 0.5, true)
		task.delay(0.45, function()
			if not stage.Parent then
				return
			end
			lunge()
			Fx.sheetUI(sheetName("ult"), stage, SW - 60, floorY - 50, 230, 6).play(0, 8, 0.9, true)
			for _, g in foes do
				shake(g)
			end
			flash.BackgroundColor3 = Color3.new(1, 1, 1)
			flash.BackgroundTransparency = 0.5
			UI.tween(flash, 0.35, { BackgroundTransparency = 1 })
		end)
		task.delay(1.6, function()
			busy = false
		end)
	end
	if not hid and M then
		local bw = (SW - 6) / 2
		UI.btn(card, { text = "技を見る", kind = "sub", ts = 13, size = UDim2.fromOffset(bw, 32), pos = UDim2.fromOffset(10, CH - 40) }, playWaza)
		UI.btn(card, { text = "奥義を見る", kind = "gold", ts = 13, size = UDim2.fromOffset(bw, 32), pos = UDim2.fromOffset(16 + bw, CH - 40) }, playOugi)
		task.delay(0.3, playWaza)
	else
		UI.text({ Text = "当てると技が見られます", TextSize = 11, TextColor3 = UI.C.mute, Size = UDim2.fromOffset(SW, 32), Position = UDim2.fromOffset(10, CH - 40), Parent = card })
	end
	local sf = UI.scroll(card, UDim2.new(1, -284, 1, -46), UDim2.fromOffset(272, 36))
	UI.vlist(sf, 5)
	if hid or not M then
		UI.text({ Text = if hid then "当てるまでのお楽しみ！\nシークレットだけの専用の技と奥義を持っています。" else "技のデータがありません", TextSize = 12, TextColor3 = UI.C.lav, TextWrapped = true, Size = UDim2.new(1, -6, 0, 60), Parent = sf })
	else
		local wz = string.format(GWZT[M.wz.t] or "", M.wz.k or 0)
		local blocks = {
			{ "スキル", "常に発動", M.sk[1], M.sk[2], false },
			{ "技", "通常攻撃5回ごと", M.wz.n, "攻撃力×" .. M.wz.m .. "（" .. wz .. "）" .. (if M.wz.d then "・" .. M.wz.d else ""), false },
			{ "奥義", "技5回ごと", M.ou.n, M.ou.d .. "（攻撃力×" .. M.ou.m .. "）", true },
		}
		for i, b in blocks do
			local f = UI.frame({ BackgroundColor3 = if b[5] then UI.C.on else UI.C.well, BackgroundTransparency = if b[5] then 0.86 else 0.5, Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = sf })
			UI.corner(f, 8)
			UI.pad(f, 8, 5)
			UI.vlist(f, 1)
			UI.text({ Text = b[1] .. "  <font size=\"9\" color=\"#a99cc8\">" .. b[2] .. "</font>", RichText = true, TextSize = 10, TextColor3 = UI.C.on, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 13), LayoutOrder = 1, Parent = f })
			UI.text({ Text = b[3], TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2, Parent = f })
			UI.text({ Text = b[4], TextSize = 10, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 3, Parent = f })
		end
	end
	local x = Instance.new("TextButton")
	x.Text = "×"
	x.Font = Enum.Font.GothamBold
	x.TextSize = 18
	x.TextColor3 = Color3.new(1, 1, 1)
	x.BackgroundColor3 = UI.C.red
	x.Size = UDim2.fromOffset(34, 32)
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -4, 0, 4)
	x.Parent = card
	UI.corner(x, 6)
	x.Activated:Connect(function()
		dim:Destroy()
	end)
	UI.text({ Text = "まわりを押すと閉じる", TextSize = 9, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 12), Position = UDim2.fromOffset(12, 6), Parent = card })
end

-- ガチャのバナーの絵（背景・目玉の光・出るモンスター）。ガチャ画面と街の看板で同じものを使う
function P.gachaArt(parent: GuiObject, GC: any, w: number, h: number): Frame
	local ban = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Size = UDim2.fromOffset(w, h), Parent = parent })
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if GC.sky then
		-- 背景の絵がまだないガチャ：空のグラデーション（上から下へ）
		local ks = {}
		for i, c in GC.sky do
			table.insert(ks, ColorSequenceKeypoint.new((i - 1) / (#GC.sky - 1), hex(c)))
		end
		g.Color = ColorSequence.new(ks)
	else
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 42)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(26, 26, 74)), ColorSequenceKeypoint.new(0.74, Color3.fromRGB(42, 58, 106)), ColorSequenceKeypoint.new(0.76, Color3.fromRGB(223, 232, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(184, 200, 240)) })
	end
	g.Parent = ban
	if GC.bg and GC.bg ~= "" then
		local bg = Sprite.new(GC.bg)
		bg.Size = UDim2.fromScale(1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ZIndex = 1
		if GC.dim then
			bg.ImageColor3 = Color3.new(GC.dim, GC.dim, GC.dim)
			-- 下を暗く：キャラの足もとと文字を見やすく
			local sh = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 0.35), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), ZIndex = 1, Parent = ban })
			local sg = Instance.new("UIGradient")
			sg.Rotation = 90
			sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.45) })
			sg.Parent = sh
		end
		bg.Parent = ban
	elseif not GC.sky then
		local moon = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 246, 208), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0.88, 0, 0.16, 0), Parent = ban })
		UI.corner(moon, 999)
	end
	for j = #GC.banner, 1, -1 do
		local bn = GC.banner[j]
		local x = GC.pool[bn[1]]
		local _, w = Sprite.content("Mon/" .. x.id)
		local sz = math.min(bn[5] or 270, math.max(60, (w or 64) * bn[4]))
		local isPick = table.find(GC.pick, bn[1]) ~= nil
		if isPick and GC.glow then
			-- 目玉の後ろに、ぼんやりした光の輪（3重）
			for gi, tr in { 0.86, 0.78, 0.7 } do
				local r = sz * (1.05 - gi * 0.18)
				local c = UI.frame({ BackgroundColor3 = hex(GC.glow), BackgroundTransparency = tr, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(r, r), Position = UDim2.new(bn[2], 0, bn[3], -sz * 0.42), ZIndex = 2, Parent = ban })
				UI.corner(c, 999)
			end
		end
		-- 大きく出すので、細かい絵（MonHD）があればそちらを使う
		local hd = if Sprite.rectOf("MonHD/" .. x.id) and sz > (w or 64) * 1.3 then "MonHD/" .. x.id else "Mon/" .. x.id
		local img = Sprite.new(hd)
		img.Size = UDim2.fromOffset(sz, sz)
		img.AnchorPoint = Vector2.new(0.5, 1)
		img.Position = UDim2.fromScale(bn[2], bn[3])
		img.ZIndex = 3 + (#GC.banner - j)
		img.Parent = ban
		if Fx.ORN[x.id] then
			-- 絵と同じ場所に重ねた入れもの（奥を回る間は小さく薄くして、うしろにいるように見せる）
			local fr = Instance.new("Frame")
			fr.BackgroundTransparency = 1
			fr.Size = img.Size
			fr.AnchorPoint = img.AnchorPoint
			fr.Position = img.Position
			fr.ZIndex = img.ZIndex
			fr.Parent = ban
			local bk = fr
			Fx.ornament(bk, fr, img.ZIndex, img.ZIndex, Fx.ORN[x.id], sz / 2, sz * 0.5, sz * 0.36, sz * 0.07, sz / 120)
		end
		if isPick and GC.newTag then
			local m = Monsters[x.id]
			local tg = UI.text({ Text = "NEW! " .. (if m and m.r == "Ultra" then "ウルトラレア" else "") .. " " .. x.p .. "%", TextSize = 13, TextColor3 = Color3.fromRGB(255, 236, 140), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(150, 18), Position = UDim2.new(bn[2], 0, bn[3], -sz * 0.86), ZIndex = 12, Parent = ban })
			tg.TextStrokeTransparency = 0
			tg.TextStrokeColor3 = Color3.fromRGB(120, 30, 0)
		end
	end
	return ban
end

-- ミッドナイトガチャ（クリスマス限定）
local gachaKey = Shop.ORDER[1]
-- 天井の交換：目玉を1体えらぶ
function P.gachaSwap(GC)
	local shade, close = ctx.overlay()
	local n = #GC.pick
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.max(320, n * 150 + 40), 290), BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, Color3.fromRGB(70, 40, 110), Color3.fromRGB(24, 16, 50))
	UI.corner(box, 12)
	UI.stroke(box, UI.C.gold, 3, 0)
	UI.text({ Text = "どの目玉と交換しますか？", TextSize = 20, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 12), Parent = box })
	UI.text({ Text = "ガチャポイントを" .. Shop.PITY .. "使います", TextSize = 12, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 40), Parent = box })
	for k, i in GC.pick do
		local id = GC.pool[i].id
		local m = Monsters[id] or { n = id }
		local c = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.3, Size = UDim2.fromOffset(140, 180), Position = UDim2.new(0.5, (k - 1 - (n - 1) / 2) * 150 - 70, 0, 62), Parent = box })
		UI.corner(c, 10)
		local well = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 110), Parent = c })
		artSprite("Mon/" .. id, 100)(well)
		UI.text({ Text = m.n, TextSize = 11, TextWrapped = true, TextColor3 = UI.C.on, Size = UDim2.new(1, -6, 0, 28), Position = UDim2.fromOffset(3, 110), Parent = c })
		UI.btn(c, { text = "これにする", kind = "gold", ts = 13, size = UDim2.new(1, -16, 0, 30), pos = UDim2.new(0, 8, 1, -36) }, function()
			ctx.confirm(m.n .. "と交換しますか？", "ガチャポイントを" .. Shop.PITY .. "使います", "交換する", function()
				local res = ctx.act("gswap", GC.key, id)
				if res and res.ok then
					close()
					ctx.close()
					Hatch.gacha(res.list, function()
						P.gacha()
					end, GC.key)
				end
			end)
		end)
	end
	UI.btn(box, { text = "やめる", kind = "sub", ts = 14, size = UDim2.fromOffset(120, 32), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -10) }, function()
		close()
	end)
end
function P.gacha(gk: string?)
	gachaKey = gk or gachaKey
	if not Shop.GACHAS[gachaKey] then
		gachaKey = Shop.ORDER[1]
	end
	open("gacha", "ガチャ", 860, 452, function(body0)
		local GC = Shop.GACHAS[gachaKey]
		local d = ctx.prof()
		-- 上：ガチャの切りかえタブ
		local tabs = {}
		for _, k in Shop.ORDER do
			table.insert(tabs, { k, Shop.GACHAS[k].tab })
		end
		UI.tabs(body0, tabs, gachaKey, function(k)
			gachaKey = k
			P.refresh()
		end)
		local body = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -32), Position = UDim2.fromOffset(0, 32), Parent = body0 })
		local BH = BH - 32
		local lw = BW - 270
		-- 左：バナー（夜空・雪原・出るモンスター）
		local ban = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromOffset(lw, BH - 64), Parent = body })
		UI.corner(P.gachaArt(ban, GC, lw, BH - 64), 12)
		UI.stroke(ban, Color3.fromRGB(138, 216, 255), 1.5, 0.4)
		UI.text({ Text = GC.tag or "", TextSize = 13, TextColor3 = hex(GC.tagCol or "#ff6a6a"), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(300, 16), Position = UDim2.fromOffset(14, 8), ZIndex = 5, Parent = ban })
		local ttl = UI.text({ Text = GC.name, TextSize = if GC.gold then 34 else 28, TextColor3 = if GC.gold then Color3.fromRGB(255, 226, 120) else Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(400, 34), Position = UDim2.fromOffset(14, 24), ZIndex = 13, Parent = ban })
		ttl.TextStrokeTransparency = 0.1
		ttl.TextStrokeColor3 = if GC.gold then Color3.fromRGB(110, 20, 0) else Color3.new(0, 0, 0)
		UI.text({ Text = GC.period, TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(300, 14), Position = UDim2.fromOffset(14, 58), ZIndex = 5, Parent = ban })
		local pk = {}
		for _, i in GC.pick do
			local fe = Monsters[GC.pool[i].id]
			table.insert(pk, (fe and fe.n or "") .. "（" .. GC.pool[i].p .. "%）")
		end
		local pkt = UI.text({ Text = "ピックアップ：" .. table.concat(pk, "・"), TextSize = 12, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 1, -22), ZIndex = 9, Parent = ban })
		pkt.TextStrokeTransparency = 0.2
		pkt.TextStrokeColor3 = Color3.new(0, 0, 0)
		-- 天井：ガチャポイント（100で目玉と交換）
		local gp = (d.gpt and d.gpt[GC.key]) or 0
		local pbox = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 16, 40), BackgroundTransparency = 0.25, Size = UDim2.fromOffset(150, 52), Position = UDim2.fromOffset(12, 78), ZIndex = 14, Parent = ban }) -- 左上（タイトルの下）。右上は目玉の「NEW!」と重なる
		UI.corner(pbox, 8)
		UI.stroke(pbox, UI.C.gold, 1.5, 0.2)
		UI.text({ Text = "ガチャポイント " .. math.min(gp, 999) .. "/" .. Shop.PITY, TextSize = 12, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 3), ZIndex = 15, Parent = pbox })
		UI.btn(pbox, { text = "目玉と交換", kind = if gp >= Shop.PITY then "gold" else "sub", dis = gp < Shop.PITY, ts = 12, size = UDim2.new(1, -12, 0, 26), pos = UDim2.fromOffset(6, 21) }, function()
			P.gachaSwap(GC)
		end)
		-- 右：出るモンスターと確率
		local R = UI.frame({ BackgroundColor3 = UI.C.card2, BackgroundTransparency = 0.1, Size = UDim2.fromOffset(260, BH - 64), Position = UDim2.fromOffset(lw + 10, 0), Parent = body })
		UI.corner(R, 10)
		UI.text({ Text = "出るモンスター（" .. #GC.pool .. "種）", TextSize = 12, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 4), Parent = R })
		local SECC = Color3.fromRGB(255, 224, 102)
		local sf = UI.scroll(R, UDim2.new(1, 0, 1, -62), UDim2.fromOffset(0, 22))
		local yy = 0
		for i, x in GC.pool do
			if GC.nPick and i == GC.nPick + 1 then
				UI.text({ Text = "── 既存のモンスター ──", TextSize = 10, TextColor3 = UI.C.lav, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, yy), Parent = sf })
				yy += 20
			end
			local m = Monsters[x.id] or { n = x.id, r = "Common", el = "Light" }
			local hid = m.sec and not d.dex[x.id] -- シークレットは当てるまで ？？？
			local row = UI.frame({ BackgroundColor3 = SECC, BackgroundTransparency = if m.sec then 0.85 else 1, Size = UDim2.new(1, -12, 0, 44), Position = UDim2.fromOffset(6, yy), Parent = sf })
			yy += 46
			local well = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(42, 42), Parent = row })
			artSprite("Mon/" .. x.id, 40)(well)
			if hid then
				for _, c in well:GetDescendants() do
					if c:IsA("ImageLabel") then
						c.ImageColor3 = Color3.new(0, 0, 0)
					end
				end
			end
			UI.text({ Text = (if hid then "？？？" else m.n) .. (if d.dex[x.id] then " ○" else ""), TextSize = 13, TextColor3 = if m.sec then SECC else Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 0, 18), Position = UDim2.fromOffset(48, 2), Parent = row })
			UI.text({ Text = (if m.sec then "★シークレット" else (G.RAR[m.r] and G.RAR[m.r].n or m.r)) .. "・" .. (if hid then "？" else (G.EL[m.el] and G.EL[m.el].n or "")) .. "属性", TextSize = 10, TextColor3 = if m.sec then SECC else (UI.RARITY[m.r] or UI.C.sub), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 0, 14), Position = UDim2.fromOffset(48, 22), Parent = row })
			UI.text({ Text = x.p .. "%", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(50, 44), Position = UDim2.new(1, -50, 0, 0), Parent = row })
			-- 押すとそのモンスターのスキル・技・奥義を見られる
			local hit = Instance.new("TextButton")
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 5
			hit.Parent = row
			hit.Activated:Connect(function()
				UI.click()
				gachaInfo(body, x.id, hid)
			end)
		end
		UI.text({ Text = "モンスターを押すと技が見られます\n10回でミシック以上1体確定・" .. Shop.PITY .. "回で目玉と交換" .. (if GC.key == "xmas" then "・★シークレットは超ラッキー！" else ""), TextSize = 10, TextColor3 = UI.C.gold, TextWrapped = true, Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 1, -36), Parent = R })
		-- 下：引くボタン
		local tkE = (d.tickets and d.tickets[GC.key]) or 0
		local tkA = (d.tickets and d.tickets.any) or 0
		local tk = tkE + tkA -- イベントのチケットを先に使い、なければ共通チケット
		local bw3 = 210
		local pull_
		local function pull(n, useT)
			-- 押してすぐ引かないように、ひと呼吸おいて確認する
			local cost = if useT then nil elseif n == 10 then GC.cost10 else GC.cost
			if not useT and d.gems < cost then
				ctx.toast("ダイヤが足りません")
				P.gemShop()
				return
			end
			local tkTxt = if tkE >= n then "ガチャチケット" .. n .. "枚" elseif tkE > 0 then "ガチャチケット" .. tkE .. "枚＋共通チケット" .. (n - tkE) .. "枚" else "共通チケット" .. n .. "枚"
			ctx.confirm(if useT then "チケットで" .. n .. "回引きますか？" else n .. "回引きますか？", if useT then tkTxt .. "を使います（のこり" .. tk .. "枚）" .. (if n == 10 then "・ミシック以上1体確定" else "") elseif n == 10 then "ダイヤ" .. cost .. "を使います（ミシック以上1体確定）" else "ダイヤ" .. cost .. "を使います", n .. "回引く", function()
				pull_(n, useT)
			end, if cost then { price = { "gem", cost } } else nil)
		end
		function pull_(n, useT)
			local res = ctx.act("gacha", n, { t = useT == true, k = gachaKey })
			if res and res.ok then
				ctx.close()
				Hatch.gacha(res.list, function()
					P.gacha()
				end, gachaKey)
			elseif res and res.needGems then
				P.gemShop()
			end
		end
		local bx = (BW - bw3 * 3 - 20) / 2
		-- チケット：1回と10回（のこりの枚数はボタンの上に）
		local hw = math.floor((bw3 - 6) / 2)
		local tb = UI.btn(body, { text = "　　 1回", kind = "green", dis = tk < 1, ts = 14, size = UDim2.fromOffset(hw, 48), pos = UDim2.new(0, bx, 1, -52) }, function()
			pull(1, true)
		end)
		local t10 = UI.btn(body, { text = "10回", kind = "green", dis = tk < 10, ts = 14, size = UDim2.fromOffset(hw, 48), pos = UDim2.new(0, bx + hw + 6, 1, -52) }, function()
			pull(10, true)
		end)
		if tk >= 10 then
			UI.badge(t10, "ミシック以上1体確定", UI.C.red)
		end
		UI.text({ Text = "チケット のこり" .. tk .. "枚", TextSize = 11, TextColor3 = UI.C.gold, Size = UDim2.fromOffset(bw3, 14), Position = UDim2.new(0, bx, 1, -68), Parent = body })
		local ti = Sprite.new(if tkE < 1 and tkA > 0 then "Icon/ticket_any" else (GC.ticket or "Icon/ticket_xmas"))
		ti.Size = UDim2.fromOffset(34, 34)
		ti.AnchorPoint = Vector2.new(0, 0.5)
		ti.Position = UDim2.new(0, 8, 0.5, 0)
		ti.ZIndex = tb.ZIndex + 1
		ti.Parent = tb
		local ti10 = ti:Clone()
		ti10.Position = UDim2.new(0, 4, 0.5, 0)
		ti10.Size = UDim2.fromOffset(26, 26)
		ti10.ZIndex = t10.ZIndex + 1
		ti10.Parent = t10
		UI.btn(body, { text = "1回", kind = "sub", ts = 17, price = { "gem", GC.cost }, size = UDim2.fromOffset(bw3, 48), pos = UDim2.new(0, bx + bw3 + 10, 1, -52) }, function()
			pull(1, false)
		end)
		local b10 = UI.btn(body, { text = "10回", kind = "gold", ts = 17, price = { "gem", GC.cost10 }, size = UDim2.fromOffset(bw3, 48), pos = UDim2.new(0, bx + (bw3 + 10) * 2, 1, -52) }, function()
			pull(10, false)
		end)
		UI.badge(b10, "ミシック以上1体確定", UI.C.red)
	end)
end

-- ランキングボード：タブで種類、WAVE はダンジョンと難易度、ボス・孵化・WAVE は「総合／今週」を切りかえ
local RKT = {
	{ "power", "総合戦力", "編成しているモンスターの攻撃力の合計", "" },
	{ "wave", "最高WAVE", "ダンジョンごとの最高WAVE", "WAVE " },
	{ "dex", "図鑑", "図鑑に登録したモンスターの数", "" },
	{ "boss", "ボス討伐", "ボスを倒した数", "" },
	{ "hatch", "孵化", "たまごを孵した数", "" },
	{ "raid", "レイド貢献", "レイドで削ったHPのうち自分の分（難易度で倍率）とクリアのポイント", "" },
}
local rkCat, rkBk, rkWeek = "power", "GrasslandNormal", false
local rkData: { [string]: { t: number, res: any } } = {}
local rkLoading: { [string]: boolean } = {}
local function rkKey(): string
	return rkCat .. "|" .. (if rkCat == "wave" then rkBk else "") .. "|" .. (if rkWeek and rkCat ~= "power" and rkCat ~= "dex" then "w" else "")
end
-- 噴水ルーレット：まわりの16マスを光が回って止まる。10回まとめても回せる
local ftSpin = false
local ftPending = nil -- 投げおわったあとに回す結果
local function ftState(d)
	local f = d.ft
	if not f or ctx.now() - f.t >= Fountain.window then
		return Fountain.max, 0
	end
	return Fountain.max - f.n, math.max(0, Fountain.window - (ctx.now() - f.t))
end
local function ftName(pz, r)
	if pz.k == "mon" then
		return (Monsters[Fountain.mon] or { n = "限定モンスター" }).n
	elseif pz.k == "egg" and r and r.el then
		return (G.EL[r.el] and G.EL[r.el].n or "") .. "の" .. pz.t
	elseif pz.b == "elem" and r and r.b then
		return (G.BAITS[r.b] and G.BAITS[r.b].n) or pz.t
	end
	return pz.t
end
local function ftArt(pz, r)
	if pz.b == "elem" and r and r.b then
		return "Icon/bait_" .. r.b
	end
	return pz.art
end
-- 結果のまとめ（同じものは数をまとめる）
local function ftSummary(list)
	local shade, close = ctx.overlay()
	local rows, byKey = {}, {}
	for _, r in list do
		local pz = Fountain.prizes[r.i]
		local key = r.i .. "|" .. tostring(r.el or r.b or "") .. (if r.shiny then "s" else "")
		if byKey[key] then
			byKey[key].c += 1
		else
			byKey[key] = { pz = pz, r = r, c = 1 }
			table.insert(rows, byKey[key])
		end
	end
	table.sort(rows, function(a, b)
		return a.r.i < b.r.i
	end)
	local cols = math.min(5, #rows)
	local nr = math.ceil(#rows / 5)
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.max(320, cols * 104 + 40), 120 + nr * 104), BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, Color3.fromRGB(40, 110, 170), Color3.fromRGB(18, 40, 80))
	UI.corner(box, 12)
	UI.stroke(box, Color3.fromRGB(140, 220, 255), 3, 0)
	UI.text({ Text = "噴水ルーレットの結果（" .. #list .. "回）", TextSize = 20, TextColor3 = Color3.fromRGB(200, 240, 255), Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 12), Parent = box })
	local grid = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(cols * 104, nr * 104), Parent = box })
	for k, x in rows do
		local c = UI.frame({ BackgroundColor3 = if x.pz.big then Color3.fromRGB(255, 220, 120) else UI.C.well, BackgroundTransparency = if x.pz.big then 0.1 else 0.3, Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(((k - 1) % 5) * 104 + 4, ((k - 1) // 5) * 104), Parent = grid })
		UI.corner(c, 10)
		local well = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), Parent = c })
		local ai = artSprite(ftArt(x.pz, x.r), if x.pz.big then 64 else 42, x.r.shiny)(well)
		if not x.pz.big then
			ai.ResampleMode = Enum.ResamplerMode.Default
		end
		UI.text({ Text = ftName(x.pz, x.r) .. (if x.c > 1 then " ×" .. x.c else "") .. (if x.r.full then "\n（いっぱい→コイン）" else ""), TextSize = 10, TextWrapped = true, TextColor3 = if x.pz.big then Color3.fromRGB(60, 30, 0) else UI.C.on, Size = UDim2.new(1, -4, 0, 30), Position = UDim2.fromOffset(2, 62), Parent = c })
		UI.pop(c)
	end
	UI.btn(box, { text = "OK", kind = "gold", ts = 15, size = UDim2.fromOffset(140, 36), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -12) }, function()
		close()
	end)
end
function P.fountain()
	open("fountain", "噴水ルーレット", 720, 360, function(body)
		local d = ctx.prof()
		local left, wait = ftState(d)
		-- 左：ルーレット（16マスの輪）
		local W = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(330, 330), Position = UDim2.fromOffset(0, 0), Parent = body })
		local ring = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 80, 130), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(310, 310), Parent = W })
		UI.corner(ring, 999)
		UI.grad(ring, Color3.fromRGB(70, 160, 220), Color3.fromRGB(20, 50, 100))
		UI.stroke(ring, Color3.fromRGB(180, 235, 255), 3, 0)
		local N = #Fountain.slots
		local cells = {}
		for i, pi in Fountain.slots do
			local pz = Fountain.prizes[pi]
			local a = (i - 1) / N * math.pi * 2 - math.pi / 2
			local cs = if pz.big then 56 else 46
			-- 光る輪（止まっている時は見えない）
			local glow = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 236, 120), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 128, 0.5, math.sin(a) * 128), Size = UDim2.fromOffset(cs + 14, cs + 14), ZIndex = 3, Parent = W })
			UI.corner(glow, 999)
			local c = UI.frame({ BackgroundColor3 = if pz.big then Color3.fromRGB(255, 214, 90) else Color3.fromRGB(240, 250, 255), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 128, 0.5, math.sin(a) * 128), Size = UDim2.fromOffset(cs, cs), ZIndex = 4, Parent = W })
			UI.corner(c, 999)
			UI.grad(c, if pz.big then Color3.fromRGB(255, 240, 160) else Color3.new(1, 1, 1), if pz.big then Color3.fromRGB(240, 170, 40) else Color3.fromRGB(196, 226, 246))
			local st = UI.stroke(c, Color3.fromRGB(20, 40, 80), 2, 0)
			-- アイコンは元の絵より小さく出すので、なめらかに縮める（ドットのまま縮めると汚くなる）
			local im = artSprite(pz.art, if pz.big then 50 else 32)(c)
			im.ZIndex = 5
			if not pz.big then
				im.ResampleMode = Enum.ResamplerMode.Default
			end
			-- コインの量・木の実の数を小さな札で
			local tag = if pz.k == "coin" then tostring(pz.n) elseif pz.k == "gem" then tostring(pz.n) elseif pz.n and pz.n > 1 then "×" .. pz.n else nil
			if tag then
				local tg = UI.text({ Text = tag, TextSize = 10, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 14), Position = UDim2.new(0.5, 0, 1, -2), BackgroundTransparency = 0, BackgroundColor3 = if pz.k == "gem" then Color3.fromRGB(40, 120, 220) else Color3.fromRGB(200, 120, 20), ZIndex = 6, Parent = c })
				UI.corner(tg, 6)
			end
			local sc = Instance.new("UIScale")
			sc.Parent = c
			cells[i] = { f = c, st = st, glow = glow, sc = sc }
		end
		-- まん中：のこり回数
		local mid = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 40, 80), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150), ZIndex = 2, Parent = W })
		UI.corner(mid, 999)
		UI.stroke(mid, Color3.fromRGB(140, 220, 255), 2, 0.3)
		local midIc = Sprite.new("Icon/drop")
		midIc.AnchorPoint = Vector2.new(0.5, 0)
		midIc.Size = UDim2.fromOffset(34, 34)
		midIc.Position = UDim2.new(0.5, 0, 0, 20)
		midIc.ZIndex = 3
		midIc.Parent = mid
		UI.text({ Text = "のこり " .. left .. " / " .. Fountain.max .. " 回", TextSize = 15, TextColor3 = Color3.fromRGB(220, 245, 255), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 60), ZIndex = 3, Parent = mid })
		local tl = UI.text({ Text = "", TextSize = 11, TextColor3 = Color3.fromRGB(160, 210, 240), Size = UDim2.new(1, 0, 0, 30), TextWrapped = true, Position = UDim2.fromOffset(0, 84), ZIndex = 3, Parent = mid })
		local function tick()
			local l2, w2 = ftState(ctx.prof())
			if w2 > 0 and l2 < Fountain.max then
				tl.Text = "あと " .. UI.fmtTime(w2) .. " で\n" .. Fountain.max .. "回にもどる"
			else
				tl.Text = "10分ごとに10回まで"
			end
			return l2 ~= left
		end
		tick()
		task.spawn(function()
			while tl.Parent do
				task.wait(1)
				if tl.Parent and tick() and not ftSpin then
					P.refresh()
					return
				end
			end
		end)
		-- 右：中身と確率・ボタン
		local R = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -344, 1, 0), Position = UDim2.fromOffset(344, 0), Parent = body })
		UI.lhd(R, "当たりと確率（1回 " .. Fountain.cost .. " コイン）")
		local sf = UI.scroll(R, UDim2.new(1, 0, 1, -84), UDim2.fromOffset(0, 20))
		UI.vlist(sf, 3)
		for i, pz in Fountain.prizes do
			local row = UI.frame({ BackgroundColor3 = if pz.big then Color3.fromRGB(110, 80, 20) else UI.C.well, BackgroundTransparency = 0.2, Size = UDim2.new(1, -8, 0, if pz.big then 40 else 26), LayoutOrder = i, Parent = sf })
			UI.corner(row, 6)
			local ic = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(if pz.big then 40 else 26, if pz.big then 40 else 26), Parent = row })
			local li = artSprite(pz.art, if pz.big then 38 else 22)(ic)
			if not pz.big then
				li.ResampleMode = Enum.ResamplerMode.Default
			end
			UI.text({ Text = (if pz.big then "★" .. ftName(pz) .. "（ここだけ）" elseif pz.b == "elem" then "結晶エサ（属性ランダム）" elseif pz.k == "egg" then pz.t .. "（属性ランダム）" else pz.t), TextSize = 11, TextColor3 = if pz.big then UI.C.gold else UI.C.on, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 1, 0), Position = UDim2.fromOffset(if pz.big then 44 else 30, 0), Parent = row })
			UI.text({ Text = pz.p .. "%", TextSize = 12, TextColor3 = if pz.big then UI.C.gold else UI.C.sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(56, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Parent = row })
		end
		local function spin(n)
			if ftSpin then
				return
			end
			ftSpin = true
			local res = ctx.act("fountain", n)
			if not (res and res.ok) then
				ftSpin = false
				return
			end
			-- いったん窓を閉じて、コインを噴水に投げるところを見せてから回す
			ctx.close()
			task.wait(0.55 + math.min(n, 5) * 0.12 + 0.35)
			ftSpin = false
			ftPending = res
			P.fountain()
		end
		local function animate(res)
			ftSpin = true
			-- 止まるマス：いちばんいい当たり（番号が小さいほどレア）
			local best = res.list[1]
			for _, r in res.list do
				if r.i < best.i then
					best = r
				end
			end
			local bpz = Fountain.prizes[best.i]
			local rare = best.i <= 4
			local cand = {}
			for i, pi in Fountain.slots do
				if pi == best.i then
					table.insert(cand, i)
				end
			end
			local stop = cand[math.random(1, #cand)]
			local steps = N * 3 + stop - 1
			-- まん中：回っている間は「…」
			Sprite.apply(midIc, "Icon/note")
			Audio.sfx("skill", 0, 0.5)
			local prev
			for s_ = 0, steps do
				if not W.Parent then
					break
				end
				local cc = cells[(s_ % N) + 1]
				-- 通りすぎたマスは光が少しずつ消える（光の尾）
				if prev then
					local pc = prev
					pc.st.Color = Color3.fromRGB(20, 40, 80)
					pc.st.Thickness = 2
					pc.sc.Scale = 1
					UI.tween(pc.glow, 0.3, { BackgroundTransparency = 1 })
				end
				cc.st.Color = Color3.fromRGB(255, 230, 80)
				cc.st.Thickness = 4
				cc.sc.Scale = 1.15
				cc.glow.BackgroundTransparency = 0.25
				prev = cc
				local rest = steps - s_
				Audio.sfx("click", 0, if rest < 8 then 0.8 else 0.4)
				-- だんだんゆっくり。レアの時は最後の3マスをじらす
				local w = if rest > 14 then 0.03 else 0.03 + (14 - rest) * 0.022
				if rare and rest <= 3 then
					w += 0.18
					ring.BackgroundColor3 = Color3.fromRGB(255, 200, 80)
				end
				task.wait(w)
			end
			if not W.Parent then
				ftSpin = false
				return
			end
			-- 止まった！マスが大きくはねて、光の輪と粒がとびちる
			local cf = prev.f
			prev.sc.Scale = 1.6
			game:GetService("TweenService"):Create(prev.sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.2 }):Play()
			for k = 1, 2 do
				task.delay((k - 1) * 0.12, function()
					local rg = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = cf.Position, Size = UDim2.fromOffset(40, 40), ZIndex = 7, Parent = W })
					UI.corner(rg, 999)
					local rs = UI.stroke(rg, if rare then Color3.fromRGB(255, 220, 90) else Color3.fromRGB(200, 245, 255), 4, 0)
					UI.tween(rg, 0.5, { Size = UDim2.fromOffset(120, 120) })
					UI.tween(rs, 0.5, { Transparency = 1 })
					task.delay(0.55, function()
						rg:Destroy()
					end)
				end)
			end
			for _ = 1, if rare then 18 else 10 do
				local sp = UI.frame({ BackgroundColor3 = if math.random() < 0.5 then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(190, 240, 255), AnchorPoint = Vector2.new(0.5, 0.5), Position = cf.Position, Size = UDim2.fromOffset(6, 6), Rotation = 45, ZIndex = 7, Parent = W })
				local an = math.random() * math.pi * 2
				local dd = 40 + math.random() * 50
				UI.tween(sp, 0.55, { Position = cf.Position + UDim2.fromOffset(math.cos(an) * dd, math.sin(an) * dd), BackgroundTransparency = 1 })
				task.delay(0.6, function()
					sp:Destroy()
				end)
			end
			-- まん中に当たりを大きく
			midIc.Visible = false
			local big = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 12), ZIndex = 4, Parent = mid })
			local bi = artSprite(bpz.art, if bpz.big then 56 else 44, best.shiny)(big)
			bi.ZIndex = 5
			if not bpz.big then
				bi.ResampleMode = Enum.ResamplerMode.Default
			end
			UI.pop(big)
			local nm = UI.text({ Text = (if rare then "大当たり！\n" else "") .. ftName(bpz, best), TextSize = if rare then 13 else 12, TextWrapped = true, TextColor3 = if rare then UI.C.gold else Color3.new(1, 1, 1), Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 70), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(16, 40, 80), ZIndex = 6, Parent = mid })
			UI.pop(nm)
			-- 音：コインはチャリンチャリン、レアはファンファーレ
			if rare then
				Audio.sfx("fanfare")
				local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 240, 180), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = body })
				UI.tween(fl, 0.6, { BackgroundTransparency = 1 })
				task.delay(0.65, function()
					fl:Destroy()
				end)
			else
				for k = 1, if bpz.k == "coin" then 3 else 1 do
					task.delay((k - 1) * 0.09, function()
						Audio.sfx("coin", 0, 0.7)
					end)
				end
			end
			task.wait(if rare then 1.4 else 1.0)
			ftSpin = false
			local mons = {}
			for _, r in res.list do
				if Fountain.prizes[r.i].k == "mon" then
					table.insert(mons, { id = Fountain.mon, shiny = r.shiny, new = r.new })
				end
			end
			if #mons > 0 then
				ctx.close()
				Hatch.gacha(mons, function()
					P.fountain()
					ftSummary(res.list)
				end)
			else
				P.refresh()
				ftSummary(res.list)
			end
		end
		if ftPending then
			local res = ftPending
			ftPending = nil
			task.spawn(animate, res)
		end
		if left < 1 then
			-- 回しきった：いつ回せるかを大きく出す（1秒ごとに数字が減る）
			local wb = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 40, 70), Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 1, -56), Parent = R })
			UI.corner(wb, 10)
			UI.stroke(wb, Color3.fromRGB(140, 220, 255), 2, 0.3)
			UI.text({ Text = "噴水はひと休み中", TextSize = 11, TextColor3 = Color3.fromRGB(160, 210, 240), Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 4), Parent = wb })
			local wt = UI.text({ Text = "", TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 22), Parent = wb })
			local function upd()
				local l2, w2 = ftState(ctx.prof())
				if l2 > 0 then
					-- 時間が来たら回せる画面に切りかえる
					wt.Parent = nil
					if P.current == "fountain" then
						P.fountain()
					end
					return
				end
				local at = os.date("*t", ctx.now() + w2)
				wt.Text = string.format("あと %s（%d:%02d から）%d回まわせる", UI.fmtTime(w2), at.hour, at.min, Fountain.max)
			end
			upd()
			task.spawn(function()
				while wt.Parent do
					task.wait(1)
					if wt.Parent then
						upd()
					end
				end
			end)
		else
			UI.btn(R, { text = "1回まわす", kind = "sub", ts = 14, price = { "coin", Fountain.cost }, size = UDim2.new(0.5, -4, 0, 52), pos = UDim2.new(0, 0, 1, -56) }, function()
				spin(1)
			end)
			UI.btn(R, { text = left .. "回まわす", kind = "gold", dis = left < 2, ts = 14, price = { "coin", Fountain.cost * left }, size = UDim2.new(0.5, -4, 0, 52), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 1, -56) }, function()
				spin(left)
			end)
		end
	end)
end

function P.rank()
	open("rank", "ランキング", 760, 380, function(body)
		local tl = {}
		for _, t in RKT do
			table.insert(tl, { t[1], t[2] })
		end
		UI.tabs(body, tl, rkCat, function(k)
			rkCat = k
			P.refresh()
		end)
		local info
		for _, t in RKT do
			if t[1] == rkCat then
				info = t
			end
		end
		local canWeek = rkCat ~= "power" and rkCat ~= "dex"
		-- 2段目：説明・総合／今週・（WAVE）ダンジョンと難易度
		local y = 32
		UI.text({ Text = info[3] .. (if canWeek and rkWeek then "（今週・月曜リセット）" else ""), TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -170, 0, 22), Position = UDim2.fromOffset(2, y), Parent = body })
		if canWeek then
			for i, w in { { false, "総合" }, { true, "今週" } } do
				UI.btn(body, { text = w[2], kind = if rkWeek == w[1] then "gold" else "gray", ts = 12, size = UDim2.fromOffset(70, 24), anchor = Vector2.new(1, 0), pos = UDim2.new(1, -(2 - i) * 76, 0, y) }, function()
					rkWeek = w[1]
					P.refresh()
				end)
			end
		end
		y += 28
		if rkCat == "wave" then
			local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, y), Parent = body })
			UI.hlist(row, 4)
			local did, df = string.match(rkBk, "^(.-)(%u%l+)$")
			for i, dn in Dungeons do
				local b = UI.btn(row, { text = dn.n, kind = if did == dn.id then "sub" else "gray", ts = 9, size = UDim2.fromOffset(96, 22), order = i }, function()
					rkBk = dn.id .. (df or "Normal")
					P.refresh()
				end)
				b.LayoutOrder = i
			end
			for i, f in { { "Normal", "ノーマル" }, { "Hard", "ハード" } } do
				UI.btn(row, { text = f[2], kind = if df == f[1] then (if f[1] == "Hard" then "red" else "green") else "gray", ts = 10, size = UDim2.fromOffset(60, 22), order = 20 + i }, function()
					rkBk = (did or "Grassland") .. f[1]
					P.refresh()
				end)
			end
			y += 28
		end
		-- 表
		local key = rkKey()
		local c = rkData[key]
		if (not c or os.clock() - c.t > 30) and not rkLoading[key] then
			rkLoading[key] = true
			task.spawn(function()
				local res = ctx.rank(rkCat, if rkCat == "wave" then rkBk else nil, rkWeek and canWeek)
				rkLoading[key] = nil
				if res and res.ok then
					rkData[key] = { t = os.clock(), res = res }
				elseif res and res.err then
					ctx.toast(res.err)
				end
				if P.current == "rank" and rkKey() == key then
					P.refresh()
				end
			end)
		end
		local myH = 40
		local list = UI.scroll(body, UDim2.new(1, 0, 1, -(y + myH + 6)), UDim2.fromOffset(0, y))
		UI.vlist(list, 4)
		local me = ctx.myId
		if not c then
			UI.text({ Text = "読みこみ中…", TextSize = 14, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 40), Parent = list })
		elseif #c.res.list == 0 then
			UI.text({ Text = "まだ記録がありません。最初の1人になろう！", TextSize = 14, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 40), Parent = list })
		end
		local MED = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(205, 215, 230), Color3.fromRGB(215, 140, 80) }
		local function row(parent, i: number?, e, mine: boolean)
			local r = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -6, 0, 36), LayoutOrder = i or 0, Parent = parent })
			local top3 = i ~= nil and i <= 3
			UI.grad(r, if mine then Color3.fromRGB(80, 70, 30) else UI.C.card, if mine then Color3.fromRGB(50, 42, 18) else UI.C.card2, 0)
			UI.corner(r, 8)
			UI.stroke(r, if top3 then MED[i :: number] elseif mine then UI.C.gold else Color3.new(0, 0, 0), if top3 then 2 else 1, if top3 or mine then 0 else 0.6)
			if top3 then
				local md = Sprite.new("Icon/medal_" .. i)
				md.Size = UDim2.fromOffset(26, 26)
				md.AnchorPoint = Vector2.new(0.5, 0.5)
				md.Position = UDim2.fromOffset(20, 18)
				md.Parent = r
			end
			UI.text({ Text = if i then (if top3 then "" else tostring(i)) else "－", TextSize = if top3 then 20 else 15, TextColor3 = if top3 then MED[i :: number] else UI.C.text, Size = UDim2.fromOffset(40, 36), Parent = r })
			local hs = Instance.new("ImageLabel")
			hs.BackgroundColor3 = Color3.fromRGB(30, 36, 64)
			hs.Size = UDim2.fromOffset(30, 30)
			hs.Position = UDim2.fromOffset(42, 3)
			hs.Image = "rbxthumb://type=AvatarHeadShot&id=" .. e.id .. "&w=48&h=48"
			hs.Parent = r
			UI.corner(hs, 15)
			UI.text({ Text = e.n or "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -230, 1, 0), Position = UDim2.fromOffset(80, 0), Parent = r })
			UI.text({ Text = info[4] .. fmt(e.v or 0), TextSize = 16, TextColor3 = if top3 then MED[i :: number] else UI.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(140, 36), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Parent = r })
			return r
		end
		if c then
			for i, e in c.res.list do
				row(list, i, e, e.id == me)
			end
		end
		-- いちばん下：自分
		local foot = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, myH), Position = UDim2.new(0, 0, 1, -myH), Parent = body })
		if c then
			local r = row(foot, c.res.rank, { id = me, n = "あなた", v = c.res.me }, true)
			if not c.res.rank then
				UI.text({ Text = if (c.res.me or 0) > 0 then c.res.top .. "位圏外" else "記録なし", TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 36), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -160, 0, 0), Parent = r })
			end
		end
	end)
end

function P.init(c)
	ctx = c
end


-- 遊び方（ストーリーとおなじ窓のタブ）：毎日のすすめかた
function P.help()
	open("help", "遊び方", 640, 340, function(body)
		UI.text({ Text = "この5つをくり返して、黒い霧をはらっていこう！", TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 18), Parent = body })
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -24), UDim2.fromOffset(0, 24))
		UI.vlist(sf, 5)
		for i, r in Tutorial.ROUTINE do
			local row = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -4, 0, 46), LayoutOrder = i, Parent = sf })
			UI.grad(row, UI.C.card, UI.C.card2)
			UI.corner(row, 8)
			UI.stroke(row, UI.C.edge, 1, 0.55)
			UI.text({ Text = tostring(i), TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.fromOffset(24, 46), Position = UDim2.fromOffset(4, 0), Parent = row })
			local ic = Sprite.new(if string.find(r[1], "/") then r[1] else "Icon/" .. r[1])
			ic.Size = UDim2.fromOffset(32, 32)
			ic.ScaleType = Enum.ScaleType.Fit
			ic.Position = UDim2.fromOffset(30, 7)
			ic.Parent = row
			UI.text({ Text = r[2], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -80, 0, 18), Position = UDim2.fromOffset(72, 5), Parent = row })
			UI.text({ Text = r[3], TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -80, 0, 16), Position = UDim2.fromOffset(72, 25), Parent = row })
		end
	end)
end

GROUPS.eggs = { { "eggs", "たまご", "Misc/egg_gold", function() P.eggs() end }, { "dex", "図鑑", "Icon/book", function() P.dex() end } }
GROUPS.dex = GROUPS.eggs
GROUPS.smenu = { { "smenu", "ストーリー", "Icon/book_grass", function() P.storyMenu() end }, { "help", "遊び方", "Icon/lumina_face", function() P.help() end } }
GROUPS.help = GROUPS.smenu

return P
