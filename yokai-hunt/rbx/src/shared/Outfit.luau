--!strict
-- 着せ替え。見た目だけが替わり、強さは同じ（強さの違いは人 char ごと。Config.hito）。char: 持ち主の人物（その人物を持っていない人には売らない）
-- raid: 催しの討伐の品と替える（売らない）
-- clear: その章を終えた人のもの（売らない。前に終えた人も、もらえる）
-- dev: 開発者だけが着られる（ほかの人の画面には出さない）。blade: この姿の時は、いつもこの得物
-- pass: ゲームパスの番号（0 はまだ売り出していない）
local Outfit = {}
Outfit.plain = { char = "nanashi", name = "旅の衣", line = "霧の中で目を覚ました時から、着ていた物。" }
Outfit.order = { "uragoromo", "kyubi", "guren", "shogatsu", "kaihatsu" }
Outfit.of = {
	uragoromo = { char = "nanashi", name = "裏衣", line = "裏の家から、着たまま帰ってきた衣。背の障子の向こうで、まだ誰かが手をついている。", model = "uragoromo", pass = 0, robux = 0, clear = 6 },
	kyubi = { char = "nanashi", name = "九尾", line = "尾を九つに分けるまで、狐は千年を待つ。白い衣は、その千年を縫い込めた物。", model = "kyubi", pass = 2134094953, robux = 999 },
	guren = { char = "nanashi", name = "紅蓮", line = "斬った鬼の火が、鎧に移ったまま消えない。歩いた跡が、しばらく燃えている。", model = "guren", pass = 2134377282, robux = 999 },
	shogatsu = { char = "nanashi", name = "初春の獅子", line = "初日の出を背に、山から下りてきた獅子の装い。鈴の音で、旧い年を払う。", model = "shogatsu", pass = 0, robux = 0, raid = true },
	kaihatsu = { char = "kaihatsu", name = "開発者", line = "この里を、夜ごと書き足している者。刀は持たない。", model = "kaihatsu", pass = 0, robux = 0, dev = true, blade = "pc" },
} :: { [string]: any }
-- 陽子（およう）：骨組みも動きも別の人なので、who を持つ。八章を終えた人が使える。八章と一緒に出す
if (require(script.Parent.Config) :: any).ch8 then
	table.insert(Outfit.order, 1, "yoko")
	Outfit.of.yoko = { char = "yoko", who = "yoko", name = "セーラー服", line = "百年あとの学び舎の服。名札は、墨で塗りつぶされている。", model = "yoko", pass = 0, robux = 0, clear = 8 }
	if (require(script.Parent.Config) :: any).kitsunebi then -- 999 ロバックスか、まが玉150（利用者の「おけ」2027-01-01）
		table.insert(Outfit.order, 2, "kitsunebi")
		Outfit.of.kitsunebi = { char = "yoko", who = "yoko", name = "妖狐・狐火", line = "借りた面は、返す相手がいない。袴の裾で、赤い火がまだ道を探している。", model = "yoko_kitsune", pose = "hero_mukaebi_kitsunebi", pass = 2136075327, robux = 999, after = "yoko" } -- after：その衣を持つ人（八章を終えた人）だけが、求めて着られる
	end
end
-- その衣の人の持ち味
function Outfit.hito(skin: string?): any
	local o, H = skin and Outfit.of[skin] or Outfit.plain, (require(script.Parent.Config) :: any).hito
	return H[o.char] or H.nanashi
end
return Outfit
