-- メインクエスト：上から順に1つずつ。達成したら豪華な報酬を受け取って次へ（d.mq＝受け取った数）
-- kind：lv＝プレイヤーLv、wave＝どこかのダンジョンの最高WAVE、dun＝WAVE10（ボス）まで行ったダンジョンの数、
--       dex＝図鑑の数、hatch＝孵した数、fuse＝融合した数、boss＝倒したボスの数、mlv＝いちばん高いモンスターのLv
-- 報酬：coin・gem・egg（たまごのランク）・tix（ガチャチケット）
local MQ = {}

MQ.LIST = {
	{ n = "はじめての出撃", d = "どこかのダンジョンで WAVE 5 まで進む", kind = "wave", goal = 5, rw = { coin = 2000, gem = 100 } },
	{ n = "テイマーの第一歩", d = "プレイヤーを Lv 5 にする", kind = "lv", goal = 5, rw = { gem = 150, egg = "silver" } },
	{ n = "いのちの誕生", d = "たまごを3個孵す", kind = "hatch", goal = 3, rw = { gem = 200, coin = 3000 } },
	{ n = "はじめてのボス討伐", d = "ボスを1体倒す（WAVE 10）", kind = "boss", goal = 1, rw = { egg = "gold", gem = 100 } },
	{ n = "相棒を育てる", d = "モンスターを1体 Lv 10 にする", kind = "mlv", goal = 10, rw = { gem = 300 } },
	{ n = "図鑑あつめ", d = "図鑑に10体登録する", kind = "dex", goal = 10, rw = { gem = 300, coin = 5000 } },
	{ n = "融合の力", d = "モンスターを1回融合する", kind = "fuse", goal = 1, rw = { egg = "gold", gem = 200 } },
	{ n = "もっと奥へ", d = "どこかのダンジョンで WAVE 20 まで進む", kind = "wave", goal = 20, rw = { gem = 500 } },
	{ n = "一人前のテイマー", d = "プレイヤーを Lv 15 にする", kind = "lv", goal = 15, rw = { egg = "red", gem = 200 } },
	{ n = "冒険の広がり", d = "2つのダンジョンでボスまで進む", kind = "dun", goal = 2, rw = { gem = 500, tix = 1 } },
	{ n = "孵化マスター", d = "たまごを10個孵す", kind = "hatch", goal = 10, rw = { egg = "red", coin = 10000 } },
	{ n = "ボスハンター", d = "ボスを10体倒す", kind = "boss", goal = 10, rw = { gem = 800 } },
	{ n = "図鑑コレクター", d = "図鑑に30体登録する", kind = "dex", goal = 30, rw = { egg = "pink", gem = 300 } },
	{ n = "最強の相棒", d = "モンスターを1体 Lv 25 にする", kind = "mlv", goal = 25, rw = { gem = 800, tix = 1 } },
	{ n = "深淵への挑戦", d = "どこかのダンジョンで WAVE 30 まで進む", kind = "wave", goal = 30, rw = { egg = "pink", gem = 500 } },
	{ n = "全ダンジョン制覇", d = "5つのダンジョンでボスまで進む", kind = "dun", goal = 5, rw = { egg = "rainbow", gem = 1000 } },
	{ n = "熟練のテイマー", d = "プレイヤーを Lv 30 にする", kind = "lv", goal = 30, rw = { gem = 1000, tix = 2 } },
	{ n = "図鑑の探究者", d = "図鑑に60体登録する", kind = "dex", goal = 60, rw = { egg = "rainbow", gem = 500 } },
	{ n = "伝説への道", d = "どこかのダンジョンで WAVE 50 まで進む", kind = "wave", goal = 50, rw = { egg = "rainbow", gem = 2000 } },
	{ n = "神話のテイマー", d = "モンスターを1体 Lv 50 にする", kind = "mlv", goal = 50, rw = { gem = 3000, tix = 3 } },
}

-- 今の進み具合
function MQ.prog(d, Monsters, kind: string): number
	local st = d.st or {}
	if kind == "lv" then
		return d.lv or 1
	elseif kind == "wave" then
		local b = 0
		for _, v in d.best or {} do
			if typeof(v) == "number" and v > b then
				b = v
			end
		end
		return b
	elseif kind == "dun" then
		-- best のキーは「ダンジョン＋難易度」。ダンジョンごとに数える
		local seen, n = {}, 0
		for k, v in d.best or {} do
			if typeof(v) == "number" and v >= 10 then
				local id = string.gsub(tostring(k), "Normal$", "")
				id = string.gsub(id, "Hard$", "")
				if not seen[id] then
					seen[id], n = true, n + 1
				end
			end
		end
		return n
	elseif kind == "dex" then
		local n = 0
		for id in d.dex or {} do
			local m = Monsters[id]
			if m and not m.boss and not m.foe then
				n += 1
			end
		end
		return n
	elseif kind == "mlv" then
		local b = 0
		for _, m in d.mons or {} do
			b = math.max(b, m.lv or 1)
		end
		return b
	end
	return st[kind] or 0
end

-- 今のクエスト（全部終わったら nil）と、達成しているか
function MQ.cur(d, Monsters)
	local q = MQ.LIST[(d.mq or 0) + 1]
	if not q then
		return nil, 0, false
	end
	local p = MQ.prog(d, Monsters, q.kind)
	return q, p, p >= q.goal
end

-- 報酬の表示（「ダイヤ500・金のたまご」など）
MQ.EGGN = { white = "白のたまご", silver = "銀のたまご", gold = "金のたまご", red = "赤のたまご", pink = "ピンクのたまご", rainbow = "虹のたまご" }
function MQ.rwText(rw): string
	local t = {}
	if rw.gem then
		table.insert(t, "ダイヤ" .. rw.gem)
	end
	if rw.egg then
		table.insert(t, MQ.EGGN[rw.egg] or rw.egg)
	end
	if rw.tix then
		table.insert(t, "ガチャチケット×" .. rw.tix)
	end
	if rw.coin then
		table.insert(t, rw.coin .. "コイン")
	end
	return table.concat(t, "・")
end

-- モンスターのレベル：最大50。次のレベルまでの経験値
MQ.MON_MAX = 50
function MQ.monNext(lv: number): number
	return math.floor(20 * lv ^ 1.5)
end

return MQ
