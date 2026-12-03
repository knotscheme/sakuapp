-- イベント：デイリー報酬（7日で1周・7日目は金のたまご）とデイリークエスト（毎日0時＝日本時間でリセット）。試作の DAILY・QUESTS と同じ
local Daily = {}

-- { アイコン, 表示, 種類, 数 }
Daily.REWARDS = {
	{ "coin", "500コイン", "coin", 500 },
	{ "coin", "1,000コイン", "coin", 1000 },
	{ "gem", "ジェム10", "gem", 10 },
	{ "bait_good", "上質な餌×3", "bait", 3 },
	{ "coin", "3,000コイン", "coin", 3000 },
	{ "gem", "ジェム30", "gem", 30 },
	{ "egg", "金のたまご", "egg", 1 },
}

-- { キー, 内容, 必要数, 報酬の種類, 数, アイコン }
Daily.QUESTS = {
	{ "b", "ダンジョンに出撃する", 1, "coin", 500, "flag" },
	{ "k", "敵を50体たおす", 50, "coin", 800, "sword" },
	{ "h", "たまごを1個孵す", 1, "gem", 5, "eggs" },
}

function Daily.today(): string
	return os.date("!%Y-%m-%d", os.time() + 9 * 3600) :: string
end

-- 日付が変わっていたらクエストをリセット
function Daily.fix(d)
	local t = Daily.today()
	if type(d.q) ~= "table" or d.q.d ~= t then
		d.q = { d = t, b = 0, k = 0, h = 0, got = {} }
	end
	if type(d.daily) ~= "table" then
		d.daily = { n = 0, last = "" }
	end
	return d.q
end

function Daily.canClaim(d): boolean
	return type(d.daily) == "table" and d.daily.last ~= Daily.today()
end

-- 受け取れるものの数（街のイベントボタンのバッジ）
function Daily.count(d): number
	local q = Daily.fix(d)
	local n = if Daily.canClaim(d) then 1 else 0
	for _, x in Daily.QUESTS do
		if (q[x[1]] or 0) >= x[3] and not q.got[x[1]] then
			n += 1
		end
	end
	return n
end

return Daily
