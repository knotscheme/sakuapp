-- 工房の 工程：① 鞣す → ② 染める → ③ 干す（自動）→ ④ 作業場・ミシンで 作る（同時に 何個も）
-- どの台も「入れたもの（待ち行列）」を 順に 処理する。ベルトを 買うと 次の台へ 自動で 流れる
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))

local F = {}
local ctx
local D, R, W
local st = {} -- [plr] = { tan, dye, dry, craft }（craft は slots[i] ごとに 作る）
local rng = Random.new()
local BELT_TIME = 1.6

local function newSt()
	return { q = {}, cur = nil, t0 = 0, t1 = 0, lastIn = 0, slots = {} }
end

local function qCount(s)
	local n = 0
	for _, c in s.q do
		n += c
	end
	return n
end

local function qAdd(s, key, n)
	s.q[key] = (s.q[key] or 0) + n
	if s.q[key] <= 0 then
		s.q[key] = nil
	end
	if n > 0 then
		s.lastIn = os.clock()
	end
end

local function varRank(key)
	local p = Cfg.parse(key)
	return p and Cfg.VARIANTS[p.v].order or 0
end

-- 待ち行列から いいものを 先に cap 個 取る
local function takeBest(s, cap)
	local keys = {}
	for k in s.q do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b)
		return varRank(a) > varRank(b)
	end)
	local out, n = {}, 0
	for _, k in keys do
		while n < cap and (s.q[k] or 0) > 0 do
			qAdd(s, k, -1)
			table.insert(out, k)
			n += 1
		end
	end
	return out
end

local function stime()
	return workspace:GetServerTimeNow()
end

-- 台の 上の 表示（画面が 読む）
local function setAttrs(p, q, cur, t0, t1)
	p:SetAttribute("Q", q)
	p:SetAttribute("T0", cur and t0 or 0)
	p:SetAttribute("T1", cur and t1 or 0)
end

local function show(plr, name)
	local plot = ctx.plots[plr]
	local me = st[plr]
	if not plot or not me then
		return
	end
	local s = me[name]
	if name == "craft" then
		local q = qCount(s)
		for i, slot in plot.st.craft.slots do
			local c = s.slots[i]
			setAttrs(slot.part, i == 1 and q or 0, c, c and c.t0, c and c.t1)
		end
	else
		setAttrs(plot.st[name].part, qCount(s), s.cur, s.t0, s.t1)
	end
end

-- ===== ① 鞣す =====
local function startTan(plr, prof, s, plot)
	local items = takeBest(s, Cfg.tubCap(prof.Upgrades.tub))
	if #items == 0 then
		return
	end
	local out = {}
	for _, k in items do
		table.insert(out, Cfg.kLeather(Cfg.parse(k).v))
	end
	s.cur = { out = out }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.tubTime(prof.Upgrades.tub)
	plot.st.tan.fx.Enabled = true
end

-- ===== ② 染める（まれに 化ける） =====
local function startDye(plr, prof, s, plot)
	local items = takeBest(s, Cfg.dyeCap(prof.Upgrades.dye))
	if #items == 0 then
		return
	end
	local col = prof.DyeSel
	if not Cfg.COLOR[col] or Cfg.COLOR[col].lv > prof.Upgrades.dye then
		col = "br"
	end
	local out, rare = {}, nil
	for _, k in items do
		local v = Cfg.parse(k).v
		if v == "n" then
			for _, mu in Cfg.MUTATE do
				if rng:NextNumber() < mu.p then
					v = mu.v
					rare = v
					break
				end
			end
		end
		table.insert(out, Cfg.kFinished(v, col))
	end
	s.cur = { out = out, rare = rare }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.dyeTime(prof.Upgrades.dye)
	plot.st.dye.liquid.Color = Cfg.COLOR[col].rgb
end

-- ===== ③ 干す（干し場に 並べて 見せる） =====
local function startDry(plr, prof, s, plot)
	local items = takeBest(s, math.min(#plot.st.dry.spots, Cfg.dryCap(prof.Upgrades.dye)))
	if #items == 0 then
		return
	end
	s.cur = { out = items }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.dryTime(prof.Upgrades.dye)
	local folder = plot.st.dry.sheets
	folder:ClearAllChildren()
	for i, k in items do
		local p = Cfg.parse(k)
		local cf = plot.st.dry.spots[i] * CFrame.Angles(math.rad(rng:NextNumber(-4, 4)), 0, 0)
		local sh = W.part(folder, "Sheet", Vector3.new(0.15, 4.2, 2.6), cf, Cfg.lookColor(p.v, p.col), W.matFor(p.v))
		sh.CanCollide = false
		W.part(folder, "Pin", Vector3.new(0.3, 0.6, 0.3), cf * CFrame.new(0, 2.1, -0.8), Color3.fromRGB(255, 220, 90)).CanCollide = false
		W.part(folder, "Pin", Vector3.new(0.3, 0.6, 0.3), cf * CFrame.new(0, 2.1, 0.8), Color3.fromRGB(255, 220, 90)).CanCollide = false
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(Cfg.COLOR[p.col].rgb)
		pe.Size = NumberSequence.new(0.25, 0)
		pe.Lifetime = NumberRange.new(0.5)
		pe.Speed = NumberRange.new(0)
		pe.Acceleration = Vector3.new(0, -20, 0)
		pe.Rate = 2
		pe.Parent = sh
	end
end

-- ===== ④ 作る =====
local function rollRank(prof)
	local w = Cfg.rankWeights(prof.Upgrades.knife, prof.Upgrades.machine)
	local total = 0
	for _, x in w do
		total += x
	end
	local x = rng:NextNumber(0, total)
	for i, v in w do
		x -= v
		if x <= 0 then
			return i
		end
	end
	return 1
end

local function startCraft(plr, prof, s, plot, i)
	if qCount(s) == 0 then
		return
	end
	local mach = prof.Upgrades.machine
	local sel = Cfg.PROD[prof.ProdSel]
	if not sel or sel.mach > mach then
		sel = Cfg.PROD.kc
	end
	-- 同じ色・種類の 革が need 枚 ある 組で いちばん ねうちの 高いもの
	local function bestKey(need)
		local best, bv = nil, -1
		for k, c in s.q do
			if c >= need then
				local p = Cfg.parse(k)
				local val = Cfg.leatherValue(p.v, p.col)
				if val > bv then
					best, bv = k, val
				end
			end
		end
		return best
	end
	local prod = sel
	local key = bestKey(sel.need)
	if not key then
		-- 少し 待っても そろわないときは 作れる いちばん大きい 製品に
		if os.clock() - s.lastIn < 5 then
			return
		end
		for j = sel.i - 1, 1, -1 do
			local p = Cfg.PRODUCTS[j]
			if p.mach <= mach then
				key = bestKey(p.need)
				if key then
					prod = p
					break
				end
			end
		end
		if not key then
			return
		end
	end
	qAdd(s, key, -prod.need)
	local fp = Cfg.parse(key)
	local rank = rollRank(prof)
	local t0 = stime()
	local slot = plot.st.craft.slots[i]
	-- 作りかけを 台に のせる
	local m = W.makeProduct(prod.k, 1, fp.v, fp.col)
	m.Name = "Making"
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m:PivotTo(slot.spot * CFrame.Angles(-math.pi / 2, 0, 0))
	m.Parent = plot.model
	s.slots[i] = { out = { Cfg.kProduct(prod.k, rank, fp.v, fp.col) }, rank = rank, t0 = t0, t1 = t0 + Cfg.craftTime(prod.k, mach, prof.Upgrades.knife), model = m }
end

-- ベルトで 次の台へ（届くまでに 退出したら 持ちものへ）
local function viaBelt(plr, me, plot, belt, outs, toName, info)
	R.Msg:FireAllClients({ t = "belt", s = plot.slot, b = belt, col = info.col, v = info.v, n = #outs, prod = info.prod })
	task.delay(BELT_TIME, function()
		for _, k in outs do
			if st[plr] == me then
				if toName == "shop" then
					ctx.Shop.autoStock(plr, k)
				else
					qAdd(me[toName], k, 1)
				end
			else
				D.add(plr, k, 1)
			end
		end
	end)
end

local function finish(plr, prof, name, s, plot, cur)
	local up = prof.Upgrades
	local me = st[plr]
	if name == "tan" then
		plot.st.tan.fx.Enabled = false
		if up.belt1 > 0 then
			viaBelt(plr, me, plot, "belt1", cur.out, "dye", { col = "leather" })
		else
			for _, k in cur.out do
				D.add(plr, k, 1)
			end
			R.Msg:FireClient(plr, { t = "made", w = "tan", n = #cur.out })
		end
	elseif name == "dye" then
		if cur.rare then
			ctx.toastAll("🌈 " .. plr.DisplayName .. " の 革が " .. Cfg.VARIANTS[cur.rare].name .. " に 化けた！", "rare")
		end
		-- 染めた革は いつも 干し場へ
		local p = Cfg.parse(cur.out[1])
		viaBelt(plr, me, plot, "belt0", cur.out, "dry", { col = p.col, v = p.v })
	elseif name == "dry" then
		plot.st.dry.sheets:ClearAllChildren()
		if up.belt2 > 0 then
			local p = Cfg.parse(cur.out[1])
			viaBelt(plr, me, plot, "belt2", cur.out, "craft", { col = p.col, v = p.v })
		else
			for _, k in cur.out do
				D.add(plr, k, 1)
			end
			R.Msg:FireClient(plr, { t = "made", w = "dry", n = #cur.out })
		end
	elseif name == "craft" then
		if cur.model then
			cur.model:Destroy()
		end
		local k = cur.out[1]
		prof.Made += 1
		local p = Cfg.parse(k)
		R.Msg:FireClient(plr, { t = "made", w = "craft", k = k, rank = p.rank })
		if p.rank == 4 then
			ctx.toastAll("🏆 " .. plr.DisplayName .. " が レジェンドの " .. Cfg.PROD[p.prod].name .. " を 作った！", "gold")
		end
		if up.belt3 > 0 then
			viaBelt(plr, me, plot, "belt3", { k }, "shop", { col = p.col, v = p.v, prod = p.prod })
		else
			D.add(plr, k, 1)
		end
	end
	ctx.notify(plr)
end

local START = { tan = startTan, dye = startDye, dry = startDry }

-- ===== プレイヤーの 操作 =====
local function moveAll(plr, s, stage)
	local prof = D.get(plr)
	local n = 0
	for k, c in table.clone(prof.Inventory) do
		local p = Cfg.parse(k)
		if p and p.s == stage then
			prof.Inventory[k] = nil
			qAdd(s, k, c)
			n += c
		end
	end
	return n
end

function F.loadTan(plr)
	local me = st[plr]
	if not me then
		return
	end
	local n = moveAll(plr, me.tan, "H")
	if n == 0 then
		ctx.toast(plr, "ぬけがらが ないよ！ 森で もふもふを うとう", "info")
	else
		ctx.toast(plr, "🛁 ぬけがら " .. n .. "枚を 鞣すよ", "ok")
	end
	ctx.notify(plr)
end

function F.loadDye(plr, col)
	local me = st[plr]
	local prof = D.get(plr)
	if not me or not prof then
		return
	end
	local c = Cfg.COLOR[col]
	if not c or c.lv > prof.Upgrades.dye then
		return
	end
	prof.DyeSel = col
	local n = moveAll(plr, me.dye, "L")
	if n > 0 then
		ctx.toast(plr, "🎨 " .. n .. "枚を " .. c.name .. "に 染めるよ → 干し場へ", "ok")
	else
		ctx.toast(plr, "🎨 色を " .. c.name .. " に したよ", "ok")
	end
	ctx.notify(plr)
end

function F.loadCraft(plr, prod)
	local me = st[plr]
	local prof = D.get(plr)
	if not me or not prof then
		return
	end
	local p = Cfg.PROD[prod]
	if not p or p.mach > prof.Upgrades.machine then
		return
	end
	prof.ProdSel = prod
	local n = moveAll(plr, me.craft, "F")
	if n > 0 then
		ctx.toast(plr, "🧵 " .. p.name .. "を 作るよ（同じ色が " .. p.need .. "枚 いる）", "ok")
	else
		ctx.toast(plr, "🧵 " .. p.name .. " に したよ", "ok")
	end
	ctx.notify(plr)
end

-- 画面用：作業中の 数
function F.summary(plr)
	local me = st[plr]
	if not me then
		return nil
	end
	local function busy(s)
		return qCount(s) + (s.cur and #s.cur.out or 0)
	end
	local c = qCount(me.craft)
	for _ in me.craft.slots do
		c += 1
	end
	return { tan = busy(me.tan), dye = busy(me.dye) + busy(me.dry), craft = c }
end

function F.join(plr)
	st[plr] = { tan = newSt(), dye = newSt(), dry = newSt(), craft = newSt() }
end

-- 退出：処理中・待ち中の ものは 持ちものに もどす（なくならない）
function F.flush(plr)
	local me = st[plr]
	if not me then
		return
	end
	st[plr] = nil
	local prof = D.get(plr)
	for _, s in me do
		if s.cur then
			for _, k in s.cur.out do
				D.add(plr, k, 1)
			end
		end
		for _, c in s.slots do
			for _, k in c.out do
				D.add(plr, k, 1)
			end
			if prof then
				prof.Made += 1
			end
		end
		for k, c in s.q do
			D.add(plr, k, c)
		end
	end
end

function F.init(c)
	ctx = c
	D, R, W = c.D, c.R, c.W

	local acc, apprAcc = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		apprAcc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local doAppr = apprAcc >= 1
		if doAppr then
			apprAcc = 0
		end
		local t = stime()
		for plr, me in st do
			local prof = D.get(plr)
			local plot = ctx.plots[plr]
			if prof and plot then
				-- 見習いくん：ぬけがらを 自動で 鞣しへ
				if doAppr and prof.Upgrades.appr > 0 then
					for k in prof.Inventory do
						local p = Cfg.parse(k)
						if p and p.s == "H" then
							moveAll(plr, me.tan, "H")
							ctx.notify(plr)
							break
						end
					end
				end
				for _, name in { "tan", "dye", "dry" } do
					local s = me[name]
					local changed = false
					if s.cur and t >= s.t1 then
						local cur = s.cur
						s.cur = nil
						finish(plr, prof, name, s, plot, cur)
						changed = true
					end
					if not s.cur and next(s.q) then
						START[name](plr, prof, s, plot)
						changed = changed or s.cur ~= nil
					end
					local q = qCount(s)
					if changed or s.shownQ ~= q then
						s.shownQ = q
						show(plr, name)
					end
				end
				-- 作る：持っている 台の 数だけ 同時に
				local s = me.craft
				local changed = false
				for i, slot in plot.st.craft.slots do
					local cur = s.slots[i]
					if cur and t >= cur.t1 then
						s.slots[i] = nil
						finish(plr, prof, "craft", s, plot, cur)
						changed = true
					end
					if not s.slots[i] and next(s.q) and W.slotOwned(slot.kind, prof.Upgrades) then
						startCraft(plr, prof, s, plot, i)
						changed = changed or s.slots[i] ~= nil
					end
				end
				local q = qCount(s)
				if changed or s.shownQ ~= q then
					s.shownQ = q
					show(plr, "craft")
				end
			end
		end
	end)
end

return F
