--!strict
-- 部屋（ルーム）管理。ロビーに RoomCount 個の「ゲート」があり、それぞれ 1 つのアリーナを持つ。
-- 流れ：空きゲートの前で親（ホスト）がステージと人数を決めて募集 → 子が入って「じゅんびOK」
--       → 全員OKで親が「スタート」 → 短いカウントダウン → 試合 → 結果 → 募集にもどる（同じメンバー）
-- 状態: Empty → Recruiting → Countdown → InMatch → Results → Recruiting（だれもいなくなれば Empty）
-- 将来 MemoryStore + ReservedServer 方式に替えるときは「backend」を差し替える。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Validate = require(Shared:WaitForChild("Validate"))

local RoomService = {}
RoomService.__index = RoomService

export type Room = {
	Id: number,
	StageIndex: number,
	StageId: string,
	State: string,
	Members: { any },
	Ready: { [any]: boolean },
	Host: any?,
	Max: number,
	StateEnds: number,
	MatchId: string?,
}

-- deps: { net, clock = () -> number, backend = { startMatch(room), midJoin(room, plr) -> (bool, err?), leaveMatch(room, plr) } }
function RoomService.new(deps: any)
	local self = setmetatable({}, RoomService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.backend = deps.backend
	self.rooms = {} :: { Room }
	self.byPlayer = {} :: { [any]: Room }
	for i = 1, GameConfig.RoomCount do
		self.rooms[i] = {
			Id = i,
			StageIndex = 1,
			StageId = StageConfig.List[1].StageId,
			State = "Empty",
			Members = {},
			Ready = {},
			Host = nil,
			Max = GameConfig.MaxPlayers,
			StateEnds = 0,
			MatchId = nil,
			Mode = GameConfig.DefaultMode,
		}
	end
	self._dirty = true
	return self
end

function RoomService:roomOf(plr: any): Room?
	return self.byPlayer[plr]
end

function RoomService:get(id: number): Room?
	return self.rooms[id]
end

-- 親以外の全員が「じゅんびOK」か
function RoomService:allReady(room: Room): boolean
	for _, m in room.Members do
		if m ~= room.Host and not room.Ready[m] then
			return false
		end
	end
	return true
end

function RoomService:info(room: Room)
	local st = StageConfig.ById[room.StageId]
	local members = {}
	for _, m in room.Members do
		table.insert(members, {
			UserId = m.UserId,
			Name = m.DisplayName or m.Name,
			Ready = room.Ready[m] == true,
			Host = m == room.Host,
		})
	end
	return {
		Id = room.Id,
		StageId = room.StageId,
		StageName = st and st.Name or room.StageId,
		State = room.State,
		Count = #room.Members,
		Max = room.Max,
		Mode = room.Mode,
		TimeLeft = math.max(0, math.ceil(room.StateEnds - self.clock())),
		HostUserId = room.Host and room.Host.UserId or nil,
		HostName = room.Host and (room.Host.DisplayName or room.Host.Name) or nil,
		AllReady = self:allReady(room),
		Members = members,
	}
end

function RoomService:list()
	local out = {}
	for _, r in self.rooms do
		table.insert(out, self:info(r))
	end
	return out
end

function RoomService:_changed(room: Room?)
	self._dirty = true
	if room and self.net then
		self.net:fireList(room.Members, "MyRoom", self:info(room))
	end
end

-- 送信（tick から呼ぶ。変更があったときだけ全員へ一覧を送る）
function RoomService:flush()
	if self._dirty and self.net then
		self._dirty = false
		self.net:fireAll("RoomsChanged", self:list())
	end
end

function RoomService:_setState(room: Room, state: string, duration: number?)
	room.State = state
	room.StateEnds = self.clock() + (duration or 0)
	self:_changed(room)
end

-- いまの部屋を抜けられるか（試合中は不可）してから抜ける
function RoomService:_leaveCurrent(plr: any, target: Room?): (boolean, string?)
	local cur = self.byPlayer[plr]
	if cur == nil then
		return true
	end
	if cur == target then
		return false, "ALREADY_IN_ROOM"
	end
	if cur.State == "InMatch" then
		return false, "IN_MATCH"
	end
	self:leave(plr)
	return true
end

-- 親が空きゲートで募集を始める
function RoomService:create(plr: any, roomId: any, stageIndex: any, maxPlayers: any, mode: any): (boolean, string?)
	if mode == nil then
		mode = GameConfig.DefaultMode
	end
	if typeof(mode) ~= "string" or not GameConfig.Modes[mode] then
		return false, "BAD_INPUT"
	end
	if not Validate.int(roomId, 1, #self.rooms) then
		return false, "BAD_ROOM"
	end
	if not Validate.int(stageIndex, 1, #StageConfig.List) then
		return false, "BAD_INPUT"
	end
	if not Validate.int(maxPlayers, GameConfig.MinPlayers, GameConfig.MaxPlayers) then
		return false, "BAD_INPUT"
	end
	local room = self.rooms[roomId]
	if room.State ~= "Empty" or #room.Members > 0 then
		return false, "ROOM_TAKEN"
	end
	local ok, err = self:_leaveCurrent(plr, room)
	if not ok then
		return false, err
	end
	room.StageIndex = stageIndex
	room.StageId = StageConfig.List[stageIndex].StageId
	room.Max = maxPlayers
	room.Mode = mode
	room.Members = { plr }
	room.Ready = {}
	room.Host = plr
	room.MatchId = nil
	self.byPlayer[plr] = room
	self:_setState(room, "Recruiting")
	return true
end

-- 子が募集中の部屋に入る（試合中なら途中参加）
function RoomService:join(plr: any, roomId: any): (boolean, string?)
	if not Validate.int(roomId, 1, #self.rooms) then
		return false, "BAD_ROOM"
	end
	local room = self.rooms[roomId]
	if room.State == "Empty" then
		return false, "NO_HOST"
	end
	if self.byPlayer[plr] == room then
		return false, "ALREADY_IN_ROOM"
	end
	if #room.Members >= room.Max then
		return false, "ROOM_FULL"
	end
	if room.State == "InMatch" then
		-- 途中参加は残り時間が十分あるときだけ
		if self.byPlayer[plr] and self.byPlayer[plr].State == "InMatch" then
			return false, "IN_MATCH"
		end
		local okM, errM = true, nil
		if self.backend and self.backend.midJoin then
			okM, errM = self.backend.midJoin(room, plr)
		end
		if not okM then
			return false, errM or "MATCH_ENDING"
		end
	end
	local ok, err = self:_leaveCurrent(plr, room)
	if not ok then
		return false, err
	end
	table.insert(room.Members, plr)
	room.Ready[plr] = nil
	self.byPlayer[plr] = room
	-- 新しい子はまだ準備していないので、カウントダウン中なら止める
	if room.State == "Countdown" then
		room.State = "Recruiting"
	end
	self:_changed(room)
	return true
end

-- 子の「じゅんびOK」切り替え
function RoomService:setReady(plr: any, ready: any): (boolean, string?)
	if not Validate.boolean(ready) then
		return false, "BAD_INPUT"
	end
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if room.Host == plr then
		return false, "HOST_NO_READY"
	end
	if room.State ~= "Recruiting" and room.State ~= "Countdown" and room.State ~= "Results" then
		return false, "BAD_STATE"
	end
	room.Ready[plr] = ready or nil
	if not ready and room.State == "Countdown" then
		room.State = "Recruiting"
	end
	self:_changed(room)
	return true
end

function RoomService:leave(plr: any): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	local i = table.find(room.Members, plr)
	if i then
		table.remove(room.Members, i)
	end
	room.Ready[plr] = nil
	self.byPlayer[plr] = nil
	if room.Host == plr then
		-- 親が抜けたら次の人が親に
		room.Host = room.Members[1]
		if room.Host then
			room.Ready[room.Host] = nil
		end
	end
	if room.State == "InMatch" and self.backend and self.backend.leaveMatch then
		self.backend.leaveMatch(room, plr)
	end
	if #room.Members == 0 and room.State ~= "InMatch" then
		room.Host = nil
		room.Ready = {}
		self:_setState(room, "Empty")
	elseif room.State == "Countdown" and #room.Members < GameConfig.StartMinPlayers then
		room.State = "Recruiting"
	end
	self:_changed(room)
	if self.net then
		self.net:fire(plr, "MyRoom", nil)
	end
	return true
end

-- 親が「スタート」（2人以上・全員じゅんびOK）
function RoomService:startNow(plr: any): (boolean, string?)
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
	if #room.Members < GameConfig.StartMinPlayers then
		return false, "NEED_PLAYERS"
	end
	if not self:allReady(room) then
		return false, "NOT_READY"
	end
	self:_setState(room, "Countdown", GameConfig.HostStartCountdown)
	return true
end

-- MatchService から：試合終了 → 結果表示
function RoomService:matchEnded(room: Room)
	room.MatchId = nil
	room.Ready = {}
	self:_setState(room, "Results", GameConfig.ResultsTime)
end

function RoomService:tick()
	local now = self.clock()
	for _, room in self.rooms do
		local n = #room.Members
		if room.State == "Countdown" then
			if n < GameConfig.StartMinPlayers or not self:allReady(room) then
				self:_setState(room, "Recruiting")
			elseif now >= room.StateEnds then
				room.State = "InMatch"
				room.StateEnds = now + GameConfig.MatchTime
				room.Ready = {}
				local ok, err = true, nil
				if self.backend and self.backend.startMatch then
					ok, err = pcall(self.backend.startMatch, room)
				end
				if not ok then
					-- はじめられなかった：へやを もとに もどす（止まったままに しない）
					warn("[Room] startMatch failed: " .. tostring(err))
					room.MatchId = nil
					self:_setState(room, "Recruiting")
				else
					self:_changed(room)
				end
			end
		elseif room.State == "Results" then
			if n == 0 then
				room.Host = nil
				self:_setState(room, "Empty")
			elseif now >= room.StateEnds then
				self:_setState(room, "Recruiting")
			end
		elseif room.State == "Recruiting" and n == 0 then
			room.Host = nil
			self:_setState(room, "Empty")
		end
	end
	self:flush()
end

return RoomService
