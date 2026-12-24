--!strict
-- 対戦中に おちて くる アイテム。数字は ここだけ（強さは 売らない：お金では 買えない）
local ItemConfig = {}

-- W … 出やすさ、Time … ききめの 長さ（秒）
ItemConfig.List = {
	{ Id = "heal", Name = "回復ドリンク", Short = "％回復", Color = Color3.fromRGB(90, 230, 120), W = 22, Heal = 30 },
	{ Id = "power", Name = "パワーダンベル", Short = "攻撃アップ", Color = Color3.fromRGB(255, 90, 80), W = 20, Time = 8, Mul = 1.3 },
	{ Id = "speed", Name = "スピードシューズ", Short = "スピードアップ", Color = Color3.fromRGB(80, 170, 255), W = 20, Time = 8, Mul = 1.35 },
	{ Id = "shield", Name = "バリア", Short = "1回だけ防ぐ", Color = Color3.fromRGB(110, 200, 255), W = 12 },
	{ Id = "bomb", Name = "ミュータント爆弾", Short = "次の強攻撃が爆発", Color = Color3.fromRGB(255, 150, 50), W = 12, Damage = 10, Launch = 1.3, Radius = 9 },
	{ Id = "slow", Name = "スロー時計", Short = "相手がスロー", Color = Color3.fromRGB(180, 110, 255), W = 7, Time = 3 },
	{ Id = "charge", Name = "奥義チャージ", Short = "奥義ゲージ+50%", Color = Color3.fromRGB(255, 210, 60), W = 7, Meter = 50 },
	-- ふつうには 出ない：1試合に 1回だけ。攻撃を 当てて わる
	{ Id = "rainbow", Name = "虹色カプセル", Short = "変身！", Color = Color3.fromRGB(255, 255, 255), W = 0, Time = 10, Hp = 30 },
} :: { any }

ItemConfig.First = 8 -- 試合が はじまって から 1こ目まで（秒）
ItemConfig.Every = 15 -- つぎの アイテムまで
ItemConfig.Max = 2 -- 場に 出る 数
ItemConfig.Warn = 2 -- 地面に 印が 出てから おちはじめるまで
ItemConfig.Fall = 0.8 -- おちる 時間
ItemConfig.Life = 10 -- おちてから 消えるまで
ItemConfig.Blink = 3 -- 消える まえに 点滅
ItemConfig.RainbowLife = 16
ItemConfig.RainbowAt = { 0.35, 0.55 } -- 試合の 長さの どの あたりで 虹色カプセルが 出るか
ItemConfig.Help = 0.45 -- まけて いる 人の 近くに おちる わりあい
ItemConfig.Reach = { X = 2.9, Y = 4.4 } -- ひろえる きょり
ItemConfig.Invuln = { Hit = 0.6, Ult = 1.4 } -- バリアが われた あとの むてき
-- 爆弾の まきぞえ
ItemConfig.Blast = { Damage = 8, Base = 42, Growth = 85, Angle = 50, Fx = "boom", Blast = true }

local by: { [string]: any } = {}
local total = 0
for _, x in ItemConfig.List do
	by[x.Id] = x
	total += x.W
end
function ItemConfig.get(id: any): any
	return by[id]
end
-- r … 0〜1
function ItemConfig.pick(r: number): string
	local t = r * total
	for _, x in ItemConfig.List do
		t -= x.W
		if x.W > 0 and t <= 0 then
			return x.Id
		end
	end
	return "heal"
end

return ItemConfig
