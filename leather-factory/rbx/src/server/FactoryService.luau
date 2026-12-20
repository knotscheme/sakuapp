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
	return { q = {}, cur = nil, t0 = 0, t1 = 0, lastIn = 0, slots = {}, jobs = {} }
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
		local q = qCount(s) + #s.jobs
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
	-- 待ち行列には「何色に 染めるか」つきで 入っている（F_v_col）
	local out, rare = {}, nil
	local col = Cfg.parse(items[1]).col
	for _, k in items do
		local p = Cfg.parse(k)
		local v = p.v
		if v == "n" then
			for _, mu in Cfg.MUTATE do
				if rng:NextNumber() < mu.p then
					v = mu.v
					rare = v
					break
				end
			end
		end
		table.insert(out, Cfg.kFinished(v, p.col))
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
	local mach = prof.Upgrades.machine
	local prod, key
	if #s.jobs > 0 then
		-- 自分で えらんだ 注文（製品・革・個数）を 先に。革は 入れたときに よけてある
		local job = table.remove(s.jobs, 1)
		prod, key = Cfg.PROD[job.prod], job.key
	else
		-- ベルトで 流れてきた 革：いつもの 製品で 作る
		if qCount(s) == 0 then
			return
		end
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
		prod = sel
		key = bestKey(sel.need)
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
	end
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
			-- ベルトで 流れる 分は「いつもの色」で 染める
			local col = prof.DyeSel
			if not Cfg.COLOR[col] or Cfg.COLOR[col].lv > up.dye then
				col = "br"
			end
			local outs = {}
			for _, k in cur.out do
				table.insert(outs, Cfg.kFinished(Cfg.parse(k).v, col))
			end
			viaBelt(plr, me, plot, "belt1", outs, "dye", { col = "leather" })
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
		-- 製品図鑑に 登録
		if prof.PDex then
			local dk = Cfg.pdexKey(p.prod, p.rank)
			local first = (prof.PDex[dk] or 0) == 0
			prof.PDex[dk] = (prof.PDex[dk] or 0) + 1
			local pr = Cfg.priceOf(k)
			if pr > (prof.PBest[p.prod] or 0) then
				prof.PBest[p.prod] = pr
			end
			if first then
				local rw = Cfg.pdexReward(p.prod, p.rank)
				prof.Money += rw
				prof.Earned += rw
				ctx.toast(plr, "📖 製品図鑑に 登録！「" .. Cfg.RANKS[p.rank].name .. "の " .. Cfg.PROD[p.prod].name .. "」 ごほうび 💰" .. Cfg.fmt(rw), "gold")
				R.Msg:FireClient(plr, { t = "pdex", prod = p.prod, rank = p.rank })
			end
		end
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

-- 持ちものから 段階 stage の 革を いいものから n 枚 とる
local function takeInv(prof, stage, n)
	local keys = {}
	for k, c in prof.Inventory do
		local p = Cfg.parse(k)
		if p and p.s == stage and c > 0 then
			table.insert(keys, k)
		end
	end
	table.sort(keys, function(a, b)
		return varRank(a) > varRank(b)
	end)
	local out = {}
	for _, k in keys do
		while #out < n and (prof.Inventory[k] or 0) > 0 do
			prof.Inventory[k] -= 1
			if prof.Inventory[k] <= 0 then
				prof.Inventory[k] = nil
			end
			table.insert(out, k)
		end
	end
	return out
end

local function amount(n, max)
	n = tonumber(n) or 0
	if n ~= n or n <= 0 then
		return max
	end
	return math.clamp(math.floor(n), 1, max)
end

-- 染める：えらんだ色で n 枚だけ（0 = ぜんぶ）。えらんだ色は ベルトの「いつもの色」にもなる
function F.loadDye(plr, col, n)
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
	local have = 0
	for k, cnt in prof.Inventory do
		local q = Cfg.parse(k)
		if q and q.s == "L" then
			have += cnt
		end
	end
	if have == 0 then
		ctx.toast(plr, "🎨 いつもの色を " .. c.name .. " に したよ", "ok")
		ctx.notify(plr)
		return
	end
	local items = takeInv(prof, "L", amount(n, have))
	for _, k in items do
		qAdd(me.dye, Cfg.kFinished(Cfg.parse(k).v, col), 1)
	end
	ctx.toast(plr, "🎨 " .. #items .. "枚を " .. c.name .. "に 染めるよ → 干し場へ", "ok")
	ctx.notify(plr)
end

-- 作る：製品 prod を 革 key（nil = いちばん いい革）で n 個（0 = 作れるだけ）
function F.loadCraft(plr, prod, key, n)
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
	if key ~= nil then
		local q = type(key) == "string" and Cfg.parse(key)
		if not q or q.s ~= "F" then
			return
		end
	end
	local function pick()
		if key then
			return (prof.Inventory[key] or 0) >= p.need and key or nil
		end
		local best, bv = nil, -1
		for k, c in prof.Inventory do
			local q = Cfg.parse(k)
			if q and q.s == "F" and c >= p.need then
				local val = Cfg.leatherValue(q.v, q.col)
				if val > bv then
					best, bv = k, val
				end
			end
		end
		return best
	end
	local want = amount(n, 999)
	local made = 0
	while made < want do
		local k = pick()
		if not k then
			break
		end
		D.add(plr, k, -p.need)
		table.insert(me.craft.jobs, { prod = prod, key = k })
		made += 1
	end
	if made > 0 then
		ctx.toast(plr, "🧵 " .. p.name .. "を " .. made .. "こ 作るよ", "ok")
	else
		ctx.toast(plr, "🧵 同じ色の 革が " .. p.need .. "枚 いるよ", "info")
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
	local c = qCount(me.craft) + #me.craft.jobs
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
	for name, s in me do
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
			-- 染める前の 革は 鞣し革に もどす
			if name == "dye" then
				k = Cfg.kLeather(Cfg.parse(k).v)
			end
			D.add(plr, k, c)
		end
		for _, job in s.jobs do
			D.add(plr, job.key, Cfg.PROD[job.prod].need)
		end
	end
end

-- 再生：工程を 空っぽに（中身は 消える）
function F.reset(plr)
	if not st[plr] then
		return
	end
	F.join(plr)
	for _, name in { "tan", "dye", "dry", "craft" } do
		show(plr, name)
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
				-- 染め職人：持ちものの 鞣し革を いつもの色で 染色へ
				if doAppr and (prof.Upgrades.dyer or 0) > 0 then
					local col = prof.DyeSel
					if not Cfg.COLOR[col] or Cfg.COLOR[col].lv > prof.Upgrades.dye then
						col = "br"
					end
					local n = 0
					for k, c in table.clone(prof.Inventory) do
						local p = Cfg.parse(k)
						if p and p.s == "L" then
							prof.Inventory[k] = nil
							qAdd(me.dye, Cfg.kFinished(p.v, col), c)
							n += c
						end
					end
					if n > 0 then
						ctx.notify(plr)
					end
				end
				-- 革職人：持ちものの 染めた革を 作業場・ミシンへ（いつもの製品を 作る）
				if doAppr and (prof.Upgrades.smith or 0) > 0 and #me.craft.jobs == 0 then
					for k in prof.Inventory do
						local p = Cfg.parse(k)
						if p and p.s == "F" then
							moveAll(plr, me.craft, "F")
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
					if not s.slots[i] and (#s.jobs > 0 or next(s.q)) and W.slotOwned(slot.kind, prof.Upgrades) then
						startCraft(plr, prof, s, plot, i)
						changed = changed or s.slots[i] ~= nil
					end
				end
				local q = qCount(s) + #s.jobs
				if changed or s.shownQ ~= q then
					s.shownQ = q
					show(plr, "craft")
				end
			end
		end
	end)
end

return F
