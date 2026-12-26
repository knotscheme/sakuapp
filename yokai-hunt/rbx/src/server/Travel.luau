--!strict
-- 村と狩り場の行き来。どちらも同じ場所（プレース）で、狩り場は専用サーバーとして新しく開く
local Save, Back = require(script.Parent.Save), require(script.Parent.Back)
local Teleport = game:GetService("TeleportService")
local Travel = {}
Travel.tell = nil :: ((Player, string) -> ())? -- 失敗を本人の画面へ知らせる

local tries: { [Player]: number }, last: { [Player]: number }, trip = {}, {}, 0
local function mark(list: { Player }, v: boolean?) for _, p in list do if p.Parent then p:SetAttribute("Going", v) end end end
-- 送り出す。届け出が通れば true。通らなければ、間を置いて三度まで試す
local function send(list: { Player }, options: any): (boolean, any)
	for i = 1, 3 do
		local still = {}
		for _, p in list do if p.Parent then table.insert(still, p) end end
		if #still == 0 then return true end
		local ok, err = pcall(function() return Teleport:TeleportAsync(game.PlaceId, still, options) end)
		if ok then return true, err end
		warn("移動できない", i, err)
		if i < 3 then task.wait(1.2 * i) end
	end
	return false
end
local function go(list: { Player }, reserve: boolean, data: any, code: string?): boolean
	mark(list, true)
	for _, p in list do tries[p] = 0 end
	trip += 1
	local id = trip
	for _, p in list do last[p] = id end
	task.delay(45, function() for _, p in list do if last[p] == id then mark({ p }, nil) end end end) -- 返事が来ないまま残った時も、また選べるように
	for _, p in list do Save.flush(p) end -- 移る先で読めるように、先に書いておく
	local options: any = Instance.new("TeleportOptions")
	if code then options.ReservedServerAccessCode = code else options.ShouldReserveServer = reserve end
	options:SetTeleportData(data)
	local ok, res = send(list, options)
	if ok and reserve and not code then -- 落ちても戻れるように、行き先を控える
		local good, sid, key = pcall(function() return res.PrivateServerId, res.ReservedServerAccessCode end)
		if good and sid and key then
			local ids = {}
			for _, p in list do table.insert(ids, p.UserId) end
			task.spawn(Back.set, ids, sid, key, data.chapter, data.level)
		end
	end
	if not ok then
		mark(list, nil)
		if Travel.tell then for _, p in list do Travel.tell(p, "うまく出発できなかった。少し待って、もう一度") end end
	end
	return ok
end
function Travel.hunt(list: { Player }, chapter: string, level: number): boolean return go(list, true, { chapter = chapter, level = level, party = #list }) end
-- 落ちる前の狩りへ戻る
function Travel.back(p: Player, rec: any): boolean return go({ p }, true, { chapter = rec.ch, level = rec.lv or 1, back = true }, rec.code) end
function Travel.home(list: { Player }, won: string?): boolean return go(list, false, { won = won, home = true }) end
-- 途中で失敗した人は、同じ行き先へもう一度送る
function Travel.watch()
	Teleport.TeleportInitFailed:Connect(function(p: Player, result: any, err: string, _place: number, options: any)
		warn("移動に失敗", p.UserId, result, err)
		tries[p] = (tries[p] or 0) + 1
		if (tries[p] :: number) <= 3 and result ~= Enum.TeleportResult.IsTeleporting then
			task.wait(1.5 * (tries[p] :: number))
			if p.Parent and send({ p }, options) then return end
		end
		if p.Parent then
			p:SetAttribute("Going", nil)
			if Travel.tell then Travel.tell(p, "うまく出発できなかった。少し待って、もう一度") end
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p) tries[p], last[p] = nil, nil end)
end
-- 前にいたサーバーからの手紙
function Travel.data(p: Player): any
	local ok, d = pcall(function() return p:GetJoinData() end)
	if ok and d and d.SourcePlaceId == game.PlaceId and typeof(d.TeleportData) == "table" then return d.TeleportData end
	return {}
end
return Travel
