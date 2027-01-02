--!strict
-- 百灯の塔の進み方：一つの階を戦い、越えたら褒美を渡し、放置の設定どおりに次の階へ。部屋は、ふつうの階と主の階の二つだけを使い回す
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local T, Stage = require(Shared.Tou) :: any, require(Shared.Stage)
local Mobs, Save, Travel, Banzuke = require(script.Parent.Mobs), require(script.Parent.Save) :: any, require(script.Parent.Travel), require(script.Parent.Banzuke) :: any
local clock = function() return workspace:GetServerTimeNow() end
return function(Chapter: any, State: Instance, cast: (string, ...any) -> (), heal: () -> ())
	local pt: any = (Stage.path :: any).pt
	local rng = Random.new()
	local F, at, set = 1, 0, T.read(nil) -- いまの階、始まった時刻、部屋を立てた人の設定
	local hand: { [Player]: boolean } = {} -- この階を、まだ一度も自動に任せていない人
	local live = 0 -- 進み方の番号。やり直したら、前の待ちは捨てる
	local floor: (number, boolean) -> ()
	local function put(k: string, v: any) State:SetAttribute(k, v) end
	local function host(): Player? local l = Chapter.tou.list(); table.sort(l, function(a, b) return (a:GetAttribute("TouIn") or 0) < (b:GetAttribute("TouIn") or 0) end); return l[1] end
	local function rule() local p = host(); set = T.read(p and p:GetAttribute("TouSet")) end
	local function later(sec: number, f: () -> ()) local id = live; task.delay(sec, function() if live == id then f() end end) end
	local function going(): boolean for _, p in Chapter.tou.list() do if not p:GetAttribute("Going") then return false end end; return true end
	local function home() task.spawn(function() Travel.home(Chapter.tou.list()) end) end
	local function go(n: number, lost: boolean)
		if n > 0 then floor(n, lost) elseif n < 0 then home() else put("TouWait", true) end
	end
	local function cleared()
		live += 1
		local sec = clock() - at
		rule()
		for _, p in Chapter.tou.list() do
			local got, first, best = Save.tou(p, F, hand[p] == true, sec, rng:NextNumber(), rng:NextNumber())
			cast("tou", p.UserId, F, got, { first = first, best = best, hand = hand[p] == true })
			if best then Banzuke.post(p, "tou", T.score(F, sec)) end
		end
		put("Wave", 0); put("TouSec", sec)
		Chapter.set("aki")
		heal()
		local f = F
		later(T.nushi(f) and 5 or 3, function() rule(); go(T.next(set, f, true), false) end)
	end
	function floor(f: number, back: boolean) -- back: 倒れた後。体を作り直して始める
		live += 1
		Chapter.stop()
		F = f
		Chapter.tou.level(T.level(f))
		table.clear(hand)
		for _, p in Chapter.tou.list() do hand[p] = p:GetAttribute("Auto") ~= true end
		put("TouWait", false); put("Wave", 0); put("Floor", f)
		Chapter.set(T.big(f) and "shu" or "kai")
		if back then Chapter.tou.rise() end
		local s = Stage.P[Chapter.step]
		cast("warp", s[1], s[2], "tou")
		later(1.9, function()
			at = clock()
			Chapter.waves("tou", T.waves(f), 0, T.cy(f), T.big(f) and 6 or 7.5, cleared)
		end)
	end
	Chapter.keys, Chapter.safe = { "Clues" }, {}
	Mobs.beaten = function(m: any) task.delay(1.1, function() Mobs.finish(m) end) end -- 塔の主は、祓いを待たずに燃え尽きる
	;(Mobs :: any).flat = true -- 牛鬼は、壁を登らない
	function Chapter.spot(): (number, number) local s = Stage.P[Chapter.step] or Stage.P.start; return s[1], s[2] end
	function Chapter.name(): number return -1 end
	function Chapter.look() end
	function Chapter.purged() end
	function Chapter.snap(): any return nil end
	local base = Chapter.stop
	function Chapter.begin()
		live += 1
		base()
		for k, v in { Wave = 0, Clues = "", Traces = "", Floor = 0, TouWait = false } :: { [string]: any } do put(k, v) end
		Chapter.set("start")
	end
	function Chapter.tick(): boolean
		if Chapter.step == "start" and Chapter.tou then -- 記録が届いてから、選んだ灯の階へ
			local p = host()
			if p and p:GetAttribute("Loaded") and (State:GetAttribute("Floor") or 0) == 0 then
				rule()
				floor(T.fit(Save.touTop(p), set.from), false)
			end
		end
		return false
	end
	-- 倒れた人がいたら、全員が倒れているかを見る
	Chapter.fell = function()
		if Chapter.step ~= "kai" and Chapter.step ~= "shu" then return end
		for _, p in Chapter.tou.list() do if not p:GetAttribute("Down") then return end end
		live += 1
		local f = F
		rule()
		Chapter.run += 1 -- 群れの続きは出さない
		Chapter.set("yabure")
		later(3.4, function() rule(); go(T.next(set, f, false), true) end)
	end
	Chapter.act = function(p: Player, what: any, v: any)
		if what == "auto" and typeof(v) == "boolean" then
			p:SetAttribute("Auto", v or nil)
			if v then hand[p] = nil end
		elseif what == "set" and typeof(v) == "string" then Save.touSet(p, v)
		elseif p == host() and State:GetAttribute("TouWait") and Chapter.step == "aki" and not going() then -- 止まっている間の選択
			if what == "up" and F < T.top then floor(F + 1, false) elseif what == "again" then floor(F, false) end
		end
	end
	local n = 0
	local function came(p: Player) n += 1; p:SetAttribute("TouIn", n); p:SetAttribute("Auto", nil) end
	for _, p in Players:GetPlayers() do came(p) end
	Players.PlayerAdded:Connect(came)
	Players.PlayerRemoving:Connect(function(p) hand[p] = nil; task.defer(Chapter.fell) end)
end
