--!strict
-- 進化アバター（ダイヤで 買う 見た目）。強さは おなじ。モデル（EvoSets）が できた タイプだけ お店に ならぶ
local EvoConfig = {}

export type Evo = { Id: string, Name: string, Price: number, Desc: string, Color: Color3, Soon: boolean? }

EvoConfig.List = {
	{ Id = "beast", Name = "白銀の獣王", Price = 300, Desc = "白銀の装甲と金のたてがみ。奥義で巨大な銀の狼が現れる", Color = Color3.fromRGB(196, 218, 255) },
	{ Id = "flame", Name = "蒼炎の魔人", Price = 300, Desc = "黒い鎧の割れ目から青い炎。奥義で青い太陽を落とす", Color = Color3.fromRGB(70, 180, 255) },
	{ Id = "magnet", Name = "グラビティ・コア", Price = 300, Desc = "黒と金の重装甲と、背中に浮く磁石の輪。奥義で小さなブラックホールを生む", Color = Color3.fromRGB(184, 100, 255) },
	{ Id = "plant", Name = "月下の森王", Price = 300, Desc = "白い木の鎧と枝の角。奥義で巨大な光る木が生える", Color = Color3.fromRGB(110, 240, 218) },
	{ Id = "papillon", Name = "白夜の女王蝶", Price = 400, Desc = "白い鎧と金の翅、羽飾りの冠。奥義で無数の光る蝶を呼ぶ", Color = Color3.fromRGB(120, 240, 230) },
	{ Id = "rock", Name = "マグマ・タイタン", Price = 300, Desc = "黒い溶岩の体と、肩の火山。奥義でマグマの柱が次々に立つ", Color = Color3.fromRGB(255, 96, 28) },
	{ Id = "ice", Name = "氷河の皇帝", Price = 300, Desc = "深い青の鎧と氷の王冠。奥義で画面ごと凍らせて砕く", Color = Color3.fromRGB(96, 170, 255) },
	{ Id = "mirror", Name = "黒曜の鏡姫", Price = 400, Desc = "黒曜石の鎧と金のふち、王冠の姫。奥義で金の鏡の国に閉じこめる", Color = Color3.fromRGB(255, 212, 84) },
	{ Id = "volt", Name = "紫電の雷神", Price = 300, Desc = "黒と紫の軽装と、背中の雷の輪。奥義で雷の竜が走る", Color = Color3.fromRGB(170, 100, 255) },
	{ Id = "melody", Name = "緋色のロックスター", Price = 400, Desc = "緋色のジャケットと金のスピーカー。奥義で炎のステージに巨大スピーカーを並べる", Color = Color3.fromRGB(255, 96, 50) },
	{ Id = "slime", Name = "ロイヤル・エメラルド", Price = 300, Desc = "金の粒が光る深い緑の体と金の王冠。奥義で王様スライムが落ちてくる", Color = Color3.fromRGB(30, 190, 106) },
	{ Id = "wind", Name = "嵐の天空竜", Price = 300, Desc = "竜の翼と、紺と銀の鎧。奥義で大竜巻から竜が飛び出す", Color = Color3.fromRGB(110, 160, 255) },
	{ Id = "galaxy", Name = "超新星", Price = 400, Desc = "黒い鎧に星空と金の惑星の輪。奥義で星が生まれて大爆発する", Color = Color3.fromRGB(255, 214, 110) },
	{ Id = "shadow", Name = "深紅の死神", Price = 400, Desc = "赤い目だけが光る黒衣の死神。大鎌で切りさく", Color = Color3.fromRGB(255, 60, 74) },
	{ Id = "chrono", Name = "時の皇帝", Price = 400, Desc = "紺と銅の鎧に、胸の砂時計と砕けた石の輪。奥義で巨大な皇帝が針を振り下ろす", Color = Color3.fromRGB(255, 224, 140) },
	{ Id = "oni", Name = "黄金の鬼神", Price = 400, Desc = "金色の体に白い長髪、背中には七つの太鼓。奥義で巨大な鬼神が金棒を振り下ろす", Color = Color3.fromRGB(255, 190, 60) },
} :: { Evo }

function EvoConfig.get(id: any): Evo?
	for _, e in EvoConfig.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

-- 買う（p＝プロフィール）。まだ 仲間に していない タイプも 買える
function EvoConfig.buy(p: any, id: any): (boolean, string?)
	local sk: any = (EvoConfig :: any).skin(id)
	if sk and sk.Price then
		if p.Skins[sk.Id] then
			return false, "OWNED"
		elseif p.Diamonds < sk.Price then
			return false, "NO_DIAMONDS"
		end
		p.Diamonds -= sk.Price
		p.Skins[sk.Id] = true
		return (EvoConfig :: any).wear(p, sk.Id, true), nil
	end
	local e = EvoConfig.get(id)
	if not e or e.Soon then
		return false, "BAD_ITEM"
	elseif p.OwnedEvo[e.Id] then
		return false, "OWNED"
	elseif p.Diamonds < e.Price then
		return false, "NO_DIAMONDS"
	end
	p.Diamonds -= e.Price
	p.OwnedEvo[e.Id] = true
	p.EvoOn[e.Id] = true
	p.SkinOn[e.Id] = nil
	return true, nil
end

-- フレンドに おくる（p＝おくる 人、q＝もらう 人）。もらった 人は すぐ つけられる
function EvoConfig.gift(p: any, q: any, id: any): (boolean, string?)
	local sk: any = (EvoConfig :: any).skin(id)
	if sk and sk.Price and p ~= q then
		if q.Skins[sk.Id] then
			return false, "FRIEND_OWNED"
		elseif p.Diamonds < sk.Price then
			return false, "NO_DIAMONDS"
		end
		p.Diamonds -= sk.Price
		q.Skins[sk.Id] = true
		if not q.SkinOn[sk.Job] and not q.EvoOn[sk.Job] then
			q.SkinOn[sk.Job] = sk.Id
		end
		return true, nil
	end
	local e = EvoConfig.get(id)
	if not e or e.Soon or p == q then
		return false, "BAD_ITEM"
	elseif q.OwnedEvo[e.Id] then
		return false, "FRIEND_OWNED"
	elseif p.Diamonds < e.Price then
		return false, "NO_DIAMONDS"
	end
	p.Diamonds -= e.Price
	q.OwnedEvo[e.Id] = true
	if not q.SkinOn[e.Id] then
		q.EvoOn[e.Id] = true
	end
	return true, nil
end

-- シーズンパスの 限定アバター（お店では 買えない）。モデルは PassSets の Id・g_Id・Idfx
-- Price … ダイヤで いつでも 買える スキン（シーズンの ものは ない）
export type Skin = { Id: string, Job: string, Name: string, Short: string, Desc: string, Color: Color3, Price: number? }
EvoConfig.Skins = {
	{ Id = "moon", Job = "shadow", Name = "月影の忍", Short = "月影", Desc = "白い狐面の忍。青白く光る刀で切りさき、奥義で満月ごと敵を断つ", Color = Color3.fromRGB(170, 224, 255) },
	{ Id = "moong", Job = "shadow", Name = "月影の忍・黒金", Short = "黒金", Desc = "黒い鎧に金のふち。金色の月を背負う特別な忍", Color = Color3.fromRGB(255, 206, 84) },
	{ Id = "duck", Job = "beast", Name = "ひよこさん", Short = "ひよこ", Desc = "ぽてっとしたひよこの着ぐるみ。技は水しぶきと卵、奥義でニワトリに変身する", Color = Color3.fromRGB(255, 222, 92), Price = 600 },
	{ Id = "onigiri", Job = "rock", Name = "なかみナイショおにぎり", Short = "おにぎり", Desc = "むすっとしたおにぎりの着ぐるみ。鮭や昆布、巨大な梅干しで戦い、奥義で焼きおにぎりに変身する", Color = Color3.fromRGB(255, 226, 170), Price = 600 },
	{ Id = "bee", Job = "papillon", Name = "黄金の女王蜂", Short = "女王蜂", Desc = "黒と金の鎧の女王蜂。技は黄金の蜜と小さなハチ、奥義で巨大なハチの巣から群れを放つ", Color = Color3.fromRGB(255, 190, 60), Price = 600 },
	{ Id = "glass", Job = "mirror", Name = "彩光の聖女", Short = "聖女", Desc = "ステンドグラスの翼をもつ聖女。技は色ガラスの光、奥義で大聖堂のバラ窓がかがやく", Color = Color3.fromRGB(150, 214, 255), Price = 600 },
	{ Id = "diva", Job = "melody", Name = "月夜の歌姫", Short = "歌姫", Desc = "夜空のステージに立つ歌姫。技は三日月と星の光、奥義で満月のライブが始まる", Color = Color3.fromRGB(176, 206, 255), Price = 600 },
} :: { Skin }
function EvoConfig.skin(id: any): Skin?
	for _, k in EvoConfig.Skins do
		if k.Id == id then
			return k
		end
	end
	return nil
end
-- いま つかって いる 見た目：false / true（進化）/ スキンの 名前
function EvoConfig.using(p: any, job: string): any
	local sk = EvoConfig.skin(((p or {}).SkinOn or {})[job])
	if sk and sk.Job == job and (p.Skins or {})[sk.Id] then
		return sk.Id
	end
	return ((p or {}).OwnedEvo or {})[job] == true and (p.EvoOn or {})[job] == true
end
-- その タイプで えらべる 見た目（false＝ノーマルが いつも 1ばんめ）
function EvoConfig.looks(p: any, job: string): { any }
	local out: { any } = { false }
	if ((p or {}).OwnedEvo or {})[job] then
		table.insert(out, true)
	end
	for _, k in EvoConfig.Skins do
		if k.Job == job and ((p or {}).Skins or {})[k.Id] then
			table.insert(out, k.Id)
		end
	end
	return out
end
-- つける／はずす（id＝タイプの 名前なら 進化、スキンの 名前なら スキン）
function EvoConfig.wear(p: any, id: any, on: boolean): boolean
	local sk = EvoConfig.skin(id)
	if sk then
		if not p.Skins[sk.Id] then
			return false
		end
		p.SkinOn[sk.Job] = on and sk.Id or nil
		p.EvoOn[sk.Job] = nil
		return true
	elseif typeof(id) ~= "string" or not p.OwnedEvo[id] then
		return false
	end
	p.EvoOn[id] = on and true or nil
	p.SkinOn[id] = nil
	return true
end

return EvoConfig
