--!strict
-- へや（ルーム）。ロビーの ゲート1つが しあい会場1つ。
-- ながれ：あいている へやで 親が ステージ・人数・NPC を きめて ぼしゅう → 子が 入って「じゅんびOK」
--        → 親が「スタート」 → しあい → おわったら 同じ メンバーで また ぼしゅう中に もどる
-- じょうたい: Empty → Recruiting → InMatch → Recruiting（だれも いなくなれば Empty）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local TwistConfig = require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Validate = require(Shared:WaitForChild("Validate"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))

local R = GameConfig.Rooms

local RoomService = {}
RoomService.__index = RoomService

export type Room = {
	Id: number,
	State: string,
	Members: { any },
	Ready: { [any]: boolean },
	Host: any?,
	Max: number,
	StageId: string,
	Bots: boolean,
	Kind: string, -- "vs" | "raid" | "farm"
	Team: boolean, -- 2対2（赤・青）
	Teams: { [any]: number }, -- 1 赤 ／ 2 青
	Giant: boolean?, -- 巨大戦（1対3）
	GiantN: { [any]: number }?, -- 巨大に なった 回数（"npc" も）
	Items: boolean?, -- 対戦中に アイテムが おちる
	Twist: boolean?, -- 今日のルール
	Hazards: boolean?, -- ステージの 仕掛けが うごく
	Diff: number, -- むずかしさ（レイド・スライム）
	Index: number, -- しゅるいの 中での 番号
}

-- deps: { net, startMatch = (room) -> boolean }
function RoomService.new(deps: any)
	local self = setmetatable({}, RoomService)
	self.net = deps.net
	self.startMatch = deps.startMatch
	self.rooms = {} :: { Room }
	self.byPlayer = {} :: { [any]: Room }
	-- 1〜4 対戦 ／ 5〜8 レイド ／ 9〜12 スライム・ラッシュ
	for i = 1, R.Total do
		local kind, index = GameConfig.roomKind(i)
		self.rooms[i] = { Id = i, State = "Empty", Members = {}, Ready = {}, Host = nil, Max = 4, StageId = "random", Bots = true, Kind = kind, Index = index, Diff = 1, Team = false, Teams = {} }
	end
	self.dirty = true
	return self
end

function RoomService:roomOf(plr: any): Room?
	return self.byPlayer[plr]
end

function RoomService:allReady(room: Room): boolean
	for _, m in room.Members do
		if m ~= room.Host and not room.Ready[m] then
			return false
		end
	end
	return true
end

-- スタートに ひつような 人数（NPC で うめるなら 1人でも OK）
function RoomService:minPlayers(room: Room): number
	if room.Kind ~= "vs" then
		return 1 -- レイド・スライムは 1人でも OK
	end
	return room.Bots and 1 or 2
end

-- その チームの 人数
function RoomService:_teamCount(room: Room, t: number): number
	local n = 0
	for _, m in room.Members do
		if room.Teams[m] == t then
			n += 1
		end
	end
	return n
end

-- NPC なしの 2対2 は 両方の チームに 人が いる こと
function RoomService:_teamsOk(room: Room): boolean
	return not room.Team or room.Bots or (self:_teamCount(room, 1) > 0 and self:_teamCount(room, 2) > 0)
end

-- チームを うつる（あいて いれば）
function RoomService:setTeam(plr: any, t: any): (boolean, string?)
	local room = self.byPlayer[plr]
	if not Validate.int(t, 1, 2) then
		return false, "BAD_INPUT"
	end
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if not room.Team or room.State ~= "Recruiting" or room.Teams[plr] == t then
		return false, "BAD_STATE"
	end
	if self:_teamCount(room, t) >= 2 then
		return false, "TEAM_FULL"
	end
	room.Teams[plr] = t
	self:_changed(room)
	return true
end

-- つぎに 巨大に なる 人（名まえは「へや」の 画面に 出す。0 = NPC）
function RoomService:_nextGiant(room: any): number
	local p = GiantConfig.pick(room.Members, room.GiantN, room.Bots)
	return p and p.UserId or 0
end

-- 試合が はじまる：巨大の 役を きめて 回数を かぞえる
function RoomService:takeGiant(room: any): any
	local p = GiantConfig.pick(room.Members, room.GiantN, room.Bots)
	local key = p or "npc"
	room.GiantN[key] = (room.GiantN[key] or 0) + 1
	return { plr = p }
end

function RoomService:info(room: Room)
	local st = StageConfig.get(room.StageId)
	local stageName = st and st.Name or "ランダム"
	if room.Kind == "raid" then
		stageName = RaidConfig.today(os.time()).Name
	elseif room.Kind == "farm" then
		stageName = FarmConfig.Name
	end
	local members = {}
	for _, m in room.Members do
		table.insert(members, { id = m.UserId, name = m.DisplayName or m.Name, ready = room.Ready[m] == true, host = m == room.Host, team = room.Team and room.Teams[m] or nil })
	end
	return {
		id = room.Id,
		state = room.State,
		count = #room.Members,
		max = room.Max,
		stageId = room.StageId,
		stageName = stageName,
		kind = room.Kind,
		index = room.Index,
		diff = room.Diff,
		bots = room.Bots,
		items = room.Items == true,
		hazards = room.Hazards == true,
		team = room.Team or nil,
		twist = room.Twist and TwistConfig.today(os.time()).Id or nil,
		giant = room.Giant or nil,
		giantNext = room.Giant and self:_nextGiant(room) or nil,
		hostId = room.Host and room.Host.UserId or nil,
		hostName = room.Host and (room.Host.DisplayName or room.Host.Name) or nil,
		allReady = self:allReady(room),
		canStart = room.State == "Recruiting" and self:allReady(room) and #room.Members >= self:minPlayers(room) and self:_teamsOk(room),
		members = members,
	}
end

function RoomService:list()
	local out = {}
	for _, r in self.rooms do
		table.insert(out, self:info(r))
	end
	return out
end

function RoomService:_changed(room: Room)
	self.dirty = true
	if self.net then
		self.net:fireList(room.Members, "MyRoom", self:info(room))
	end
end

function RoomService:flush()
	if self.dirty and self.net then
		self.dirty = false
		self.net:fireAll("Rooms", self:list())
	end
end

local function validStage(id: any): boolean
	return id == "random" or (typeof(id) == "string" and StageConfig.get(id) ~= nil and id ~= "lobby")
end

-- 親が あいている へやで ぼしゅうを はじめる
function RoomService:create(plr: any, roomId: any, stageId: any, max: any, bots: any, diff: any, team: any, items: any, giant: any, hazards: any, twist: any): (boolean, string?)
	if not Validate.int(roomId, 1, #self.rooms) or not validStage(stageId) or not Validate.int(max, 2, 4) or not Validate.boolean(bots) then
		return false, "BAD_INPUT"
	end
	local room = self.rooms[roomId]
	-- レイド・スライムは きまった ルール（4人まで。レイドは たりない なかまを NPC で）
	if room.Kind == "raid" then
		stageId, max, bots = "random", RaidConfig.Size, true
	elseif room.Kind == "farm" then
		stageId, max, bots = "random", FarmConfig.Size, false
	end
	if room.State ~= "Empty" then
		return false, "ROOM_TAKEN"
	end
	if self.byPlayer[plr] then
		local ok, err = self:leave(plr)
		if not ok then
			return false, err
		end
	end
	room.Members = { plr }
	room.Ready = {}
	room.Host = plr
	room.Max = max
	room.StageId = stageId
	room.Bots = bots
	room.Team = room.Kind == "vs" and team == true
	room.Teams = { [plr] = 1 }
	room.Giant = room.Kind == "vs" and giant == true and not room.Team -- 巨大戦（1対3）
	room.GiantN = setmetatable({}, { __mode = "k" }) -- 巨大に なった 回数
	room.Items = room.Kind == "vs" and items ~= false -- 対戦中に アイテムが おちる
	room.Hazards = room.Kind == "vs" and hazards ~= false -- ステージの 仕掛けが うごく
	room.Twist = room.Kind == "vs" and twist == true and not room.Team and not room.Giant -- 今日のルール
	if room.Twist then
		local id = TwistConfig.today(os.time()).Id
		room.Items, room.Hazards = room.Items or id == "item", room.Hazards or id == "trap"
	end
	if room.Team or room.Giant then
		room.Max = 4
	end
	room.Diff = room.Kind == "vs" and 1 or DiffConfig.id(diff)
	room.State = "Recruiting"
	self.byPlayer[plr] = room
	self:_changed(room)
	return true
end

function RoomService:join(plr: any, roomId: any): (boolean, string?)
	if not Validate.int(roomId, 1, #self.rooms) then
		return false, "BAD_INPUT"
	end
	local room = self.rooms[roomId]
	if room.State == "Empty" then
		return false, "NO_HOST"
	end
	if room.State == "InMatch" then
		return false, "IN_MATCH"
	end
	if self.byPlayer[plr] == room then
		return false, "ALREADY_IN_ROOM"
	end
	if #room.Members >= room.Max then
		return false, "ROOM_FULL"
	end
	if self.byPlayer[plr] then
		local ok, err = self:leave(plr)
		if not ok then
			return false, err
		end
	end
	room.Teams[plr] = self:_teamCount(room, 1) <= self:_teamCount(room, 2) and 1 or 2
	table.insert(room.Members, plr)
	self.byPlayer[plr] = room
	self:_changed(room)
	return true
end

function RoomService:setReady(plr: any, ready: any): (boolean, string?)
	if not Validate.boolean(ready) then
		return false, "BAD_INPUT"
	end
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if room.Host == plr or room.State ~= "Recruiting" then
		return false, "BAD_STATE"
	end
	room.Ready[plr] = ready or nil
	self:_changed(room)
	return true
end

-- force … ゲームから 出た ときは しあい中でも ぬける
function RoomService:leave(plr: any, force: boolean?): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if room.State == "InMatch" and not force then
		return false, "IN_MATCH"
	end
	local i = table.find(room.Members, plr)
	if i then
		table.remove(room.Members, i)
	end
	room.Ready[plr] = nil
	room.Teams[plr] = nil
	self.byPlayer[plr] = nil
	if room.Host == plr then
		room.Host = room.Members[1]
		if room.Host then
			room.Ready[room.Host] = nil
		end
	end
	if #room.Members == 0 and room.State ~= "InMatch" then
		room.State = "Empty"
		room.Host = nil
		room.Ready = {}
	end
	self:_changed(room)
	if self.net and not force then
		self.net:fire(plr, "MyRoom", nil)
	end
	return true
end

-- サーバーに いる 人を へやに よぶ（よばれた 人が「入る」を おすと 入る。かってには 入れない）
--  canInvite(相手) … いま よべるか（しあい中などは だめ）
function RoomService:invite(plr: any, target: any, now: number, canInvite: ((any) -> boolean)?): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if not target or target == plr then
		return false, "BAD_INPUT"
	end
	if room.State ~= "Recruiting" then
		return false, "BAD_STATE"
	end
	if #room.Members >= room.Max then
		return false, "ROOM_FULL"
	end
	if self.byPlayer[target] == room then
		return false, "ALREADY_IN_ROOM"
	end
	if canInvite and not canInvite(target) then
		return false, "TARGET_BUSY"
	end
	-- おなじ 人を 何ども よばない（その人から 見て 10秒に 1回）
	self.invited = self.invited or setmetatable({}, { __mode = "k" })
	local last = self.invited[target]
	if last and now - last < 10 then
		return false, "INVITE_WAIT"
	end
	self.invited[target] = now
	if self.net then
		local i = self:info(room)
		self.net:fire(target, "RoomInvited", { roomId = room.Id, kind = room.Kind, index = room.Index, stageName = i.stageName, count = i.count, max = i.max, fromId = plr.UserId, fromName = plr.DisplayName or plr.Name })
	end
	return true
end

-- 親が「スタート」
function RoomService:start(plr: any): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if room.Host ~= plr then
		return false, "NOT_HOST"
	end
	if room.State ~= "Recruiting" then
		return false, "BAD_STATE"
	end
	if #room.Members < self:minPlayers(room) or not self:_teamsOk(room) then
		return false, "NEED_PLAYERS"
	end
	if not self:allReady(room) then
		return false, "NOT_READY"
	end
	local ok, res = true, true
	if self.startMatch then
		ok, res = pcall(self.startMatch, room)
	end
	if not ok or not res then
		warn("[Room] start failed: " .. tostring(res))
		return false, "NO_ARENA"
	end
	room.State = "InMatch"
	room.Ready = {}
	self:_changed(room)
	return true
end

-- しあいが おわった
function RoomService:matchEnded(roomId: number)
	local room = self.rooms[roomId]
	if not room or room.State ~= "InMatch" then
		return
	end
	room.Ready = {}
	if #room.Members == 0 then
		room.State = "Empty"
		room.Host = nil
	else
		room.State = "Recruiting"
	end
	self:_changed(room)
end

return RoomService
