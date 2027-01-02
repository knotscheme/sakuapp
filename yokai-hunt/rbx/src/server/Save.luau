--!strict
-- 人ごとの記録（出会った妖怪、祓った数、素材、刀と守り）。サーバーを移っても消えないように、足し合わせる形で書く
local Http = game:GetService("HttpService")
local Yokai, Forge = require(game:GetService("ReplicatedStorage").Shared.Yokai), require(game:GetService("ReplicatedStorage").Shared.Forge)
local Words = require(game:GetService("ReplicatedStorage").Shared.Words)
local Letters = require(game:GetService("ReplicatedStorage").Shared.Letters)
local Outfit = require(game:GetService("ReplicatedStorage").Shared.Outfit)
local Stage = require(game:GetService("ReplicatedStorage").Shared.Stage)
local Market = game:GetService("MarketplaceService")
local Raid = require(game:GetService("ReplicatedStorage").Shared.Raid)
local Codes = require(script.Parent.Codes)
local Girl = require(game:GetService("ReplicatedStorage").Shared.Girl)
local Shiai = require(game:GetService("ReplicatedStorage").Shared.Shiai) :: any
local Ido, Otomo = require(game:GetService("ReplicatedStorage").Shared.Ido), require(game:GetService("ReplicatedStorage").Shared.Otomo) :: any
local Chart = require(game:GetService("ReplicatedStorage").Shared.Chart)
local Zeni, Ban, Yokai = require(game:GetService("ReplicatedStorage").Shared.Zeni) :: any, require(game:GetService("ReplicatedStorage").Shared.Ban) :: any, require(game:GetService("ReplicatedStorage").Shared.Yokai) :: any
local Najimi = require(game:GetService("ReplicatedStorage").Shared.Najimi) :: any
local Irai = require(game:GetService("ReplicatedStorage").Shared.Irai) :: any
local C, Dan = require(game:GetService("ReplicatedStorage").Shared.Config) :: any, require(game:GetService("ReplicatedStorage").Shared.Dan) :: any
local Maga = require(game:GetService("ReplicatedStorage").Shared.Maga) :: any
local Omen = require(game:GetService("ReplicatedStorage").Shared.Omen) :: any
local Tou = require(game:GetService("ReplicatedStorage").Shared.Tou) :: any
local Save = {}
-- d: いまの記録、n: まだ書いていない分。ok: 前の記録を読み終えたか（読めない間は、打たせない）
type Data = { seen: { [string]: boolean }, kills: { [string]: number }, mat: { [string]: number }, gear: { [string]: number }, charm: { [string]: boolean }, use: { [string]: string }, code: { [string]: boolean }, won: { [string]: boolean }, map: { [string]: string }, read: { [string]: boolean }, tou: { [string]: number } }
local fresh: (any) -> ()
local board: (any) -> string
local function blank(): Data return { seen = {}, kills = {}, mat = {}, gear = {}, charm = {}, use = {}, won = {}, read = {}, code = {}, map = {}, tou = {} } end
local books: { [Player]: { d: Data, n: Data, busy: boolean, ok: boolean, admin: boolean?, pass: { [string]: boolean }?, met: { [string]: boolean }? } } = {}
-- b を a に足し合わせる。数は足し、鍛えた段は高い方、身に付けた物は新しい方
local function merge(a: any, b: any)
	for _, k in { "seen", "charm", "won", "read", "code" } do a[k] = a[k] or {}; for i in b[k] or {} do a[k][i] = true end end
	for _, k in { "kills", "mat" } do a[k] = a[k] or {}; for i, v in b[k] or {} do a[k][i] = (a[k][i] or 0) + v end end
	a.gear = a.gear or {}; for i, v in b.gear or {} do a.gear[i] = math.max(a.gear[i] or 0, v) end
	a.tou = a.tou or {}; for i, v in b.tou or {} do a.tou[i] = math.max(a.tou[i] or 0, v) end -- 塔：いちばん上の階と、自分の手の記録
	a.use = a.use or {}; for i, v in b.use or {} do a.use[i] = v end
	a.map = a.map or {}; for i, v in b.map or {} do a.map[i] = Chart.join(a.map[i] or "", v) end
end
local function empty(n: any): boolean for _, t in n do if next(t) ~= nil then return false end end return true end
local store: any = nil
pcall(function() store = game:GetService("DataStoreService"):GetDataStore("Magagari1") end)
-- 着せ替え：ゲームパスで持つ。その人物を持っていない人には売らず、着せもしない
function Save.char(_p: Player, char: string): boolean return char == "nanashi" or char == "yoko" end -- 名無しは初めから。陽子は、衣の方の「章を終えたか」で決まる
local function ready(p: Player, id: string): boolean local o = Outfit.of[id]; return o ~= nil and (o.after == nil or Save.own(p, o.after)) end -- いま求められるか
function Save.own(p: Player, id: string): boolean
	local b, o = books[p], Outfit.of[id]
	if b and o and o.dev then return b.admin == true or b.d.code.dev == true end -- 管理者と、開発者のコードを使った人だけ
	if o and o.after and not Save.own(p, o.after) then return false end -- 先の衣がまだの人は、買っていても着られない（終えた時に着られる）
	return b ~= nil and o ~= nil and Save.char(p, o.char) and (b.admin == true or b.d.code.outfits == true or b.d.code["raid_" .. id] == true or b.d.code["maga_" .. id] == true or o.clear ~= nil and b.d.won[Stage.ids[o.clear]] == true or b.pass ~= nil and b.pass[id] == true)
end
-- 着せ替えに付いてくる刀は、その衣を持つ人だけが差せる
local function may(p: Player, id: string): boolean local s = Forge.swords[id]; return s ~= nil and (s.outfit == nil or not (Outfit.of :: any)[s.outfit].dev and Save.own(p, s.outfit)) end -- 開発者の道具は、その姿の時だけ
local function passes(p: Player): { [string]: boolean }
	local t = {}
	for id, o in Outfit.of do
		for i = 1, o.pass > 0 and 4 or 0 do -- 繋がりにくい時は、少し待って聞き直す
			local ok, has = pcall(function() return Market:UserOwnsGamePassAsync(p.UserId, o.pass) end)
			if ok then t[id] = has == true; break end
			task.wait(i * 2)
		end
	end
	return t
end
-- 依頼板。use.irai = 日:章:朝の数×3（kills からの引き算で進み具合を出すので、サーバーを移っても合う）、use.iraigot = 日:受け取った番号
local function today(d: any): (number, number, { number })
	local a, c, x, y, z = string.match(d.use.irai or "", "^(%d+):(%d+):(%d+):(%d+):(%d+)$")
	return tonumber(a) or 0, tonumber(c) or 0, { tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0 }
end
local function taken(d: any, day: number): string local a, g = string.match(d.use.iraigot or "", "^(%d+):(%d*)$"); return tonumber(a) == day and g or "" end
function board(d: any): string
	local day, ch, base = today(d)
	if day == 0 then return "" end
	local n = {}
	for i, q in Irai.list(day, ch) do n[i] = math.max(0, (d.kills[q.k] or 0) - base[i]) end
	return day .. "|" .. ch .. "|" .. table.concat(n, ",") .. "|" .. taken(d, day)
end
local function show(p: Player)
	local b = books[p]
	if not b then return end
	local d = b.d
	local l, c = {}, {}
	for _, k in Yokai.order do if d.seen[k] then table.insert(l, k) end end
	for _, k in Forge.charmOrder do if d.charm[k] then table.insert(c, k) end end
	local gear = { mumei = 0 }
	for k, v in d.gear do if may(p, k) then gear[k] = v end end
	for _, k in Forge.swordOrder do if Forge.swords[k].outfit and may(p, k) then gear[k] = gear[k] or 0 end end
	local blade = d.use.blade and gear[d.use.blade] and d.use.blade or "mumei"
	local skin = d.use.skin and Outfit.of[d.use.skin] and Save.own(p, d.use.skin) and d.use.skin or ""
	if Stage.isYoko(Stage.n) and (not Outfit.of[skin] or Outfit.of[skin].char ~= "yoko") then skin = "yoko" end -- 陽子編は、陽子で遊ぶ（控えは変えない）
	if skin ~= "" and Outfit.of[skin].blade then blade = Outfit.of[skin].blade end -- 開発者は、いつもパソコン
	p:SetAttribute("Seen", table.concat(l, ","))
	local kl = {}
	for k, v in d.kills do if string.sub(k, 1, 1) ~= "#" and string.sub(k, 1, 1) ~= "@" then kl[k] = v end end
	p:SetAttribute("Kills", Http:JSONEncode(kl))
	p:SetAttribute("Irai", board(d)) -- 今日の依頼と、進み具合
	local mat = table.clone(d.mat)
	mat.maga = Maga.on and Maga.have(d) or nil
	p:SetAttribute("Mat", Http:JSONEncode(mat))
	p:SetAttribute("Gear", Http:JSONEncode(gear))
	p:SetAttribute("Charms", table.concat(c, ","))
	p:SetAttribute("BladeLv", gear[blade] or 0)
	p:SetAttribute("Charm", d.use.charm and d.charm[d.use.charm] and d.use.charm or "")
	local na, ya, own = {}, {}, {} -- 馴染み・宿した力・今日の刀
	for k in gear do
		table.insert(own, k)
		local v = math.min(d.kills["@" .. k] or 0, Najimi.full)
		if v > 0 then na[k] = v end
		local y = table.concat(Najimi.read(d.use["yado_" .. k]), ",")
		if y ~= "" then ya[k] = y end
	end
	p:SetAttribute("Naji", Http:JSONEncode(na)); p:SetAttribute("Yados", Http:JSONEncode(ya))
	p:SetAttribute("Yado", ya[blade] or "")
	p:SetAttribute("Kyo", table.concat(Najimi.pick(Ido.day(os.time()), p.UserId, own), ","))
	p:SetAttribute("Shop", string.match(d.use.shop or "", "^" .. Ido.day(os.time()) .. ":(.*)$") or "") -- 今日、店で買った数
	p:SetAttribute("Suji", d.use.suji and d.code["suji_" .. d.use.suji] and d.use.suji or "") -- 太刀筋の色
	p:SetAttribute("Dan", C.dan and Dan.read(d.use.dan, os.time()) or 0) -- 今月の段位の点
	p:SetAttribute("Kurai", Ban.word(d.use.kurai, Ido.day(os.time()), Yokai.list)) -- 番付の称号
	local dl = {}
	for _, q in Zeni.color do if d.code["suji_" .. q.id] then table.insert(dl, q.id) end end
	p:SetAttribute("Sujis", table.concat(dl, ","))
	p:SetAttribute("Blade", blade)
	local o = {}
	for _, k in Outfit.order do if Save.own(p, k) then table.insert(o, k) end end
	p:SetAttribute("Skins", table.concat(o, ","))
	p:SetAttribute("Skin", skin)
	if Omen.on then -- お面屋：持っている品と、二人がそれぞれ着けている物
		local kl = {}
		for _, q in Omen.list do if d.code["kz_" .. q.id] then table.insert(kl, q.id) end end
		p:SetAttribute("Kzs", table.concat(kl, ","))
		for k, a in { kzn = "KzN", kzy = "KzY" } do p:SetAttribute(a, d.use[k] and d.code["kz_" .. d.use[k]] and d.use[k] or "") end
	end
	if Tou.on then -- 百灯の塔：越えた階、自分の手で越えた階、設定
		p:SetAttribute("TouTop", d.tou.top or 0); p:SetAttribute("TouTe", d.tou.te or 0)
		p:SetAttribute("TouSet", d.use.tou or "")
	end
	local w = {}
	for k in d.won do table.insert(w, k) end
	p:SetAttribute("Cleared", table.concat(w, ","))
	p:SetAttribute("Gift", d.code.gift_yuibi == true)
	local wl = {}
	for _, q in Ido.list do if d.code["ido_" .. q.id] then table.insert(wl, q.id) end end
	p:SetAttribute("Ido", table.concat(wl, ",")) -- 井戸から上がった、思い出の品
	p:SetAttribute("IdoDay", tonumber(d.use.ido) or 0) -- 最後に汲んだ日
	local tm, gv = {}, {}
	for _, k in Otomo.order do if d.code["tomo_" .. k] then table.insert(tm, k) end end
	for _, q in Ido.list do if d.code["gave_" .. q.id] then table.insert(gv, q.id) end end
	p:SetAttribute("Tomos", table.concat(tm, ",")) -- 仲間になったお供
	local tr = {}
	for _, k in Otomo.order do for i = Otomo.steps, 1, -1 do if d.code["ato_" .. k .. i] then table.insert(tr, k .. ":" .. i); break end end end
	p:SetAttribute("Ato", table.concat(tr, ",")) -- 足あとを、どこまでたどったか
	p:SetAttribute("Tomo", d.use.tomo and d.code["tomo_" .. d.use.tomo] and d.use.tomo or "") -- いま連れている一匹
	p:SetAttribute("Gave", table.concat(gv, ",")) -- お供に渡した、思い出の品
	local r = {}
	for _, k in Letters.order do if d.read[k] then table.insert(r, k) end end
	p:SetAttribute("Read", table.concat(r, ","))
	p:SetAttribute("Admin", b.admin == true)
	p:SetAttribute("Say", Http:JSONEncode({ d.use.s1 or "#5", d.use.s2 or "#6", d.use.s3 or "#7", d.use.s4 or "#8" })) -- 合いの手。#番号 は御札
	p:SetAttribute("Cam", tonumber(d.use.cam) or 3)
	p:SetAttribute("Vol", tonumber(d.use.vol) or 5)
	p:SetAttribute("Shot", d.use.shot == "1")
	p:SetAttribute("Start", tonumber(d.use.start) or 0) -- 1: 始まりの映像を見た 2: 稽古も済んだ
	p:SetAttribute("Loaded", b.ok)
end
-- 管理者（このゲームの作成者）：図鑑・刀・守り・素材を、はじめから全部。書き残す記録（n）には混ぜない
function Save.admin(p: Player): boolean return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId end
local function unlock(b: any)
	b.admin, b.met = true, table.clone(b.d.seen) -- met: 本当に出会った物。登場の映像は、初めての時にちゃんと流れる
	for _, k in Yokai.order do b.d.seen[k] = true end
	for _, k in Forge.swordOrder do b.d.gear[k] = b.d.gear[k] or 0 end
	for _, k in Forge.charmOrder do b.d.charm[k] = true end
	for _, k in Forge.itemOrder do b.d.mat[k] = 999 end
	b.d.mat.zeni = 99999
end
function Save.load(p: Player)
	if books[p] then return end
	local b = { d = blank(), n = blank(), busy = false, ok = false }
	books[p] = b
	show(p)
	task.spawn(function()
		local i = 0
		while books[p] == b do
			i += 1
			local ok, d = pcall(function() return store:GetAsync("u" .. p.UserId) end)
			if ok then
				if typeof(d) == "table" then local mine = b.d; b.d = blank(); merge(b.d, d); merge(b.d, mine) end
				if Save.admin(p) then unlock(b) end
				b.ok = true
				fresh(b)
				break
			end
			task.wait(math.min(30, 2 * i))
		end
		show(p)
		local has = passes(p)
		if books[p] == b then for id, v in b.pass or {} do has[id] = has[id] or v end; b.pass = has; show(p) end
	end)
end
-- まだ書いていない分だけを、いまの記録に足す
function Save.flush(p: Player)
	local b = books[p]
	if not b or b.busy or empty(b.n) then return end
	b.busy = true
	local n = b.n
	b.n = blank()
	local ok = pcall(function()
		store:UpdateAsync("u" .. p.UserId, function(d)
			d = typeof(d) == "table" and d or {}
			d.v = 2
			merge(d, n)
			return d
		end)
	end)
	if not ok then local late = b.n; b.n = n; merge(b.n, late) end -- 次の機会にもう一度
	b.busy = false
end
local function add(p: Player, n: any)
	local b = books[p]
	if not b then return end
	merge(b.d, n); merge(b.n, n)
	show(p)
end
function Save.seen(p: Player, kind: string): boolean local b = books[p]; return b ~= nil and (b.met or b.d.seen)[kind] == true end
function Save.see(p: Player, kind: string)
	if Save.seen(p, kind) then return end
	if books[p] and books[p].met then books[p].met[kind] = true end
	add(p, { seen = { [kind] = true } })
	task.spawn(Save.flush, p)
end
-- 章を終えた・里で伝えた事
function Save.win(p: Player, id: string)
	if books[p] and books[p].d.won[id] then return end
	add(p, { won = { [id] = true } })
	task.spawn(Save.flush, p)
end
function Save.maga(p: Player): number local b = books[p]; return b and Maga.on and Maga.have(b.d) or 0 end
function Save.won(p: Player, id: string): boolean local b = books[p]; return b ~= nil and b.d.won[id] == true end
-- 拾って読んだ紙
function Save.read(p: Player, id: string)
	local b = books[p]
	if b and Letters.list[id] and not b.d.read[id] then add(p, { read = { [id] = true } }) end
end
-- 地図：その章で、自分が歩いた所。書き込みは、ほかの記録と一緒に（90 秒ごとと、出る時）
function Save.walk(p: Player, id: string, n: number, x: number, y: number)
	local b = books[p]
	if not b then return end
	local was = b.d.map[id] or ""
	local s = Chart.mark(n, was, x, y)
	if s ~= was then merge(b.d, { map = { [id] = s } }); merge(b.n, { map = { [id] = s } }) end
	if p:GetAttribute("Chart") ~= s then p:SetAttribute("Chart", s) end
end
-- 日が替わっていたら、三枚を貼り替える。いまの数を、朝の数として控える
function fresh(b: any)
	local day = Ido.day(os.time())
	if not b.ok or today(b.d) >= day then return end
	local ch, n = 0, {}
	while Stage.ids[ch + 1] and b.d.won[Stage.ids[ch + 1]] do ch += 1 end
	for i, q in Irai.list(day, ch) do n[i] = b.d.kills[q.k] or 0 end
	local u = { use = { irai = day .. ":" .. ch .. ":" .. table.concat(n, ":") } }
	merge(b.d, u); merge(b.n, u)
end
function Save.board(p: Player) local b = books[p]; if b then fresh(b); show(p) end end
-- 祓った数・技の数を足す。今日の頼みが進んだ時は、何枚目かと、その数を返す
function Save.kill(p: Player, kind: string): (number?, number?)
	local b = books[p]
	if not b then return end
	fresh(b)
	local day, ch, base = today(b.d)
	local at, v
	if day > 0 then
		for i, q in Irai.list(day, ch) do
			local n = (b.d.kills[kind] or 0) + 1 - base[i]
			if q.k == kind and n <= q.n then at, v = i, n end
		end
	end
	if not at and string.sub(kind, 1, 1) == "#" then return end -- 技の数は、頼まれている時だけ書く
	add(p, { kills = { [kind] = 1 } })
	return at, v
end
-- 礼を受け取る。i: 1〜3 と、4 は三つ納めた礼
function Save.claim(p: Player, i: number): { [string]: number }?
	local b = books[p]
	if not b or not b.ok then return nil end
	fresh(b)
	local r = Irai.read(board(b.d), os.time())
	if not r then return nil end
	local o = r.list[i]
	if not (o and o.done and not o.got or i == 4 and r.all and not r.bonus) then return nil end
	local day = today(b.d)
	local list = i == 4 and Irai.bonus or Irai.gift(o.q)
	add(p, { mat = list, use = { iraigot = day .. ":" .. taken(b.d, day) .. i } })
	task.spawn(Save.flush, p)
	return list
end
-- 差している刀が馴染む。満ちた時だけ、その刀の名を返す
function Save.tame(p: Player, big: boolean): string?
	local b, k = books[p], p:GetAttribute("Blade") or ""
	if not b or not Najimi.soul[k] then return nil end
	local was = b.d.kills["@" .. k] or 0
	if was >= Najimi.full then return nil end
	local n = math.min(big and Najimi.big or Najimi.small, Najimi.full - was)
	add(p, { kills = { ["@" .. k] = n } })
	return was + n >= Najimi.full and k or nil
end
-- 馴染み切った刀の力 soul を、刀 id に宿す。宿していれば外す。二つまで。元の刀は無くならない
function Save.yado(p: Player, id: string, soul: string): boolean
	local b = books[p]
	if not b or not b.ok or not Najimi.soul[soul] or not Najimi.soul[id] or id == soul or not (id == "mumei" or may(p, id) and (b.d.gear[id] or Forge.swords[id].outfit)) then return false end
	local l = Najimi.read(b.d.use["yado_" .. id])
	local i = table.find(l, soul)
	if i then table.remove(l, i)
	elseif #l >= Najimi.slots or not b.admin and (b.d.kills["@" .. soul] or 0) < Najimi.full then return false
	else table.insert(l, soul) end
	add(p, { use = { ["yado_" .. id] = table.concat(l, ",") } })
	task.spawn(Save.flush, p)
	return true
end
-- 今日の刀を差しているか（日が替わっていれば、選び直す）
function Save.lucky(p: Player): boolean
	if not books[p] then return false end
	local own = {}
	for k in Http:JSONDecode(p:GetAttribute("Gear") or "{}") do table.insert(own, k) end
	return table.find(Najimi.pick(Ido.day(os.time()), p.UserId, own), p:GetAttribute("Blade") or "") ~= nil
end
function Save.give(p: Player, list: { [string]: number }) add(p, { mat = list }) end
-- 刀を打つ・鍛える・守りを作る。できた時は、名前と段を返す
function Save.forge(p: Player, what: string, id: string): (string?, number?)
	local b = books[p]
	if not b or not b.ok then return nil end
	local d = b.d
	local cost, n: any = nil, {}
	local lv = 0
	if what == "sword" and may(p, id) then
		local now = d.gear[id] or (id == "mumei" or Forge.swords[id].outfit) and 0 or nil
		if now == nil and Forge.swords[id].gift then return nil end -- もらう刀は、打てない
		if now == nil then cost = Forge.swords[id].cost else lv = now + 1; if lv > Forge.top then return nil end; cost = Forge.up(id, now) end
		n.gear = { [id] = lv }
		if now == nil then n.use = { blade = id } end -- 打ったばかりの刀は、そのまま腰へ
	elseif what == "charm" and Forge.charms[id] and not d.charm[id] then
		cost = Forge.charms[id].cost
		n.charm = { [id] = true }
		if (d.use.charm or "") == "" then n.use = { charm = id } end
	end
	if not cost or not Forge.enough(d.mat, cost) then return nil end
	if not b.admin then -- 管理者は、素材が減らない
		n.mat = {}
		for k, v in cost do n.mat[k] = -v end
	end
	add(p, n)
	task.spawn(Save.flush, p)
	return id, lv
end
function Save.equip(p: Player, slot: string, id: string)
	local b = books[p]
	if not b or not b.ok then return end
	if slot == "blade" and (id == "mumei" or may(p, id) and (b.d.gear[id] or Forge.swords[id].outfit)) then add(p, { use = { blade = id } })
	elseif slot == "charm" and (id == "" or b.d.charm[id]) then add(p, { use = { charm = id } })
	elseif slot == "skin" and (id == "" or Save.own(p, id)) then add(p, { use = { skin = id } }); task.spawn(Save.flush, p)
	elseif slot == "raid" and id == Raid.skin and Outfit.of[id] and not Save.own(p, id) then -- 祭り場の交換所。条件は、画面と同じ Raid で確かめる
		if not Raid.dressed(workspace:GetServerTimeNow()) or not Raid.check(b.d.gear) or not Forge.enough(b.d.mat, Raid.cost) then return end
		local n = {}
		for k, v in Raid.cost do n[k] = -v end
		add(p, { mat = n, code = { ["raid_" .. id] = true } })
		task.spawn(Save.flush, p)
	elseif slot == "maga" and Maga.can(id) and ready(p, id) and not (b.pass or {})[id] and Save.char(p, Outfit.of[id].char) and not Save.own(p, id) then -- 勾玉と、課金の装いを替える
		if b.pass == nil or Maga.have(b.d) < Maga.cost then return end -- 持っているかを確かめ終える前は、替えない（二重に払わせない）
		add(p, { mat = { maga = -Maga.cost }, code = { ["maga_" .. id] = true }, use = { skin = id } })
		task.spawn(Save.flush, p)
	elseif slot == "buy" and Outfit.of[id] and Outfit.of[id].pass > 0 and ready(p, id) and Save.char(p, Outfit.of[id].char) and not Save.own(p, id) then Market:PromptGamePassPurchase(p, Outfit.of[id].pass) end
end
-- 開発者から渡る刀。一人に一本。返す物：渡せたか
function Save.gift(p: Player, id: string): boolean
	local b, s = books[p], Forge.swords[id]
	if not b or not b.ok or not s or not s.gift or b.d.code["gift_" .. id] or b.d.gear[id] and not b.admin then return false end
	add(p, { gear = { [id] = 0 }, code = { ["gift_" .. id] = true }, use = { blade = id } })
	task.spawn(Save.flush, p)
	return true
end
-- 女の子の贈り物：次にもらえるまでの秒を返す。0 なら、いま受け取った事として時刻を書く
function Save.girl(p: Player, now: number): number
	local b = books[p]
	if not b or not b.ok then return 60 end
	local left = (tonumber(b.d.use.girl) or 0) + Girl.wait - now
	if left > 0 then return math.min(left, Girl.wait) end
	add(p, { use = { girl = tostring(now) } })
	return 0
end
-- 井戸：今日の一度を使う。返す物：上がった品（そろった後は "tama" と数）。もう汲んだ日は nil
function Save.ido(p: Player, now: number, rng: Random): (string?, number)
	local b = books[p]
	if not b or not b.ok then return nil, 0 end
	local day = Ido.day(now)
	if (tonumber(b.d.use.ido) or 0) >= day then return nil, 0 end
	local have = {}
	for _, q in Ido.list do if b.d.code["ido_" .. q.id] then have[q.id] = true end end
	local k = Ido.pick(rng, have, Stage.done(p:GetAttribute("Cleared")))
	local n: any = { use = { ido = tostring(day) } }
	if k then n.code = { ["ido_" .. k] = true } else n.mat = { tama = Ido.more } end
	add(p, n)
	task.spawn(Save.flush, p)
	return k or "tama", k and 1 or Ido.more
end
-- お供：仲間になる・連れて行く（"-" は里で待つ）・思い出の品を渡す。できた時だけ true
function Save.tomo(p: Player, what: string, id: string): boolean
	local b = books[p]
	if not b or not b.ok then return false end
	local d, n = b.d, nil :: any
	if what == "join" and Otomo.of[id] and d.won[Stage.ids[Otomo.of[id].ch]] and not d.code["tomo_" .. id] and d.code["ato_" .. id .. Otomo.steps] then n = { code = { ["tomo_" .. id] = true }, use = { tomo = id } }
	elseif what == "ato" and Otomo.of[id] and d.won[Stage.ids[Otomo.of[id].ch]] and not d.code["tomo_" .. id] then
		for i = 1, Otomo.steps do if not d.code["ato_" .. id .. i] then n = { code = { ["ato_" .. id .. i] = true } }; break end end
	elseif what == "with" and (id == "-" or Otomo.of[id] and d.code["tomo_" .. id]) and d.use.tomo ~= id then n = { use = { tomo = id } }
	elseif what == "give" and d.code["ido_" .. id] and not d.code["gave_" .. id] then
		local k = Otomo.owner(id)
		if k and d.code["tomo_" .. k] then n = { code = { ["gave_" .. id] = true } } end
	end
	if not n then return false end
	add(p, n)
	if what ~= "with" then task.spawn(Save.flush, p) end
	return true
end
-- 銭丸の店：売る・買う・太刀筋の色。できた時だけ、動いた数を返す
function Save.shop(p: Player, what: string, id: string, n: number): { [string]: number }?
	local b = books[p]
	if not b or not b.ok or n ~= n or n % 1 ~= 0 or n < 1 or n > 100 then return nil end
	local d = b.d
	local purse = d.mat.zeni or 0
	if what == "sell" then
		local v = Zeni.sell(id)
		if not v or not Forge.items[id] or (d.mat[id] or 0) < n then return nil end
		add(p, { mat = { [id] = -n, zeni = v * n } })
		return { zeni = v * n }
	elseif what == "buy" then
		local day = Ido.day(os.time())
		if not table.find(Zeni.shelf(day, Stage.done(p:GetAttribute("Cleared"))), id) then return nil end
		local bought, l = 0, {}
		for k, v in string.gmatch(string.match(d.use.shop or "", "^" .. day .. ":(.*)$") or "", "(%w+)=(%d+)") do if k == id then bought = tonumber(v) :: number else table.insert(l, k .. "=" .. v) end end
		if bought + n > Zeni.daily or purse < Zeni.buy(id) * n then return nil end
		table.insert(l, id .. "=" .. bought + n)
		add(p, { mat = { [id] = n, zeni = -Zeni.buy(id) * n }, use = { shop = day .. ":" .. table.concat(l, ",") } })
		task.spawn(Save.flush, p)
		return { [id] = n }
	elseif what == "suji" then -- 持っている色は、押すたびに替えるだけ。"moto" は元の色
		local q = Zeni.dye(id)
		if id == "moto" then add(p, { use = { suji = "" } }) return {} end
		if not q then return nil end
		if q.dan and not d.code["suji_" .. id] then return nil end -- 段位の褒美は、買えない
		if d.code["suji_" .. id] then add(p, { use = { suji = id } }) return {} end
		if purse < q.cost then return nil end
		add(p, { mat = { zeni = -q.cost }, code = { ["suji_" .. id] = true }, use = { suji = id } })
		task.spawn(Save.flush, p)
		return {}
	end
	return nil
end
-- お面屋：買う・着ける・外す。一人が着けられるのは一つだけなので、着けると前の物は外れる。できた時だけ true
-- what: "buy" 買ってそのまま着ける, "wear" 着ける, "off" 外す（id は、だれの分か）
function Save.omen(p: Player, what: string, id: string): boolean
	local b = books[p]
	if not Omen.on or not b or not b.ok then return false end
	local d, slot = b.d, { nanashi = "kzn", yoko = "kzy" }
	if what == "off" then
		if not slot[id] or (d.use[slot[id]] or "") == "" then return false end
		add(p, { use = { [slot[id]] = "" } })
		return true
	end
	local q = Omen.of[id]
	if not q then return false end
	local own = d.code["kz_" .. id] == true
	if what == "wear" and own then add(p, { use = { [slot[q.who]] = id } }) return true end
	if what ~= "buy" or own or q.who == "yoko" and not Save.own(p, "yoko") then return false end -- およう用は、本人が使えるようになってから
	local pay = {}
	if q.maga then
		if not Maga.on or Maga.have(d) < q.maga then return false end
		pay.maga = -q.maga
	else
		if (d.mat.zeni or 0) < q.cost then return false end
		pay.zeni = -q.cost
	end
	add(p, { mat = pay, code = { ["kz_" .. id] = true }, use = { [slot[q.who]] = id } })
	task.spawn(Save.flush, p)
	return true
end
-- 百灯の塔：いちばん上まで越えた階（管理者は、どこからでも登れる）
function Save.touTop(p: Player): number local b = books[p]; return b and (b.admin and Tou.top or b.d.tou.top or 0) or 0 end
-- 階を越えた。初めてなら素材と勾玉、二度目からは銭。返す物：渡した物、初めてか、番付の記録を更新したか
function Save.tou(p: Player, f: number, hand: boolean, sec: number, roll: number, roll2: number): ({ [string]: number }, boolean, boolean)
	local b = books[p]
	if not b or not b.ok then return {}, false, false end
	local d = b.d
	local first, n = f == (d.tou.top or 0) + 1, { tou = {} } :: any
	local got: { [string]: number }
	if first then got = Tou.prize(f, Forge.drops); n.tou.top = f
	else
		local v, s = Tou.daily(d.use.touz, Ido.day(os.time()), Tou.coin(f))
		got = v > 0 and { zeni = v } or {}
		n.use = { touz = s }
	end
	local list = {} -- 階ごとの、続けて外れた数「10:2,50:4」
	for k, v in string.gmatch(d.use.toum or "", "(%d+):(%d+)") do list[k] = tonumber(v) end
	local more, miss = Tou.drop(f, hand, roll, roll2, list[tostring(f)] or 0, f > (d.tou.te or 0))
	for k, v in more do got[k] = (got[k] or 0) + v end
	if miss then
		list[tostring(f)] = miss
		local l = {}; for k, v in list do table.insert(l, k .. ":" .. v) end; table.sort(l)
		n.use = n.use or {}; n.use.toum = table.concat(l, ",")
	end
	local best = false
	if hand and f <= (d.tou.te or 0) + 1 then -- 番付は、自分の手で下から順に越えた分だけ
		n.tou.te = f
		local v = Tou.score(f, sec)
		if v > (d.tou.score or 0) then n.tou.score = v; best = true end
	end
	n.mat = got
	add(p, n)
	if first or best then task.spawn(Save.flush, p) end
	return got, first, best
end
function Save.touSet(p: Player, s: string)
	local b = books[p]
	if not Tou.on or not b or not b.ok then return end
	local v = Tou.write(Tou.read(s))
	if v ~= b.d.use.tou then add(p, { use = { tou = v } }) end
end
-- 塔の巫女：物語の刀を打ち直す。鍛えた段も馴染みも、そのまま残る
function Save.shin(p: Player, id: string): boolean
	local b = books[p]
	if not Tou.on or not b or not b.ok or not Tou.shin[id] or not Forge.swords[id] then return false end -- 刀の形ができるまでは、打てない
	if Tou.lack(id, b.d.gear, b.d.mat) then return false end
	local n: any = { gear = { [id] = 0 }, use = { blade = id }, mat = {} }
	for k, v in Tou.cost(id) do n.mat[k] = -v end
	add(p, n)
	task.spawn(Save.flush, p)
	return true
end
-- 番付：自分のいちばん速い記録（百分の一秒）を控える。縮めた時だけ true
function Save.best(p: Player, id: string, v: number): boolean
	local b = books[p]
	if not b or not b.ok then return false end
	local was = tonumber(b.d.use["best_" .. id])
	if was and was <= v then return false end
	add(p, { use = { ["best_" .. id] = tostring(v) } })
	return true
end
-- 番付で十位までにいるのを見た時、名札の称号になる。いまの称号より上の位の時だけ替える（同じ番付なら、下がっても書き直す）
function Save.kurai(p: Player, id: string, rank: number?)
	local b = books[p]
	if not b or not b.ok then return end
	local day, was = Ido.day(os.time()), b.d.use.kurai or ""
	local d, r, k = string.match(was, "^(%d+):(%d+):([%w_]+)$")
	local live = d and Ban.word(was, day, Yokai.list) ~= ""
	local new: string? = nil
	if rank and rank <= Ban.title then
		if not live or k == id or rank < (tonumber(r) :: number) then new = day .. ":" .. rank .. ":" .. id end
	elseif live and k == id then new = "" end
	if new and new ~= was then add(p, { use = { kurai = new } }) end
end
function Save.mine(p: Player, id: string): number? local b = books[p]; if not b then return nil end; if id == "kills" then return Save.total(p) elseif id == "dan" then return Save.dan(p) elseif id == "tou" then return b.d.tou.score end; return tonumber(b.d.use["best_" .. id]) end
function Save.total(p: Player): number
	local b, n = books[p], 0
	if b then for k, v in b.d.kills do local c = string.sub(k, 1, 1); if c ~= "#" and c ~= "@" then n += v end end end
	return n
end
-- 今月の段位の点
function Save.dan(p: Player): number local b = books[p]; return b and Dan.read(b.d.use.dan, os.time()) or 0 end
-- 手合わせの後。段が上がれば、銭と、三段・七段の色も渡す。返り値：いまの点, 上がった段（無ければ 0）, 銭
function Save.rise(p: Player, mine: number, his: number, won: boolean): (number, number, number)
	local b = books[p]
	if not b or not b.ok then return mine, 0, 0 end
	local v = Dan.after(mine, his, won)
	local a, n = Dan.of(mine), Dan.of(v)
	local coin, code = 0, {}
	for i = a + 1, n do coin += i * Dan.coin end
	for _, q in Zeni.color do if q.dan and n >= q.dan and not b.d.code["suji_" .. q.id] then code["suji_" .. q.id] = true end end
	add(p, { use = { dan = Dan.month(os.time()) .. ":" .. v }, mat = coin > 0 and { zeni = coin } or {}, code = code })
	return v, n > a and n or 0, coin
end
-- 一騎打ちの結果。同じ相手とは、勝ちも負けも一日に三回まで数える。数えた時は、これまでの勝ちの数を返す
function Save.duel(p: Player, who: number, won: boolean, now: number): number?
	local b = books[p]
	if not b or not b.ok then return nil end
	local day, l, seen, n = Ido.day(now), {}, false, 0
	local d, rest = string.match(b.d.use.duel or "", "^(%d+);(.*)$")
	for u, w, o in string.gmatch(tonumber(d) == day and rest or "", "(-?%d+):(%d+):(%d+)") do
		local x, y = tonumber(w) :: number, tonumber(o) :: number
		if tonumber(u) == who then seen = true; if won then x += 1; n = x else y += 1; n = y end end
		if #l < 60 then table.insert(l, u .. ":" .. x .. ":" .. y) end
	end
	if not seen then n = 1; table.insert(l, who .. (won and ":1:0" or ":0:1")) end
	if n > Shiai.day then return nil end
	local total = (tonumber(b.d.use.katsu) or 0) + (won and 1 or 0)
	add(p, { use = { duel = day .. ";" .. table.concat(l, ","), katsu = tostring(total) } })
	return total
end
-- 取引
function Save.has(p: Player, k: string): number local b = books[p]; return b and b.ok and b.d.mat[k] or 0 end
function Save.swap(a: Player, b: Player, x: { [string]: number }, y: { [string]: number }): boolean
	local s, t = books[a], books[b]
	if not s or not t or not s.ok or not t.ok or not Forge.enough(s.d.mat, x) or not Forge.enough(t.d.mat, y) then return false end
	for _, q in { { a, s, x, y }, { b, t, y, x } } :: { any } do
		local n = {}
		for k, v in q[3] do if not q[2].admin then n[k] = -v end end -- 管理者は、素材が減らない
		for k, v in q[4] do n[k] = (n[k] or 0) + v end
		add(q[1], { mat = n })
	end
	task.spawn(Save.flush, a); task.spawn(Save.flush, b) -- 片方だけが残らないように、すぐ書く
	return true
end
-- コードを使う。返す物は、画面に出す言葉
function Save.code(p: Player, s: string): (string, boolean)
	local b = books[p]
	if not b or not b.ok then return "いまは使えない。少し待ってから、もう一度", false end
	local c = Codes.find(s)
	if not c then return "そのコードは使えない", false end
	if b.d.code[c.id] then return "そのコードは、もう使ってある", true end
	add(p, { code = { [c.id] = true } })
	task.spawn(Save.flush, p)
	return c.say, true
end
-- 設定：合いの手の四つと、視点の速さ、音の大きさ
function Save.option(p: Player, k: string, v: string)
	local b = books[p]
	if not b or not b.ok then return end
	local n = tonumber(v)
	local good = table.find({ "s1", "s2", "s3", "s4" }, k) and Words.fit(v) or k == "cam" and n and n % 1 == 0 and n >= 1 and n <= 5 or k == "start" and (v == "1" or v == "2") or k == "shot" and (v == "0" or v == "1") or k == "vol" and n and n % 1 == 0 and n >= 0 and n <= 5
	if good and b.d.use[k] ~= v then add(p, { use = { [k] = v } }) end
end
function Save.leave(p: Player)
	Save.flush(p)
	books[p] = nil
end
function Save.start()
	Market.PromptGamePassPurchaseFinished:Connect(function(p, pass, bought) -- 求めた物は、その場で着る
		local b = books[p]
		if not b or not bought then return end
		for id, o in Outfit.of do if o.pass == pass then b.pass = b.pass or {}; (b.pass :: any)[id] = true; Save.equip(p, "skin", id) end end
	end)
	task.spawn(function() while true do task.wait(90); for p in table.clone(books) do Save.flush(p) end end end)
	game:BindToClose(function()
		local n = 0
		for p in table.clone(books) do n += 1; task.spawn(function() Save.flush(p); n -= 1 end) end
		local t = 0
		while n > 0 and t < 20 do t += task.wait(0.1) end
	end)
end
return Save
