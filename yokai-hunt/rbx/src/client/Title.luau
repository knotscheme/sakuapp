--!strict
-- スタート画面：ロード画面の景色と題字をそのまま残し、「始める」と「設定」だけを浮かべる。初めて来た時だけ出し、狩りから帰った時は出さない
local Players, UIS, Tween, Teleport = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("TeleportService")
local Hud, Fx, Ink, Option = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any, require(script.Parent:WaitForChild("Option")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local Title = { on = false, go = nil :: (() -> ())? }
local cover = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Loading") :: any
local ok, data = pcall(function() return Teleport:GetLocalPlayerTeleportData() end)
Title.want = cover ~= nil and not (ok and typeof(data) == "table" and (data.home or data.chapter))
function Title.show(done: () -> ())
	if not Title.want or not cover.Parent then done() return end
	Title.on, Hud.front = true, true
	cover:SetAttribute("Front", true)
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.235, 0, 0.985, 0), Size = Ink.at(300, 108), BackgroundTransparency = 1, ZIndex = 20 }, cover)
	local list: { any } = {}
	local function row(s: string, y: number, size: number, h: number, go: () -> ()): any
		local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(y)), Size = Ink.at(240, h), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21 }, box)
		local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Ink.INK, ImageTransparency = 1, ZIndex = 21 }, o)
		local t = Ink.text({ ruby = false, size = size, font = size > 24 and "b" or nil, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), alpha = 0, z = 22 }, o):set(s)
		local z = make("UIScale", { Scale = 1 }, o)
		o.MouseEnter:Connect(function() z.Scale = 1.06; t:color(Ink.GOLD) end)
		o.MouseLeave:Connect(function() z.Scale = 1; t:color(Ink.PAPER) end)
		o.Activated:Connect(go)
		t:fade(1, 1.2)
		Tween:Create(ink, TweenInfo.new(1.2), { ImageTransparency = 0.22 }):Play()
		local q = { o = o, ink = ink, t = t }
		table.insert(list, q)
		return q
	end
	local link: any
	local function start()
		if not Title.on or Hud.opt then return end
		Title.on = false
		if link then link:Disconnect() end
		Fx.sound("bell", nil, 0.7, 0.6)
		for _, q in list do q.t:fade(0, 0.5); Tween:Create(q.ink, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play() end
		task.delay(0.6, function()
			box:Destroy()
			Option.home()
			cover:SetAttribute("Go", true)
			Hud.front = false
			done()
		end)
	end
	Title.go = start
	Option.home(cover)
	row("始める", 0, 28, 58, start)
	row("設定", 62, 17, 42, function() if Title.on and not Hud.opt then Option.open(true) end end)
	link = UIS.InputBegan:Connect(function(i)
		if Hud.opt then return end
		if i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonStart then start() end
	end)
	task.delay(0.8, function() if Title.on then Fx.wail(0.8) end end)
end
return Title
