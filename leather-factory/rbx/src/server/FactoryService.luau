-- 工房の 4工程：① 鞣す ② 染めて干す ③ 裁断して縫う（④ 並べるは ShopService）
-- どの台も「入れたもの（待ち行列）」を 順に 処理する。ベルトを 買うと 次の台へ 自動で 流れる
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))

local F = {}
local ctx
local D, R, W
local st = {} -- [plr] = { tan = S, dye = S, craft = S }
local rng = Random.new()
local BELT_TIME = 1.6

local function newSt()
	return { q = {}, cur = nil, t0 = 0, t1 = 0, lastIn = 0 }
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
	s.lastIn = os.clock()
end

-- 種類の よい順（ゴールデン → クローム → エキゾチック → ふつう）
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

-- 台の 上の 表示（画面が 読む）
local function show(plr, name)
	local plot = ctx.plots[plr]
	local s = st[plr] and st[plr][name]
	if not plot or not s then
		return
	end
	local p = plot.st[name].part
	p:SetAttribute("Q", qCount(s))
	p:SetAttribute("T0", s.cur and s.t0 or 0)
	p:SetAttribute("T1", s.cur and s.t1 or 0)
	p:SetAttribute("Info", s.cur and s.cur.info or "")
end

local function stime()
	return workspace:GetServerTimeNow()
end

-- ===== ① 鞣し桶 =====
local function startTan(plr, prof, s, plot)
	local cap = Cfg.tubCap(prof.Upgrades.tub)
	local items = takeBest(s, cap)
	if #items == 0 then
		return
	end
	local out = {}
	for _, k in items do
		local p = Cfg.parse(k)
		table.insert(out, Cfg.kLeather(p.v))
	end
	s.cur = { out = out, info = #out .. "枚 鞣し中" }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.tubTime(prof.Upgrades.tub)
	plot.st.tan.fx.Enabled = true
end

-- ===== ② 染色ラック =====
local function startDye(plr, prof, s, plot)
	local cap = Cfg.dyeCap(prof.Upgrades.dye)
	local items = takeBest(s, cap)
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
	s.cur = { out = out, info = Cfg.COLOR[col].name .. "に 染めて 干し中", rare = rare }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.dyeTime(prof.Upgrades.dye)
	-- 干してある 革を 見せる
	local folder = plot.st.dye.sheets
	folder:ClearAllChildren()
	local n = math.min(6, #out)
	for i = 1, n do
		local p = Cfg.parse(out[i])
		local x = -5.5 + (i - 1) * (11 / math.max(1, n - 1))
		if n == 1 then
			x = 0
		end
		local cf = plot.cf * CFrame.new(x, 7.6, 12)
		local sh = W.part(folder, "Sheet", Vector3.new(1.9, 4.4, 0.15), cf * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-4, 4))), Cfg.lookColor(p.v, p.col), W.matFor(p.v))
		sh.CanCollide = false
		W.part(folder, "Pin", Vector3.new(0.3, 0.6, 0.3), cf * CFrame.new(-0.6, 2.3, 0), Color3.fromRGB(255, 220, 90))
		W.part(folder, "Pin", Vector3.new(0.3, 0.6, 0.3), cf * CFrame.new(0.6, 2.3, 0), Color3.fromRGB(255, 220, 90))
		-- しずく
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(Cfg.COLOR[p.col].rgb)
		pe.Size = NumberSequence.new(0.25, 0)
		pe.Lifetime = NumberRange.new(0.5)
		pe.Speed = NumberRange.new(0)
		pe.Acceleration = Vector3.new(0, -20, 0)
		pe.Rate = 3
		pe.Parent = sh
	end
end

-- ===== ③ 作業台 =====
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

local function startCraft(plr, prof, s, plot)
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
		for i = sel.i - 1, 1, -1 do
			local p = Cfg.PRODUCTS[i]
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
	local out = Cfg.kProduct(prod.k, rank, fp.v, fp.col)
	s.cur = { out = { out }, info = prod.name .. "を 作り中", rank = rank }
	s.t0 = stime()
	s.t1 = s.t0 + Cfg.craftTime(prod.k, mach, prof.Upgrades.knife)
	-- 作りかけを 台に のせる
	local old = plot.model:FindFirstChild("Making")
	if old then
		old:Destroy()
	end
	local m = W.makeProduct(prod.k, 1, fp.v, fp.col)
	m.Name = "Making"
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m:PivotTo(plot.st.craft.spot * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, 0, 0))
	m.Parent = plot.model
end

-- できあがり：ベルトが あれば 次の台へ、なければ 持ちものへ
local function finish(plr, prof, name, s, plot)
	local cur = s.cur
	s.cur = nil
	local up = prof.Upgrades
	local me = st[plr]
	if name == "tan" then
		plot.st.tan.fx.Enabled = false
		if up.belt1 > 0 then
			R.Msg:FireAllClients({ t = "belt", s = plot.slot, b = "belt1", col = "leather", n = #cur.out })
			task.delay(BELT_TIME, function()
				if st[plr] == me then
					for _, k in cur.out do
						qAdd(me.dye, k, 1)
					end
				else
					for _, k in cur.out do
						D.add(plr, k, 1)
					end
				end
			end)
		else
			for _, k in cur.out do
				D.add(plr, k, 1)
			end
			R.Msg:FireClient(plr, { t = "made", w = "tan", n = #cur.out })
		end
	elseif name == "dye" then
		plot.st.dye.sheets:ClearAllChildren()
		if cur.rare then
			ctx.toastAll("🌈 " .. plr.DisplayName .. " の 革が 染めの とちゅうで " .. Cfg.VARIANTS[cur.rare].name .. " に 化けた！", "rare")
		end
		if up.belt2 > 0 then
			local p = Cfg.parse(cur.out[1])
			R.Msg:FireAllClients({ t = "belt", s = plot.slot, b = "belt2", col = p.col, v = p.v, n = #cur.out })
			task.delay(BELT_TIME, function()
				if st[plr] == me then
					for _, k in cur.out do
						qAdd(me.craft, k, 1)
					end
				else
					for _, k in cur.out do
						D.add(plr, k, 1)
					end
				end
			end)
		else
			for _, k in cur.out do
				D.add(plr, k, 1)
			end
			R.Msg:FireClient(plr, { t = "made", w = "dye", n = #cur.out })
		end
	elseif name == "craft" then
		local old = plot.model:FindFirstChild("Making")
		if old then
			old:Destroy()
		end
		local k = cur.out[1]
		prof.Made += 1
		local p = Cfg.parse(k)
		R.Msg:FireClient(plr, { t = "made", w = "craft", k = k, rank = p.rank })
		if p.rank == 4 then
			ctx.toastAll("🏆 " .. plr.DisplayName .. " が レジェンドの " .. Cfg.PROD[p.prod].name .. " を 作った！", "gold")
		end
		if up.belt3 > 0 then
			R.Msg:FireAllClients({ t = "belt", s = plot.slot, b = "belt3", col = p.col, v = p.v, n = 1, prod = p.prod })
			task.delay(BELT_TIME, function()
				if plr.Parent and ctx.plots[plr] == plot then
					ctx.Shop.autoStock(plr, k)
				else
					D.add(plr, k, 1)
				end
			end)
		else
			D.add(plr, k, 1)
		end
	end
	ctx.notify(plr)
end

local START = { tan = startTan, dye = startDye, craft = startCraft }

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
		ctx.toast(plr, "ぬけがらが ないよ！ 森で もふもふを ふわふわ銃で うとう", "info")
	else
		ctx.toast(plr, "🛁 ぬけがら " .. n .. "枚を 桶に 入れた", "ok")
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
	if n == 0 and qCount(me.dye) == 0 and not me.dye.cur then
		ctx.toast(plr, "鞣し革が ないよ！ まずは 桶で 鞣そう（色は " .. c.name .. " に 決めたよ）", "info")
	elseif n > 0 then
		ctx.toast(plr, "🎨 " .. n .. "枚を " .. c.name .. "に 染めるよ", "ok")
	else
		ctx.toast(plr, "🎨 これからの 色を " .. c.name .. " に したよ", "ok")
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
	if n == 0 and qCount(me.craft) == 0 and not me.craft.cur then
		ctx.toast(plr, "完成革が ないよ！ 染色ラックで 染めよう（作るのは " .. p.name .. " に 決めたよ）", "info")
	elseif n > 0 then
		ctx.toast(plr, "🧵 完成革 " .. n .. "枚で " .. p.name .. "を 作るよ（同じ色が " .. p.need .. "枚 いる）", "ok")
	else
		ctx.toast(plr, "🧵 これから 作るのは " .. p.name .. " に したよ", "ok")
	end
	ctx.notify(plr)
end

-- 画面用：各台の 待ち数
function F.summary(plr)
	local me = st[plr]
	if not me then
		return nil
	end
	local function busy(s)
		return qCount(s) + (s.cur and #s.cur.out or 0)
	end
	return { tan = busy(me.tan), dye = busy(me.dye), craft = busy(me.craft) }
end

function F.join(plr)
	st[plr] = { tan = newSt(), dye = newSt(), craft = newSt() }
end

-- 退出：処理中・待ち中の ものは 持ちものに もどす（なくならない）
function F.flush(plr)
	local me = st[plr]
	if not me then
		return
	end
	st[plr] = nil
	for name, s in me do
		if s.cur then
			for _, k in s.cur.out do
				D.add(plr, k, 1)
			end
			if name == "craft" then
				local prof = D.get(plr)
				if prof then
					prof.Made += 1
				end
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

	local acc = 0
	local apprAcc = 0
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
				-- 見習いくん：ぬけがらを 自動で 桶へ
				if doAppr and prof.Upgrades.appr > 0 then
					local n = 0
					for k in prof.Inventory do
						local p = Cfg.parse(k)
						if p and p.s == "H" then
							n += 1
						end
					end
					if n > 0 then
						moveAll(plr, me.tan, "H")
						ctx.notify(plr)
					end
				end
				for _, name in { "tan", "dye", "craft" } do
					local s = me[name]
					local changed = false
					if s.cur and t >= s.t1 then
						finish(plr, prof, name, s, plot)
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
			end
		end
	end)
end

return F
