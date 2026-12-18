-- マイルーム：家具を買う・部屋の配置を保存する・壁紙／床／BGM・広げる。クライアントから来た配置は、持っている数・部屋の中・重なりをここで必ず確かめる
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local C = require(ReplicatedStorage:WaitForChild("Shared").Config.Home)

local M = {}
M.Show = require(script.Parent.RoomShow) -- オフラインでも見学できる写し
M.Mates = require(script.Parent.RoomMates) -- 同じ部屋にいる人どうしの同期
M.visitOff = {} :: { [Player]: any } -- オフラインの部屋を見学中（値＝写し）

local function home(d)
	if type(d.home) ~= "table" then
		d.home = C.default()
	end
	local h = d.home
	h.it = h.it or {}
	h.wi = h.wi or {}
	-- 持っている壁紙・床（キーは文字の番号。DataStore で数字のとびとびの表は保存できないので）
	h.ownW = h.ownW or { ["1"] = true }
	h.ownF = h.ownF or { ["1"] = true }
	h.lv = math.clamp(tonumber(h.lv) or 1, 1, #C.SIZES)
	if type(d.furn) ~= "table" then
		d.furn = {}
	end
	return h
end
M.home = home

local function num(v): number?
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then
		return nil
	end
	return v
end

local function snap(v: number, g: number): number
	return math.floor(v / g + 0.5) * g
end

local OPS = {}

function OPS.buy(d, k, n)
	local h = home(d)
	local c = C.ITEMS[k]
	n = math.floor(num(n) or 1)
	if not c or c.crane or n < 1 or n > 10 then
		return { err = "?" }
	end
	local have = d.furn[k] or 0
	if have + n > C.MAX_OWN then
		return { err = "これ以上は持てません（" .. C.MAX_OWN .. "個まで）" }
	end
	-- gem＝ダイヤで売る家具（プレミアム）。それ以外はコイン
	if c.gem then
		local g = c.gem * n
		if (d.gems or 0) < g then
			return { err = "ダイヤが足りません" }
		end
		d.gems -= g
	else
		local cost = c.price * n
		if d.coins < cost then
			return { err = "コインが足りません" }
		end
		d.coins -= cost
	end
	d.furn[k] = have + n
	local _ = h
	return { ok = true }
end

-- 配置をまるごと保存（{ it = {{k,x,y,f,on}...}, wi = {{k,x,y}...} }）
function OPS.save(d, lay)
	local h = home(d)
	if type(lay) ~= "table" or type(lay.it) ~= "table" or type(lay.wi) ~= "table" then
		return { err = "?" }
	end
	if #lay.it + #lay.wi > C.MAX_ITEMS then
		return { err = "部屋に置けるのは " .. C.MAX_ITEMS .. " 個までです" }
	end
	local S = C.SIZES[h.lv]
	local used = {}
	local it, wi = {}, {}
	for _, v in lay.it do
		if type(v) ~= "table" then
			return { err = "?" }
		end
		local k, x, y = v[1], num(v[2]), num(v[3])
		local c = C.ITEMS[k]
		if not c or c.wall or not x or not y then
			return { err = "?" }
		end
		used[k] = (used[k] or 0) + 1
		if used[k] > (d.furn[k] or 0) then
			return { err = "持っていない家具があります" }
		end
		-- マスにそろえる。ただし右・手前の壁ぎわ（部屋の端に合わせた位置）はそのまま（マスにそろえるとはみ出して保存できなかった）
		local ex, ey = S.w - c.fw, S.d - c.fd
		x = if math.abs(x - ex) < 0.01 then ex else math.clamp(snap(x, C.CELL), 0, math.max(0, ex))
		y = if math.abs(y - ey) < 0.01 then ey else math.clamp(snap(y, C.CELL), 0, math.max(0, ey))
		local e = { k, x, y, v[4] == true, v[5] ~= false }
		-- 画面のある家電：部屋の主が決めた画像・動画（"i<ID>"・"v<ID>"）
		if c.fx and c.fx.screen and type(v[6]) == "string" and string.match(v[6], "^[iv]%d+$") and #v[6] <= 21 then
			e[6] = v[6]
		end
		if not C.fits(e, it, S.w, S.d) then
			return { err = "置けない場所の家具があります" }
		end
		table.insert(it, e)
	end
	for _, v in lay.wi do
		if type(v) ~= "table" then
			return { err = "?" }
		end
		local k, x, y = v[1], num(v[2]), num(v[3])
		local c = C.ITEMS[k]
		if not c or not c.wall or not x or not y then
			return { err = "?" }
		end
		used[k] = (used[k] or 0) + 1
		if used[k] > (d.furn[k] or 0) then
			return { err = "持っていない家具があります" }
		end
		local sx, sy = C.wsnap(k, x, y, S.w)
		local e = { k, sx, sy }
		if not C.wfits(e, wi, S.w) then
			return { err = "置けない場所の家具があります" }
		end
		table.insert(wi, e)
	end
	-- 床の家具は奥から順（表示の重なり順）
	table.sort(it, function(a, b)
		return a[3] < b[3]
	end)
	h.it, h.wi = it, wi
	return { ok = true }
end

-- 壁紙・床：持っていなければ買う（コイン）。持っていれば変える
function OPS.style(d, kind, i)
	local h = home(d)
	i = math.floor(num(i) or 0)
	local list = if kind == "wall" then C.WALLS elseif kind == "floor" then C.FLOORS else nil
	if not list or not list[i] then
		return { err = "?" }
	end
	local own = if kind == "wall" then h.ownW else h.ownF
	if not own[tostring(i)] and list[i].price > 0 then
		if d.coins < list[i].price then
			return { err = "コインが足りません" }
		end
		d.coins -= list[i].price
		own[tostring(i)] = true
	end
	h[kind] = i
	return { ok = true }
end

function OPS.bgm(d, k)
	local h = home(d)
	for _, b in C.BGMS do
		if b.k == k then
			h.bgm = k
			return { ok = true }
		end
	end
	return { err = "?" }
end

-- 部屋の中でペット（モンスター）を出す・出さない（自分だけの見た目の設定）
function OPS.pet(d, on)
	home(d).nopet = if on == false then true else nil
	return { ok = true }
end

-- 部屋を広げる（1段ずつ）。家具は今の場所のまま（広がるだけなので、はみ出さない）
function OPS.expand(d)
	local h = home(d)
	local nx = C.SIZES[h.lv + 1]
	if not nx then
		return { err = "いちばん広い部屋です" }
	end
	if d.coins < nx.cost then
		return { err = "コインが足りません" }
	end
	d.coins -= nx.cost
	-- 左右に同じだけ広げる（家具も同じだけ右へずらす）。手前にも広がるので、ドアの前に家具がかかることはない
	local dx = (nx.w - C.SIZES[h.lv].w) / 2
	for _, v in h.it do
		v[2] += dx
	end
	for _, v in h.wi do
		v[2] += dx
	end
	h.lv += 1
	return { ok = true }
end

-- ラウンジの自販機：1日1本（日本の日付）。コインがもらえる
local Lounge = require(ReplicatedStorage.Shared.Config.Lounge)
function OPS.vend(d)
	local day = os.date("!%Y-%m-%d", os.time() + 9 * 3600)
	if d.vendDay == day then
		return { err = "今日はもう買いました（また明日）" }
	end
	local tot = 0
	for _, v in Lounge.DRINKS do
		tot += v.w
	end
	local r = math.random() * tot
	local pick = Lounge.DRINKS[1]
	for _, v in Lounge.DRINKS do
		r -= v.w
		if r <= 0 then
			pick = v
			break
		end
	end
	d.vendDay = day
	d.coins += pick.coins
	return { ok = true, id = pick.id, n = pick.n, coins = pick.coins }
end

-- クレーンゲーム：1回 CRANE_COST コイン。k＝アームの下にあった景品（なければはずれ）。取れるかはここで決める
function OPS.crane(d, k)
	home(d)
	if d.coins < Lounge.CRANE_COST then
		return { err = "コインが足りません" }
	end
	d.coins -= Lounge.CRANE_COST
	local pz = nil
	for _, v in Lounge.PRIZES do
		if v.k == k then
			pz = v
		end
	end
	if not pz or math.random() >= pz.p then
		return { ok = true, win = false }
	end
	local have = d.furn[k] or 0
	if have >= C.MAX_OWN then
		-- もう持てない：コインで返す
		d.coins += Lounge.CRANE_COST * 2
		return { ok = true, win = true, k = k, full = true }
	end
	d.furn[k] = have + 1
	return { ok = true, win = true, k = k }
end

function M.act(d, op, a, b)
	local f = OPS[op]
	if not f then
		return { err = "?" }
	end
	local ok, res = pcall(f, d, a, b)
	if not ok then
		warn("[MTR] home " .. tostring(op) .. " で失敗：", res)
		return { err = "うまくいきませんでした" }
	end
	return res
end

return M
