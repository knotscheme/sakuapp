-- お店：陳列棚・お客さん（NPC）・道具の 強化・大口注文・いいね
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))

local S = {}
local ctx
local D, R, W
local rng = Random.new()
local shown = {} -- [plot][i] = 製品の モデル
local custN = {} -- [plot] = いま 来ている お客さんの 数
local nextCust = {} -- [plot] = 次の お客さんの 時刻
local likedAt = {} -- ["a_b"] = 時刻
local order = nil

-- ================= 陳列棚 =================
local function placeModel(plot, i, key)
	shown[plot] = shown[plot] or {}
	local old = shown[plot][i]
	if old then
		old:Destroy()
		shown[plot][i] = nil
	end
	local s = plot.stands[i]
	if not key then
		s.tag.Text = ""
		return
	end
	local p = Cfg.parse(key)
	local m = W.makeProduct(p.prod, p.rank, p.v, p.col)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local h = m.PrimaryPart.Size.Y
	-- まっすぐ 立てて 置く（前に 倒れて 見えないように）
	m:PivotTo(s.spot * CFrame.new(0, h / 2 + 0.2, 0))
	m.Parent = plot.model
	shown[plot][i] = m
	s.tag.Text = "💰" .. Cfg.fmt(Cfg.price(p.prod, p.rank, p.v, p.col))
	s.tag.TextColor3 = p.rank >= 3 and Color3.fromRGB(200, 120, 0) or Color3.fromRGB(60, 40, 30)
end

local function openStands(prof)
	return Cfg.shelves(prof.Upgrades.shelf)
end

-- 持ちものの 製品を 高い順に 空いた棚へ
function S.stock(plr, quiet)
	local prof = D.get(plr)
	local plot = ctx.plots[plr]
	if not prof or not plot then
		return 0
	end
	local keys = {}
	for k, c in prof.Inventory do
		local p = Cfg.parse(k)
		if p and p.s == "P" then
			for _ = 1, c do
				table.insert(keys, k)
			end
		end
	end
	table.sort(keys, function(a, b)
		return Cfg.priceOf(a) > Cfg.priceOf(b)
	end)
	local n = 0
	for i = 1, openStands(prof) do
		if #keys == 0 then
			break
		end
		if not prof.ShopDisplay[tostring(i)] then
			local k = table.remove(keys, 1)
			D.add(plr, k, -1)
			prof.ShopDisplay[tostring(i)] = k
			placeModel(plot, i, k)
			n += 1
		end
	end
	if not quiet then
		if n > 0 then
			ctx.toast(plr, "🛍 " .. n .. "個 並べた！ お客さんを 待とう", "ok")
		elseif #keys == 0 then
			ctx.toast(plr, "並べる 製品が ないよ！ 作業場で 作ろう", "info")
		else
			ctx.toast(plr, "棚が いっぱい！ 道具屋で 棚を ふやそう", "info")
		end
	end
	ctx.notify(plr)
	return n
end

-- ベルト③から 届いた 製品（空きが なければ 持ちものへ）
function S.autoStock(plr, key)
	local prof = D.get(plr)
	local plot = ctx.plots[plr]
	if not prof or not plot then
		return
	end
	for i = 1, openStands(prof) do
		if not prof.ShopDisplay[tostring(i)] then
			prof.ShopDisplay[tostring(i)] = key
			placeModel(plot, i, key)
			ctx.notify(plr)
			return
		end
	end
	D.add(plr, key, 1)
	ctx.notify(plr)
end

function S.restore(plr)
	local prof = D.get(plr)
	local plot = ctx.plots[plr]
	if not prof or not plot then
		return
	end
	for i = 1, Cfg.SLOTS_MAX do
		local k = prof.ShopDisplay[tostring(i)]
		if k then
			if i <= openStands(prof) then
				placeModel(plot, i, k)
			else
				prof.ShopDisplay[tostring(i)] = nil
				D.add(plr, k, 1)
			end
		end
	end
	plot.likeLabel.Text = "♥ " .. (prof.Likes or 0)
	S.updCash(plot, prof)
end

-- お金置き場の 表示
function S.updCash(plot, prof)
	local c = prof.Cash or 0
	plot.cash.label.Text = "💰 " .. Cfg.fmt(c)
	plot.cash.pad.Transparency = c > 0 and 0.05 or 0.6
	local n = c <= 0 and 0 or math.clamp(math.floor(math.log10(c + 1) * 1.6), 1, 6)
	for i, coin in plot.cash.pile:GetChildren() do
		coin.Transparency = i <= n and 0 or 1
	end
end

-- お金を 回収（お金置き場に のる／E）
local function collect(plr, plot)
	local prof = D.get(plr)
	if not prof or (prof.Cash or 0) <= 0 then
		return
	end
	local c = prof.Cash
	prof.Cash = 0
	prof.Money += c
	S.updCash(plot, prof)
	local p = plot.cash.pad.Position
	R.Msg:FireClient(plr, { t = "cash", x = p.X, y = p.Y, z = p.Z, n = c })
	ctx.notify(plr)
end

-- 売上の 倍率（再生 × ゴールドタイム）
local function saleMul(prof)
	local m = Cfg.rebirthMul(prof.Rebirth or 0)
	if ctx.Hunt.event() == "gold" then
		m *= 2
	end
	return m
end

-- ================= お客さん =================
local function bubble(m, text, col)
	local bb = m:FindFirstChild("Bubble", true)
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "Bubble"
		bb.Size = UDim2.fromOffset(150, 44)
		bb.StudsOffset = Vector3.new(0, 4.8, 0)
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		bb.Parent = m.PrimaryPart
		local f = Instance.new("Frame")
		f.Name = "F"
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = f
		local l = Instance.new("TextLabel")
		l.Name = "L"
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -10, 1, -6)
		l.Position = UDim2.fromOffset(5, 3)
		l.TextScaled = true
		l.Font = Enum.Font.GothamBlack
		l.TextColor3 = Color3.fromRGB(60, 40, 30)
		l.Parent = f
	end
	bb.Enabled = text ~= nil
	if text then
		bb.F.L.Text = text
		bb.F.BackgroundColor3 = col or Color3.new(1, 1, 1)
	end
end

local function walkTo(m, ap, ao, from, to, speed)
	local d = to - from
	local dist = Vector3.new(d.X, 0, d.Z).Magnitude
	if dist < 0.2 then
		return to
	end
	local dir = Vector3.new(d.X, 0, d.Z).Unit
	ao.CFrame = CFrame.lookAt(Vector3.zero, dir)
	local t = 0
	local T = dist / speed
	while t < T do
		if not m.Parent then
			return to
		end
		local dt = task.wait(0.1)
		t += dt
		local a = math.min(1, t / T)
		local p = from:Lerp(to, a)
		ap.Position = p + Vector3.new(0, math.abs(math.sin(t * 9)) * 0.45, 0)
	end
	ap.Position = to
	return to
end

local function onPlot(plot, pos, u)
	local l = plot.cf:PointToObjectSpace(pos)
	return (plot.cf * CFrame.new(-(u - 0.5) * Cfg.PLOT_W, 0, l.Z)).Position
end
local CY = 4.2 -- お客さんの 体の 高さ

local function at(p)
	return Vector3.new(p.X, CY, p.Z)
end

local function walkPath(m, ap, ao, pts, speed)
	for i = 2, #pts do
		if not m.Parent then
			return
		end
		walkTo(m, ap, ao, pts[i - 1], pts[i], speed)
	end
end

local reserved = {} -- [plot][i] = true（ほかの お客さんが 向かっている 棚）

local function spawnCustomer(plr, plot)
	local prof = D.get(plr)
	if not prof then
		return
	end
	reserved[plot] = reserved[plot] or {}
	local choices = {}
	for i = 1, openStands(prof) do
		if prof.ShopDisplay[tostring(i)] and not reserved[plot][i] then
			table.insert(choices, i)
		end
	end
	if #choices == 0 then
		return
	end
	local i = choices[rng:NextInteger(1, #choices)]
	reserved[plot][i] = true
	custN[plot] = (custN[plot] or 0) + 1
	local m = W.makePerson()
	m.Name = "Customer"
	local root = m.PrimaryPart
	W.weldAll(m, root)
	root.Anchored = false
	root.CanCollide = false
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local rr = Cfg.ROAD_R + Cfg.ROAD_W / 2 + 3.5
	local a0 = plot.angle + side * 0.22
	local a1 = plot.angle - side * 0.22
	local start = Vector3.new(math.cos(a0) * rr, CY, math.sin(a0) * rr)
	local exit = Vector3.new(math.cos(a1) * rr, CY, math.sin(a1) * rr)
	local stand = plot.stands[i]
	local stop = at(stand.stop.Position)
	local aisle = at(onPlot(plot, stop, plot.aisleU))
	local reg = at(plot.register)
	local regAisle = at(onPlot(plot, reg, plot.aisleU))
	local d = plot.door
	m:PivotTo(CFrame.new(start))
	local ap, ao = W.mover(root, 1e6)
	ap.Responsiveness = 30
	m.Parent = ctx.world.npcs
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local SPD = 13
	task.spawn(function()
		walkPath(m, ap, ao, { start, at(d.front), at(d.out), at(d.inn), aisle, stop }, SPD)
		-- 棚の ほうを 向く
		ao.CFrame = stand.spot.Rotation * CFrame.Angles(0, math.pi, 0)
		bubble(m, "これ いいな〜♪")
		task.wait(1.2)
		local key = prof.ShopDisplay[tostring(i)]
		reserved[plot][i] = nil
		local alive = plr.Parent and ctx.plots[plr] == plot
		if alive and key then
			-- 棚から 取って 手に 持つ
			prof.ShopDisplay[tostring(i)] = nil
			placeModel(plot, i, nil)
			ctx.notify(plr)
			if prof.Upgrades.belt3 > 0 then
				S.stock(plr, true)
			end
			local q = Cfg.parse(key)
			local hand = m:FindFirstChild("Hand")
			if hand then
				local pm = W.makeProduct(q.prod, 1, q.v, q.col)
				for _, dd in pm:GetDescendants() do
					if dd:IsA("ParticleEmitter") or dd:IsA("PointLight") then
						dd:Destroy()
					end
				end
				pm:ScaleTo(0.6)
				pm:PivotTo(hand.CFrame * CFrame.new(0, -0.8, -0.3))
				W.weldAll(pm, pm.PrimaryPart)
				pm.PrimaryPart.Anchored = false
				pm.PrimaryPart.CanCollide = false
				pm.PrimaryPart.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0 = hand
				w.Part1 = pm.PrimaryPart
				w.Parent = pm.PrimaryPart
				pm.Parent = m
			end
			bubble(m, nil)
			-- レジで はらう
			walkPath(m, ap, ao, { stop, aisle, regAisle, reg }, SPD)
			ao.CFrame = plot.cf.Rotation * CFrame.Angles(0, math.pi, 0)
			bubble(m, "これ ください！")
			task.wait(0.9)
			if plr.Parent and ctx.plots[plr] == plot then
				local price = math.floor(Cfg.priceOf(key) * saleMul(prof))
				prof.Cash = (prof.Cash or 0) + price
				prof.Earned += price
				S.updCash(plot, prof)
				local rp = plot.register
				R.Msg:FireAllClients({ t = "sold", u = plr.UserId, x = rp.X, y = rp.Y + 5, z = rp.Z, price = price, rank = q.rank })
			end
			bubble(m, "ありがとう♪", Color3.fromRGB(255, 240, 180))
			task.wait(0.8)
			bubble(m, nil)
			walkPath(m, ap, ao, { reg, regAisle, at(d.inn), at(d.out), at(d.front), exit }, SPD)
		else
			bubble(m, "売り切れかぁ…", Color3.fromRGB(220, 230, 255))
			task.wait(1)
			bubble(m, nil)
			walkPath(m, ap, ao, { stop, aisle, at(d.inn), at(d.out), at(d.front), exit }, SPD)
		end
		m:Destroy()
		custN[plot] = math.max(0, (custN[plot] or 1) - 1)
	end)
end

-- ================= 強化 =================
local function buy(plr, k)
	local prof = D.get(plr)
	local def = Cfg.UP[k]
	if not prof or not def then
		return
	end
	local lv = prof.Upgrades[k]
	if lv >= def.max then
		return
	end
	local cost = def.cost(lv)
	if prof.Money < cost then
		ctx.toast(plr, "お金が たりないよ（あと 💰" .. Cfg.fmt(cost - prof.Money) .. "）", "info")
		return
	end
	prof.Money -= cost
	prof.Upgrades[k] = lv + 1
	local plot = ctx.plots[plr]
	if plot then
		W.applyLevels(plot, prof.Upgrades)
	end
	if k == "shelf" then
		S.stock(plr, true)
	end
	R.Msg:FireClient(plr, { t = "bought", k = k, lv = lv + 1 })
	ctx.notify(plr)
end

-- ================= 武器：買う・持ちかえる =================
local function gunReq(plr, k)
	local prof = D.get(plr)
	local g = Cfg.GUN[k]
	if not prof or not g then
		return
	end
	if not prof.Guns[k] then
		if prof.Money < g.cost then
			ctx.toast(plr, "お金が たりないよ（あと 💰" .. Cfg.fmt(g.cost - prof.Money) .. "）", "info")
			return
		end
		prof.Money -= g.cost
		prof.Guns[k] = true
		R.Msg:FireClient(plr, { t = "gunGot", k = k })
	elseif prof.Gun == k then
		return
	end
	prof.Gun = k
	ctx.Hunt.giveGun(plr)
	ctx.toast(plr, "🔫 「" .. g.name .. "」を そうび！", "ok")
	ctx.notify(plr)
end

-- ================= 再生（リバース） =================
local function rebirth(plr)
	local prof = D.get(plr)
	if not prof then
		return
	end
	local cost = Cfg.rebirthCost(prof.Rebirth)
	if prof.Money < cost then
		ctx.toast(plr, "再生には 💰" .. Cfg.fmt(cost) .. " いるよ（あと 💰" .. Cfg.fmt(cost - prof.Money) .. "）", "info")
		return
	end
	local plot = ctx.plots[plr]
	-- 工程の 中身・棚・持ちもの・お金・道具を リセット（武器と 図鑑は のこる）
	ctx.Factory.reset(plr)
	prof.Rebirth += 1
	prof.Money = 0
	prof.Cash = 0
	prof.Inventory = {}
	prof.ShopDisplay = {}
	prof.DyeSel = "br"
	prof.ProdSel = "kc"
	for _, k in Cfg.UP_ORDER do
		prof.Upgrades[k] = 0
	end
	if plot then
		for i = 1, Cfg.SLOTS_MAX do
			placeModel(plot, i, nil)
		end
		W.applyLevels(plot, prof.Upgrades)
		S.updCash(plot, prof)
		plot.model:SetAttribute("Rebirth", prof.Rebirth)
	end
	ctx.toastAll("🌀 " .. plr.DisplayName .. " が " .. prof.Rebirth .. "回目の 再生！ 売上 ×" .. Cfg.rebirthMul(prof.Rebirth), "gold")
	R.Msg:FireClient(plr, { t = "reborn", n = prof.Rebirth })
	ctx.notify(plr)
end

-- ================= 大口注文 =================
local function boardText()
	local bb = ctx.world.board
	local bg = bb:FindFirstChildOfClass("Frame")
	if not order then
		bg.Body.Text = "次の 注文を 準備中…"
		bg.BarBg.Bar.Size = UDim2.fromScale(0, 1)
		bg.Foot.Text = ""
		return
	end
	local p = Cfg.PROD[order.prod]
	bg.Body.Text = Cfg.COLOR[order.col].name .. "の " .. p.name .. "  " .. order.have .. " / " .. order.need
	bg.BarBg.Bar.Size = UDim2.fromScale(order.have / order.need, 1)
	local left = math.max(0, math.floor(order.ends - os.time()))
	bg.Foot.Text = string.format("のこり %d:%02d ・ 1個 %s倍で 買い取り", left // 60, left % 60, tostring(Cfg.ORDER_PAY))
end

local function orderMsg()
	if order then
		R.Msg:FireAllClients({ t = "order", prod = order.prod, col = order.col, need = order.need, have = order.have, ends = order.ends })
	else
		R.Msg:FireAllClients({ t = "order" })
	end
end

local function newOrder()
	local maxM, maxD = 0, 0
	for _, plr in Players:GetPlayers() do
		local prof = D.get(plr)
		if prof then
			maxM = math.max(maxM, prof.Upgrades.machine)
			maxD = math.max(maxD, prof.Upgrades.dye)
		end
	end
	local prods, cols = {}, {}
	for _, k in Cfg.ORDER_PRODS do
		if Cfg.PROD[k].mach <= maxM then
			table.insert(prods, k)
		end
	end
	for _, k in Cfg.ORDER_COLS do
		if Cfg.COLOR[k].lv <= maxD then
			table.insert(cols, k)
		end
	end
	local prod = prods[rng:NextInteger(1, #prods)]
	local col = cols[rng:NextInteger(1, #cols)]
	local n = #Players:GetPlayers()
	local need = math.clamp(3 + 3 * n, 5, 24)
	if prod == "lw" then
		need = math.ceil(need / 2)
	end
	order = { prod = prod, col = col, need = need, have = 0, contrib = {}, ends = os.time() + Cfg.ORDER_TIME }
	boardText()
	orderMsg()
end

local function deliver(plr)
	local prof = D.get(plr)
	if not prof then
		return
	end
	if not order then
		ctx.toast(plr, "次の 注文を 準備中…", "info")
		return
	end
	-- 安い順に 出す（いい物は 手元に 残す）
	local keys = {}
	for k, c in prof.Inventory do
		local p = Cfg.parse(k)
		if p and p.s == "P" and p.prod == order.prod and p.col == order.col then
			for _ = 1, c do
				table.insert(keys, k)
			end
		end
	end
	if #keys == 0 then
		ctx.toast(plr, "注文は「" .. Cfg.COLOR[order.col].name .. "の " .. Cfg.PROD[order.prod].name .. "」！ 持ちものに ないよ", "info")
		return
	end
	table.sort(keys, function(a, b)
		return Cfg.priceOf(a) < Cfg.priceOf(b)
	end)
	local n = math.min(#keys, order.need - order.have)
	local pay = 0
	for i = 1, n do
		D.add(plr, keys[i], -1)
		pay += math.floor(Cfg.priceOf(keys[i]) * Cfg.ORDER_PAY * saleMul(prof))
	end
	prof.Money += pay
	prof.Earned += pay
	order.have += n
	order.contrib[plr] = (order.contrib[plr] or 0) + n
	ctx.toast(plr, "📦 " .. n .. "個 納品！ 💰" .. Cfg.fmt(pay), "gold")
	R.Msg:FireClient(plr, { t = "deliver", n = n, pay = pay })
	ctx.notify(plr)
	if order.have >= order.need then
		local bonus = math.floor(Cfg.PROD[order.prod].base * order.need * 0.5)
		local names = {}
		for p in order.contrib do
			local pr = D.get(p)
			if p.Parent and pr then
				pr.Money += bonus
				pr.Earned += bonus
				ctx.notify(p)
				table.insert(names, p.DisplayName)
			end
		end
		ctx.toastAll("🎉 大口注文 達成！ 手伝った " .. #names .. "人に ボーナス 💰" .. Cfg.fmt(bonus), "gold")
		R.Msg:FireAllClients({ t = "orderDone", bonus = bonus })
		order = nil
		boardText()
		orderMsg()
		task.delay(Cfg.ORDER_GAP, newOrder)
	else
		boardText()
		orderMsg()
	end
end

-- ================= いいね =================
local function like(from, plot)
	local owner = plot.owner
	if not owner or owner == from or not owner.Parent then
		return
	end
	local key = from.UserId .. "_" .. owner.UserId
	local t = os.time()
	if likedAt[key] and t - likedAt[key] < Cfg.LIKE_COOLDOWN then
		ctx.toast(from, "このお店には さっき いいね したよ（10分に 1回）", "info")
		return
	end
	likedAt[key] = t
	local pf, po = D.get(from), D.get(owner)
	if not pf or not po then
		return
	end
	local bonus = Cfg.LIKE_BONUS * (1 + math.floor(math.log10(po.Earned + 1)))
	pf.Money += bonus
	po.Money += bonus
	pf.Earned += bonus
	po.Earned += bonus
	po.Likes = (po.Likes or 0) + 1
	plot.likeLabel.Text = "♥ " .. po.Likes
	ctx.toast(from, "♥ " .. owner.DisplayName .. " の お店に いいね！ ふたりに 💰" .. bonus, "ok")
	ctx.toast(owner, "♥ " .. from.DisplayName .. " が お店に いいね してくれた！ 💰" .. bonus, "ok")
	R.Msg:FireAllClients({ t = "like", s = plot.slot })
	ctx.notify(from)
	ctx.notify(owner)
end

-- ================= つなぐ =================
function S.bindPlot(plr, plot)
	plot.owner = plr
	local function mine(pp, fn)
		pp.Triggered:Connect(function(who)
			if who == plr then
				fn()
			end
		end)
	end
	mine(plot.st.tan.prompt, function()
		ctx.Factory.loadTan(plr)
	end)
	mine(plot.st.dye.prompt, function()
		R.Msg:FireClient(plr, { t = "open", w = "dye" })
	end)
	for _, slot in plot.st.craft.slots do
		mine(slot.prompt, function()
			R.Msg:FireClient(plr, { t = "open", w = "craft" })
		end)
	end
	mine(plot.shopPrompt, function()
		R.Msg:FireClient(plr, { t = "open", w = "shop" })
	end)
	for _, sh in plot.shelves do
		mine(sh.prompt, function()
			S.stock(plr)
		end)
	end
	mine(plot.cash.prompt, function()
		collect(plr, plot)
	end)
	-- お金置き場に のっても 回収
	plot.cash.pad.Touched:Connect(function(hit)
		local char = plr.Character
		if char and hit:IsDescendantOf(char) then
			collect(plr, plot)
		end
	end)
	plot.likePrompt.Triggered:Connect(function(who)
		like(who, plot)
	end)
	nextCust[plot] = os.clock() + 4
end

function S.unbindPlot(plot)
	shown[plot] = nil
	reserved[plot] = nil
	custN[plot] = nil
	nextCust[plot] = nil
end

function S.onReq(plr, msg)
	if type(msg) ~= "table" then
		return
	end
	local t = msg.t
	if t == "buy" and type(msg.k) == "string" then
		buy(plr, msg.k)
	elseif t == "dye" and type(msg.col) == "string" then
		ctx.Factory.loadDye(plr, msg.col, msg.n)
	elseif t == "craft" and type(msg.prod) == "string" then
		ctx.Factory.loadCraft(plr, msg.prod, type(msg.key) == "string" and msg.key or nil, msg.n)
	elseif t == "stock" then
		S.stock(plr)
	elseif t == "gun" and type(msg.k) == "string" then
		gunReq(plr, msg.k)
	elseif t == "rebirth" then
		rebirth(plr)
	end
end

function S.orderState()
	return order
end

function S.init(c)
	ctx = c
	D, R, W = c.D, c.R, c.W
	-- 店番さん：売上を 2秒ごとに 自動で 回収
	task.spawn(function()
		while true do
			task.wait(2)
			for plr, plot in ctx.plots do
				local prof = D.get(plr)
				if prof and (prof.Upgrades.clerk or 0) > 0 and (prof.Cash or 0) > 0 then
					collect(plr, plot)
				end
				-- 品出しさん：空いた 棚に 製品を 並べる
				if prof and (prof.Upgrades.stocker or 0) > 0 then
					local empty = false
					for i = 1, openStands(prof) do
						if not prof.ShopDisplay[tostring(i)] then
							empty = true
							break
						end
					end
					local has = false
					if empty then
						for k in prof.Inventory do
							local p = Cfg.parse(k)
							if p and p.s == "P" then
								has = true
								break
							end
						end
					end
					if has then
						S.stock(plr, true)
					end
				end
			end
		end
	end)
	ctx.world.orderPrompt.Triggered:Connect(deliver)

	-- お客さんを 呼ぶ
	task.spawn(function()
		while true do
			task.wait(0.5)
			local t = os.clock()
			for plr, plot in ctx.plots do
				local prof = D.get(plr)
				if prof and nextCust[plot] and t >= nextCust[plot] then
					nextCust[plot] = t + Cfg.custEvery(prof.Upgrades.ad) * rng:NextNumber(0.8, 1.2)
					if (custN[plot] or 0) < 4 then
						spawnCustomer(plr, plot)
					end
				end
			end
		end
	end)

	-- 大口注文
	task.spawn(function()
		task.wait(8)
		while #Players:GetPlayers() == 0 do
			task.wait(2)
		end
		newOrder()
		while true do
			task.wait(1)
			if order then
				if os.time() >= order.ends then
					ctx.toastAll("⌛ 大口注文の 時間切れ。次の 注文が 来るよ", "info")
					order = nil
					boardText()
					orderMsg()
					task.delay(Cfg.ORDER_GAP, newOrder)
				else
					boardText()
				end
			end
		end
	end)
end

return S
