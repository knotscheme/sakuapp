--!strict
-- 人ごとの記録（出会った妖怪、祓った数）。サーバーを移っても消えないように、足し合わせる形で書く
local Http = game:GetService("HttpService")
local Yokai = require(game:GetService("ReplicatedStorage").Shared.Yokai)
local Save = {}
local books: { [Player]: { seen: { [string]: boolean }, kills: { [string]: number }, newSeen: { [string]: boolean }, newKills: { [string]: number }, busy: boolean } } = {}
local store: any = nil
pcall(function() store = game:GetService("DataStoreService"):GetDataStore("Magagari1") end)
local function show(p: Player)
	local b = books[p]
	if not b then return end
	local l = {}
	for _, k in Yokai.order do if b.seen[k] then table.insert(l, k) end end
	p:SetAttribute("Seen", table.concat(l, ","))
	p:SetAttribute("Kills", Http:JSONEncode(b.kills))
end
function Save.load(p: Player)
	if books[p] then return end
	local b = { seen = {}, kills = {}, newSeen = {}, newKills = {}, busy = false }
	books[p] = b
	show(p)
	task.spawn(function()
		for i = 1, 3 do
			local ok, d = pcall(function() return store:GetAsync("u" .. p.UserId) end)
			if ok then
				if typeof(d) == "table" then
					for k in d.seen or {} do b.seen[k] = true end
					for k, n in d.kills or {} do b.kills[k] = (b.kills[k] or 0) + n end
				end
				break
			end
			task.wait(2 * i)
		end
		show(p)
	end)
end
-- まだ書いていない分だけを、いまの記録に足す
function Save.flush(p: Player)
	local b = books[p]
	if not b or b.busy or next(b.newSeen) == nil and next(b.newKills) == nil then return end
	b.busy = true
	local seen, kills = b.newSeen, b.newKills
	b.newSeen, b.newKills = {}, {}
	local ok = pcall(function()
		store:UpdateAsync("u" .. p.UserId, function(d)
			d = typeof(d) == "table" and d or {}
			d.v, d.seen, d.kills = 1, d.seen or {}, d.kills or {}
			for k in seen do d.seen[k] = true end
			for k, n in kills do d.kills[k] = (d.kills[k] or 0) + n end
			return d
		end)
	end)
	if not ok then -- 次の機会にもう一度
		for k in seen do b.newSeen[k] = true end
		for k, n in kills do b.newKills[k] = (b.newKills[k] or 0) + n end
	end
	b.busy = false
end
function Save.seen(p: Player, kind: string): boolean return books[p] ~= nil and books[p].seen[kind] == true end
function Save.see(p: Player, kind: string)
	local b = books[p]
	if not b or b.seen[kind] then return end
	b.seen[kind], b.newSeen[kind] = true, true
	show(p)
	task.spawn(Save.flush, p)
end
function Save.kill(p: Player, kind: string)
	local b = books[p]
	if not b then return end
	b.kills[kind] = (b.kills[kind] or 0) + 1
	b.newKills[kind] = (b.newKills[kind] or 0) + 1
	show(p)
end
function Save.leave(p: Player)
	Save.flush(p)
	books[p] = nil
end
function Save.start()
	task.spawn(function() while true do task.wait(90); for p in table.clone(books) do Save.flush(p) end end end)
	game:BindToClose(function()
		local n = 0
		for p in table.clone(books) do n += 1; task.spawn(function() Save.flush(p); n -= 1 end) end
		local t = 0
		while n > 0 and t < 20 do t += task.wait(0.1) end
	end)
end
return Save
