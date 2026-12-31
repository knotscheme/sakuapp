--!strict
-- お面屋：名無しの札と、おようの飾り。見た目だけで、強さは変わらない。買うのは一度きり。人へは渡せない
-- 一人が着けられるのは、一つだけ（名無しは札を一枚、おようは飾りを一つ）。二人ぶんは別々に覚える
-- 買った物：code.kz_<id>、着けている物：use.kzn（名無し）・use.kzy（およう）
local C = require(script.Parent.Config) :: any
local O: any = { on = C.omen == true }
O.kind = { nanashi = "名無し用", yoko = "およう用" }
O.list = {
	{ id = "kitsune", who = "nanashi", sort = "札", name = "狐", cost = 300, line = "筆で、狐の顔を写した札。" },
	{ id = "ume", who = "nanashi", sort = "札", name = "夜の梅", cost = 300, line = "夜の布に、梅が一本。散った花は、描き手も数えていない。" },
	{ id = "tsuki", who = "nanashi", sort = "札", name = "月と鳥", cost = 300, line = "月の前を、三羽が渡る。すすきは、風の無い夜も揺れて見える。" },
	{ id = "heno", who = "nanashi", sort = "札", name = "へのへのもへじ", cost = 200, line = "子どもたちが、いちばん先に欲しがる札。" },
	{ id = "nemui", who = "nanashi", sort = "札", name = "ねむい", cost = 400, line = "三日ほど寝ていない顔。よだれも、店主の筆。" },
	{ id = "hyottoko", who = "nanashi", sort = "札", name = "ひょっとこ", cost = 400, line = "火を吹く顔。鍛冶場の前では、少し気まずい。" },
	{ id = "mike", who = "nanashi", sort = "札", name = "三毛", cost = 500, line = "きげんの悪い猫。きげんの良い所は、だれも見たことがない。" },
	{ id = "hitotsume", who = "nanashi", sort = "札", name = "一つ目", cost = 500, line = "墨の目が一つ。こちらを見ている気がするのは、気のせい。" },
	{ id = "ryu", who = "nanashi", sort = "札", name = "墨のりゅう", cost = 800, line = "一息で描いたというりゅう。最後の目は、入れるのをためらったらしい。" },
	{ id = "oni", who = "nanashi", sort = "札", name = "鬼", cost = 800, line = "鬼を祓う者が、鬼の顔で行く。" },
	{ id = "jibun", who = "nanashi", sort = "札", name = "あなたの顔", maga = 30, line = "丸の中に、あなたの Roblox のキャラが映る札。" },
	{ id = "tsubaki", who = "yoko", sort = "髪飾り", name = "椿の髪飾り", cost = 400, line = "布で折った椿。歩くと、小さな鈴が鳴りそうに揺れる。" },
	{ id = "bekko", who = "yoko", sort = "髪飾り", name = "べっ甲の月", cost = 500, line = "欠けた月に、すすきとうさぎ。後ろ髪に差す。" },
	{ id = "kitsunemen", who = "yoko", sort = "お面", name = "白狐の面", cost = 800, line = "白い狐の面。目の穴から、こちらを見ている。" },
	{ id = "ichimegasa", who = "yoko", sort = "かぶり物", name = "旅の笠", cost = 1000, line = "旅の人の笠。うすい布の向こうは、少しだけ静か。" },
	{ id = "nekozukin", who = "yoko", sort = "かぶり物", name = "黒猫のずきん", cost = 1000, line = "耳の付いたずきん。髪は、中にしまう。" },
	{ id = "daruma", who = "yoko", sort = "かぶり物", name = "だるま", cost = 1200, line = "すっぽりかぶるだるま。前は、口の穴から見る。" },
} :: { any }
local img = (require(script.Parent.Assets) :: any).img or {}
for i = #O.list, 1, -1 do local q = O.list[i]; if q.who == "nanashi" and not img["men_" .. q.id] then table.remove(O.list, i) end end -- 絵がまだ審査を通っていない札は、店に出さない
O.of = {} :: { [string]: any }
for _, q in O.list do O.of[q.id] = q end
function O.page(who: string): { any } local l = {}; for _, q in O.list do if q.who == who then table.insert(l, q) end end; return l end
-- その衣を着た人が着けられるか。開発者の姿は、面布が無いので着けない
function O.who(skin: string?): string?
	local o = skin and skin ~= "" and (require(script.Parent.Outfit) :: any).of[skin]
	if not o then return "nanashi" end
	return O.kind[o.char] and o.char or nil
end
-- いま着けている物。人物が替わると、その人の物に替わる
function O.now(p: Player, skin: string?): string
	local w = O.on and O.who(skin or p:GetAttribute("Skin"))
	return w == "yoko" and p:GetAttribute("KzY") or w == "nanashi" and p:GetAttribute("KzN") or ""
end
-- 里の屋台。lay() を呼んだ所で、里の地図に足される。骨組みは、玩具の屋台の部品を使う
O.at = { -5.35, 12.2, 90 }
O.npc = { -4.0, 13.95, 0, 12.6 }
local laid = false
function O.lay(V: any)
	if laid or not O.on then return end
	laid = true
	V.set.Omen = { "OmochaPlank", "OmochaShima" }
	for _, l in V.list do -- 家の提灯と鉢は、屋台の脇へよける
		if l[1] == "Lamp" and math.abs(l[2] + 5.88) < 0.01 and math.abs(l[3] - 11.7) < 0.01 then l[3] = 10.35 elseif l[1] == "Hachi" and math.abs(l[2] + 6.1) < 0.01 and math.abs(l[3] - 13.4) < 0.01 then l[3] = 14.3 end
	end
	for _, l in V.lights do if math.abs(l[1] + 5.88) < 0.01 and math.abs(l[2] - 11.7) < 0.01 then l[2] = 10.35 end end
	local x, y = O.at[1], O.at[2]
	table.insert(V.list, { "Omen", x, y, 0, O.at[3], 0, 1 })
	table.insert(V.list, { "Lamp", x + 0.98, y + 1.0, 2.12, 84, 2.4, 0.62 }); table.insert(V.list, { "Lamp", x + 0.98, y - 1.0, 2.12, 210, -1.9, 0.62 })
	table.insert(V.solid, { x, y, O.at[3], 2.6, 1.05, 1.3 })
	table.insert(V.lights, { x + 0.7, y, 1.75, 13, 1.5 })
	V.npc.menya = O.npc
end
-- 屋台の品（tools/rbx_menmise.py と同じ並べ方）。x 横、y 奥（客は手前）、z 高さ（m）
O.goods = { { "kitsunemen", -0.19, 0.37, 1.80, 0, 1.12 }, { "kitsunemen", 0.19, 0.37, 1.80, 0, 1.12 }, { "tsubaki", 1.06, 0.395, 1.69, 0, 1.25 }, { "daruma", 0.92, -0.10, 1.03, 14, 0.98 }, { "ichimegasa", 0.33, -0.02, 1.345, 0, 0.92 }, { "nekozukin", -0.30, -0.06, 1.145, -10, 0.92 }, { "tsubaki", -0.80, -0.13, 1.055, 6, 1.2 }, { "bekko", -1.05, -0.13, 1.03, -6, 1.25 } }
O.fuda = {} :: { { any } } -- 札の柄：上の真ん中の x, z
for _, g in { "heno", "hyottoko", "kitsune", "ume", "oni", "nemui", "mike", "hitotsume", "tsuki", "ryu", "jibun" } do
	local n = #O.fuda + 1
	if O.of[g] then table.insert(O.fuda, { g, ({ -1.06, -0.84, -0.62, 0.62, 0.84, 1.06 })[(n - 1) % 6 + 1], n <= 6 and 2.08 or 1.775 }) end
end
O.crop = { Vector2.new(0, 102), Vector2.new(512, 666) } -- 柄の見える所（上の端は、顔では紐に隠れる折り返し）
return O
