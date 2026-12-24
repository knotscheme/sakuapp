--!strict
-- 決着リプレイ：さいごの KO を もう1回 スローで 見せる。長おしで とばせる。じぶんの 画面だけ
--  対戦中は みんなの 体の 形を ずっと おぼえて おき（さいごの 数秒ぶん）、おわったら そっくりの 人形で うごかす
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lang = require(Shared:WaitForChild("Lang"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Style = require(script.Parent:WaitForChild("Style"))
local new, label, corner = Style.new, Style.label, Style.corner

local Replay = {}
Replay.__index = Replay

local HZ, KEEP = 1 / 30, 5 -- 1秒に 30コマ、5秒ぶん
local LEAD, TAIL = 0.75, 0.3 -- 決め手の 前、KO の あと
Replay.HOLD = 0.45 -- とばす 長おし（秒）
Replay.FRESH = 4 -- KO から これより あとの 終わり（時間切れなど）では 見せない

export type Frame = { t: number, c: { [Model]: { CFrame } } }

function Replay.new(ctx: any, ui: any): any
	local self: any = setmetatable({ ctx = ctx, ui = ui, frames = {}, events = {}, rigs = setmetatable({}, { __mode = "k" }), at = 0, off = false }, Replay)
	return self
end

-- 関節（Motor6D・AnimationConstraint）を いつも おなじ 順で
local function jointsOf(m: Model): { Instance }
	local out = {}
	for _, n in { "LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" } do
		local p = m:FindFirstChild(n)
		for _, j in p and p:GetChildren() or {} do
			if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then
				table.insert(out, j)
				break
			end
		end
	end
	return out
end

function Replay:clear()
	table.clear(self.frames)
	table.clear(self.events)
	self.ko = nil
end

-- 毎フレーム（対戦中だけ よぶ）
function Replay:record(list: { any }, modelOf: (number) -> Model?, now: number)
	if self.off or self.playing or now - self.at < HZ then
		return
	end
	self.at = now
	local fs = self.frames
	local fr: Frame = if fs[1] and now - fs[1].t > KEEP then table.remove(fs, 1) :: Frame else { t = now, c = {} }
	fr.t = now
	local old = fr.c
	fr.c = {}
	for _, f in list do
		local m = not f.out and modelOf(f.id)
		local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if m and root then
			local js = self.rigs[m]
			if not js or (js[1] and not js[1]:IsDescendantOf(m)) then
				js = jointsOf(m)
				self.rigs[m] = js
			end
			local row = old[m] or {}
			row[1] = root.CFrame
			for i, j in js do
				row[i + 1] = (j :: any).Transform
			end
			fr.c[m] = row
		end
	end
	table.insert(fs, fr)
end

-- おぼえて おく できごと（わざ・当たり）
function Replay:event(kind: string, info: any)
	if self.off or self.playing then
		return
	end
	local es, now = self.events, os.clock()
	while es[1] and now - es[1].t > KEEP do
		table.remove(es, 1)
	end
	table.insert(es, { t = now, k = kind, i = info })
end

function Replay:onKO(info: any)
	if self.off or self.playing then
		return
	end
	self.ko = { t = os.clock(), i = info }
end

-- 見せる はんいを きめる。t0・当たった とき・t1。見せる ものが なければ nil
function Replay:span(now: number): (number?, number?, number?)
	local ko = self.ko
	local fs = self.frames
	if self.off or not ko or now - ko.t > Replay.FRESH or #fs < 12 then
		return nil
	end
	local hit = nil
	for _, e in self.events do
		if e.k == "hit" and e.i.victim == ko.i.id and e.t <= ko.t then
			hit = e.t -- さいごに 当たった わざ
		end
	end
	hit = math.max(hit or ko.t - 0.9, ko.t - 2.6)
	local t0 = math.max(fs[1].t, hit - LEAD)
	local t1 = ko.t + TAIL
	if t1 - t0 < 0.4 then
		return nil
	end
	return t0, hit, t1
end

-- スローの ぐあい：決め手の まえは すこし ゆっくり、当たる ところは とても ゆっくり、とんで いく ところは ふつうに 近く
function Replay.rate(t: number, hit: number, t1: number): number
	local d = t - hit
	if d > -0.12 and d < 0.16 then
		return 0.16
	elseif d <= -0.12 then
		return 0.55
	end
	return if t1 - hit > 1.4 then 1 else 0.6
end

-- そっくりの 人形（スクリプト・名ふだ・音は ぬく）
function Replay.ghost(m: Model): Model?
	local keep: { [Instance]: boolean } = {}
	for _, d in { m :: Instance, table.unpack(m:GetDescendants()) } do
		if not d.Archivable then
			keep[d] = true
			d.Archivable = true
		end
	end
	local g = m:Clone()
	for d in keep do
		d.Archivable = false
	end
	if not g then
		return nil
	end
	for _, tag in CollectionService:GetTags(g) do
		CollectionService:RemoveTag(g, tag)
	end
	for _, d in g:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Animator") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = false, false, false, 0
		end
	end
	local hum = g:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.EvaluateStateMachine = false
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	g.Name = "HA_Ghost"
	return g
end

-- 本物を かくす。もどす 関数を かえす
local function hide(list: { Model }): () -> ()
	local old: { [any]: any } = {}
	for _, m in list do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				old[d] = (d :: any).LocalTransparencyModifier;
				(d :: any).LocalTransparencyModifier = 1
			elseif d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then
				old[d] = (d :: any).Enabled;
				(d :: any).Enabled = false
			end
		end
	end
	return function()
		for d, v in old do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = v
			else
				d.Enabled = v
			end
		end
	end
end
Replay._hide = hide

function Replay:_screen(): any
	if self.gui then
		return self.gui
	end
	local root = new("TextButton", { Name = "Replay", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 28 }, self.ui.gui)
	local S: any = { root = root, bars = {} }
	for i = 0, 1 do
		S.bars[i + 1] = Style.wide(new("Frame", { Size = UDim2.fromScale(1, 0.1), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 28 }, root))
	end
	-- 左上：REPLAY（赤い 点が 点めつ）
	local tag = new("Frame", { Size = UDim2.fromScale(0.3, 0.075), Position = UDim2.fromScale(0.05, 0.115), BackgroundTransparency = 1, ZIndex = 29 }, root)
	S.dot = new("Frame", { Size = UDim2.fromScale(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.fromRGB(255, 60, 60), ZIndex = 29 }, tag)
	corner(S.dot, 100)
	label(tag, { Size = UDim2.fromScale(0.86, 1), Position = UDim2.fromScale(0.14, 0), Text = "REPLAY", AutoLocalize = false, Font = Style.EN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 29 })
	S.who = label(root, { Size = UDim2.fromScale(0.6, 0.062), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.95), Text = "", AutoLocalize = false, Font = Style.JP2, TextColor3 = Style.YELLOW, ZIndex = 29 })
	-- 右下：長おしで スキップ（ゲージが たまる）
	local skip = new("Frame", { Size = UDim2.fromScale(0.24, 0.06), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.97, 0.885), BackgroundColor3 = Color3.fromRGB(16, 14, 30), BackgroundTransparency = 0.25, ClipsDescendants = true, ZIndex = 29 }, root)
	corner(skip, 8)
	S.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(230, 160, 40), BorderSizePixel = 0, ZIndex = 29 }, skip)
	corner(S.fill, 8)
	label(skip, { Size = UDim2.fromScale(0.92, 0.76), Position = UDim2.fromScale(0.04, 0.12), Text = "長押しでスキップ", Font = Style.JP2, ZIndex = 30 })
	self.gui = S
	return S
end

-- 見せる。おわったら done（かならず 1回 よぶ）。見せる ものが なければ すぐ done
function Replay:play(blast: any, done: () -> ())
	local ctx = self.ctx
	local t0, hit, t1 = self:span(os.clock())
	if not t0 or not hit or not t1 or self.playing then
		done()
		return false
	end
	local ko = self.ko.i
	local frames = {}
	for _, fr in self.frames do
		if fr.t >= t0 - HZ * 2 and fr.t <= t1 + HZ * 2 then
			table.insert(frames, fr)
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "HA_Replay"
	local ghosts: { [Model]: any } = {}
	local byId: { [number]: Model } = {}
	local reals = {}
	for _, f in ctx.state.fighters or {} do
		local m = ctx.cam:modelOf(f.id)
		local seen = false
		for _, fr in frames do
			seen = seen or m ~= nil and fr.c[m] ~= nil
		end
		if m then
			table.insert(reals, m)
			local g = seen and Replay.ghost(m) or nil
			if g then
				g.Parent = folder
				ghosts[m] = { m = g, root = g:FindFirstChild("HumanoidRootPart"), js = jointsOf(g) }
				byId[f.id] = g
			end
		end
	end
	local vg = byId[ko.id]
	if #frames < 8 or not vg then
		folder:Destroy()
		done()
		return false
	end
	folder.Parent = workspace
	self.playing = true
	if type(ctx.pet) == "table" then
		ctx.pet.off = true
	end
	local unhide = hide(reals)
	local S = self:_screen()
	S.root.Visible = true
	S.fill.Size = UDim2.fromScale(0, 1)
	S.who.Text = ko.byName and Lang.f("%s が %s をKO！", tostring(ko.byName), tostring(ko.name)) or ""
	-- できごと：はじまりから 順に
	local evs = {}
	for _, e in self.events do
		if e.t >= t0 and e.t <= t1 then
			table.insert(evs, e)
		end
	end
	table.insert(evs, { t = math.min(self.ko.t, t1), k = "ko", i = ko })
	local ei = 1
	local t = t0
	local fi = 1
	local held: number? = nil
	local conns: { RBXScriptConnection } = {}
	local cur: CFrame? = nil
	local over = false
	local killer = ko.by and byId[ko.by]
	local center = ko.center
	local function finish()
		if over then
			return
		end
		over = true
		for _, c in conns do
			c:Disconnect()
		end
		ctx.cam.film = nil
		S.root.Visible = false
		unhide()
		folder:Destroy()
		self.playing = false
		if type(ctx.pet) == "table" then
			ctx.pet.off = false
		end
		self:clear()
		done()
	end
	local function rootPos(g: Model?): Vector3?
		local r = g and g:FindFirstChild("HumanoidRootPart") :: BasePart?
		return r and r.Position or nil
	end
	local function step(dt: number)
		dt = math.min(dt, 0.1)
		if held and os.clock() - held >= Replay.HOLD then
			finish()
			return
		end
		S.fill.Size = UDim2.fromScale(held and math.clamp((os.clock() - held) / Replay.HOLD, 0, 1) or 0, 1)
		S.dot.BackgroundTransparency = os.clock() % 0.8 < 0.5 and 0 or 0.8
		t += dt * Replay.rate(t, hit, t1)
		if t >= t1 then
			finish()
			return
		end
		while frames[fi + 1] and frames[fi + 1].t <= t do
			fi += 1
		end
		local a, b = frames[fi], frames[fi + 1] or frames[fi]
		local k = b.t > a.t and math.clamp((t - a.t) / (b.t - a.t), 0, 1) or 0
		for m, g in ghosts do
			local ra, rb = a.c[m], b.c[m]
			if ra and g.root then
				rb = rb or ra
				-- ワープ（でなおし）は つながない
				g.root.CFrame = (rb[1].Position - ra[1].Position).Magnitude < 12 and ra[1]:Lerp(rb[1], k) or ra[1]
				for i, j in g.js do
					if ra[i + 1] then
						(j :: any).Transform = ra[i + 1]:Lerp(rb[i + 1] or ra[i + 1], k)
					end
				end
			elseif g.root then
				g.root.CFrame = CFrame.new(0, -4000, 0)
			end
		end
		while evs[ei] and evs[ei].t <= t do
			local e = evs[ei]
			ei += 1
			pcall(function()
				local i = e.i
				if e.k == "swing" then
					local g = byId[i.id]
					local p = rootPos(g)
					if g and p and i.key ~= "ult" and i.key ~= "chargeStart" then
						ctx.fx:swing(p, i.job, i.key, i.facing, g, tonumber(i.lvl))
					end
				elseif e.k == "hit" then
					ctx.fx:hit(i, false)
					local g = byId[i.victim]
					if g then
						ctx.fx:hitFlash(g, i.heavy == true)
					end
				elseif blast then
					ctx.fx:ko(i, blast)
				end
			end)
		end
	end
	-- カメラ：ふたりの あいだ → とんで いく 相手を 追う
	ctx.cam.film = function(dt: number): CFrame?
		local v = rootPos(vg) or center
		local a = rootPos(killer) or v
		local d = v - a
		local near = d.Magnitude < 26
		local at = near and a:Lerp(v, 0.5) or v
		local dist = near and math.clamp(13 + math.abs(d.X) * 0.7 + math.abs(d.Y) * 0.9, 13, 30) or 26
		if blast then
			at = Vector3.new(math.clamp(at.X, center.X - blast.X + 10, center.X + blast.X - 10), math.clamp(at.Y, center.Y + blast.Bottom + 10, center.Y + blast.Top - 10), center.Z)
		end
		local want = CFrame.lookAt(at + Vector3.new(d.X >= 0 and -dist * 0.22 or dist * 0.22, dist * 0.1, dist), at + Vector3.new(0, 0.6, 0))
		cur = cur and (cur :: CFrame):Lerp(want, 1 - math.exp(-7 * dt)) or want
		return cur
	end
	table.insert(conns, (self.tick or RunService.RenderStepped):Connect(function(dt)
		if not pcall(step, dt) then
			finish()
		end
	end))
	local function press(io: InputObject)
		local ty = io.UserInputType
		if ty == Enum.UserInputType.Touch or ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Keyboard or ty == Enum.UserInputType.Gamepad1 then
			return true
		end
		return false
	end
	-- 攻撃の れんだで とばない ように、はじまってから あらためて おした 分だけ 数える
	table.insert(conns, UserInputService.InputBegan:Connect(function(io)
		if press(io) then
			held = held or os.clock()
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(io)
		if press(io) then
			held = nil
		end
	end))
	-- まんいち 止まっても けっかは かならず 出す
	task.delay(12, finish)
	return true
end

return Replay
