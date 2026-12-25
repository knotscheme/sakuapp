-- わざの 見た目を 1コマずつ 記録する（tools/preview/run.py が つかう）
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared.Config.JobConfig)
local Combat = require(Shared.Combat)
local Mutation = require(Shared.Mutation)
if not workspace.CurrentCamera then
	local c = Instance.new("Camera"); c.Parent = workspace; workspace.CurrentCamera = c
end
local FX, Pose, MoveFX = __req("FXController"), __req("Pose"), __req("MoveFX")
local errs = {}
game:GetService("LogService").MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError or t == Enum.MessageType.MessageWarning then table.insert(errs, m) end end)
local fx = FX.new()
local RaidFX, RaidConfig = __req("RaidFX"), require(Shared.Config.RaidConfig) -- ジョブに ボスの Id を 書くと レイドの わざ
local LIST = __LIST -- { { ジョブ, { キー }, 高さ } }
local function capture(JOB, SEQ, AIR)
local FULL = string.sub(JOB, -1) == "3" -- 3 … 進化アバターの 全身の すがた
local EVO = FULL or string.sub(JOB, -1) == "2" -- beast2 の ように 2 を つけると 進化アバター
if EVO then JOB = string.sub(JOB, 1, -2) end
if string.sub(JOB, -1) == "F" then FULL = true; JOB = string.sub(JOB, 1, -2) end -- F … ふつうの 変身（全身）の すがた
local SK = ({ ["4"] = "moon", ["5"] = "moon", ["6"] = "moong", ["7"] = "duck", ["8"] = "duck", ["9"] = "onigiri", ["0"] = "onigiri", x = ({ papillonx = "bee", mirrorx = "glass", melodyx = "diva" })[JOB], X = ({ papillonX = "bee", mirrorX = "glass", melodyX = "diva" })[JOB] })[string.sub(JOB, -1)] -- 4＝月影の 装備、5＝月影の 全身、6＝黒金の 全身、7・8＝ひよこさんの ふだん・変身中、9・0＝おにぎりの ふだん・変身中
if SK then FULL = not string.find("479x", string.sub(JOB, -1)); EVO = SK; JOB = string.sub(JOB, 1, -2) end
errs = {}
local BOSS = RaidConfig.get(JOB)
-- ストーリーの ボス（bastion など）。キー awake … 覚醒
local SB = require(Shared.Config.BossConfig).get(JOB)
if SB then
	for _, c in require(Shared.Config.StoryConfig).List do
		local fo: any = c.Stages[#c.Stages].Foes[1]
		if fo.Model == SB.Id then JOB = fo.Job end
	end
end
local O = Vector3.new(0, 500, 0)
local floor = Instance.new("Part"); floor.Anchored = true; floor.Size = Vector3.new(120, 4, 30); floor.CFrame = CFrame.new(O - Vector3.new(0, 2, 0)); floor.Parent = workspace
local function mk(job, x, f, y)
	-- つかう 人は 本物の アバター（装備の あい ぐあいを 見る）
	local okD, own = pcall(function() return game:GetService("Players"):GetHumanoidDescriptionFromUserId(11694137373) end)
	local d = if job and okD and AIR ~= 2 and SEQ[1] ~= "show" then own else Instance.new("HumanoidDescription")
	local r = game:GetService("Players"):CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	r.Parent = workspace
	local root = r.HumanoidRootPart
	root.Anchored = true
	local h = r.Humanoid.HipHeight + root.Size.Y / 2
	r:PivotTo(CFrame.lookAt(O + Vector3.new(x, h + (y or 0), 0), O + Vector3.new(x + f, h + (y or 0), 0)))
	if job and BOSS then
		Mutation.apply(r, BOSS.Job, true, BOSS.Id)
		r:ScaleTo(BOSS.Scale)
		local h2 = r.Humanoid.HipHeight + r.HumanoidRootPart.Size.Y / 2
		r:PivotTo(CFrame.lookAt(O + Vector3.new(-5, h2, 0), O + Vector3.new(0, h2, 0)))
	elseif job and SB then
		Mutation.apply(r, JOB, true, SB.Id)
		r.Mutation:SetAttribute("Fx", SB.Fx)
		r:ScaleTo(require(Shared.Config.BossConfig).Scale)
		local h2 = r.Humanoid.HipHeight + r.HumanoidRootPart.Size.Y / 2
		r:PivotTo(CFrame.lookAt(O + Vector3.new(x, h2, 0), O + Vector3.new(x + f, h2, 0)))
	elseif job then Mutation.apply(r, job, FULL or SEQ[1] == "ult" or SEQ[1] == "shed", nil, EVO) end
	return r
end
local A = mk(JOB, SEQ[1] == "show" and 0 or -3, 1, AIR)
if SEQ[1] == "stand" then Mutation.apply(A, JOB, true) end -- stand … 変身（全身）で 立つだけ、gearup … 装備だけ
local KO = string.match(SEQ[1], "^ko(%a+)$") -- koclock … ガチャの KO演出（ガチャの 背中・ぼうしも つける）
if KO then require(Shared.Gear).apply(A, if KO == "moon" then { back = "moon", hat = "fox" } else { back = KO == "club" and "taiko" or "gear", hat = "horns" }) end
local WEAR = string.match(SEQ[1], "^wear(%a+)$") -- wearhorns … 頭の そうびを つけて ななめ 前を むいて 立つ
local GIANT = SEQ[1] == "giant" -- giant,attack,side … 巨大戦：巨大化して から わざ
if GIANT then Mutation.apply(A, JOB, true) end
if WEAR then
	if AIR == 1 or AIR == 2 then A.Mutation:Destroy() end -- 高さ 1 … タイプの 装備なし、2 … ふつうの 頭の アバター
	require(Shared.Gear).apply(A, { hat = WEAR })
	local rp = A.HumanoidRootPart.Position + Vector3.new(3, 0, 0) -- 画面の まん中
	A:PivotTo(CFrame.lookAt(rp, rp + Vector3.new(0.45, 0, 1)))
end
local DN = tonumber(string.match(SEQ[1], "^dance(%d)$")) -- dance0〜4 … クラブタイムの ダンス
local GAP = ({ special = 5, ult = 6.5 })[SEQ[1]] or 2.6
if JOB == "slime" and (SEQ[1] == "attack" or SEQ[1] == "side") then GAP = 3.8 end
if (JobConfig.move(JOB, SEQ[1]) or {}).Proj then GAP = 9 end
if JOB == "magnet" or JOB == "plant" or JOB == "slime" then if SEQ[1] == "special" or SEQ[1] == "special2" then GAP = 7 end end
if GIANT then GAP = 5 end
local V = mk(nil, WEAR and 40 or GAP, -1, 0)
-- クラウドでは 関節の Transform が 部品の いちに 出ない。骨の つながりを じぶんで 計算して おく
local rigs = {}
local function rig(m)
	local js, from, rigid = {}, {}, {}
	for _, d in m:GetDescendants() do
		local a, b, c0, c1
		if d:IsA("Motor6D") then
			a, b, c0, c1 = d.Part0, d.Part1, d.C0, d.C1
			d.Enabled = false
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			a, b, c0, c1 = d.Attachment0.Parent, d.Attachment1.Parent, d.Attachment0.CFrame, d.Attachment1.CFrame
			d.Enabled = false
		end
		if b then
			from[b] = true
			table.insert(js, { a = a, b = b, c0 = c0, c1 = c1, j = d })
		end
	end
	-- 親から 子の じゅんに
	local order, done = {}, { [m.HumanoidRootPart] = true }
	for _ = 1, 20 do
		for _, j in js do
			if not done[j.b] and done[j.a] then
				done[j.b] = true
				table.insert(order, j)
			end
		end
	end
	local best = {}
	for _, w in m:GetDescendants() do
		local p0, p1
		if w:IsA("WeldConstraint") or w:IsA("Weld") then p0, p1 = w.Part0, w.Part1 end
		if p0 and p1 and w.Name ~= "WingWeld" and w.Name ~= "ClothWeld" then
			if not from[p1] and done[p0] then best[p1] = p0 elseif not from[p0] and done[p1] then best[p0] = p1 end
		end
	end
	for p, b in best do table.insert(rigid, { p = p, b = b, o = b.CFrame:ToObjectSpace(p.CFrame) }) end
	for _, d in m:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then d.Enabled = false end
		if d:IsA("BasePart") then d.Anchored = true end
	end
	rigs[m] = { order = order, rigid = rigid, known = {} }
	for _, d in m:GetDescendants() do if d:IsA("WeldConstraint") then rigs[m].known[d] = true end end
end
rig(A); rig(V)
local function fk(m)
	-- わざの とちゅうで くっついた 部品（スライムの こぶし など）
	for _, w in m:GetDescendants() do
		if w:IsA("WeldConstraint") and not rigs[m].known[w] and w.Part0 and w.Part1 then
			rigs[m].known[w] = true
			table.insert(rigs[m].rigid, { p = w.Part1, b = w.Part0, o = w.Part0.CFrame:ToObjectSpace(w.Part1.CFrame) })
			w.Part1.Anchored = true
			w.Enabled = false
		end
	end
	for _, j in rigs[m].order do j.b.CFrame = j.a.CFrame * j.c0 * j.j.Transform * j.c1:Inverse() end
	for _, w in m:GetDescendants() do if w:IsA("Weld") and (w.Name == "WingWeld" or w.Name == "ClothWeld") and w.Part0 then w.Part1.CFrame = w.Part0.CFrame * w.C0 end end
	for _, r in rigs[m].rigid do r.p.CFrame = r.b.CFrame * r.o end
end
-- show,win / show,lose / show,sig … 勝ち・負け・専用の ポーズ
local SHOW = SEQ[1] == "show" and SEQ[2] or nil
if SHOW then
	V.HumanoidRootPart.CFrame = CFrame.new(0, V.HumanoidRootPart.Position.Y, -400)
	task.delay(0.25, function() Pose.show(A, SHOW, JOB, 60) end)
end
-- rain … ロビーに ふる 3Dの コインと ダイヤ
if SEQ[1] == "rain" then
	local SC, AF = require(Shared.Config.StageConfig), __req("AdminFX")
	SC.LobbyCenter = O
	local l, rr = {}, Random.new(4)
	for i = 1, 26 do
		local x = -13 + i % 13 * 2.2 + rr:NextNumber(-0.6, 0.6)
		table.insert(l, { 5000 + i, i % 2 == 0 and "coin" or "dia", x, 16, x, 0, rr:NextNumber(0, 1.6), rr:NextNumber(0.7, 1), 9, 0 })
	end
	AF.drops(l)
end
-- item … 対戦の アイテム：おちる → 取る → ききめ（文字と 印も 記録）
local ITEMT
local ITEM = SEQ[1] == "item" and __req("ItemFX") or nil
if ITEM then
	local function of(id) return id == 1 and A or V end
	local function on(i) ITEM.on(i, function() end, of) end
	V.HumanoidRootPart.CFrame += Vector3.new(4, 0, 0)
	local X, t0 = A.HumanoidRootPart.Position.X, 0
	for i, k in table.clone(SEQ) do
		if i == 1 then continue end
		local it, dur = ({ power = { p = 8 }, speed = { s = 8 }, shield = { g = true }, bomb = { b = true } })[k], k == "slow" and 3 or nil
		task.delay(t0, on, { e = "drop", id = i, k = k, pos = Vector3.new(X + 3, O.Y, 0), warn = 0.5, fall = 0.7, life = 10 })
		if k == "rainbow" then
			task.delay(t0 + 1.9, on, { e = "hp", id = i, hp = 0.5 })
		end
		task.delay(t0 + 2.3, function()
			on({ e = "got", id = i, k = k, by = 1, hit = dur and { 2 } or nil })
			ITEM.status({ { id = 1, it = it } })
			if k == "rainbow" then Mutation.apply(A, JOB, true); rig(A) end
		end)
		if k == "shield" then task.delay(t0 + 3.7, function() on({ e = "block", by = 1, pos = A.HumanoidRootPart.Position }); ITEM.status({}) end) end
		if k == "bomb" then task.delay(t0 + 3.7, function() on({ e = "boom", by = 1, pos = V.HumanoidRootPart.Position }); ITEM.status({}) end) end
		t0 += (k == "shield" or k == "bomb") and 4.6 or 4
	end
	ITEMT = t0 - 0.35
end
-- hz,lab,duck … ステージの 仕掛けを 順に
local HZT
local HZ = SEQ[1] == "hz" and __req("HazardFX") or nil
if HZ then
	local HC = require(Shared.Config.HazardConfig)
	HZT = 0.2
	for i, k in SEQ do
		if i == 1 then continue end
		local c = HC.get(k)
		local xs = c.N == 1 and { 0 } or c.N == 2 and { -7, 6 } or c.N == 3 and { -10, 0, 10 } or { -12, -4, 4, 12 }
		task.delay(HZT, HZ.on, { e = "warn", id = i, k = k, xs = c.Shape ~= "run" and xs or nil, dir = 1, half = 18, pos = O, warn = HC.Warn }, function() end)
		HZT += HC.Warn + (c.Shape == "run" and HC.runTime(c, 18) or c.T + 0.9)
	end
end
-- pet,slime … ペット：ついて くる・まつ・なでる・びっくり・奥義・勝ち（高さ 1 … ロビーの ならび）
local PET = SEQ[1] == "pet" and __req("PetFX") or nil
local PETJ = false
local PETV = function(_t) return 0 end
if PET then
	V.HumanoidRootPart.CFrame = CFrame.new(0, V.HumanoidRootPart.Position.Y, -400)
	local grown = string.sub(SEQ[2], -1) == "2" -- wolf2 … 進化した すがた。3つめ ride … 乗る
	A:SetAttribute("HA_PetLv", grown and 10 or 1)
	A:SetAttribute("HA_Pet", grown and string.sub(SEQ[2], 1, -2) or SEQ[2])
	game:GetService("CollectionService"):AddTag(A, "HA_Pet")
	PET.lane = AIR == 0
	PET.mine, PET.any = A, true
	PET.start()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	if SEQ[3] == "ride" then
		task.delay(3.4, function() A:SetAttribute("HA_Ride", true) end)
		task.delay(10.6, function() A:SetAttribute("HA_Ride", nil) end)
		PETV = function(t) return t > 0.8 and t < 1.8 and 13 or t > 4.6 and t < 6.4 and 15 or t > 7.4 and t < 9.4 and -15 or 0 end
	end
	for t, k in SEQ[3] == "ride" and { [11.2] = "win" } or { [6] = SEQ[3] or "pet", [8.7] = "hurt", [10] = "ult", [12.3] = "win" } do task.delay(t, PET.act, A, k) end
	PETV = SEQ[3] == "ride" and PETV or function(t) return t > 1 and t < 2.4 and 13 or t > 3.4 and t < 4.4 and (AIR == 0 and -11 or 11) or 0 end
end
local ids, parts, n, prev = {}, {}, 0, {} :: { any }
local frames = {}
local function r3(v) return math.floor(v * 100 + 0.5) / 100 end
local function rec(t)
	local fr = { t = r3(t), p = {}, tr = {}, bm = {} }
	local function add(p, who)
		if p.Transparency >= (SEQ[1] == "ult" and 0.94 or 0.99) or p.LocalTransparencyModifier >= 0.99 or p.Position.Magnitude > 700 or p.Name == "HumanoidRootPart" then return end
		local id = ids[p]
		if not id then
			n += 1; id = n; ids[p] = id
			local sh = p:IsA("WedgePart") and "w" or (p:IsA("Part") and p.Shape.Name) or "m"
			parts[id] = { who, sh, p.Material.Name, p.Color:ToHex(), p.Name, p:IsA("MeshPart") and string.match(p.MeshId, "%d+$") or nil }
		end
		local c = { p.CFrame:GetComponents() }
		for i = 1, 3 do c[i] = r3(c[i] - (i == 2 and 500 or 0)) end
		for i = 4, 12 do c[i] = r3(c[i]) end
		local q = { id, r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z), r3(p.Transparency), table.unpack(c, 1, 9) } -- まわりの 3つめの 行は run.py が 計算する（記録を かるく）
		-- まえの コマと おなじ ところは はぶく（run.py が もどす）
		local o, turn = prev[id], false
		prev[id] = q
		if o then
			local rest = true
			turn = true
			for i = 2, 14 do
				if o[i] ~= q[i] then
					if i ~= 5 then rest = false end
					if i >= 9 then turn = false end
				end
			end
			if rest then
				table.insert(fr.p, if o[5] == q[5] then id else { id, q[5] })
				return
			elseif turn then
				table.insert(fr.p, { table.unpack(q, 1, 8) })
				return
			end
		end
		table.insert(fr.p, q)
	end
	for _, d in A:GetDescendants() do
		if d:IsA("BasePart") then add(d, 1) end
		if d:IsA("Beam") and d.Attachment0 and d.Attachment1 then
			local a, b = d.Attachment0.WorldPosition, d.Attachment1.WorldPosition
			table.insert(fr.bm, { r3(a.X), r3(a.Y - 500), r3(a.Z), r3(b.X), r3(b.Y - 500), r3(b.Z), d.Width0, d.Width1, d.Color.Keypoints[1].Value:ToHex(), d.Transparency.Keypoints[1].Value, d.ZOffset })
		end
		if d:IsA("Trail") and d.Enabled then
			local a, b = d.Attachment0.WorldPosition, d.Attachment1.WorldPosition
			table.insert(fr.tr, { d.Parent.Name, r3(a.X), r3(a.Y - 500), r3(a.Z), r3(b.X), r3(b.Y - 500), r3(b.Z), d.Lifetime, d.Color.Keypoints[2].Value:ToHex() })
		end
	end
	for _, d in V:GetDescendants() do if d:IsA("BasePart") then add(d, 2) end end
	for _, d in fx.folder:GetDescendants() do if d:IsA("BasePart") then add(d, 0) end end
	if BOSS or SB then for _, d in RaidFX.folder():GetDescendants() do if d:IsA("BasePart") then add(d, 0) end end end
	local dr = SEQ[1] == "rain" and workspace:FindFirstChild("HA_Drops")
	if dr then for _, d in dr:GetChildren() do if d:IsA("BasePart") then add(d, 0) end end end
	local hh = HZ and workspace:FindFirstChild("HA_Hazard")
	if hh then for _, d in hh:GetDescendants() do if d:IsA("BasePart") then add(d, 0) end end end
	local hp = PET and workspace:FindFirstChild("HA_Pets")
	if hp then for _, d in hp:GetDescendants() do if d:IsA("BasePart") then add(d, 0) end end end
	local ho = ITEM and workspace:FindFirstChild("HA_Items")
	if ho then
		fr.lb = {}
		for _, d in ho:GetDescendants() do
			if d:IsA("BasePart") then
				add(d, 0)
			elseif d:IsA("Highlight") then
				fr.hl = { d.FillColor:ToHex(), r3(1 - d.FillTransparency) }
			elseif d:IsA("BillboardGui") and d.Enabled then
				local p = ((d.Adornee or d.Parent) :: BasePart).Position + d.StudsOffsetWorldSpace
				local e = { r3(p.X), r3(p.Y - 500), r3(p.Z), d.Size.X.Scale, d.Size.Y.Scale }
				for _, t in d:GetChildren() do
					if t:IsA("TextLabel") then
						table.insert(e, { t.Text, t.TextColor3:ToHex(), r3(1 - t.TextTransparency) })
					elseif t:IsA("Frame") and t.Visible then
						table.insert(e, { t.ImageLabel.Image, t.Bar.BackgroundColor3:ToHex(), r3(t.Bar.Size.X.Scale) })
					end
				end
				table.insert(fr.lb, e)
			end
		end
	end
	table.insert(frames, fr)
end
local hz = RunService.Heartbeat
local t00 = os.clock()
local vel, vvel, holdUntil, stunT = Vector3.zero, Vector3.zero, 0, 0
local function floorY(m) return O.Y + m.Humanoid.HipHeight + m.HumanoidRootPart.Size.Y / 2 end
local function move(m, v, dt)
	local r = m.HumanoidRootPart
	local p = r.Position + v * dt
	local fy = floorY(m)
	local gnd = false
	if p.Y <= fy then p = Vector3.new(p.X, fy, p.Z); gnd = true end
	r.CFrame = r.CFrame.Rotation + p
	r.AssemblyLinearVelocity = v
	v = Vector3.new(v.X * math.exp(-(gnd and 7 or 1.6) * dt), gnd and math.max(0, v.Y) or v.Y - 150 * dt, 0)
	return v
end
-- 待機の しせいが ある タイプは、さきに 待機（と いどう）を 見せる
local plan, T = {}, (Mutation.IDLE[JOB] and SEQ[1] == "attack") and 1.1 or 0.12
for _, atk in BOSS and SEQ or {} do
	local bx, gy, z = -5, O.Y, {}
	if atk == "swipe" then z = { { s = "band", x0 = bx, x1 = bx + 13, y0 = gy, y1 = gy + 9 } }
	elseif atk == "slam" then z = { { s = "band", x0 = bx - 12, x1 = bx + 12, y0 = gy, y1 = gy + 5 } }
	elseif atk == "wave" then z = { { s = "band", x0 = -30, x1 = 30, y0 = gy, y1 = gy + 3.2 } }
	elseif atk == "breath" then z = { { s = "band", x0 = bx + 2, x1 = bx + 30, y0 = gy, y1 = gy + 7 } }
	elseif atk == "laser" then z = { { s = "band", x0 = bx + 3, x1 = 40, y0 = gy + 0.5, y1 = gy + 4.1 } }
	else for _, x in { -14, 2, 9 } do table.insert(z, { s = "col", x0 = x - 4, x1 = x + 4, y0 = gy, y1 = gy + 30 }) end end
	local info = { atk = atk, zones = z, dur = 0.9, z = 0, gy = gy, boss = BOSS.Id }
	task.delay(T, RaidFX.warn, info, A)
	task.delay(T + 0.9, RaidFX.impact, info, A)
	T += 1.8
end
-- run … 立つ → 走る → 止まる → もどる → とぶ（マント・マフラーの ゆれ）
local RUN = SEQ[1] == "run"
local RUNV, RUNJ = function(t) return t > 0.8 and t < 1.7 and 17 or t > 2.5 and t < 3.4 and -17 or t > 4.1 and t < 4.9 and 12 or 0 end, false
workspace.CurrentCamera.CFrame = CFrame.new(O + Vector3.new(0, 4, 24))
if RUN then V.HumanoidRootPart.CFrame = CFrame.new(0, V.HumanoidRootPart.Position.Y, -400) end
-- shed … 奥義の あとの 変身が とける ところ
if SEQ[1] == "shed" then
	task.delay(0.3, function()
		fx:shed(A, JOB)
		task.wait(JobConfig.Ult.Shed)
		Mutation.apply(A, JOB, nil, nil, EVO)
		rig(A)
	end)
	T = 1.2
end
if PET then
	T = SEQ[3] == "ride" and 14 or 15
elseif ITEM then
	T = ITEMT
elseif HZ then
	T = HZT
elseif KO then
	task.delay(0.3, function() fx:koSkin(KO, O + Vector3.new(2, 5, 0), Vector3.new(-0.2, 0, 0)) end)
	T = 2.3
elseif RUN then
	T = 5.4
elseif SHOW then
	T = tonumber(SEQ[3]) or 3.4
elseif DN or SEQ[1] == "rain" then
	T = SEQ[1] == "rain" and 3.2 or 4.2
elseif SEQ[1] == "stand" or WEAR or SEQ[1] == "gearup" then
	T = 0.3
end
for _, key in (RUN or PET or SHOW or ITEM or HZ or BOSS or KO or DN or SEQ[1] == "rain" or SEQ[1] == "stand" or WEAR or SEQ[1] == "gearup" or SEQ[1] == "shed") and {} or SEQ do
	if key == "giant" then
		T += 0.3
		task.delay(T, function()
			local GC = require(Shared.Config.GiantConfig)
			A:SetAttribute("HA_Giant", GC.Reach)
			RaidFX.giant(A, JobConfig.get(JOB).Color)
			for i = 1, 5 do
				local k = 1 + (GC.Scale - 1) * i / 5
				A:ScaleTo(k)
				local rt = A.HumanoidRootPart
				rt.CFrame = CFrame.new(rt.Position.X, O.Y + A.Humanoid.HipHeight + rt.Size.Y / 2, 0) * rt.CFrame.Rotation
				for _, d in A:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; ids[d] = nil end end
				rig(A)
				task.wait(GC.GrowTime / 5)
			end
		end)
		T += 1.6
		continue
	end
	if key == "awake" then
		task.delay(T, function()
			Mutation.awaken(A, true)
			for _, d in A:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; ids[d] = nil end end
			rig(A)
			RaidFX.awake(A, Color3.fromHex((SB :: any).Awake), true)
		end)
		T += 1.1
		continue
	end
	local mv = key == "hop" and { Fx = JOB .. "Hop", Startup = 0.07, Active = 0.16, Recovery = 0.4, SelfVel = { X = 6, Y = 44 }, Hop = true, Hit = { X = 0, Y = 0, R = 0 } } or JobConfig.move(JOB, key)
	table.insert(plan, { t = T, key = key, mv = mv, hits = {} })
	T += JobConfig.total(mv) + (#SEQ > 1 and 0.0 or 0)
end
local cur, idx = nil, 1
local shift = 0
local last = os.clock()
while true do
	hz:Wait()
	local now = os.clock()
	local dt = math.min(now - last, 0.05); last = now
	local t = now - t00 - shift
	if idx <= #plan and t >= plan[idx].t then
		cur = plan[idx]; idx += 1
		local mv = cur.mv
		cur.t0 = now
		Pose.play(A, mv.Fx, mv.Startup, mv.Active, mv.Recovery)
		if mv.Hop then fx:hop(A, JOB) else fx:swing(A.HumanoidRootPart.Position, JOB, cur.key, 1, A) end
		if mv.Lunge then vel = Vector3.new(mv.Lunge, 0, 0) end
		if mv.SelfVel then vel = Vector3.new(mv.SelfVel.X, mv.SelfVel.Y, 0) end
		if mv.Dive then
			vel = Vector3.zero
			task.delay(mv.Startup, function() vel = Vector3.new(mv.DiveX or 4, -mv.Dive, 0) end)
		end
	end
	if now >= holdUntil then
		if not (AIR > 0 and cur == nil and not PET) and not (cur and cur.mv.Dive and now - cur.t0 < cur.mv.Startup) then vel = move(A, vel, dt) end
		-- ゲームの magnetStop と おなじ：あいての 手前で 止まる
		local ax, bx = A.HumanoidRootPart.Position.X, V.HumanoidRootPart.Position.X
		if AIR == 0 and vel.X > 0 and bx > ax and bx - ax < 2.8 then vel = Vector3.new(0, vel.Y, 0) end
		vvel = move(V, vvel, dt)
		if RUN then
			local v, rt = RUNV(t), A.HumanoidRootPart
			vel = Vector3.new(if v ~= 0 then v else vel.X, vel.Y, 0)
			if t > 4.2 and not RUNJ then RUNJ = true; vel = Vector3.new(v, 48, 0) end
			if v ~= 0 then rt.CFrame = CFrame.lookAt(rt.Position, rt.Position + Vector3.new(v, 0, 0)) end
		end
		if PET then
			workspace.CurrentCamera.CFrame = CFrame.new(A.HumanoidRootPart.Position + Vector3.new(0, 2, 14))
			local v = PETV(t)
			local rt = A.HumanoidRootPart
			vel = Vector3.new(v, vel.Y, 0)
			if SEQ[3] == "ride" and t > 8.2 and not PETJ then PETJ = true; vel = Vector3.new(v, 46, 0) end
			if v ~= 0 then rt.CFrame = CFrame.lookAt(rt.Position, rt.Position + Vector3.new(v, 0, 0)) end
		end
	end
	-- とび道具
	if cur and cur.mv.Proj and not cur.shot and now - cur.t0 >= cur.mv.Startup then
		cur.shot = true
		local pj = cur.mv.Proj
		cur.pp = A.HumanoidRootPart.Position + Vector3.new(2.5, 0.8, 0)
		cur.pv = Vector3.new(pj.Speed, 0, 0)
		cur.pe = now + pj.Life
		fx:proj({ kind = "spawn", id = idx, pos = cur.pp, vel = cur.pv, life = pj.Life, r = pj.Radius, job = JOB, fx = cur.mv.Fx, evo = EVO })
		cur.pid = idx
	end
	for _, q in plan do
		if q.pv and not q.over then
			q.pp += q.pv * dt
			local hitV = (q.pp - V.HumanoidRootPart.Position).Magnitude < q.mv.Proj.Radius + 1.8
			if hitV or now > q.pe then
				q.over = true
				fx:proj({ kind = "end", id = q.pid, pos = q.pp })
				if hitV then
					local dir = Combat.dir(q.mv.Angle, 1)
					fx:hit({ pos = V.HumanoidRootPart.Position, job = JOB, heavy = q.mv.Heavy == true, fx = q.mv.Fx, power = 60, dir = dir, evo = EVO }, false)
					Pose.hurt(V, 0.5, dir, 60, 0.06)
					vvel = #SEQ > 1 and Vector3.new(4, 8, 0) or dir * 40
				end
			end
		end
	end
	if cur and cur.mv.Hit then
		local mv = cur.mv
		local at = now - cur.t0 - (cur.held or 0)
		local wave = (mv.Hits or 1) > 1 and math.floor((at - mv.Startup) / (mv.Active / mv.Hits)) or 0
		if at >= mv.Startup and at <= mv.Startup + mv.Active and not cur.hits[wave] then
			local c = Combat.hitCenter(A.HumanoidRootPart.Position, 1, mv.Hit.X * (GIANT and 1.7 or 1), mv.Hit.Y)
			if Combat.touches(c, mv.Hit.R * (GIANT and 1.7 or 1), V.HumanoidRootPart.Position) then
				cur.hits[wave] = true
				local rush = (mv.Hits or 1) > 1 and wave < mv.Hits - 1
				local dir = Combat.dir(mv.Angle, 1)
				local link = mv.Link or rush
				local pw = link and 25 or 95
				local st = Pose.stopOf(mv.Fx, mv.Heavy == true)
				-- れんぞくヒットは サーバーの 時計で すすむ（止めても おくれない）
				local multi = (mv.Hits or 1) > 1
				if not multi then cur.held = (cur.held or 0) + st end
				holdUntil = now + st
				if not multi then shift += st end
				Pose.hold(A, st)
				fx:hit({ pos = c, job = JOB, heavy = mv.Heavy and not rush, fx = mv.Fx, power = pw, dir = dir, evo = EVO }, false)
				if mv.Trip then
					Pose.trip(V, mv.Trip == 2 and 0.95 or 0.7, st); fx:trip(V, mv.Trip == 2 and 0.95 or 0.7)
					link = true
				else
					Pose.hurt(V, c.Y - V.HumanoidRootPart.Position.Y, dir, pw, st)
				end
				vvel = link and Vector3.new(3, 5, 0) or dir * 48
				if vvel.Y < 0 then vvel = Vector3.new(vvel.X, -vvel.Y * 0.6, 0) end
			end
		end
	end
	-- ゲームでは アニメーターが 毎コマ 上がきする ので、その かわり
	for _, m in { A, V } do for _, j in rigs[m].order do j.j.Transform = CFrame.identity end end
	if JOB then
		Pose.idle(A, BOSS and BOSS.Job or SB and SB.Float and "wind" or JOB)
		local it = Pose._idlers[A]
		if it and not cur and t > 0.6 then it.mv = RUN and (RUNV(t) ~= 0 and 1 or 0) or PET and (PETV(t) ~= 0 and 1 or 0) or 1 end
	end
	if DN then
		Pose.dance({ [A] = DN, [V] = DN + 2 }, function() return (os.clock() - t00) * 128 / 60 end)
	end
	Pose._step()
	fk(A); fk(V)
	rec(now - t00)
	if t > T + 0.35 then break end
end
local dt1 = (os.clock() - t00) / #frames
A:Destroy(); V:Destroy(); floor:Destroy()
return { parts = parts, frames = frames, errs = errs, dt = dt1 }
end
local all = {}
for i, c in LIST do
	if i > 1 then
		task.wait(0.7)
		fx.folder:ClearAllChildren()
		fx.projs = {}
	end
	all[i] = capture(c[1], c[2], c[3])
end
local out = HttpService:JSONEncode(all)
local res = {}
for i = 1, #out, 200000 do table.insert(res, out:sub(i, i + 199999)) end
return table.unpack(res)
