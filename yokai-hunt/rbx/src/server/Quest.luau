--!strict
-- 二章・三章の進み方。Chapter の表を書き換えるので、呼ぶ側（Main）は章を気にしなくてよい。
-- どの仕掛けも Chapter.waves を通すので、手紙や札を閉じるまで敵は現れない
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Mobs = require(script.Parent.Mobs)
local M = C.M
local clock = function() return workspace:GetServerTimeNow() end
return function(Chapter: any, State: Instance, cast: (string, ...any) -> (), heal: () -> ())
	local n = Stage.n
	local Story = require(Shared.Story)[n]
	local pt: any = Stage.path.pt
	local set, waves = Chapter.set, Chapter.waves
	local function get(k: string): any return State:GetAttribute(k) end
	local function put(k: string, v: any) State:SetAttribute(k, v) end
	-- 段階が変わっていなければ、少し後に続ける
	local function later(sec: number, f: () -> ())
		local id = Chapter.run
		task.delay(sec, function() if Chapter.run == id then f() end end)
	end
	-- 読み終えてから
	local function calm(sec: number, f: () -> ())
		local id = Chapter.run
		task.spawn(function()
			task.wait(sec)
			while Chapter.run == id and Chapter.quiet and not Chapter.quiet() do task.wait(0.1) end
			if Chapter.run == id then f() end
		end)
	end
	local function done(step: string): () -> () return function() heal(); put("Wave", 0); set(step) end end
	local function has(id: string): boolean return table.find(string.split(get("Clues"), ","), id) ~= nil end
	local function got(id: string): boolean -- 一つ見つけた。初めてなら true
		if has(id) then return false end
		Chapter.clue(id)
		return true
	end
	local function near(name: string, x: number, y: number, r: number?): boolean
		local q = pt[name]
		return q ~= nil and (q[1] - x) ^ 2 + (q[2] - y) ^ 2 < (r or 4.5) ^ 2
	end
	local boss: any = nil
	Chapter.boss = nil
	Chapter.fightAt = 0
	Mobs.beaten = function(m: any)
		if m ~= boss then return end
		Chapter.fightSec = math.floor(clock() - Chapter.fightAt)
		set("purge")
	end
	local function fight(kind: string, x: number, y: number)
		set("boss")
		put("Wave", -1)
		calm(0.6, function()
			if Chapter.meet then Chapter.meet(kind, x, y) end
			if Chapter.step ~= "boss" then return end
			Chapter.fightAt = clock()
			boss = Mobs.spawn(kind, x, y, math.pi)
			Chapter.boss = boss
			cast("boss", kind)
		end)
	end
	function Chapter.purged() -- 全員が最後の一太刀を振った
		local m = boss
		if not m then return end
		local x, z = Mobs.where(m)
		Chapter.at = Vector3.new(x, Stage.y(z), z)
		Mobs.finish(m)
	end
	function Chapter.spot(): (number, number) local s = Stage.P[Chapter.step] or Stage.P.start; return s[1], s[2] end
	function Chapter.name(a: any): number
		if Chapter.step ~= "name" or typeof(a) ~= "table" then return -1 end
		local k = 0
		for i, q in Story.note do if a[i] == q.ok then k += 1 end end
		if k == #Story.note then set("last") end
		return k
	end
	local base = Chapter.stop
	local last = 0 -- 続けて鳴らさない
	local missed = 0
	function Chapter.begin()
		base()
		boss, Chapter.boss = nil, nil
		last, missed = 0, 0
		for k, v in { Wave = 0, Clues = "", Traces = "", Pond = false, Bell = 0, Crank = 0, Water = "high", Rung = "", Verse = 1 } :: { [string]: any } do put(k, v) end
		set("start")
	end

	if n == 2 then
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			local i = tonumber(string.match(what, "^trace(%d)$"))
			if i and s == "yard" then
				if not near(({ "anvil", "rock", "logs" })[i] or "", x, y) then return end
				local l = get("Traces")
				if string.find(l, tostring(i)) then return end
				put("Traces", l .. i)
				if #get("Traces") >= 3 then calm(1.0, function() set("forge"); waves("forge", { { "datara" } }, 0, -90, 0, done("hall")) end) end
			elseif (what == "form" or what == "diary" or what == "diary2") and near(what, x, y) then
				if got(what) and s == "hall" and has("form") and has("diary") and has("diary2") then set("brush") end
			elseif s == "brush" and string.match(what, "^brush%d$") and near("form", x, y, 5) then
				if what ~= "brush2" then cast("brush", false) return end
				cast("brush", true)
				Chapter.clue("brush")
				set("chant")
			elseif s == "bell" and what == "sluice" and near(what, x, y) and not get("Pond") then
				put("Pond", true)
				put("PondAt", clock())
			elseif s == "bell" and what == "winch" and near(what, x, y) and get("Bell") == 0 then
				if not get("Pond") or clock() - get("PondAt") < 5 then cast("winch", get("Pond")) return end
				put("BellAt", clock())
				put("Bell", 1)
				later(8.5, function()
					put("Bell", 2)
					cast("toll", "first")
					calm(3.0, function() set("crows"); waves("crows", { { "karasu" }, { "karasu", "karasu" } }, 0, -44, 8, done("seat")) end)
				end)
			elseif s == "seat" and what == "bell" and near(what, x, y, 5) then got("bell")
			elseif s == "seat" and what == "seat" and near(what, x, y) and has("bell") then
				Chapter.clue("voice")
				set("name")
				cast("memory", "ryonen")
			elseif s == "boss" and (what == "bangi1" or what == "bangi2") and near(what, x, y) then
				if clock() - last < 2.6 or (get("Bell") :: number) >= 3 then return end
				last = clock()
				cast("bangi", what)
				later(0.7, function() -- 板木に、鐘が答える
					if Chapter.step ~= "boss" then return end
					local hit = Mobs.bell()
					cast("toll", hit and "fall" or "none")
					if hit and boss and (boss.bells or 0) >= C.foe.tengu.bells then later(1.2, function() put("Bell", 3); cast("toll", "crack") end) end
				end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far, out = Chapter.step, -1e9, false
			for _, q in spots do far = math.max(far, q[2]); if q[1] > -17.5 then out = true end end
			if s == "start" and far > -113 then set("yard")
			elseif s == "chant" and get("Wave") == 0 and out and Chapter.quiet() then
				put("Wave", -1)
				waves("chant", { { "mokugyo", "mokugyo", "mokugyo" }, { "mokugyo", "katashiro", "mokugyo", "katashiro", "mokugyo" } }, 0, -44, 8, done("bell"))
			elseif s == "last" and far > -1.5 then fight("tengu", 0, 16) end
			return false
		end
		return
	end

	---------------------------------------------------------------- 三章
	local SONG = { "yanagi", "hashi", "ido", "yashiro" }
	local function pull(level: string, step: string, after: (() -> ())?)
		put("WaterAt", clock())
		put("Water", level)
		later(6, after or function() set(step) end)
	end
	function Chapter.look(what: string, x: number, y: number)
		local s = Chapter.step
		if s == "loft" and what == "boat" and near("boat", x, y) then
			set("inside")
			cast("warp", -69.4, -117.4, "boat")
		elseif s == "inside" and what == "form" and near("form", x, y) then got("form")
		elseif s == "inside" and what == "crank" and near("crank", x, y) and get("Crank") == 0 then put("Crank", 1)
		elseif s == "inside" and what == "window" and near("window", x, y) and get("Crank") == 1 and has("form") then
			set("wheel")
			cast("warp", 6.6, -116.6, "back")
		elseif s == "wheel" and what == "wheel1" and near("wheel1", x, y) and get("Crank") == 1 then
			put("Crank", 2)
			pull("mid", "", function() calm(0.8, function() set("wade"); waves("wade", { { "kappa" }, { "kappa", "kappa" } }, 0, -118, 6, done("boat")) end) end)
		elseif (s == "smithy") and (what == "anvil" or what == "drawing") and near(what == "anvil" and "anvil" or "forge", x, y) then
			got(what)
			if has("anvil") and has("drawing") then set("low") end
		elseif s == "low" and what == "wheel2" and near("wheel2", x, y) and get("Water") == "mid" then pull("low", "bells")
		elseif s == "bells" and string.sub(what, 1, 5) == "suzu_" and near(what, x, y) then
			if clock() - last < 0.9 or Mobs.count > 0 then return end
			last = clock()
			local k = string.sub(what, 6)
			local rung = get("Rung") == "" and {} or string.split(get("Rung"), ",")
			if SONG[#rung + 1] ~= k then
				missed += 1
				put("Rung", "")
				cast("suzu", k, false, missed)
				return
			end
			table.insert(rung, k)
			put("Rung", table.concat(rung, ","))
			cast("suzu", k, true, #rung)
			if #rung == 2 then calm(2.2, function() waves("ring", { { "kappa", "kappa" } }, 0, -62, 1.6, function() heal(); put("Wave", 0) end) end)
			elseif #rung >= 4 then Chapter.clue("song"); later(4.5, function() set("name") end) end
		elseif s == "last" and what == "well" and near("well", x, y) then
			set("down")
			cast("warp", 0, 118, "down")
			later(1.6, function() fight("ushioni", 0, 104) end)
		elseif s == "boss" and string.sub(what, 1, 4) == "pit_" and near(what, x, y, 4) then
			if clock() - last < 1.2 then return end
			last = clock()
			local k = string.sub(what, 5)
			local up = boss and boss.up
			local ok = SONG[get("Verse")] == k
			if up and ok then
				Mobs.drop()
				put("Verse", get("Verse") % 4 + 1)
			end
			cast("pit", k, up and ok, up == true)
		end
	end
	function Chapter.tick(spots: { { number } }, now: number): boolean
		local s, far = Chapter.step, -1e9
		for _, q in spots do if q[1] > -40 and q[2] < 60 then far = math.max(far, q[2]) end end
		if s == "start" and far > -126 then set("loft")
		elseif s == "boat" and far > -95 then set("gama"); waves("gama", { { "gama" } }, 0, -80, 0, done("mud"))
		elseif s == "mud" and get("Wave") == 0 and far > -58 then
			put("Wave", -1)
			waves("mud", { { "dorotabo", "dorotabo" }, { "dorotabo", "dorotabo", "dorotabo" } }, 0, -49, 7.5, done("smithy"))
		end
		return false
	end
end
