-- 八章の妖怪は、模型も数字もまだ無い。画面と道筋を通すために、別の章の体と動きを借りる（本物が入ったら、その名は飛ばす）
return function(C: any, Motion: any)
	local function copy(t: any): any if type(t) ~= "table" then return t end; local o = {}; for k, v in t do o[k] = copy(v) end; return o end
	local function lend(name: string, from: string, more: any)
		if C.mobs[name] then return end
		local d = copy(C.mobs[from]); d.like = from
		for k, v in more do d[k] = v end
		C.mobs[name] = d
		rawset(Motion, name, Motion[from]) -- 初めて出会う場面は、名のとおりの体を探す
	end
	for _, k in { "bake", "kama" } do rawset(Motion.datara, k, Motion.datara.idle) end
	lend("akaname", "gaki", { name = "垢嘗め" })
	lend("bakedanuki", "datara", { name = "化け狸", area = { 0, -100, 5.6 }, boo = 1, flinch = 1e9 })
	lend("kama", "datara", { name = "茶釜", hp = 1, v = 0, still = "kama", attacks = {} })
	lend("ungaikyo", "datara", { name = "雲外鏡", area = { 0, -36, 6 }, crack = true, flinch = 1e9, react = { kneel = { "kneel", 3.4, 1 } } })
	if C.mobs.ungaikyo.like then for i, k in { "karui", "tame", "ougi" } do C.mobs.ungaikyo.attacks[i].echo = k; C.mobs.ungaikyo.attacks[i].range = { 0, 99 } end end
	lend("nue", "datara", { name = "鵺", hp = 5200, area = { 0, 43, 9 }, boss = true, souls = true, flinch = 1e9, react = { kneel = { "kneel", 3.4, 1 } } })
	if not C.mobs.nue.like then return end
	for i, k in { "mio", "genji", "otama" } do C.mobs.nue.attacks[i].soul = k; C.mobs.nue.attacks[i].range = { 0, 99 } end
	local last = copy(C.mobs.nue.attacks[2]); last.soul = nil; last.w = 1; last.range = { 0, 99 }; table.insert(C.mobs.nue.attacks, last)
end
