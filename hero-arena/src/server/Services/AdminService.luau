--!strict
-- 管理者：だれが 管理者か（ほぞん・ぜんサーバーに つたえる）と、管理者メニューの はたらき
--  * 足す・外すは 持ち主だけ。持ち主は 外せない
--  * 全開放の プレゼントも 持ち主だけ（もらった 人は 管理者には ならない）
--  * 拡声器の 文字は かならず Roblox の フィルターを とおす
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))

local AdminService = {}
AdminService.__index = AdminService

local OWNER = 11694137373
local TOPIC, KEY, GIFT = "HA_Admin", "list", "gift"
AdminService.Max = 20
AdminService.GiftMax = 200
AdminService.Fresh = 60 -- 人が 入った とき、これより 古い リストは 読みなおす（秒）
AdminService.SayMax = 80 -- 文字
AdminService.Wait = { say = 5, coin = DropConfig.RainWait, dia = DropConfig.RainWait, fire = 12, giant = 40 }
AdminService.GiantTime = 30

-- deps: { net, store, msg, filter, idOf, nameOf, players, clock, jobId }（テストでは にせもの）
function AdminService.new(deps: any)
	local self: any = setmetatable({}, AdminService)
	self.net = deps.net
	self.store = deps.store
	self.msg = deps.msg
	self.clock = deps.clock or os.clock
	self.jobId = deps.jobId or game.JobId
	self.players = deps.players or function()
		return game:GetService("Players"):GetPlayers()
	end
	self.filter = deps.filter or function(plr: Player, text: string): string
		return game:GetService("TextService"):FilterStringAsync(text, plr.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	end
	self.idOf = deps.idOf or function(name: string): number
		return game:GetService("Players"):GetUserIdFromNameAsync(name)
	end
	self.nameOf = deps.nameOf or function(id: number): string
		return game:GetService("Players"):GetNameFromUserIdAsync(id)
	end
	self.list = {} :: { [string]: string } -- UserId → なまえ
	self.gifts = {} :: { [string]: string } -- 全開放を もらった 人
	self.last = {} :: { [string]: number }
	self.hit = false -- 攻撃すると コインが おちる
	self.act = {} :: any -- coin・dia・giant（サーバーの ほうで 入れる）
	self.onChange = nil :: any -- 顔ぶれが かわった
	return self
end

function AdminService:isOwner(id: number): boolean
	return id == OWNER or game.CreatorId ~= 0 and game.CreatorType == Enum.CreatorType.User and id == game.CreatorId
end

function AdminService:is(id: number): boolean
	return self:isOwner(id) or self.list[tostring(id)] ~= nil
end

function AdminService:gifted(id: number): boolean
	return self.gifts[tostring(id)] ~= nil
end

function AdminService:_set(raw: any, key: string?)
	local out = {}
	if typeof(raw) == "table" then
		for k, v in raw do
			if typeof(k) == "string" and tonumber(k) and typeof(v) == "string" then
				out[k] = v
			end
		end
	end
	if key == GIFT then
		self.gifts = out
	else
		self.list = out
	end
	if self.onChange then
		self.onChange()
	end
end

function AdminService:load(): boolean
	self.loadedAt = self.clock()
	local good = true
	for _, key in { KEY, GIFT } do
		local ok, raw = pcall(function()
			return self.store:GetAsync(key)
		end)
		if ok then
			self:_set(raw, key)
		end
		good = good and ok
	end
	return good
end

-- 人が 入った とき：おしらせを 取りこぼした サーバーでも とどく ように
function AdminService:refresh()
	if self.clock() - (self.loadedAt or -1e9) >= AdminService.Fresh then
		self:load()
	end
end

-- はじめ：読みこみ（だめなら くりかえす）と、ほかの サーバーからの おしらせ
function AdminService:start()
	task.spawn(function()
		for i = 1, 6 do
			if self:load() then
				break
			end
			task.wait(5 * i)
		end
	end)
	task.spawn(function()
		pcall(function()
			self.msg:SubscribeAsync(TOPIC, function(m: any)
				self:_heard(m.Data)
			end)
		end)
	end)
end

function AdminService:_heard(d: any)
	if typeof(d) ~= "table" or d.job == self.jobId then
		return
	end
	if d.t == "say" and typeof(d.m) == "string" then
		self.net:fireAll("AdminSay", { n = tostring(d.n), m = d.m, all = true })
	elseif d.t == "list" then
		self:load()
	end
end

function AdminService:_send(d: any): boolean
	d.job = self.jobId
	return (pcall(function()
		self.msg:PublishAsync(TOPIC, d)
	end))
end

function AdminService:info(plr: any): any
	local people = {}
	local function sorted(t: { [string]: string }): { any }
		local out = {}
		for id, name in t do
			table.insert(out, { id = id, name = name })
		end
		table.sort(out, function(a, b)
			return a.name < b.name
		end)
		return out
	end
	local owner = self:isOwner(plr.UserId)
	for _, p in self.players() do
		if not self:is(p.UserId) then
			table.insert(people, { id = tostring(p.UserId), name = p.Name, show = p.DisplayName, gift = owner and self:gifted(p.UserId) or nil })
		end
	end
	return { owner = owner, list = sorted(self.list), gifts = owner and sorted(self.gifts) or {}, people = people, hit = self.hit }
end

-- 書きかえて ほぞん。足す＝name、外す＝nil
function AdminService:_edit(id: string, name: string?, key: string?): (boolean, string?)
	local at = key or KEY
	local max = at == GIFT and AdminService.GiftMax or AdminService.Max
	local why, new = nil, nil
	local ok = pcall(function()
		self.store:UpdateAsync(at, function(old: any)
			local t: any = typeof(old) == "table" and table.clone(old) or {}
			local n = 0
			for _ in t do
				n += 1
			end
			why = nil
			if name and not t[id] and n >= max then
				why = at == GIFT and "FULL_GIFT" or "FULL_ADMIN"
				return nil
			end
			t[id] = name
			new = t
			return t
		end)
	end)
	if not ok or why then
		return false, why or "SAVE_FAIL"
	end
	self:_set(new, at)
	self:_send({ t = "list" })
	return true, nil
end

-- 管理者メニューから。a＝文字・id、all＝ぜんサーバー
function AdminService:run(plr: any, act: string, a: string?, all: boolean?): any
	if not self:is(plr.UserId) then
		return { ok = false, err = "NOT_ADMIN" }
	end
	local function info(): any
		return { ok = true, info = self:info(plr) }
	end
	if act == "info" then
		return info()
	elseif act == "find" or act == "add" or act == "del" or act == "findg" or act == "gift" or act == "ungift" then
		if not self:isOwner(plr.UserId) then
			return { ok = false, err = "NOT_OWNER" }
		end
		local gift = act == "findg" or act == "gift" or act == "ungift"
		if act == "find" or act == "findg" then
			local name = string.gsub(a or "", "[%s@]", "")
			if #name < 3 or #name > 20 then
				return { ok = false, err = "NO_USER" }
			end
			local ok, id = pcall(self.idOf, name)
			if not ok or typeof(id) ~= "number" then
				return { ok = false, err = "NO_USER" }
			elseif self:is(id) or gift and self:gifted(id) then
				return { ok = false, err = gift and "ALREADY_ALL" or "ALREADY" }
			end
			local ok2, real = pcall(self.nameOf, id)
			return { ok = true, found = { id = tostring(id), name = ok2 and real or name } }
		end
		local id = tonumber(a)
		if not id or id < 1 or id % 1 ~= 0 or self:isOwner(id) then
			return { ok = false, err = "NO_USER" }
		end
		local name = nil
		if act == "add" or act == "gift" then
			local ok, real = pcall(self.nameOf, id)
			if not ok then
				return { ok = false, err = "NO_USER" }
			end
			name = real
		end
		local ok, err = self:_edit(string.format("%d", id), name, gift and GIFT or nil)
		if not ok then
			return { ok = false, err = err }
		end
		return info()
	elseif act == "hit" then
		self.hit = not self.hit
		if self.hit then
			self.net:fireAll("Notice", { fmt = "管理者に攻撃を当てると、コインが落ちるよ！", args = {}, icon = "coin" })
		end
		return info()
	end
	local wait = AdminService.Wait[act]
	if not wait then
		return { ok = false, err = "BAD_ARGS" }
	end
	local text = nil
	if act == "say" then
		text = string.gsub(string.gsub(a or "", "%c", " "), "^%s*(.-)%s*$", "%1")
		local n = utf8.len(text :: string)
		if not n or n < 1 or n > AdminService.SayMax then
			return { ok = false, err = "BAD_TEXT" }
		end
	end
	-- おなじ ことを つづけて できない（サーバーごと）
	local t = self.clock()
	local left = (self.last[act] or -1e9) + wait - t
	if left > 0 then
		return { ok = false, err = "WAIT", left = math.ceil(left) }
	end
	self.last[act] = t
	if act == "say" then
		local ok, safe = pcall(self.filter, plr, text)
		if not ok or typeof(safe) ~= "string" then
			self.last[act] = nil
			return { ok = false, err = "NO_FILTER" }
		end
		self.net:fireAll("AdminSay", { n = plr.DisplayName, m = safe, all = all == true })
		if all and not self:_send({ t = "say", n = plr.DisplayName, m = safe }) then
			return { ok = false, err = "NO_SEND" }
		end
		return { ok = true }
	end
	if act == "fire" then
		self.net:fireAll("AdminFire", {})
	elseif self.act[act] then
		local rain = act == "coin" or act == "dia"
		local secs = rain and DropConfig.secs(a) or nil
		self.act[act](secs)
		if secs then
			self.last[act] = t + secs -- 雨が おわって から まつ
		end
	end
	return { ok = true }
end

return AdminService
