--!strict
-- 百灯の塔。越えるたびに、柱の提灯が一つ灯る。自動で戦うか、自分で戦うかは、いつでも替えられる
local RS, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Stage, T = require(Shared.Config), require(Shared.Stage), require(Shared.Tou) :: any
local Props, Ink = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Ink")) :: any
local Auto, U = require(script.Parent:WaitForChild("Auto")) :: any, require(script.Parent:WaitForChild("Tou")) :: any
local M = C.M
local me = Players.LocalPlayer
return function(X: any): any
	local Act, Hud, Fx, State, st, phase = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local function floor(): number return get("Floor") or 0 end
	local Q: any = { LOOK = {}, air = 0.16, tint = Color3.new(1, 0.97, 0.92), sat = -0.06 }
	local function tip(s: string, sec: number) Hud.tip(s); task.delay(sec, function() Hud.tip("") end) end

	-------------------------------------------------- 提灯：この階を越えたら灯る
	local off: { any }, lit = {}, nil :: any
	for _, o in X.map:GetChildren() do if string.sub(o.Name, 1, 6) == "ChoX40" then table.insert(off, o) end end
	task.spawn(function()
		local f = RS:WaitForChild("Tomoshi", 30)
		if f then lit = f:Clone(); lit.Name = "Tomoshi" end
	end)
	local bulbs = {}
	for _, p in { pt.hi, pt.hiB } do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows, g.Enabled, g.Parent = Color3.fromRGB(255, 176, 96), 42, 2.4, false, false, Fx.spot(Props.at(p[1], p[2], p[3]))
		table.insert(bulbs, g)
	end
	local glow = false
	local function light(on: boolean)
		if glow == on then return end
		glow = on
		for _, o in off do o.Transparency = on and 1 or 0 end
		if lit then lit.Parent = on and workspace or nil end
		for _, g in bulbs do g.Enabled = on end
	end

	-------------------------------------------------- 自動と手
	local auto = Ink.tab((Hud.touch and "" or "T　") .. "自動 切", function() Q.auto(not Auto.on) end)
	local opt = Ink.tab("塔の設定", function() if not Hud.choosing() then U.open(nil) end end)
	local label = auto:FindFirstChildWhichIsA("Frame") -- 字の入れ物
	local word = Ink.text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 3 }, auto)
	if label then label.Visible = false end
	local function paint() word:set((Hud.touch and "" or "T　") .. (Auto.on and "自動 入" or "自動 切")); word:color(Auto.on and Ink.GOLD or Ink.PAPER) end
	function Q.auto(on: boolean)
		if Auto.on == on then return end
		Auto.on = on
		Auto.clear(Q.api)
		Act:FireServer("tou", "auto", on)
		Fx.sound("paper", nil, 0.5)
		paint()
	end
	paint()
	UIS.InputBegan:Connect(function(i, used) if not used and i.KeyCode == Enum.KeyCode.T and not Hud.choosing() then Q.auto(not Auto.on) end end)
	-- Main の毎コマから。自動の時は、ここが体を動かす
	function Q.drive(r: BasePart, h: Humanoid, dt: number, api: any)
		Q.api = api
		st.go = nil
		if not Auto.on or r.Anchored or phase() ~= "path" or Hud.choosing() or Hud.reading() then return end
		local s = Stage.P[get("Step") or "start"] or Stage.P.start
		Auto.step(r, h, dt, api, U.set(), Props.at(0, T.cy(math.max(1, floor())) - 2, 0) + Vector3.new(0, s[1], 0))
		st.go = Auto.go
	end

	-------------------------------------------------- 階の初めと終わり
	local told = false
	function Q.warp()
		light(false)
		local f = floor()
		if f < 1 then return end
		Hud.title(f .. "階", T.nushi(f) and "主の階" or "", 1.5)
		if T.nushi(f) then Fx.sound("sho", nil, 0.5) end
		if not told then
			told = true
			task.delay(2, tip, Hud.touch and "右上の「自動」で、戦いを任せられる" or "T で、戦いを任せられる", 5)
		end
	end
	function Q.step(s: string)
		if s == "aki" then
			light(true)
			Fx.sound("bell", nil, 0.7, 1.15)
			Hud.title("灯が、一つともった", "", 1.6)
		elseif s == "yabure" then
			local n = T.next(U.set(), math.max(1, floor()), false)
			Hud.title("灯が、消えた", n < 1 and "里へ帰る" or n .. "階から、もう一度", 2.6)
		end
	end
	function Q.event(k: string, who: any, f: any, got: any, how: any)
		if k ~= "tou" or who ~= me.UserId then return end
		if next(got) then Hud.got(got) end
		if how.best then tip("自分の手で、" .. f .. "階まで登った", 3)
		elseif not how.first and not got.zeni then tip("今日の銭は、もう受け取りきった", 3) end
	end
	State:GetAttributeChangedSignal("TouWait"):Connect(function()
		if not get("TouWait") or get("Step") ~= "aki" then return end
		local f = floor()
		local l: { any } = {}
		if f < T.top then table.insert(l, { "次の階へ", function() Act:FireServer("tou", "up") end }) end
		table.insert(l, { "同じ階を、もう一度", function() Act:FireServer("tou", "again") end })
		table.insert(l, { "里へ帰る", function() Act:FireServer("home") end })
		Hud.menu(f .. "階を越えた", f >= T.top and "いま登れるのは、ここまで" or "ここまでの灯りは、消えない", l)
	end)
	function Q.open()
		tip("灯りを、一つずつ。塔を登る", 3)
		if U.set().auto == 1 then Q.auto(true) end
	end
	function Q.head(_s: string)
		local f = floor()
		if f < 1 or get("Step") == "aki" then Hud.guide(nil) else Hud.guide(f .. "階", "敵を、すべて祓う") end
	end
	function Q.foe() Hud.guide(nil) end
	function Q.goal(): { number }? return nil end
	function Q.frame()
		local on = phase() == "path" and not Hud.hush and not me:GetAttribute("Going")
		auto.Visible, opt.Visible = on, on
		auto.Position, opt.Position = UDim2.new(1, -Hud.px(10), 0, Hud.px(130)), UDim2.new(1, -Hud.px(10), 0, Hud.px(170))
	end
	function Q.tick() end
	function Q.win() end
	function Q.reset() light(false) end
	Props.lights()
	local _ = M
	return Q
end
