--!strict
-- 刀・守り・素材。数字と言葉はここに集める
local F = {}
-- icon: 素材の絵の並び（横5・縦3、左上から）
F.items = {
	kami = { name = "煤けた形代", from = "形代", icon = 1 }, tsume = { name = "餓鬼の爪", from = "餓鬼", icon = 2 }, hone = { name = "傘の骨", from = "唐傘", icon = 3 },
	abura = { name = "破れ油紙", from = "唐傘", icon = 4 }, ke = { name = "鎌鼬の尾毛", from = "鎌鼬", icon = 5 }, kama = { name = "鎌の刃", from = "鎌鼬", icon = 6 },
	byo = { name = "鉄錆の鋲", from = "赤鬼", icon = 7 }, nuno = { name = "野良着の切れ端", from = "赤鬼", icon = 8 }, tsuno = { name = "赤鬼の角", from = "赤鬼（角を折ると増える）", icon = 9 }, tama = { name = "玉鋼", from = "唐傘・鎌鼬・赤鬼", icon = 10 },
} :: { [string]: { name: string, from: string, icon: number } }
F.itemOrder = { "kami", "tsume", "hone", "abura", "ke", "kama", "byo", "nuno", "tsuno", "tama" }
F.drops = { katashiro = { kami = 1 }, gaki = { tsume = 1 }, karakasa = { hone = 2, abura = 1, tama = 1 }, kamaitachi = { ke = 2, kama = 1, tama = 2 }, oni = { byo = 3, nuno = 2, tsuno = 1, tama = 5 } } :: { [string]: { [string]: number } }
-- 無銘を 100 とした、攻め・崩し・気・速さ。len: 刃の長さ(m)、main: 鍛える時に使う素材
F.swords = {
	mumei = { name = "無銘", from = "六郎太", atk = 100, post = 100, gain = 100, speed = 100, len = 0.72, main = "kami", line = "名も無い、まっすぐな刀。", trait = "癖が無く、扱いやすい", cost = {} },
	shiranagashi = { name = "白流し", from = "形代", atk = 92, post = 80, gain = 130, speed = 112, len = 0.72, main = "kami", line = "流した人形の、白をまとう。", trait = "避けた直後の一太刀が、一倍半になる", cost = { kami = 6, tama = 2 } },
	uemura = { name = "飢村", from = "餓鬼", atk = 108, post = 100, gain = 90, speed = 100, len = 0.66, main = "tsume", line = "欠けた椀の、続きを喰らう。", trait = "妖怪を祓うたび、体力が少し戻る", cost = { tsume = 5, tama = 3 } },
	honeshigure = { name = "骨時雨", from = "唐傘", atk = 104, post = 140, gain = 90, speed = 94, len = 0.70, main = "hone", line = "降りやまない、骨の雨。", trait = "溜めなくても、敵の守りを割る", cost = { hone = 6, abura = 2, tama = 4 } },
	tsujikaze = { name = "辻風", from = "鎌鼬", atk = 112, post = 90, gain = 120, speed = 110, len = 0.68, main = "ke", line = "三番目の風が、薬を忘れた。", trait = "三太刀目のあと、遅れて風が斬る", cost = { ke = 4, kama = 2, tama = 6 } },
	yakusoku = { name = "約束", from = "赤鬼", atk = 128, post = 130, gain = 100, speed = 88, len = 0.80, main = "byo", line = "帰ると言った、その重さ。", trait = "溜め切ると、地割れが前へ走る", cost = { tsuno = 3, byo = 8, nuno = 4, tama = 10 } },
} :: { [string]: any }
F.swordOrder = { "mumei", "shiranagashi", "uemura", "honeshigure", "tsujikaze", "yakusoku" }
F.top = 5 -- 鍛えられる回数
F.charms = {
	migawari = { name = "身代わり札", icon = 11, trait = "受ける傷が、一割二分減る", cost = { kami = 5, nuno = 1 } },
	kakewan = { name = "欠け椀", icon = 12, trait = "水で戻る体力が、三割増える", cost = { tsume = 4, tama = 1 } },
	aburabukuro = { name = "油紙の守り袋", icon = 13, trait = "奥義の気が、三割たまった所から始まる", cost = { abura = 3, ke = 1 } },
	kebusa = { name = "毛房の根付", icon = 14, trait = "無双の時間が、三秒伸びる", cost = { ke = 4, kama = 1 } },
	byowa = { name = "鋲の腕輪", icon = 15, trait = "体力の上限が、二十五増える", cost = { byo = 5, tama = 2 } },
} :: { [string]: any }
F.charmOrder = { "migawari", "kakewan", "aburabukuro", "kebusa", "byowa" }
-- 次に鍛えるのに要る素材
function F.up(id: string, lv: number): { [string]: number }
	return { [F.swords[id].main] = lv + 1, tama = lv + 2 }
end
function F.enough(mat: { [string]: number }, cost: { [string]: number }): boolean
	for k, n in cost do if (mat[k] or 0) < n then return false end end
	return true
end
export type Stats = { blade: string, lv: number, charm: string, atk: number, post: number, gain: number, speed: number, hp: number, guard: number, heal: number, start: number, musou: number, len: number }
function F.stats(id: string?, lv: number?, charm: string?): Stats
	local b = id and F.swords[id] and id or "mumei"
	local s, l, c = F.swords[b], lv or 0, charm or ""
	return { blade = b, lv = l, charm = c, atk = (s.atk + 5 * l) / 100, post = s.post / 100, gain = s.gain / 100, speed = s.speed / 100, len = s.len,
		hp = c == "byowa" and 25 or 0, guard = c == "migawari" and 0.88 or 1, heal = c == "kakewan" and 1.3 or 1, start = c == "aburabukuro" and 30 or 0, musou = c == "kebusa" and 3 or 0 }
end
function F.of(p: Player): Stats return F.stats(p:GetAttribute("Blade") :: string?, p:GetAttribute("BladeLv") :: number?, p:GetAttribute("Charm") :: string?) end
return F
