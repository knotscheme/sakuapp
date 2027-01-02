--!strict
-- 里での素材の取引。両方が承諾した時だけ、まとめて入れ替わる。中身が変わると承諾は外れ、少しの間は押せない
local RS = game:GetService("ReplicatedStorage")
local C, Forge = require(RS.Shared.Config), require(RS.Shared.Forge)
local Save = require(script.Parent.Save)
local NEAR, KINDS, HOLD = 9 * C.M, 6, 2
type Deal = { a: Player, b: Player, give: { [Player]: { [string]: number } }, ok: { [Player]: boolean }, at: number, done: boolean }
return function(Act: RemoteEvent, Fx: RemoteEvent, rootOf: (Player) -> BasePart?)
	local deals: { [Player]: Deal }, asks: { [Player]: { from: Player, at: number } }, last: { [Player]: number } = {}, {}, {}
	local function tell(p: Player, s: string) if p.Parent then Fx:FireClient(p, "tell", s) end end
	local function near(a: Player, b: Player): boolean
		local x, y = rootOf(a), rootOf(b)
		return x ~= nil and y ~= nil and ((x :: BasePart).Position - (y :: BasePart).Position).Magnitude < NEAR
	end
	local function free(p: Player): boolean return deals[p] == nil and not p:GetAttribute("Going") and p:GetAttribute("Loaded") == true end
	local function show(d: Deal)
		for _, p in { d.a, d.b } do
			local q = p == d.a and d.b or d.a
			Fx:FireClient(p, "trade", { who = q.UserId, mine = d.give[p], theirs = d.give[q], ok = d.ok[p] == true, yes = d.ok[q] == true, at = d.at + HOLD })
		end
	end
	local function close(d: Deal, s: string?)
		if d.done then return end
		d.done = true
		for _, p in { d.a, d.b } do
			if deals[p] == d then deals[p] = nil end
			if p.Parent then Fx:FireClient(p, "trade", nil); if s then tell(p, s) end end
		end
	end
	local function drop(p: Player)
		asks[p] = nil
		for q, k in table.clone(asks) do if k.from == p then asks[q] = nil end end
		if deals[p] then close(deals[p], "取引は、取りやめになった") end
	end
	Act.OnServerEvent:Connect(function(p, name, what, id, n)
		if name ~= "trade" or typeof(what) ~= "string" then return end
		local now = os.clock()
		local d = deals[p]
		if what == "ask" and typeof(id) == "number" then
			if d or now - (last[p] or -99) < 4 then return end
			last[p] = now
			for _, q in game:GetService("Players"):GetPlayers() do
				if q == p or q.UserId ~= id then continue end
				if not free(p) or not free(q) or asks[q] and now - asks[q].at < 20 then tell(p, "相手は、いま手がふさがっている") return end
				if not near(p, q) then tell(p, "相手が、離れている") return end
				asks[q] = { from = p, at = now }
				Fx:FireClient(q, "trade_ask", p.UserId)
				tell(p, "取引を申し込んだ。返事を待っている")
				return
			end
		elseif what == "yes" or what == "no" then
			local k = asks[p]
			asks[p] = nil
			if not k or not k.from.Parent then return end
			if what == "no" then tell(k.from, "取引は、断られた") return end
			if now - k.at > 25 or not free(p) or not free(k.from) or not near(p, k.from) then tell(p, "取引を、始められなかった"); tell(k.from, "取引を、始められなかった") return end
			local new: Deal = { a = k.from, b = p, give = { [k.from] = {}, [p] = {} }, ok = {}, at = -99, done = false }
			new.at = workspace:GetServerTimeNow() - HOLD
			deals[p], deals[k.from] = new, new
			show(new)
		elseif not d then return
		elseif what == "stop" then close(d, "取引は、取りやめになった")
		elseif what == "put" and typeof(id) == "string" and Forge.items[id] and typeof(n) == "number" and n % 1 == 0 and math.abs(n) <= 100 then
			local g = d.give[p]
			local kinds = 0
			for _ in g do kinds += 1 end
			if not g[id] and (n <= 0 or kinds >= KINDS) then return end
			local v = math.clamp((g[id] or 0) + n, 0, Save.has(p, id))
			if v == (g[id] or 0) then return end
			g[id] = v > 0 and v or nil
			d.ok, d.at = {}, workspace:GetServerTimeNow()
			show(d)
		elseif what == "ok" then
			if id ~= true then d.ok[p] = nil; show(d) return end
			if workspace:GetServerTimeNow() - d.at < HOLD or next(d.give[d.a]) == nil and next(d.give[d.b]) == nil then return end
			d.ok[p] = true
			if not (d.ok[d.a] and d.ok[d.b]) then show(d) return end
			if Save.swap(d.a, d.b, d.give[d.a], d.give[d.b]) then
				for _, q in { d.a, d.b } do Fx:FireClient(q, "traded", d.give[q == d.a and d.b or d.a]) end
				close(d, "取引が、成り立った")
			else close(d, "素材が足りず、取引は取りやめになった") end
		end
	end)
	-- 離れたり、旅立ったりしたら、取りやめる
	task.spawn(function()
		while true do
			task.wait(1)
			for p, d in table.clone(deals) do if not d.done and (p:GetAttribute("Going") or not near(d.a, d.b)) then close(d, "相手と離れたので、取引は取りやめになった") end end
		end
	end)
	return drop
end
