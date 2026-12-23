--!strict
-- オープニング：絵と 字幕で 見せる 30秒くらいの おはなし
--  眠る 3人 → 博士 → カプセルを えらぶ → えらんだ キャラの 脱出（カプセル破壊・逃走）→ ストーリー1
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Snd = require(Shared:WaitForChild("Snd"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Style = require(script.Parent:WaitForChild("Style"))
local ArtLoad = require(script.Parent:WaitForChild("ArtLoad"))

local new, corner, stroke, label, image, button = Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW = Style.INK, Style.YELLOW
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local OP = Art.UI.op

local IntroUI = {}
IntroUI.__index = IntroUI

-- えらべる 3人。x … 眠る 絵の 中の カプセルの まん中（0〜1）
IntroUI.Picks = {
	{ job = "beast", x = 0.272, color = rgb(90, 230, 255), word = "速くて強い", sound = "claw" },
	{ job = "flame", x = 0.5, color = rgb(255, 150, 50), word = "燃やして攻める", sound = "fire" },
	{ job = "magnet", x = 0.728, color = rgb(120, 170, 255), word = "引きよせて戦う", sound = "zap" },
}

-- img … 絵 ／ who … 話す 人 ／ alarm … 赤い 警報 ／ boom … はじめに ゆれて 光る
-- say … 声（Snd.Voice）、at 秒 おくれて 話す ／ sfx … { 名前, なん秒め } ／ loop … ながしつづける 音
local PROLOGUE = {
	{ img = OP.sleep, text = "夜の研究所。つかまった3人が、カプセルの中で眠っていた。", say = "nar", at = 0.7 },
	{ img = OP.doc, who = "Dr.ヌル", text = "実験は成功だ。もう人間には戻れんぞ！", say = "doc1", at = 0.4 },
	{ img = OP.doc, who = "Dr.ヌル", text = "さあ、最強の兵器として目を覚ますがいい！", near = true, say = "doc2", at = 0.2, sfx = { { "laugh", 3.7 } }, stay = 5.6 },
}
-- キャラごとの 音（やぶる とき・にげる とき）
local NOISE = {
	beast = { brk = { { "roar", 0.35 } }, run = { { "growl", 0 }, { "robots", 0.2 }, { "robots", 3 } } },
	flame = { brk = { { "flame", 0.2 }, { "flame", 1.4 } }, run = { { "flame", 0 }, { "robots", 0.2 }, { "flame", 1.8 }, { "robots", 3 } } },
	magnet = { brk = { { "rip", 0.1 } }, run = { { "stomp", 0 }, { "robots", 0.3 }, { "stomp", 0.7 }, { "stomp", 1.4 }, { "stomp", 2.1 }, { "stomp", 2.8 }, { "stomp", 3.5 } } },
}
local function escape(job: string): { any }
	return {
		{ img = OP.brk[job], text = "警報！ カプセルを破って、ひとりのミュータントが目を覚ました！", alarm = true, boom = true, say = "pa", at = 1.3, sfx = NOISE[job].brk },
		{ img = OP.run[job], who = JobConfig.get(job).Name, text = "だれの兵器にもならない。逃げるんだ、この力で！", alarm = true, near = true, say = job, at = 0.5, sfx = NOISE[job].run },
	}
end
IntroUI.Escape = escape
IntroUI.Prologue = PROLOGUE
local HOLD = 2 -- 文字が 出おわってから つぎへ すすむまで

function IntroUI.new(ui: any)
	local self = setmetatable({ ui = ui, on = false, run = 0, tap = 0 }, IntroUI) :: any
	local gui = new("ScreenGui", { Name = "IntroUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 90, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, ui.gui.Parent)
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	self.gui = gui
	local root = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
	self.root = root
	-- 絵の 台（16:9 の まま 画面を うめる）
	self.bias = 0.22
	self.stage = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.3), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, root)
	self.zoom = new("UIScale", {}, self.stage)
	self.pics = {}
	for i = 1, 2 do
		self.pics[i] = image(self.stage, "", { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, ZIndex = i })
	end
	self.alarm = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 20, 20), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, root)
	-- 上下の 黒い 帯（映画の 画面）
	local top = new("Frame", { Size = UDim2.fromScale(1, 0.07), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 5 }, root)
	self.shade = new("Frame", { Size = UDim2.fromScale(1, 0.42), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 5 }, root)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.3), NumberSequenceKeypoint.new(1, 0) }) }, self.shade)
	self.top = top
	-- 字幕
	local cap = new("Frame", { Size = UDim2.fromOffset(900, 110), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), BackgroundTransparency = 1, ZIndex = 7 }, root)
	Style.autoScale(cap, 620, 0.55, 1.2)
	self.cap = cap
	self.who = new("Frame", { Size = UDim2.fromOffset(190, 34), BackgroundColor3 = Style.PURPLE, ZIndex = 7 }, cap)
	corner(self.who, 8)
	stroke(self.who, 3)
	self.whoText = label(self.who, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = "", TextColor3 = YELLOW, ZIndex = 8 })
	self.text = label(cap, { Size = UDim2.new(1, 0, 0, 62), Position = UDim2.fromOffset(0, 42), Text = "", Font = Style.JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 8 })
	Style.cap(self.text, 29)
	new("UIStroke", { Thickness = 2.5, Color = INK }, self.text)
	self.skip = button(root, "スキップ", Style.GREY, { Name = "Skip", Size = UDim2.fromOffset(118, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), ZIndex = 20 })
	self.flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 15 }, root)
	self.black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 30 }, root)
	self:_buildPick()

	root.Activated:Connect(function()
		self.tap += 1
	end)
	self.skip.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self.skipping = true
	end)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local w = math.max(vp.X, vp.Y * 16 / 9)
		self.stage.Size = UDim2.fromOffset(w, w * 9 / 16)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	RunService.Heartbeat:Connect(function(dt)
		self:_tick(dt)
	end)
	return self
end

----------------------------------------------------------------- 音
-- loop の 音は self.loops に のこし、おわりに ゆっくり けす
function IntroUI:_sound(name: string, loop: boolean?): Sound
	local d = (Snd.Intro :: any)[name]
	local s = new("Sound", { Name = "Intro_" .. name, SoundId = d[1], Volume = d[2], PlaybackSpeed = d[3], Looped = loop == true }, SoundService) :: Sound
	if loop then
		self.loops[name] = s
	else
		table.insert(self.shots, s)
		Debris:AddItem(s, 20)
	end
	s:Play()
	return s
end

function IntroUI:_fade(name: string, sec: number)
	local s = self.loops[name]
	if s then
		self.loops[name] = nil
		TweenService:Create(s, TweenInfo.new(sec), { Volume = 0 }):Play()
		Debris:AddItem(s, sec + 0.1)
	end
end

-- BGM は 設定で 音楽が OFF なら ならさない
function IntroUI:_music(name: string?)
	for _, n in { "score", "escape" } do
		if n ~= name then
			self:_fade(n, 0.8)
		end
	end
	if name and not self.loops[name] and self.ui.ctx.fx.musicOn ~= false then
		self:_sound(name, true)
	end
end

-- 声。ながさ（秒）を かえす
function IntroUI:_say(key: string): number
	local r = (Snd.Voice :: any)[key]
	local v = self.voice
	if not v then
		return 0
	end
	v:Stop()
	v.PlaybackRegion = NumberRange.new(r[1], r[2])
	v.TimePosition = r[1]
	v:Play()
	return r[2] - r[1]
end

function IntroUI:_hush()
	if self.voice then
		self.voice:Stop()
	end
	for _, s in self.shots do
		s:Destroy()
	end
	table.clear(self.shots)
end

-- ロビーの BGM を とめて、オープニングの 音を よういする
function IntroUI:_soundOn()
	self.loops, self.shots = {}, {}
	local d = Snd.Intro.voice
	self.voice = new("Sound", { Name = "Intro_voice", SoundId = d[1], Volume = d[2], PlaybackRegionsEnabled = true }, SoundService)
	local bgm = self.ui.ctx.fx.bgm
	if typeof(bgm) == "Instance" then
		TweenService:Create(bgm, TweenInfo.new(0.5), { Volume = 0 }):Play()
	end
	-- さきに 読んで おく（なる ときに おくれない）
	task.spawn(function()
		local list: { any } = { self.voice }
		for _, x in Snd.Intro do
			local s = Instance.new("Sound")
			s.SoundId = x[1] :: string
			table.insert(list, s)
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

function IntroUI:_soundOff()
	for n in table.clone(self.loops) do
		self:_fade(n, 0.8)
	end
	self:_hush()
	if self.voice then
		self.voice:Destroy()
		self.voice = nil
	end
	local fx = self.ui.ctx.fx
	if typeof(fx.bgm) == "Instance" then
		fx:setMusic(fx.musicOn ~= false)
	end
end

----------------------------------------------------------------- カプセルを えらぶ
function IntroUI:_buildPick()
	local fx = function(...)
		self.ui.ctx.fx:play(...)
	end
	-- 3つの カプセルの 上の おす ところ（絵と いっしょに うごく）
	self.zones = {}
	for i, p in IntroUI.Picks do
		local z = new("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p.x, 0.455), Size = UDim2.fromScale(0.15, 0.52), BackgroundColor3 = p.color, BackgroundTransparency = 1, Visible = false, ZIndex = 6 }, self.stage)
		corner(z, 18)
		local st = stroke(z, 5, p.color)
		st.Transparency = 1
		-- えらぶと カプセルの 中に すがたが うかぶ
		local ch = image(z, Art.Char[p.job], { Size = UDim2.fromScale(1.5, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1, ZIndex = 7 })
		self.zones[i] = { btn = z, stroke = st, char = ch }
		z.Activated:Connect(function()
			if self.pick ~= i then
				fx(p.sound, 1, 0.6)
				self:_say("p_" .. p.job)
				self:choose(i)
			end
		end)
	end
	local head = label(self.root, { Size = UDim2.fromScale(0.6, 0.085), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.03), Text = "だれを目覚めさせる？", TextColor3 = YELLOW, TextStrokeTransparency = 1, Visible = false, ZIndex = 9 })
	new("UIStroke", { Thickness = 4, Color = INK }, head)
	self.pickHead = head
	local card = new("Frame", { Size = UDim2.fromOffset(760, 92), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), BackgroundColor3 = Style.PANEL, BackgroundTransparency = 0.08, Visible = false, ZIndex = 9 }, self.root)
	corner(card, 14)
	stroke(card, 4)
	Style.autoScale(card, 620, 0.55, 1.2)
	self.card = card
	self.cardIcon = image(card, "", { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(12, 9), ZIndex = 10 })
	self.cardName = label(card, { Size = UDim2.fromOffset(200, 34), Position = UDim2.fromOffset(98, 10), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10 })
	self.cardWord = label(card, { Size = UDim2.fromOffset(220, 26), Position = UDim2.fromOffset(300, 15), Text = "", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10 })
	label(card, { Size = UDim2.fromOffset(400, 24), Position = UDim2.fromOffset(98, 54), Text = "あとで3人とも使えるよ", Font = Style.JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10 })
	self.okBtn = button(card, "これにする！", Style.GREEN, { Size = UDim2.fromOffset(210, 64), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), ZIndex = 10 })
	self.okBtn.Activated:Connect(function()
		fx("click")
		self.chosen = IntroUI.Picks[self.pick or 1].job
	end)
end

function IntroUI:choose(i: number)
	self.pick = i
	local p = IntroUI.Picks[i]
	local jc = JobConfig.get(p.job)
	for k, z in self.zones do
		local on = k == i
		TweenService:Create(z.stroke, TweenInfo.new(0.2), { Transparency = on and 0 or 0.65 }):Play()
		TweenService:Create(z.btn, TweenInfo.new(0.2), { BackgroundTransparency = on and 0.78 or 1 }):Play()
		TweenService:Create(z.char, TweenInfo.new(0.35), { ImageTransparency = on and 0 or 1 }):Play()
	end
	self.cardIcon.Image = Art.Type[p.job]
	self.cardName.Text = jc.Name
	self.cardName.TextColor3 = p.color
	self.cardWord.Text = p.word
	self.card.Visible = true
end

----------------------------------------------------------------- うごき
function IntroUI:_tick(dt: number)
	if not self.on then
		return
	end
	local t = os.clock()
	self.alarm.BackgroundTransparency = self.alarmOn and 0.9 + math.sin(t * 5) * 0.06 or 1
	self.shake = math.max(0, (self.shake or 0) - dt * 1.4)
	local a = self.ui.ctx.fx.shakeOff and 0 or self.shake * self.shake * 26
	-- よこ長の 画面では 上（顔）を 多めに 見せる。えらぶ ときは まん中
	self.bias += ((self.pickHead.Visible and 0.5 or 0.22) - self.bias) * math.min(1, dt * 6)
	local h = self.stage.Size.Y.Offset
	local y = -(h - self.root.AbsoluteSize.Y) * self.bias + h * 0.3
	self.stage.Position = UDim2.new(0.5, math.sin(t * 71) * a, 0, y + math.cos(t * 83) * a)
end

-- 絵を かさねて きりかえる。near … はじめから よせて 見せる
function IntroUI:_pic(img: string, near: boolean?, still: boolean?)
	local a, b = self.pics[1], self.pics[2]
	if b.Image ~= "" then
		a.Image, a.ImageTransparency = b.Image, 0
	end
	b.Image, b.ImageTransparency = img, 1
	TweenService:Create(b, TweenInfo.new(0.45), { ImageTransparency = 0 }):Play()
	self.zoom.Scale = near and 1.08 or 1.02
	if not still then
		TweenService:Create(self.zoom, TweenInfo.new(7, Enum.EasingStyle.Linear), { Scale = near and 1.18 or 1.11 }):Play()
	else
		TweenService:Create(self.zoom, TweenInfo.new(0.6), { Scale = 1 }):Play()
	end
end

-- 1まい ぶん。タップで 文字を ぜんぶ → もう一度で つぎへ
function IntroUI:_scene(s: any, run: number)
	self:_pic(s.img, s.near)
	self.alarmOn = s.alarm == true
	self.who.Visible = s.who ~= nil
	self.whoText.Text = s.who or ""
	local str = Lang.t(s.text)
	self.text.Text = str
	self.text.MaxVisibleGraphemes = 0
	local fx = self.ui.ctx.fx
	if s.boom then
		self.shake = 1.2
		self.flash.BackgroundTransparency = 0
		TweenService:Create(self.flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		fx:play("glass", 1, 1)
		fx:play("bigBoom", 1, 0.7)
	elseif s.near then
		self.shake = 0.5
	end
	local n = utf8.len(str) or 0
	-- 声・音。文字は 声の ながさに あわせて 出す
	local v = s.say and (Snd.Voice :: any)[s.say]
	local vlen = v and v[2] - v[1] or 0
	local rate = math.max(0.045, vlen * 0.8 / math.max(1, n))
	local stay = s.stay or (s.at or 0) + vlen + 0.7
	local spoken, played, t0 = not s.say, 0, os.clock()
	local sfx = s.sfx or {}
	if s.alarm and not self.loops.alarm then
		self:_music("escape")
		self:_fade("bubbles", 0.3)
		self:_sound("alarm", true)
	end
	local tap0, shown, t = self.tap, 0, 0
	while self.run == run and not self.skipping do
		t += task.wait()
		local now = os.clock() - t0
		if not spoken and now >= (s.at or 0) then
			spoken = true
			self:_say(s.say)
		end
		while played < #sfx and now >= sfx[played + 1][2] do
			played += 1
			self:_sound(sfx[played][1])
		end
		if shown < n then
			shown = self.tap ~= tap0 and n or math.min(n, math.max(0, math.floor((t - (s.at or 0)) / rate)))
			self.text.MaxVisibleGraphemes = shown >= n and -1 or shown
			if shown >= n then
				t, tap0 = 0, self.tap
			end
		elseif (t >= HOLD and now >= stay) or self.tap ~= tap0 then
			self:_hush()
			return
		end
	end
end

function IntroUI:_pickMode(on: boolean)
	self.cap.Visible = not on
	self.skip.Visible = not on
	self.pickHead.Visible = on
	self.card.Visible = on
	self.shade.BackgroundTransparency = on and 0.35 or 0
	self.top.Visible = not on
	for _, z in self.zones do
		z.btn.Visible = on
	end
end

-- done(job) … おわった（いちばん 上の 黒が かぶって いる あいだに よぶ）
function IntroUI:play(done: (string) -> ())
	if self.on then
		return
	end
	self.on = true
	self.run += 1
	local run = self.run
	self.skipping, self.chosen, self.pick, self.alarmOn = false, nil, nil, false
	self.pics[1].Image, self.pics[2].Image = "", ""
	self.text.Text = ""
	self.who.Visible = false
	self.black.BackgroundTransparency = 0
	self:_pickMode(false)
	self.gui.Enabled = true
	self:_soundOn()
	self:_music("score")
	self:_sound("hum", true)
	self:_sound("bubbles", true)
	-- さいしょの 絵が とどくまで すこし まつ（のこりは うしろで）
	local ready = false
	task.spawn(function()
		ArtLoad.fetch({ OP.sleep }, 1)
		ready = true
		local rest = { OP.doc }
		for _, p in IntroUI.Picks do
			table.insert(rest, Art.Char[p.job])
			table.insert(rest, OP.brk[p.job])
			table.insert(rest, OP.run[p.job])
		end
		ArtLoad.fetch(rest, 3)
	end)
	local t0 = os.clock()
	repeat
		task.wait(0.1)
	until (ready and os.clock() - t0 > 0.5) or os.clock() - t0 > 4
	TweenService:Create(self.black, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
	for _, s in PROLOGUE do
		if not self.skipping then
			self:_scene(s, run)
		end
	end
	-- えらぶ
	self.skipping, self.alarmOn = false, false
	self:_hush()
	self:_say("pick")
	self:_pic(OP.sleep, false, true)
	self:_pickMode(true)
	self:choose(2)
	while self.run == run and not self.chosen do
		task.wait()
	end
	local job = self.chosen or "beast"
	self:_hush()
	self:_pickMode(false)
	for _, s in escape(job) do
		if not self.skipping and self.run == run then
			self:_scene(s, run)
		end
	end
	TweenService:Create(self.black, TweenInfo.new(0.5), { BackgroundTransparency = 0 }):Play()
	self:_soundOff()
	task.wait(0.55)
	done(job)
	task.wait(0.4)
	self.alarmOn = false
	TweenService:Create(self.black, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
	for _, p in self.pics do
		p.Image = "" -- 大きな 絵を もちつづけない
	end
	self.gui.Enabled = false
	self.on = false
end

return IntroUI
