--!strict
-- 一騎打ち：申し込み・位置・本数・判定。当たったかは斬った人の画面が見つけ、間合いと時刻と、相手の見切り・避けはここで確かめる
-- 影との稽古は、その人の画面だけで進む（褒美も記録も無い）。人どうしの試合が始まると、場を空ける
local Players, RS, Run, Http = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("HttpService")
local Shared = RS.Shared
local C, Rules, Forge, Outfit, Shiai = require(Shared.Config) :: any, require(Shared.Rules), require(Shared.Forge) :: any, require(Shared.Outfit) :: any, require(Shared.Shiai) :: any
local M = C.M
local Save = require(script.Parent.Save) :: any
local Banzuke = require(script.Parent.Banzuke) :: any
type One = { ki: number, p: Player, n: string, at: number, lv: number, live: boolean, next: number, parry: number, wide: number, dodge: number, slip: number, safe: number, charge: number, away: number, good: boolean }
type Match = { lock: string?, id: number, ph: string, at: number, r: number, one: { One }, w: { number }, hp: { number }, win: number }
return function(Act: RemoteEvent, Fx: RemoteEvent, State: Instance, World: any, rootOf: (Player) -> BasePart?): ((Player) -> ())
	local now_: Match? = nil
	local serial = 0
	local asks: { [Player]: { from: Player, at: number } }, last: { [Player]: number } = {}, {}
	local mid = World.at(Shiai.at[1], Shiai.at[2], 0)
	local clock = function(): number return workspace:GetServerTimeNow() end
	local function tell(p: Player, s: string) if p.Parent then Fx:FireClient(p, "tell", s) end end
	local function far(p: Player): number
		local r = rootOf(p)
		return r and ((r.Position - mid) * Vector3.new(1, 0, 1)).Magnitude / M or 1e9
	end
	local function free(p: Player): boolean return p.Parent ~= nil and p:GetAttribute("Loaded") == true and not p:GetAttribute("Going") and p:GetAttribute("Duel") == nil end
	local function show()
		local d = now_
		State:SetAttribute("Duel", d and Http:JSONEncode({ id = d.id, ph = d.ph, at = d.at, r = d.r, who = { d.one[1].p.UserId, d.one[2].p.UserId }, w = d.w, hp = d.hp, win = d.win, ki = { math.floor(d.one[1].ki), math.floor(d.one[2].ki) } }) or "")
	end
	local function phase(d: Match, s: string) d.ph, d.at = s, clock(); show() end
	local function finish(d: Match)
		if now_ ~= d then return end
		now_ = nil
		for _, q in d.one do if q.p.Parent then q.p:SetAttribute("Duel", nil); q.p:SetAttribute("Drawn", false) end end
		show()
	end
	local function ready(d: Match)
		d.hp, d.lock = { Shiai.hp, Shiai.hp }, nil
		d.win = 0
		for _, q in d.one do q.n, q.live, q.next, q.parry, q.dodge, q.safe, q.charge = "", false, 0, -9, -9, 0, -9 end
		phase(d, "ready")
	end
	local function begin(a: Player, b: Player)
		serial += 1
		local function one(p: Player): One return { p = p, n = "", at = 0, lv = 0, live = false, next = 0, parry = -9, wide = 0, dodge = -9, slip = 0, safe = 0, charge = -9, away = 0, good = false, ki = 0 } end
		local d: Match = { id = serial, ph = "ready", at = 0, r = 1, one = { one(a), one(b) }, w = { 0, 0 }, hp = { 0, 0 }, win = 0 }
		now_ = d
		for _, p in Players:GetPlayers() do if p:GetAttribute("Duel") == 0 then p:SetAttribute("Duel", nil); Fx:FireClient(p, "duel_out") end end -- 影と稽古している人は、場を空ける
		for i, q in d.one do q.p:SetAttribute("Duel", d.one[3 - i].p.UserId); q.p:SetAttribute("Drawn", true) end
		ready(d)
	end
	-- 試合の終わり。win: 1・2（どちらか）、0（引き分け）
	local function over(d: Match, win: number)
		d.win = win
		phase(d, "over")
		local had = { Save.dan(d.one[1].p), Save.dan(d.one[2].p) }
		for i, q in d.one do
			if not q.p.Parent then continue end
			local n = Save.duel(q.p, d.one[3 - i].p.UserId, win == i, os.time())
			if n then
				local coin = C.zeni and win > 0 and Shiai.zeni[win == i and 1 or 2] or 0
				if coin > 0 then Save.give(q.p, { zeni = coin }) end
				Fx:FireClient(q.p, "duel_won", win == i, coin, n)
				if C.dan and win > 0 then
					local v, up, more = Save.rise(q.p, had[i], had[3 - i], win == i)
					if v > 0 or had[i] > 0 then Banzuke.post(q.p, "dan", math.max(1, v)) end
					Fx:FireClient(q.p, "duel_dan", v, up, more)
				end
			else Fx:FireClient(q.p, "duel_won", win == i, 0, nil) end -- 同じ相手とは、今日はもう数えない
			task.spawn(Save.flush, q.p)
		end
	end
	local function point(d: Match, win: number)
		d.win = win
		if win > 0 then d.w[win] += 1 end
		phase(d, "end")
	end
	local function leave(p: Player, s: string?)
		asks[p] = nil
		for q, k in table.clone(asks) do if k.from == p then asks[q] = nil end end
		local d = now_
		if p:GetAttribute("Duel") == 0 then p:SetAttribute("Duel", nil) end
		if not d then return end
		for i, q in d.one do
			if q.p ~= p or d.ph == "over" then continue end
			d.w[3 - i] = Shiai.need
			over(d, 3 - i)
			if s then for _, o in d.one do tell(o.p, s) end end
		end
	end
	local function of(p: Player): (Match?, number)
		local d = now_
		if d then for i, q in d.one do if q.p == p then return d, i end end end
		return nil, 0
	end
	local function stats(p: Player): (string, number, number) -- 刀・人の速さと重さだけ。鍛え・守り・宿した力は入れない
		local s = Forge.stats(p:GetAttribute("Blade"), 0, "")
		local t = Outfit.hito(p:GetAttribute("Skin"))
		return s.blade, s.speed * t.speed, t.hand
	end
	local O = Shiai.ougi
	local function gain(q: One, v: number) q.ki = math.min(100, q.ki + v) end
	local function ougi(d: Match, i: number)
		local a, b = d.one[i], d.one[3 - i]
		local id, r = d.id, d.r
		local function same(): boolean return now_ == d and d.id == id and d.r == r and d.ph == "fight" end
		a.ki, a.live, a.next, d.lock = 0, false, clock() + O.tame + O.miss, "aim"
		show()
		Fx:FireAllClients("duel_ougi", a.p, b.p, "aim")
		task.delay(O.tame, function()
			local t = clock()
			task.wait(Shiai.grace) -- 際どい避けを、間に合わせる
			if not same() then d.lock = nil return end
			local x, y = rootOf(a.p), rootOf(b.p)
			local v = x and y and (((y :: BasePart).Position - (x :: BasePart).Position) * Vector3.new(1, 0, 1)).Magnitude / M or 99
			if v > O.reach or t - b.dodge < b.slip and t - b.dodge > -Shiai.grace then
				d.lock = nil; a.next = clock() + O.miss
				Fx:FireAllClients("duel_ougi", a.p, b.p, "miss")
				return
			end
			d.lock = "go"
			local all = O.sec + O.tail
			d.at += all -- 演出の間、残りの時間は減らない
			a.next, b.next, b.live, b.charge = clock() + all, clock() + all, false, 1e12
			show()
			Fx:FireAllClients("duel_ougi", a.p, b.p, "go")
			task.delay(O.sec, function() if same() then d.hp[3 - i] = math.max(0, d.hp[3 - i] - O.dmg); show() end end)
			task.delay(all, function()
				d.lock = nil
				b.safe = clock() + Shiai.safe
				if same() and d.hp[3 - i] <= 0 then point(d, i) end
			end)
		end)
	end
	local function land(d: Match, i: number, name: string, lv: number, at: number, id: number, r: number)
		if now_ ~= d or d.id ~= id or d.r ~= r or d.ph ~= "fight" or d.lock == "go" then return end
		local a, b = d.one[i], d.one[3 - i]
		local kind, dmg, more = "hit", 0, 0
		local blade, _, hand = stats(a.p)
		if at - b.dodge < b.slip and at - b.dodge > -Shiai.grace then kind = "dodge"
		elseif at < b.safe then return
		elseif at - b.parry < b.wide and at - b.parry > -Shiai.grace then kind = "parry"; a.next = clock() + 0.6; a.live = false; b.good = true; gain(b, O.parry) -- 決まった見切りは、すぐ次も効く
		else
			dmg = Shiai.dmg(blade, name, lv, hand, Forge.stats(blade, 0, "").speed)
			if at - b.parry < Shiai.late and at - b.parry > 0 and not (name == "heavy" and lv == 3) then kind = "block"; dmg = math.max(1, math.floor(dmg * Shiai.block + 0.5)) end
			if kind == "hit" then dmg, more = Shiai.split(blade, name, dmg) end
			d.hp[3 - i] = math.max(0, d.hp[3 - i] - dmg)
			b.safe = clock() + Shiai.safe
			gain(a, dmg * O.give); gain(b, dmg * O.give)
			if kind == "hit" then b.live = false end -- 打たれた太刀は、続かない
		end
		Fx:FireAllClients("duel_hit", a.p, b.p, kind, dmg, name, lv)
		if d.hp[3 - i] <= 0 then point(d, i) elseif dmg > 0 or kind == "parry" then show() end
		if more < 1 or d.ph ~= "fight" then return end
		Fx:FireAllClients("duel_art", a.p, b.p, blade) -- 刀の技が、少し遅れて追う
		task.delay(Shiai.late2, function()
			if now_ ~= d or d.id ~= id or d.r ~= r or d.ph ~= "fight" or d.lock == "go" or clock() - b.dodge < b.slip then return end
			gain(a, more * O.give); gain(b, more * O.give)
			d.hp[3 - i] = math.max(0, d.hp[3 - i] - more)
			Fx:FireAllClients("duel_hit", a.p, b.p, "art", more, name, lv)
			if d.hp[3 - i] <= 0 then point(d, i) else show() end
		end)
	end
	Act.OnServerEvent:Connect(function(p, name, what, id, x)
		if name ~= "duel" or typeof(what) ~= "string" then return end
		local t = clock()
		if what == "act" and typeof(id) == "string" and #id < 24 then
			local d, i = of(p)
			if not d and p:GetAttribute("Duel") ~= 0 then return end
			local blade, quick = stats(p)
			if id == "ougi" then
				local q = d and d.one[i]
				if d and q and d.ph == "fight" and not d.lock and q.ki >= 100 and t >= q.next - 0.15 then ougi(d, i) end
				return
			end
			local cut = Shiai.may(blade, id)
			if not cut and not Shiai.move[id] then return end
			local q: any = d and d.one[i] or nil
			if q then
				if d and d.ph ~= "fight" and d.ph ~= "ready" then return end
				if t < q.next or d and d.lock == "go" then return end
				if cut and d and d.ph ~= "fight" then return end
				q.n, q.at, q.live, q.lv = id, t, cut, 0
				if cut then
					local s = C.slash[id]
					q.next = t + (id == "heavy" and s.cancel - C.charge.start or s.cancel) / (s.speed * quick) * 0.7 -- 届く間隔は揺れるので、少しゆるめる
					if id == "heavy" then
						q.lv = math.min(Rules.level(C, t - q.charge + 0.12), typeof(x) == "number" and x or 1)
						if q.lv < 1 then q.live = false end
						q.charge = 1e12
					end
				else
					q.next = t + Shiai.move[id]
					if id == "parry" then q.wide = t - q.parry < Shiai.again and not q.good and Shiai.thin or (x == true and Shiai.touch or Shiai.pc); q.parry, q.good = t, false
					elseif id == "dodge" then q.slip = t - q.dodge < 0.9 and Shiai.slip or Shiai.dodge; q.dodge = t
					elseif id == "charge" then q.charge = t end
				end
			end
			p:SetAttribute("Clip", id .. "|" .. t)
		elseif what == "hit" and typeof(id) == "string" then
			local d, i = of(p)
			if not d or d.ph ~= "fight" or d.lock == "go" then return end
			local q = d.one[i]
			local s = C.slash[id]
			if not q.live or q.n ~= id or not s then return end
			local _, quick = stats(p)
			local u = t - q.at
			local head = id == "heavy" and C.charge.start or 0
			if u < (s.from - head) / (s.speed * quick) * 0.45 or u > (s.to - head) / (s.speed * quick) * 2.6 + 0.6 then return end
			local a, b = rootOf(p), rootOf(d.one[3 - i].p)
			if not a or not b then return end
			local v = ((b :: BasePart).Position - (a :: BasePart).Position) * Vector3.new(1, 0, 1)
			if v.Magnitude / M > Forge.stats(p:GetAttribute("Blade"), 0, "").len + 2.6 + (id == "heavy" and C.charge.reach[math.max(1, q.lv)] or 0) then return end -- 刃の長さ＋腕と踏み込み、通信の遅れの分
			q.live = false
			task.delay(Shiai.grace, land, d, i, id, q.lv, t, d.id, d.r) -- 触れた直後の見切りは、間に合わせる
		elseif what == "ask" and typeof(id) == "number" then
			if t - (last[p] or -99) < 3 then return end
			last[p] = t
			if now_ then tell(p, "いまは、ほかの二人が手合わせをしている") return end
			if not free(p) or far(p) > Shiai.near then return end
			for _, q in Players:GetPlayers() do
				if q == p or q.UserId ~= id then continue end
				if far(q) > Shiai.near then tell(p, "相手が、離れている") return end
				if q:GetAttribute("Going") or not q:GetAttribute("Loaded") or asks[q] and t - asks[q].at < 20 then tell(p, "相手は、いま手がふさがっている") return end
				asks[q] = { from = p, at = t }
				Fx:FireClient(q, "duel_ask", p.UserId)
				tell(p, "手合わせを申し込んだ。返事を待っている")
				return
			end
		elseif what == "yes" or what == "no" then
			local k = asks[p]
			asks[p] = nil
			if not k or t - k.at > 30 or not k.from.Parent then return end
			if what == "no" then tell(k.from, "相手は、断った") return end
			if p:GetAttribute("Duel") == 0 then p:SetAttribute("Duel", nil) end
			if k.from:GetAttribute("Duel") == 0 then k.from:SetAttribute("Duel", nil) end
			if now_ or not free(p) or not free(k.from) or far(p) > Shiai.near + 3 or far(k.from) > Shiai.near + 3 then tell(p, "手合わせは、始められなかった"); tell(k.from, "手合わせは、始められなかった") return end
			begin(k.from, p)
		elseif what == "kage" then
			if now_ then tell(p, "いまは、ほかの二人が手合わせをしている") return end
			if not free(p) or far(p) > Shiai.near then return end
			p:SetAttribute("Duel", 0); p:SetAttribute("Drawn", true)
			Fx:FireClient(p, "duel_kage")
		elseif what == "leave" then
			if p:GetAttribute("Duel") == 0 then p:SetAttribute("Drawn", false) end
			leave(p, "手合わせは、途中で終わった")
		end
	end)
	Run.Heartbeat:Connect(function(dt)
		local d = now_
		if not d then return end
		local u = clock() - d.at
		for _, q in d.one do
			if d.ph == "over" then break end
			q.away = far(q.p) > Shiai.ring + 2 and d.ph ~= "ready" and q.away + dt or 0
			if not q.p.Parent or q.p:GetAttribute("Going") or q.away > 3 then leave(q.p, "手合わせは、途中で終わった") return end
		end
		if d.ph == "ready" and u >= Shiai.ready then phase(d, "fight")
		elseif d.ph == "fight" and u >= Shiai.sec then point(d, d.hp[1] == d.hp[2] and 0 or d.hp[1] > d.hp[2] and 1 or 2)
		elseif d.ph == "end" and u >= Shiai.rest then
			if d.w[1] >= Shiai.need or d.w[2] >= Shiai.need or d.r >= Shiai.round then over(d, d.w[1] == d.w[2] and 0 or d.w[1] > d.w[2] and 1 or 2)
			else d.r += 1; ready(d) end
		elseif d.ph == "over" and u >= Shiai.over then finish(d) end
	end)
	show()
	return leave
end
