--!strict
-- ストーリー 最終ステージ せんようの ボス（見た目は StoryBossSets）。わざと 強さは Job の まま。
-- 奥義の あと しばらく 覚醒する：オーラ・色が かわる・すこし 大きく なる（強さは かわらない）
local BossConfig = {}

export type Boss = { Id: string, Name: string, Short: string, Main: string, Awake: string, Face: string, Float: boolean?, Quiet: boolean?, Fx: string? }

BossConfig.Scale = 1.12 -- ふだんの 大きさ
BossConfig.AwakeScale = 1.16 -- 覚醒中は さらに この ばい
BossConfig.Meter = 50 -- 奥義ゲージの さいしょ（覚醒が 見られる ように）

local function b(id: string, name: string, short: string, main: string, awake: string, face: string, float: boolean?): Boss
	return { Id = id, Name = name, Short = short, Main = main, Awake = awake, Face = "rbxassetid://" .. face, Float = float }
end
BossConfig.List = {
	b("bastion", "門番機バスティオン", "バスティオン", "ff9a2e", "ff3b2a", "108812443076351"),
	b("tesla", "雷帝テスラ", "テスラ", "8fdcff", "c274ff", "112016510684541"),
	b("tempest", "嵐の怪鳥テンペスト", "テンペスト", "7ff0ff", "ffe04a", "125806559360119"),
	b("rotwood", "朽ち木の主ロットウッド", "ロットウッド", "c8ff3a", "ff46c8", "74365034031272"),
	b("scrapking", "スクラップ・キング", "スクラップ・キング", "ffb52e", "ff4a30", "85459643865199"),
	b("meltdown", "溶鉱炉メルトダウン", "メルトダウン", "ff7a1a", "7fd4ff", "74234873846035"),
	b("rapidzero", "ラピッド・ゼロ", "ラピッド・ゼロ", "4ff0ff", "ff3a5c", "87493005068245"),
	b("mistral", "雷雲クラゲ ミストラル", "ミストラル", "fff27a", "ff6ae0", "122362146411181", true),
	b("astral", "星竜アストラル", "アストラル", "a8f0ff", "ffd75a", "127265567982540"),
	b("eclipse", "月食の騎士エクリプス", "エクリプス", "ffd56a", "ff2a3c", "140697711088475"),
	b("nullomega", "ヌル・オメガ", "ヌル・オメガ", "ff2f3a", "9a5cff", "102618653867105"),
	b("timebell", "時計塔の巨人タイムベル", "タイムベル", "7dffc0", "ff4a3c", "73157712595890"),
	b("tsuchigumo", "大蜘蛛ツチグモ", "ツチグモ", "c86bff", "ffa02e", "95688000631544"),
	b("noiseking", "雑音の王ノイズキング", "ノイズキング", "5cff4a", "ff3f8e", "126270392403407"),
	b("mantis", "鎌の女王マンティス・クイーン", "マンティス・クイーン", "ffa21e", "b04dff", "138459181862449"),
	b("jester", "鏡の道化師クラックジェスター", "クラックジェスター", "ff2a44", "46e6ff", "86835090795059"),
	b("kyubi", "九尾の黒狐", "九尾の黒狐", "4aa0ff", "ff3b2e", "82559752389849"),
}
-- Fx … わざの 色（進化アバターの テーマの 名前）。九尾は 青い 狐火
BossConfig.List[#BossConfig.List].Fx = "flame"
-- 仲間と 同じ わざを つかう ボスは、進化の 色で 見わけやすく
for _, b in BossConfig.List do
	b.Fx = b.Fx or (b.Id == "noiseking" and "melody" or b.Id == "jester" and "mirror" or nil)
end

local byId: { [string]: Boss } = {}
for _, x in BossConfig.List do
	byId[x.Id] = x
end

function BossConfig.get(id: any): Boss?
	return if typeof(id) == "string" then byId[id] else nil
end

-- 会話の 名前 → ボス
function BossConfig.byName(who: string): Boss?
	for _, x in BossConfig.List do
		if string.find(who, x.Short, 1, true) then
			return x
		end
	end
	return nil
end

return BossConfig
