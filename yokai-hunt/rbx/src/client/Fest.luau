--!strict
-- 里の祭り場：催しの旗・飾り、札場の絵、もらえる装いの展示台、討伐の大鳥居
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, V, Raid, Assets = require(Shared.Config), require(Shared.Village) :: any, require(Shared.Raid), require(Shared.Assets)
local Kokan = require(script.Parent:WaitForChild("Kokan")) :: any
local Outfit, Swords = require(Shared.Outfit), require(Shared.Swords) :: any
local Forge = require(Shared.Forge)
local Kami = require(script.Parent:WaitForChild("Kami")) :: any
local M = C.M
local R = V.raid
local NEED = 24 -- もらい方の札の向き
return function(X: any): any
	local at, Hud, Fx, Puppet = X.at, X.Hud, X.Fx, X.Puppet
	local map = workspace:WaitForChild("Map") :: Instance
	local folder = map:FindFirstChild("Fest") -- 里の模型は、まとめて届く
	local Q: any = { on = nil }
	local mine: { Instance } = {}
	local flags: { any } = {} -- 風に揺れる旗
	local doll: any = nil
	local mane: any, laid, seat = nil, CFrame.identity, CFrame.identity -- 刀掛けの刀の、柄頭の髪

	-- 絵を貼った薄い板。c は板の真ん中、-Z が表
	local function board(c: CFrame, w: number, h: number, img: string, deep: number?)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
		p.Size, p.CFrame, p.Color, p.Material = Vector3.new(w, h, deep or 0.03) * M, c, Color3.fromRGB(52, 36, 26), Enum.Material.Wood
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 0.8, 1.5
		local o = Instance.new("ImageLabel")
		o.Size, o.BackgroundTransparency, o.ScaleType, o.Image = UDim2.fromScale(1, 1), 1, Enum.ScaleType.Stretch, "rbxassetid://" .. tostring((Assets.img :: any)[img] or 0)
		o.Parent, g.Parent, p.Parent = g, p, workspace
		table.insert(mine, p)
	end
	local function clear()
		for _, o in mine do o:Destroy() end
		mine, flags = {}, {}
		if doll then doll:destroy(); doll = nil end
		if mane then mane:destroy(); mane = nil end
	end
	local function dress()
		-- 札場の絵馬
		local e = CFrame.new(at(R.ema[1], R.ema[2], 1.62)) * CFrame.Angles(0, math.rad(R.ema[3]), 0)
		board(e * CFrame.new(0, 0, -0.05 * M), 2.36, 1.34, "raid_ema")
		-- 展示台。人の形と刀は、模型があればそれを、まだなら絵を掛ける
		local s = CFrame.new(at(R.show[1], R.show[2], 0))
		local def = (Outfit.of :: any)[Raid.skin]
		local models = RS:FindFirstChild("Models")
		if def and models and models:FindFirstChild(def.model) then
			doll = Puppet.new("hero", nil, Raid.skin)
			doll:play("idle")
			if Swords[Raid.blade] then doll:wield(Raid.blade) end
		else board(s * CFrame.new(0, 1.82 * M, 0.66 * M), 1.18, 1.888, "raid_set") end
		local rack = models and models:FindFirstChild("Swords")
		local blade = rack and rack:FindFirstChild(Raid.blade .. "_Blade")
		if not blade then board(s * CFrame.new(-1.42 * M, 1.78 * M, 0.60 * M) * CFrame.Angles(0, math.rad(6), 0), 1.36, 0.584, "raid_sword") end
		-- 刀掛け：抜き身を上に（刃を上へ、柄を左へ）、鞘を台に寝かせる
		local sheath = rack and rack:FindFirstChild(Raid.blade .. "_Sheath")
		if blade and sheath then
			local function lay(o: Instance, n: string, c: CFrame)
				local p, b = o:Clone() :: any, Swords[Raid.blade][n]
				p.CFrame = c * CFrame.new(Vector3.new(-b[1], b[3], b[2]) * M)
				p.Parent = workspace
				table.insert(mine, p)
			end
			local a = 0.0952 -- 反りの分だけ傾け、柄と峰の二か所で受ける
			local e, u = Vector3.new(-1, 0, 0), Vector3.yAxis
			laid = CFrame.fromMatrix(at(R.rack[1], R.rack[2], 1.212), e * math.sin(a) - u * math.cos(a), e * math.cos(a) + u * math.sin(a), -Vector3.zAxis) * CFrame.new(Vector3.new(-0.071, -0.2075, 0) * M)
			lay(blade, "Blade", laid)
			lay(sheath, "Sheath", CFrame.fromMatrix(at(R.rack[1], R.rack[2] - 0.09, 0.68), Vector3.zAxis, e, -u) * CFrame.new(Vector3.new(-0.060, -0.39, 0) * M))
			mane = Kami.new(Raid.blade, M)
			seat = CFrame.new(at(R.rack[1], R.rack[2] + 0.3, 0.62))
		end
		-- もらい方の札。飾り台の横に、二本の脚で立てる
		local n = CFrame.new(at(R.show[1] - 3.35, R.show[2] - 1.5, 0)) * CFrame.Angles(0, math.rad(NEED), 0)
		board(n * CFrame.new(0, 1.36 * M, 0), 1.72, 1.444, "raid_need", 0.05)
		for i = -1, 1, 2 do
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size, p.CFrame, p.Color, p.Material = Vector3.new(0.09, 2.2, 0.08) * M, n * CFrame.new(i * 0.72 * M, 1.1 * M, 0.06 * M), Color3.fromRGB(46, 31, 22), Enum.Material.Wood
			p.Parent = workspace
			table.insert(mine, p)
		end
		-- 旗は、竿を軸に、ゆっくり揺らす
		for _, l in R.list do
			if l[1] ~= "HataE" and l[1] ~= "HataJ" then continue end
			table.insert(flags, { base = CFrame.new(at(l[2], l[3], l[4])) * CFrame.Angles(0, math.rad(l[5]), 0), w = l[2] * 1.7 + l[3], parts = {} })
		end
		if folder then
			for _, p in folder:GetDescendants() do
				if not (p:IsA("BasePart") and string.match(p.Name, "^Hata%u%l")) then continue end
				local best, bd = nil, 3 * M
				for _, f in flags do local d = ((p.Position - f.base.Position) * Vector3.new(1, 0, 1)).Magnitude; if d < bd then best, bd = f, d end end
				if best then table.insert(best.parts, { p, best.base:ToObjectSpace(p.CFrame) }) end
			end
		end
		for _, l in R.lights do
			local g = Instance.new("PointLight")
			local p = Fx.spot(at(l[1], l[2], l[3]))
			g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(255, 162, 84), l[4], l[5], false, p
			table.insert(mine, p)
		end
	end
	local function set()
		local on = Raid.dressed(workspace:GetServerTimeNow())
		if on == Q.on then return end
		Q.on = on
		clear()
		if folder then pcall(function() (folder :: Instance).Parent = on and map or nil end) end
		if on then dress() end
	end
	set()

	local function terms(): string -- 要る刀と、いまの自分の段
		local raw = game:GetService("Players").LocalPlayer:GetAttribute("Gear")
		local ok, gear = pcall(function() return game:GetService("HttpService"):JSONDecode(raw :: string) end)
		local _, l = Raid.check(ok and gear or nil)
		local o = {}
		for _, q in l do table.insert(o, "刀「" .. q[1] .. "」　＋" .. q[2] .. "　" .. (q[4] and "済" or q[3] and "いま ＋" .. q[3] or "まだ持っていない")) end
		return table.concat(o, "\n")
	end
	local function when(): string
		local d = Raid.days(workspace:GetServerTimeNow())
		return d > 1 and "討伐まで、あと" .. d .. "日。" or d == 1 and "討伐は、明日から。" or "山の支度ができしだい、門が開く。"
	end
	local me = game:GetService("Players").LocalPlayer
	local function may(): boolean return me:GetAttribute("Admin") == true or Raid.may(me:GetAttribute("Cleared")) end
	local function gate()
		if not Q.on then Hud.say({ "大鳥居の奥は、霧で見えない。", "祭りの夜にだけ、山への道が開くという。" }) return end
		Fx.sound("bell", nil, 0.35, 0.8)
		if not may() then Hud.say({ "石段の前で、澄んだ鈴の音に、足を止められた。", "討伐へ出られるのは、第一章「約束」を終えた者だけだ。", when() }) return end
		if Raid.open(workspace:GetServerTimeNow()) and Q.go then Q.go() return end
		Hud.say({ "石段の上から、大きな歯を打ち鳴らす音がする。", when() })
	end
	local function list(): string -- 要る品と数
		local o = {}
		for _, k in Forge.itemOrder do if Raid.cost[k] then table.insert(o, Forge.items[k].name .. "　" .. Raid.cost[k]) end end
		return table.concat(o, "\n")
	end
	local function prize()
		if not Q.on then Hud.say({ "飾り台は、空いている。次の祭りを、待っている。" }) return end
		Hud.paper("褒美の品", "装い「初春の獅子」と、刀「初日」。\n大獅子の討伐でだけ、手に入る。\n\n替えるのに要る物\n" .. list() .. "\n" .. terms())
	end
	Q.look = {
		{ R.gate[1] - 0.9, R.gate[2], "山への石段を見る", gate, 2.6, nil, "見る" },
		{ R.ema[1] + 0.9, R.ema[2] + 1.1, "札を読む", function()
			if not Q.on then Hud.say({ "札場には、まだ何も掛かっていない。" }) return end
			Hud.paper("正月の討伐　大獅子", "師走二十七日より、睦月十一日まで。\n一人から八人。鐘なし山の頂にて。\n第一章を終えた者が、出られる。\n\n倒した者は、獅子の品を持ち帰る。\n品がそろい、刀「約束」と「氷華」を\n＋5まで鍛えた者は、\n特別の装いと、刀「初日」に替えられる。\n\n" .. when())
		end, 1.9, nil, "読む" },
		{ R.show[1], R.show[2] - 2.7, "褒美の品を見る", prize, 2.2, nil, "見る" },
		{ R.shop[1], R.shop[2] + 0.4, "交換所を見る", function() if Q.on then Kokan.open() else Hud.say({ "店じまいをしている。" }) end end, 1.8, nil, "見る" },
	}
	table.insert(Q.look, { R.show[1] - 3.1, R.show[2] - 2.5, "もらい方を見る", function() if Q.on then prize() end end, 1.7, nil, "見る" })
	local mark = Hud.flag(at(R.gate[1], R.gate[2], 3.2), "")
	local wait = 0
	function Q.step(dt: number, x: number, y: number, busy: boolean)
		wait -= dt
		if wait < 0 then wait = 5; set() end
		local d = math.sqrt((x - R.x) ^ 2 + (y - R.y) ^ 2)
		mark.set(not busy and Q.on and d < 20 and math.abs(x - R.gate[1]) > 2.4 and "正月の討伐" or nil)
		if d > 34 then return end
		local t = os.clock()
		for _, f in flags do
			local a = 0.05 * math.sin(t * 1.1 + f.w) + 0.035 * math.sin(t * 2.3 + f.w * 2)
			local c = f.base * CFrame.Angles(0, a, 0)
			for _, q in f.parts do q[1].CFrame = c * q[2] end
		end
		if mane then mane:step(dt, laid, nil, seat) end
		if doll then doll:update(dt, CFrame.new(at(R.show[1], R.show[2] - 0.05, R.show[3]))) end
	end
	return Q
end
