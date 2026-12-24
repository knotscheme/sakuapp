--!strict
-- 画像の ID（art/ の PNG を アップロードしたもの）
local function id(n: number): string
	return "rbxassetid://" .. tostring(n)
end

local Art = {
	Bg = {
		lab = id(115795486263321),
		roof = id(82055130867860),
		mine = id(132859025119491),
		-- タイプごとの ホームステージ
		volt = id(77465340246284),
		beast = id(88257289752405),
		flame = id(90654871636560),
		magnet = id(136131977878333),
		plant = id(127940706660366),
		rock = id(137148299750608),
		ice = id(86464831800971),
		slime = id(111849167024450),
		wind = id(70441508319826),
		galaxy = id(134000594809185),
		shadow = id(96295978542119),
		chrono = id(126943233693126),
		oni = id(136757582460353),
		melody = "rbxassetid://105554159211474",
		papillon = "rbxassetid://79830718415303",
		mirror = "rbxassetid://133895067977363",
		moon = id(120423977396947),
		duck = id(125340528699115),
		onigiri = id(112426984633536),
		hive = "rbxassetid://131539767825714",
		cathedral = "rbxassetid://117040805547782",
		moonlive = "rbxassetid://106022176734637",
		rush = "rbxassetid://107520686252092", -- スライム・ラッシュ
	},
	PracticeKey = id(117650893379489), -- 練習部屋の 看板
	Banner = id(116538816389871),
	Type = {
		flame = id(70958568849148),
		beast = id(93952111299609),
		magnet = id(132046513017863),
		slime = id(118013979833726),
		volt = id(117607160680377),
		plant = id(90870035265452),
		ice = id(84726001594910),
		rock = id(86107550035137),
		wind = "rbxassetid://104023147688386",
		galaxy = "rbxassetid://93437744201010",
		shadow = "rbxassetid://139988822445770",
		chrono = "rbxassetid://92857858217196",
		oni = "rbxassetid://132958469690898",
		melody = "rbxassetid://111348891512540",
		papillon = "rbxassetid://96682093079778",
		mirror = "rbxassetid://136932867240590",
	},
	-- ストーリー編ごとの ロード画面（16:9、なければ Char を 大きく 出す）
	Story = {
		beast = "rbxassetid://138036762918213",
		flame = "rbxassetid://86803646281490",
		magnet = "rbxassetid://116918638639725",
		galaxy = "rbxassetid://103401426537531",
		shadow = "rbxassetid://120674741919662",
		chrono = "rbxassetid://103940056009071",
		oni = "rbxassetid://95753465321599",
		melody = "rbxassetid://119766411216331",
		papillon = "rbxassetid://79070339492553",
		mirror = "rbxassetid://96644119539154",
		plant = "rbxassetid://101183821091843",
		rock = "rbxassetid://98775446320246",
		ice = "rbxassetid://120764300653751",
		volt = "rbxassetid://131523757098517",
		slime = "rbxassetid://92801329489626",
		wind = "rbxassetid://73959754110423",
		moon = "rbxassetid://99951031646832",
	} :: { [string]: string },
	-- キャラの イラスト（ガチャ・えらぶ 画面）
	Char = {
		magnet = "rbxassetid://91118166764358",
		shadow = "rbxassetid://137214415158877",
		chrono = "rbxassetid://127592748183884",
		oni = "rbxassetid://94754859231144",
		melody = "rbxassetid://139212115249686",
		papillon = "rbxassetid://84556331121406",
		mirror = "rbxassetid://111295988796052",
		slime = "rbxassetid://122755327994471",
		galaxy = "rbxassetid://102694280431286",
		volt = "rbxassetid://125497971842121",
		rock = "rbxassetid://108394885243908",
		plant = "rbxassetid://130521362837304",
		wind = "rbxassetid://75762948741577",
		beast = "rbxassetid://101639154300433",
		ice = "rbxassetid://138287804453302",
		flame = "rbxassetid://86100871975349",
	},
	-- ガチャ
	Gacha = {
		bg = "rbxassetid://94289776763286",
		bg2 = "rbxassetid://138964049758925", -- 時と鬼の門
		card = {
			[2] = "rbxassetid://93406563501070",
			[3] = "rbxassetid://109194400957615",
			[4] = "rbxassetid://96030439584166",
			[5] = "rbxassetid://117356896120564",
		},
	},
	Icon = {
		attack = id(102971651399691),
		special = id(104233484642094),
		jump = id(76346084608214),
		coin = id(84693638599335),
		timer = id(140057945875875),
		crown = id(93677375261943),
		trophy = id(129242659649713),
		bot = id(73399888410393),
		burst = id(135302152862912),
		shield = id(98193160185244),
		gem = id(112125811777610),
		gear = id(100417028138223),
	},
	-- UI 部品（アメコミ調）
	UI = {
		btn = {
			green = "rbxassetid://93365248406649",
			purple = "rbxassetid://78901496711654",
			red = "rbxassetid://125155040086307",
			yellow = "rbxassetid://80996369290670",
			blue = "rbxassetid://134711798836734",
			grey = "rbxassetid://119734515798155",
		},
		-- 手描きの 部品（バツ・プラス・スマホ・スタンプ・枠・ゲージ・メダル・盾）
		part = {
			close = "rbxassetid://116199531638139",
			plus = "rbxassetid://107050695405819",
			phone = "rbxassetid://125756661120463",
			stampbtn = "rbxassetid://79507540722561",
			box = "rbxassetid://120931501094878",
			select = "rbxassetid://89685089069277",
			bar = "rbxassetid://91398691441018",
			barfill = "rbxassetid://84803460317535",
			node = { "rbxassetid://129020585819711", "rbxassetid://77781452749768", "rbxassetid://133979248715001" }, -- クリア・いどめる・まだ
			diff = { "rbxassetid://128688064761757", "rbxassetid://97500853069391", "rbxassetid://106511737941166" },
		},
		-- ガチャの ボタンと バナー
		gacha = {
			gold = "rbxassetid://110678425770537",
			blue = "rbxassetid://119256174715253",
			green = "rbxassetid://85703138402760",
			lab = "rbxassetid://114590930276390",
			rift = "rbxassetid://111191165525017",
		},
		header = "rbxassetid://82056881249344",
		-- タイプ名の 帯（ない タイプは グレーの ボタン台を タイプ色で ぬる）
		plate = {
			beast = "rbxassetid://116101653563413",
			flame = "rbxassetid://87447636924782",
			magnet = "rbxassetid://125050477894521",
			plant = "rbxassetid://140736210557518",
			rock = "rbxassetid://94924020256187",
			ice = "rbxassetid://74359178915694",
			volt = "rbxassetid://84126020599026",
			slime = "rbxassetid://81974622826100",
			wind = "rbxassetid://109674957138538",
			galaxy = "rbxassetid://114044249289801",
			shadow = "rbxassetid://124467328752803",
			chrono = "rbxassetid://123337156901463",
			oni = "rbxassetid://88164337257902",
			melody = "rbxassetid://125227644557940",
			papillon = "rbxassetid://87900029357917",
			mirror = "rbxassetid://99601568010636",
		},
		tutorial = {
			"rbxassetid://110705704423220",
			"rbxassetid://83476339089495",
			"rbxassetid://109880653784117",
		},
		-- 遊び方の 絵（ページごと）
		tut = {
			move = "rbxassetid://83675607197656",
			smash = "rbxassetid://126353731843295",
			low = "rbxassetid://90106714766830",
			dash = "rbxassetid://130567730945114",
			guard = "rbxassetid://71025042425301",
			dive = "rbxassetid://126659449602475",
			ult = "rbxassetid://119130833271022",
			flow = "rbxassetid://116157767174834",
		},
		selectBg = "rbxassetid://97919096651503",
		meter = "rbxassetid://85584981944669",
		bg = "rbxassetid://123216551104142",
		card = {
			"rbxassetid://130782888888766", -- 赤
			"rbxassetid://95620066002091", -- 青
			"rbxassetid://81175939224520", -- 黄
			"rbxassetid://102198949491218", -- 緑
		},
		loading = "rbxassetid://86682696566211",
		-- オープニングの 絵（brk … カプセルを やぶる／run … にげる。キャラごと）
		op = {
			top = "rbxassetid://132070418042500",
			sleep = "rbxassetid://102803457125525",
			doc = "rbxassetid://92918810411396",
			brk = { beast = "rbxassetid://84725768700474", flame = "rbxassetid://73255093989868", magnet = "rbxassetid://80151373419617" },
			run = { beast = "rbxassetid://113329985554543", flame = "rbxassetid://81098737791503", magnet = "rbxassetid://85009063745126" },
		},
		-- けっか画面の 部品（tools は art/r_*.png）
		res = {
			wing = "rbxassetid://138017962644138",
			wingl = "rbxassetid://96543984344144",
			wings = "rbxassetid://139374343859039",
			wingsl = "rbxassetid://113162840758220",
			wingb = "rbxassetid://127918935888408",
			wingbl = "rbxassetid://95565098064510",
			star = "rbxassetid://135187815443942",
			slot = "rbxassetid://115915406897475",
			ribwin = "rbxassetid://96652039666537",
			riblose = "rbxassetid://74900131462478",
			crown = "rbxassetid://124997234697924",
			panel = "rbxassetid://86226437053671",
			orn = "rbxassetid://77765968933538",
			btn = "rbxassetid://130457538807584",
			rays = "rbxassetid://92213624176447",
			feather = "rbxassetid://82618780995543",
		},
		wipe = "rbxassetid://125774653468165",
		-- 絵文字の かわりの 小さな アイコン
		storyBg = "rbxassetid://78871843160953",
		ic = {
			story = "rbxassetid://91643230148041",
			quest = "rbxassetid://73839697506255",
			trophy2 = "rbxassetid://128592055186871",
			medal = "rbxassetid://109269012354190",
			vs = "rbxassetid://83932354878727",
			dna = "rbxassetid://136021284089482",
			flag = "rbxassetid://85179113014627",
			gift = "rbxassetid://133700758182521",
			coins = "rbxassetid://74094377632163",
			lock = "rbxassetid://106939793269432",
			star2 = "rbxassetid://109217120770122",
			goggles = "rbxassetid://70387098471037",
			left = "rbxassetid://104892061538932",
			right = "rbxassetid://130729349559958",
			clip = "rbxassetid://130416178860627",
			stopwatch = "rbxassetid://81278221747213",
		help = "rbxassetid://81135262465957",
		pad = "rbxassetid://108534358716798",
		check = "rbxassetid://82509310296460",
		music = "rbxassetid://123352251603612",
		star = "rbxassetid://122627285826027",
		door = "rbxassetid://130578932857642",
		aura = "rbxassetid://133241528187514",
		warn = "rbxassetid://114168165958829",
		dummy = "rbxassetid://114049347977318",
		avatar = "rbxassetid://138402266610702", -- アバターショップの ボタン
		pet = "rbxassetid://128363392177068",
		ride = "rbxassetid://97111696519133",
		power = "rbxassetid://74366520304610", -- 変身中
		wait = "rbxassetid://76535797182060",
		ko = "rbxassetid://110657091223222",
		fall = "rbxassetid://122065334502627",
		stage = "rbxassetid://111951700959140",
		shop = "rbxassetid://79020878213022",
		start = "rbxassetid://138921681855408",
		ready = "rbxassetid://123418907769503",
		-- 時と鬼の門（ガチャ）の 景品
		-- シーズンパス「月影」
		ps_icon = "rbxassetid://136609656728076",
		ps_ko = "rbxassetid://82468520506487",
		ps_aura = "rbxassetid://75052407857047",
		ps_back = "rbxassetid://102112556558971",
		ps_hat = "rbxassetid://127511179554459",
		ps_trail = "rbxassetid://85614668473570",
		ps_num = "rbxassetid://89533621145446",
		ko_sakura = "rbxassetid://115921369685168",
		ko_confetti = "rbxassetid://75678919238843",
		ko_gem = "rbxassetid://132954532667409",
		ko_goo = "rbxassetid://135284473972929",
		ko_hole = "rbxassetid://105985414069036",
		ko_ice = "rbxassetid://135926887027078",
		r_koclock = "rbxassetid://72301209638860",
		r_koclub = "rbxassetid://82918807800298",
		r_gear = "rbxassetid://81479761735402",
		r_taiko = "rbxassetid://110712028641995",
		r_horns = "rbxassetid://140328755091859",
		r_trailclock = "rbxassetid://119146260451671",
		r_hitgear = "rbxassetid://130203229496326",
		r_hittaiko = "rbxassetid://83505790285713",
		r_trailoni = "rbxassetid://125232338073631",
		r_num = "rbxassetid://97799856111972",
		odds = "rbxassetid://108600836620972",
		book = "rbxassetid://99917620109896",
		hist = "rbxassetid://88893104403865",
		r_title = "rbxassetid://73316743672545",
		},
		mark = {
			"rbxassetid://99410369285411",
			"rbxassetid://94463087695979",
			"rbxassetid://124932781700738",
			"rbxassetid://78686342320856",
		},
	},
}

-- ウインドの アイコン（専用の 絵が できるまでは うずまき）
Art.Type.wind = Art.Type.wind or Art.UI.ic.aura

-- スタンプの 絵
Art.Stamp = { -- 白ふち ステッカー
	gg = "rbxassetid://89662980897946",
	nice = "rbxassetid://121136729205641",
	thx = "rbxassetid://96882670639570",
	sorry = "rbxassetid://86909260372932",
	lol = "rbxassetid://75587393866432",
	wow = "rbxassetid://100419061056864",
	angry = "rbxassetid://91779778201525",
	cry = "rbxassetid://120037709027626",
	come = "rbxassetid://86013468260457",
	flex = "rbxassetid://128129512082673",
	cool = "rbxassetid://120336922921442",
	planet = "rbxassetid://126191773364720",
	shadowok = "rbxassetid://94144714624558",
	dna = "rbxassetid://126934912600823",
	coin = "rbxassetid://101243997410157",
}

-- スライム・ラッシュ（コインかせぎ）
-- VIPパスの しるし（頭の 右上。マゼンタ背景を ぬいた 立体ロゴ）
Art.Vip = "rbxassetid://139560970548271"

-- ダイヤ（虹色）
Art.Dia = {
	one = "rbxassetid://125123541968662",
	small = "rbxassetid://89258545365005",
	mid = "rbxassetid://114059805629476",
	large = "rbxassetid://113721317518863",
	huge = "rbxassetid://128487684056439",
	ticket = "rbxassetid://110368065908699",
	banner = "rbxassetid://122775054019110",
}
Art.Farm = {
	Banner = "rbxassetid://114540908411730",
	Icon = "rbxassetid://131540584553645",
}

-- 日替わりレイド
Art.Raid = {
	-- ボスの キービジュアル（16:9）
	Key = {
		gigarock = "rbxassetid://106059227005920",
		gigaice = "rbxassetid://72135858456442",
		nullmech = "rbxassetid://89912026419413",
	},
	-- ボスの 顔（まるい アイコン）
	Face = {
		gigarock = "rbxassetid://96060425170175",
		gigaice = "rbxassetid://106708449522646",
		nullmech = "rbxassetid://128682139389169",
	},
	Medal = "rbxassetid://91938605981528",
	Gate = "rbxassetid://139043641495221",
}
-- シーズンパス：背景と 限定アバターの 絵
Art.PassBg = "rbxassetid://104395183685194"
-- 3Dモデルの 顔（ストーリーの 敵。ボスは BossConfig.Face）
Art.News = "rbxassetid://110389330421369" -- 大きな お知らせの 絵
-- ペット（2 が ついて いるのは 進化した すがた）
Art.Pet = {
	slime = "rbxassetid://88488905393293",
	slime2 = "rbxassetid://126518607337209",
	wolf = "rbxassetid://92339287468740",
	wolf2 = "rbxassetid://123446434510311",
	fire = "rbxassetid://107581677024746",
	fire2 = "rbxassetid://71501022826582",
	bee = "rbxassetid://134302387801086",
	bee2 = "rbxassetid://92222225402095",
	rabbit = "rbxassetid://96085206298399",
	rabbit2 = "rbxassetid://89926849415367",
	dragon = "rbxassetid://86752201454527",
	dragon2 = "rbxassetid://108900160867898",
	egg = "rbxassetid://83456689472925",
	egg2 = "rbxassetid://131113055918096",
	news = "rbxassetid://139246673729656",
}
Art.Face3D = {
	beast = "rbxassetid://88327362255208",
	flame = "rbxassetid://129792125190194",
	magnet = "rbxassetid://100068761031896",
	slime = "rbxassetid://130740081512724",
	volt = "rbxassetid://90075924600276",
	plant = "rbxassetid://136306686279649",
	ice = "rbxassetid://81886758241089",
	rock = "rbxassetid://86224229421130",
	wind = "rbxassetid://76097705826364",
	galaxy = "rbxassetid://97838807685451",
	shadow = "rbxassetid://91522778919455",
	chrono = "rbxassetid://136941613097862",
	oni = "rbxassetid://99998814470675",
	melody = "rbxassetid://86328211201636",
	papillon = "rbxassetid://76006026122412",
	mirror = "rbxassetid://115539366964546",
}
Art.SkinFace = { moon = "rbxassetid://111072281617147", duck = "rbxassetid://116036607152351", onigiri = "rbxassetid://114778615946929", bee = "rbxassetid://138488204945153", glass = "rbxassetid://135078239064228", diva = "rbxassetid://72445926160733" } -- 顔アイコン（まる）
Art.Skin = { moon = "rbxassetid://136850333484091", moong = "rbxassetid://86261200327125", duck = "rbxassetid://107260689411696", onigiri = "rbxassetid://95249279991747", bee = "rbxassetid://108000300232547", glass = "rbxassetid://123767069287689", diva = "rbxassetid://134295845611223" }
Art.Item = {
	heal = "rbxassetid://83422231805174",
	power = "rbxassetid://131889954907844",
	speed = "rbxassetid://80915873269828",
	shield = "rbxassetid://119827707374272",
	bomb = "rbxassetid://104542044852918",
	slow = "rbxassetid://135857037283484",
	charge = "rbxassetid://77038367784273",
	rainbow = "rbxassetid://77325010715340",
}
Art.Offer = { bg = "rbxassetid://91778354363621", ult = "rbxassetid://70844133547614" } -- はじめての 人だけの お知らせ
-- 進化アバターの イラスト（タイプ → 絵）。まだ ない タイプは ふつうの 絵の まま
-- 期間イベント（お正月・週末）
Art.Event = {
	otoshi = "rbxassetid://114816830896128",
	plate = "rbxassetid://131427107891493",
	week = "rbxassetid://135295977688610",
	bg = "rbxassetid://129465459798053",
	kado = "rbxassetid://121768641637207",
	kagami = "rbxassetid://129002795259041",
	shime = "rbxassetid://99268991498289",
	lantern = "rbxassetid://111917042874804",
	board = "rbxassetid://126460281070612",
}
Art.Evo = {
	galaxy = "rbxassetid://124021506111156",
	oni = "rbxassetid://75752421471471",
	melody = "rbxassetid://71074057758967",
	papillon = "rbxassetid://82028889691566",
	mirror = "rbxassetid://134313764011997",
	chrono = "rbxassetid://139281697626143",
	shadow = "rbxassetid://83684335036067",
	wind = "rbxassetid://133686028380781",
	slime = "rbxassetid://104392662619830",
	volt = "rbxassetid://76900847122954",
	ice = "rbxassetid://132343249286858",
	beast = "rbxassetid://129110677415935",
	flame = "rbxassetid://95189293845869",
	magnet = "rbxassetid://118886816277669",
	plant = "rbxassetid://82234805335408",
	rock = "rbxassetid://105068692818592",
} :: { [string]: string }
-- いまの 見た目に あわせた キャラの 絵。using … EvoConfig.using の こたえ（false／true／スキンの 名前）
function Art.look(job: string, using: any): string
	return typeof(using) == "string" and Art.Skin[using] or using == true and Art.Evo[job] or Art.Char[job] or ""
end
-- オーラショップの 絵
Art.Aura = {
	moon = "rbxassetid://75052407857047",
	none = "rbxassetid://96918407227095",
	toxic = "rbxassetid://76629791651459",
	spark = "rbxassetid://117528012932536",
	frost = "rbxassetid://101564642722726",
	inferno = "rbxassetid://117903247106154",
	volt = "rbxassetid://100760948916735",
	void = "rbxassetid://91250290353315",
	rainbow = "rbxassetid://128324092078209",
	galaxy = "rbxassetid://133988047652490",
	shadow = "rbxassetid://135435135447078",
	chrono = "rbxassetid://138421970444656",
	oni = "rbxassetid://98222248134616",
	quake = "rbxassetid://112324803992291",
	glacier = "rbxassetid://129014487424234",
	nullcore = "rbxassetid://78385485517462",
	gold = "rbxassetid://86004550368893",
	neon = "rbxassetid://94558833647090",
	sakura = "rbxassetid://110289692782316",
}

return Art
