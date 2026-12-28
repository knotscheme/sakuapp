--!strict
-- 合いの手：登録した四つを、数字キーか「声」の札で、すぐ頭の上に出す
-- 自分で書いた言葉は Roblox のチャットで送る（検閲と、年齢の決まりはそちらに従う）。御札は番号だけを送るので、だれにでも届く
local RS, Players, Tween, Http, Chat, Debris = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("TweenService"), game:GetService("HttpService"), game:GetService("TextChatService"), game:GetService("Debris")
local Words = require(RS:WaitForChild("Shared"):WaitForChild("Words"))
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local Net = RS:WaitForChild("Net")
local Act, FxR, me = Net:WaitForChild("Act"), Net:WaitForChild("Fx"), Players.LocalPlayer
local Talk = { heard = {} :: { (number, string) -> () }, tab = nil :: any }
local channel: any = nil
pcall(function() (Chat :: any).BubbleChatConfiguration.Enabled = false end) -- 吹き出しは、こちらの墨の物にそろえる

function Talk.can(): boolean -- この人は、自分の言葉を送れるか
	local ok, v = pcall(function() local s = channel and channel:FindFirstChild(me.Name); return s ~= nil and s.CanSend end)
	return ok and v == true
end
function Talk.slots(): { string }
	local ok, l = pcall(function() return Http:JSONDecode(me:GetAttribute("Say") or "") end)
	return ok and typeof(l) == "table" and #l == 4 and l or { "#5", "#6", "#7", "#8" }
end

---------------------------------------------------------------- 頭の上の吹き出し
local up: { [number]: any } = {}
local seen: { [string]: number } = {}
-- ほかの人の札の置き場所。自分の体・右下のボタンと重ならない側を、画面の座標で選ぶ
local LEFT: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Talk.aside()
	local cam = workspace.CurrentCamera
	local r0 = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam then return end
	local view = cam.ViewportSize
	local function span(r: BasePart): (number, number, number) -- 画面での真ん中と、体の幅の半分
		local v = cam:WorldToViewportPoint(r.Position)
		return v.X, v.Z > 0 and view.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2)) / v.Z * 1.7 or 0, v.Z
	end
	for id, g in up do
		local r = g:GetAttribute("Far") and g.Adornee
		if not r or not r.Parent then continue end
		local x, w, z = span(r)
		if z <= 0 then continue end
		local W = g.Size.X.Offset
		local function cost(c: number): number
			local e = 0
			if r0 then local a, b = span(r0); e += math.max(0, b + W / 2 + 6 - math.abs(c - a)) * 3 end
			e += math.max(0, W / 2 + 8 - c) * 4 + math.max(0, c + W / 2 + 8 - view.X) * 4
			if Hud.touch then e += math.max(0, c + W / 2 - (view.X - 250)) end
			return e
		end
		local gap = w + W / 2 + 4
		local a, b = cost(x + gap), cost(x - gap)
		local left = LEFT[g]
		if left == nil or math.abs(a - b) > 24 then left = b < a - 1 end -- 左右へ、ちらちら動かさない
		LEFT[g] = left
		local c = x + (left and -gap or gap)
		if r0 then -- どちらでも掛かるなら、自分の体の外まで押し出す
			local a0, b0 = span(r0)
			local need = b0 + W / 2 + 6
			if math.abs(c - a0) < need then c = a0 + (c < a0 and -need or need) end
		end
		g.SizeOffset = Vector2.new((math.clamp(c, W / 2 + 8, view.X - W / 2 - 8) - x) / W, 0)
	end
end
local function bubble(p: Player, s: string)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return end
	if up[p.UserId] then up[p.UserId]:Destroy() end
	local n = Words.stamp(s)
	-- 頭の上は、名前や行き先と重なって読みづらい。体の横、肩の高さに一枚だけ出す。
	-- ほかの人の札は少し小さく、自分から遠い側へ。自分の体に掛かる時は、画面の端の方へ逃がす（Talk.step）
	local mine = p == me
	local W, H = mine and 56 or 46, mine and 118 or 97
	local g = make("BillboardGui", { Name = "Say", Size = UDim2.fromOffset(px(W), px(H)), StudsOffset = Vector3.new(mine and 1.9 or 0, 0.3, 0), SizeOffset = Vector2.new(mine and 0.5 or 0, 0), LightInfluence = 0, AlwaysOnTop = true, MaxDistance = 400, ResetOnSpawn = false, Adornee = r }, me:WaitForChild("PlayerGui"))
	up[p.UserId] = g
	g:SetAttribute("Far", not mine)
	if not mine then Talk.aside() end
	local c = make("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1 }, g)
	local z = make("UIScale", { Scale = 0.8 }, c)
	local put = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 2 }
	if n then Ink.fuda(n, H - 6, put, c) else Ink.word(s, H - 6, put, c) end
	Tween:Create(c, TweenInfo.new(0.12), { GroupTransparency = 0 }):Play()
	Tween:Create(z, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(n and 3.4 or 3.2 + (utf8.len(s) or 0) * 0.06, function()
		Tween:Create(c, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
		task.wait(0.45)
		if up[p.UserId] == g then up[p.UserId] = nil end
		g:Destroy()
	end)
end
local function hear(id: number, s: string)
	local p = Ink.who(id)
	local k = id .. s
	if not p or os.clock() - (seen[k] or -99) < 1.3 then return end -- 御札は二つの道で届くので、後から来た方は捨てる
	seen[k] = os.clock()
	bubble(p, s)
	Fx.sound("paper", nil, p == me and 0.35 or 0.6, 1.15)
	if p ~= me and Hud.mateSay then Hud.mateSay(id, s, Words.stamp(s)) end -- 離れていても分かるよう、体力の横にも
	for _, f in Talk.heard do f(id, s) end
end
FxR.OnClientEvent:Connect(function(k: string, id: any, n: any) if k == "stamp" and typeof(id) == "number" and Words.ja[n] then hear(id, "#" .. n) end end)
task.spawn(function()
	local box = (Chat :: any):WaitForChild("TextChannels", 30)
	channel = box and box:WaitForChild("RBXGeneral", 30)
	local got = (Chat :: any).MessageReceived
	if not got then return end
	got:Connect(function(m: any)
		if not m.TextSource or m.Status ~= Enum.TextChatMessageStatus.Success then return end
		local n = string.match(m.Metadata or "", "^st:(%d+)$")
		hear(m.TextSource.UserId, n and "#" .. n or m.Text)
	end)
end)

---------------------------------------------------------------- 送る
local at = -99
function Talk.stamp(n: number): boolean
	if not Words.ja[n] or os.clock() - at < 1.5 then return false end
	at = os.clock()
	hear(me.UserId, "#" .. n)
	Act:FireServer("stamp", n)
	if Talk.can() then task.spawn(function() pcall(function() channel:SendAsync(Words.ja[n], "st:" .. n) end) end) end
	return true
end
local function note(s: string) Hud.tip(s); task.delay(4, function() Hud.tip("") end) end
function Talk.send(i: number): boolean
	local s = Talk.slots()[i]
	if not s then return false end
	local n = Words.stamp(s)
	if n then return Talk.stamp(n) end
	if os.clock() - at < 1.5 then return false end
	at = os.clock()
	if not Talk.can() then note("書いた言葉は、チャットを使える人だけが送れる。御札なら送れる") return false end
	task.spawn(function()
		local ok, m = pcall(function() return channel:SendAsync(s) end)
		if not ok or m and m.Status ~= Enum.TextChatMessageStatus.Success and m.Status ~= Enum.TextChatMessageStatus.Sending then note("いまは、その言葉を送れなかった") end
	end)
	return true
end
local DIGIT = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 } :: { [any]: number }
function Talk.key(k: any): boolean local i = DIGIT[k]; if not i then return false end; Talk.send(i); return true end

---------------------------------------------------------------- 指：「声」を押すと、四つが開く
local fan, btn: any, chips: { any } = nil :: any, nil, {}
local townTab: any = nil
if Hud.touch then
	btn = make("TextButton", { Name = "Koe", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -212, 1, -196), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
	pic("disc", { Size = UDim2.fromScale(1, 1), ImageColor3 = Ink.INK, ImageTransparency = 0.35, ZIndex = 1 }, btn)
	pic("enso", { Size = UDim2.fromScale(1.06, 1.06), Rotation = 160, ImageColor3 = Ink.PAPER, ImageTransparency = 0.3, ZIndex = 2 }, btn)
	Ink.text({ ruby = false, size = 19, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 3 }, btn):set("声")
	fan = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -244, 1, -196), Size = UDim2.fromOffset(4 * 50, 104), BackgroundTransparency = 1, Visible = false, ZIndex = 5 })
	local opened = 0
	local function open()
		fan.Visible = not fan.Visible
		if not fan.Visible then return end
		opened += 1
		local my = opened
		for _, q in chips do q:Destroy() end
		chips = {}
		for i, s in Talk.slots() do
			local n = Words.stamp(s)
			local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, (i - 0.5) * 50, 0.5, 0), Size = UDim2.fromOffset(49, 104), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, fan)
			if n then Ink.fuda(n, 98, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, o)
			else -- 自分で書いた言葉は、字の無い札に
				Ink.word(s, 98, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, o)
			end
			o.Activated:Connect(function() if Talk.send(i) then fan.Visible = false end end)
			chips[i] = o
		end
		task.delay(5, function() if opened == my then fan.Visible = false end end)
	end
	btn.Activated:Connect(open)
	-- 里では斬るボタンが無いので、右上の札（書き物・身支度・設定）の下にそろえる
	townTab = Ink.tab("声", open)
	Talk.tab = townTab
	townTab.Position = UDim2.new(1, -px(10), 0, px(170)) -- 130 は、お供の札
end
-- 毎コマ：話し相手がいる時だけ出す
function Talk.step(on: boolean)
	if next(up) then Talk.aside() end
	if not btn then return end
	local show, town = on and #Players:GetPlayers() > 1, Hud.inTown == true
	btn.Visible, townTab.Visible = show and not town, show and town and not Hud.hush
	fan.AnchorPoint = town and Vector2.new(1, 0) or Vector2.new(1, 0.5)
	fan.Position = town and UDim2.new(1, -px(130), 0, px(136)) or UDim2.new(1, -244, 1, -196)
	if not show then fan.Visible = false end
end
return Talk
