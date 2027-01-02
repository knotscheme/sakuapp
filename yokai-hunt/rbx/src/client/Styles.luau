--!strict
-- 刀ごとの見せ方。色・太刀の光・散り物・音・奥義の立ち回り（数字は shared/Config、動きは tools/styles.py）
-- arc: { 傾き, 大きさ, 太さ, 右から左へ, 出る時刻 }  動きが右下から左上なら傾きは負
local rgb = Color3.fromRGB
local St = {}
St.mumei = {
	guard = "guard", color = rgb(255, 250, 236), ink = rgb(9, 8, 11), core = rgb(255, 255, 255), hot = rgb(255, 120, 64), deep = rgb(120, 10, 10), life = 0.16,
	arc = { slash1 = { 38, 5.6, 1.7, true, 0.27 }, slash2 = { 24, 5.8, 1.8, false, 0.24 }, slash3 = { 82, 6.4, 2.6, true, 0.41 } }, heavy = { 14, 8.2, 2.6, false, 0.99 },
	swing = { "swing", 0.7, 1 }, cut = { 1, 1 },
	ougi = { turn = 2.4, near = 2.1, clips = { { "slash1", 0.2 }, { "slash2", 0.2 } }, speed = 2.6, last = { "heavy", 0.98, 0.95, 3.0 } },
} :: any
-- 細く白い筆。斬った跡から紙がほどける
St.shiranagashi = {
	guard = "shiranagashi_guard", color = rgb(232, 242, 250), ink = rgb(120, 132, 142), core = rgb(255, 255, 255), hot = rgb(196, 226, 255), deep = rgb(60, 84, 120), life = 0.26, motes = "paper",
	arc = { shiranagashi_1 = { -34, 5.6, 0.7, true, 0.25 }, shiranagashi_2 = { -38, 5.7, 0.7, false, 0.25 }, shiranagashi_3 = { 8, 6.0, 0.7, true, 0.26 }, shiranagashi_4 = { 12, 7.6, 1.1, false, 0.42 } }, heavy = { 14, 8.4, 1.2, false, 0.99 },
	swing = { "swing_shiranagashi", 0.7, 1.12 }, cut = { 0.85, 1.14 },
	ougi = { turn = 2.9, near = 2.4, clips = { { "shiranagashi_1", 0.24 }, { "shiranagashi_2", 0.24 }, { "shiranagashi_3", 0.25 } }, speed = 2.4, last = { "shiranagashi_4", 0.32, 1.1, 2.6 } },
}
-- 煤けた太い筆。芯が赤く、斬り口から糸を吸う
St.uemura = {
	guard = "uemura_guard", color = rgb(158, 16, 26), ink = rgb(6, 4, 5), core = rgb(255, 110, 92), hot = rgb(214, 14, 28), deep = rgb(30, 0, 6), life = 0.22, motes = "soot", drain = true,
	arc = { uemura_1 = { -40, 6.0, 2.4, true, 0.39 }, uemura_2 = { 40, 6.0, 2.4, false, 0.39 }, uemura_3 = { 84, 7.0, 3.0, false, 0.52 } }, heavy = { 14, 8.2, 3.0, false, 0.99 },
	swing = { "swing_uemura", 0.75, 0.94 }, cut = { 1, 0.88 },
	ougi = { turn = 2.1, near = 1.9, clips = { { "uemura_1", 0.40 }, { "uemura_2", 0.40 } }, speed = 2.3, last = { "uemura_3", 0.54, 0.9, 2.2 } },
}
-- 朱の太い一筆が、上から落ちる。破れた油紙と雨
St.honeshigure = {
	guard = "honeshigure_guard", color = rgb(226, 74, 30), ink = rgb(44, 14, 8), core = rgb(255, 232, 204), hot = rgb(255, 86, 30), deep = rgb(90, 18, 6), life = 0.18, motes = "rain",
	arc = { honeshigure_1 = { 56, 6.4, 3.0, true, 0.34 }, honeshigure_2 = { -56, 6.4, 3.0, false, 0.38 }, honeshigure_3 = { 84, 7.6, 3.8, true, 0.57 } }, heavy = { 14, 8.2, 3.2, false, 0.99 },
	swing = { "swing_honeshigure", 0.8, 0.92 }, cut = { 1.05, 0.9 }, stamp = 1.4,
	ougi = { rain = true, turn = 0, near = 2.7, clips = { { "honeshigure_guard", 0 } }, speed = 1, last = { "honeshigure_3", 0.60, 0.95, 2.0 } },
}
-- 青白い、長く薄い弧。葉が巻き上がる
St.tsujikaze = {
	guard = "tsujikaze_guard", color = rgb(150, 214, 255), ink = rgb(14, 28, 40), core = rgb(244, 252, 255), hot = rgb(120, 208, 255), deep = rgb(20, 60, 110), life = 0.24, motes = "wind",
	arc = { tsujikaze_1 = { 7, 7.0, 1.0, true, 0.31 }, tsujikaze_2 = { -7, 7.0, 1.0, false, 0.31 }, tsujikaze_3 = { 4, 8.8, 1.5, true, 0.60 } }, heavy = { 14, 9.0, 1.6, false, 0.99 },
	swing = { "swing_tsujikaze", 0.75, 1.18 }, cut = { 0.9, 1.1 },
	ougi = { pass = 3, turn = 2.6, near = 3.6, clips = { { "tsujikaze_3", 0.44 } }, speed = 2.2, last = { "sheathe", 1.68, 1.35, 3.6 } },
}
-- 赤黒い、分厚い一撃。火の粉と土くれ
St.yakusoku = {
	guard = "yakusoku_guard", color = rgb(186, 26, 14), ink = rgb(8, 4, 4), core = rgb(255, 198, 116), hot = rgb(255, 58, 18), deep = rgb(70, 4, 0), life = 0.2, motes = "ember",
	arc = { yakusoku_1 = { -46, 7.4, 3.8, false, 0.52 }, yakusoku_2 = { 84, 8.4, 4.6, true, 0.64 } }, heavy = { 14, 9.0, 4.0, false, 0.99 },
	swing = { "swing_yakusoku", 0.95, 0.8 }, cut = { 1.15, 0.78 }, stamp = 1.8, quake = true,
	ougi = { slow = true, turn = 1.5, near = 2.2, clips = { { "yakusoku_1", 0.55 }, { "yakusoku_1", 0.55 } }, speed = 1.35, last = { "yakusoku_2", 0.68, 0.82, 2.3 } },
}
-- 斬るたびに黒い羽が逆立ち、鴉が飛び立つ
St.nureba = {
	guard = "nureba_guard", color = rgb(138, 116, 206), ink = rgb(10, 8, 18), core = rgb(236, 228, 255), hot = rgb(150, 98, 255), deep = rgb(34, 14, 84), life = 0.24, motes = "feather", tex = "fx_sl_nureba", crows = true,
	arc = { nureba_1 = { -28, 5.8, 1.9, true, 0.22 }, nureba_2 = { 30, 5.8, 1.9, false, 0.20 }, nureba_3 = { -44, 6.0, 2.0, true, 0.25 }, nureba_4 = { 20, 6.0, 2.0, false, 0.25 }, nureba_5 = { 5, 8.6, 2.8, true, 0.40 } }, heavy = { 14, 9.0, 2.8, false, 0.99 },
	swing = { "swing_nureba", 0.75, 1.1 }, cut = { 0.85, 1.12 },
	ougi = { crows = true, turn = 2.2, near = 2.3, clips = { { "nureba_1", 0.27 }, { "nureba_2", 0.27 }, { "nureba_3", 0.30 }, { "nureba_4", 0.30 } }, speed = 2.8, last = { "nureba_5", 0.48, 0.80, 2.5 } },
}
-- 七枚の刃が、扇のように空を薙ぐ。土煙と突風
St.yamaoroshi = {
	guard = "yamaoroshi_guard", color = rgb(232, 206, 150), ink = rgb(38, 30, 18), core = rgb(255, 246, 222), hot = rgb(255, 198, 88), deep = rgb(104, 62, 14), life = 0.24, motes = "gale", tex = "fx_sl_yamaoroshi", gust = true,
	arc = { yamaoroshi_1 = { -52, 7.6, 4.0, true, 0.45 }, yamaoroshi_2 = { 6, 8.2, 4.0, false, 0.30 }, yamaoroshi_3 = { 84, 9.0, 4.6, true, 0.60 } }, heavy = { 14, 9.4, 4.4, false, 0.99 },
	swing = { "swing_yamaoroshi", 0.95, 0.95 }, cut = { 1.08, 0.86 }, stamp = 1.6,
	ougi = { every = 3, slow = true, gust = true, turn = 1.05, near = 2.4, clips = { { "yamaoroshi_2", 0.36 }, { "yamaoroshi_1", 0.52 } }, speed = 1.25, last = { "yamaoroshi_3", 0.65, 0.85, 2.6 } },
}
-- 水の筋。突きは波紋を貫き、斬れば波が砕ける
St.mizukagami = {
	guard = "mizukagami_guard", color = rgb(142, 226, 214), ink = rgb(8, 52, 56), core = rgb(248, 255, 254), hot = rgb(64, 232, 206), deep = rgb(4, 62, 70), life = 0.26, motes = "water", tex = "fx_sl_mizukagami", ripple = true,
	arc = { mizukagami_1 = { 0, 6.2, 1.1, true, 0.17, thrust = 2.5 }, mizukagami_2 = { -24, 6.4, 2.6, true, 0.29 }, mizukagami_3 = { 26, 6.4, 2.6, false, 0.23 }, mizukagami_4 = { 0, 8.4, 1.6, true, 0.34, thrust = 3.4 } }, heavy = { 14, 9.0, 3.2, false, 0.99 },
	swing = { "swing_mizukagami", 0.85, 1.05 }, cut = { 0.92, 1.08 },
	ougi = { twin = true, turn = 1.9, near = 2.6, clips = { { "mizukagami_1", 0.24 }, { "mizukagami_3", 0.30 } }, speed = 2.2, last = { "mizukagami_4", 0.40, 0.64, 3.0 } },
}
-- 四筋の鉤爪が、裂いて毒を残す
St.yonaki = {
	guard = "yonaki_guard", color = rgb(178, 206, 92), ink = rgb(18, 14, 26), core = rgb(244, 255, 200), hot = rgb(174, 240, 48), deep = rgb(44, 58, 8), life = 0.22, motes = "venom", tex = "fx_sl_yonaki",
	arc = { yonaki_1 = { -12, 6.4, 3.2, false, 0.24 }, yonaki_2 = { 42, 6.4, 3.2, false, 0.28 }, yonaki_3 = { -46, 6.4, 3.2, true, 0.29 }, yonaki_4 = { 80, 8.0, 4.2, true, 0.47 } }, heavy = { 14, 8.6, 3.8, false, 0.99 },
	swing = { "swing_yonaki", 0.85, 0.96 }, cut = { 1, 0.94 },
	ougi = { legs = true, turn = 0, near = 2.8, clips = { { "yonaki_guard", 0 } }, speed = 1, last = { "yonaki_4", 0.54, 0.88, 2.4 } },
}
-- 白い糸が幾筋も走り、赤い巣が灯る。斬った所には、張りつめた糸が残る
St.hataori = {
	guard = "hataori_guard", color = rgb(244, 240, 236), ink = rgb(22, 10, 14), core = rgb(255, 250, 246), hot = rgb(255, 64, 48), deep = rgb(96, 6, 14), life = 0.28, motes = "silk", tex = "fx_sl_hataori",
	arc = { hataori_1 = { 6, 6.8, 2.6, false, 0.21 }, hataori_2 = { -6, 6.8, 2.6, true, 0.21 }, hataori_3 = { 70, 6.6, 2.8, true, 0.29 }, hataori_4 = { -82, 8.4, 3.8, false, 0.45 } }, heavy = { 14, 9.0, 3.4, false, 0.99 },
	swing = { "swing_hataori", 0.8, 1.06 }, cut = { 0.95, 1.06 },
	ougi = { star = true, turn = 2.513, near = 2.7, clips = { { "hataori_1", 0.29 }, { "hataori_2", 0.29 } }, speed = 2.6, last = { "hataori_4", 0.52, 0.88, 2.6 } },
}
-- 九つの尾を引く筆。斬り口に狐火が残る
St.kyubi = {
	guard = "kyubi_guard", color = rgb(214, 246, 250), ink = rgb(20, 44, 70), core = rgb(240, 254, 255), hot = rgb(120, 226, 240), deep = rgb(36, 96, 176), life = 0.26, motes = "foxfire", tex = "fx_sl_kyubi",
	arc = { kyubi_1 = { -55, 6.4, 2.8, false, 0.24 }, kyubi_2 = { -46, 6.4, 2.8, true, 0.24 }, kyubi_3 = { -19, 6.8, 2.8, false, 0.16 }, kyubi_4 = { 80, 8.4, 3.8, true, 0.45 } }, heavy = { 14, 9.0, 3.4, false, 0.99 },
	swing = { "swing_kyubi", 0.8, 1.04 }, cut = { 0.95, 1.05 },
	ougi = { fires = 4, rise = 2.0, turn = 2.3, near = 2.3, clips = { { "kyubi_1", 0.32 }, { "kyubi_2", 0.33 }, { "kyubi_3", 0.22 } }, speed = 2.4, last = { "kyubi_4", 0.52, 0.88, 2.6 } },
}
-- 氷の羽が逆立つ弧。斬った所に、紅い芯の氷の椿が咲く
St.hyoka = {
	guard = "hyoka_guard", color = rgb(214, 236, 252), ink = rgb(16, 24, 42), core = rgb(244, 251, 255), hot = rgb(156, 212, 250), deep = rgb(54, 96, 158), life = 0.28, motes = "hana", tex = "fx_sl_hyoka",
	arc = { hyoka_1 = { 6, 6.8, 2.9, false, 0.22 }, hyoka_2 = { 55, 6.8, 3.0, true, 0.27 }, hyoka_3 = { 50, 7.4, 3.4, false, 0.42 }, hyoka_4 = { 80, 8.6, 4.0, true, 0.51 } }, heavy = { 14, 9.4, 3.4, false, 0.99 },
	swing = { "swing_hyoka", 0.85, 1.0 }, cut = { 0.95, 1.08 },
	ougi = { turn = 2.4, near = 2.4, clips = { { "hyoka_1", 0.31 }, { "hyoka_2", 0.33 }, { "hyoka_3", 0.47 } }, speed = 2.5, last = { "hyoka_4", 0.57, 0.85, 2.6 } },
}
-- 車輪の弧。輻が折れて燃え、斬った地に二筋の轍が残る
St.wadachi = {
	guard = "wadachi_guard", color = rgb(255, 176, 112), ink = rgb(26, 10, 8), core = rgb(255, 232, 196), hot = rgb(255, 104, 38), deep = rgb(112, 20, 8), life = 0.28, motes = "ember", tex = "fx_sl_wadachi",
	arc = { wadachi_1 = { 55, 6.8, 3.2, true, 0.34 }, wadachi_2 = { 50, 6.8, 3.2, false, 0.35 }, wadachi_3 = { 14, 7.6, 3.4, true, 0.44 }, wadachi_4 = { 80, 8.8, 4.2, true, 0.56 } }, heavy = { 14, 9.4, 3.4, false, 0.99 },
	swing = { "swing_wadachi", 0.85, 0.96 }, cut = { 1, 0.96 },
	ougi = { rise = 1.05, turn = 2.4, near = 2.5, clips = { { "wadachi_1", 0.38 }, { "wadachi_2", 0.39 }, { "wadachi_3", 0.49 } }, speed = 2.5, last = { "wadachi_4", 0.61, 0.85, 2.7 } },
}
-- 割れた岩の弧。琥珀のひびが走り、斬った地が裂ける
St.yatsuka = {
	guard = "yatsuka_guard", color = rgb(226, 176, 104), ink = rgb(16, 13, 11), core = rgb(255, 228, 164), hot = rgb(255, 164, 52), deep = rgb(84, 46, 12), life = 0.30, motes = "soot", tex = "fx_sl_yatsuka",
	arc = { yatsuka_1 = { -55, 6.8, 3.6, false, 0.44 }, yatsuka_2 = { -46, 6.8, 3.6, true, 0.42 }, yatsuka_3 = { 80, 8.8, 4.6, true, 0.61 } }, heavy = { 14, 9.4, 3.8, false, 0.99 },
	swing = { "swing_yatsuka", 0.9, 0.9 }, cut = { 1.05, 0.88 },
	ougi = { rise = 0.62, turn = 2.2, near = 2.4, clips = { { "yatsuka_1", 0.48 }, { "yatsuka_2", 0.46 } }, speed = 2.5, last = { "yatsuka_3", 0.65, 0.9, 2.5 } },
}
-- 背骨の弧。棘突起が内へ並び、継ぎ目から鬼火が漏れる
St.muen = {
	guard = "muen_guard", color = rgb(150, 236, 224), ink = rgb(10, 16, 18), core = rgb(230, 255, 248), hot = rgb(60, 226, 216), deep = rgb(12, 74, 82), life = 0.32, motes = "foxfire", tex = "fx_sl_muen",
	arc = { muen_1 = { -55, 7.4, 3.8, false, 0.42 }, muen_2 = { 14, 8.4, 3.8, true, 0.48 }, muen_3 = { 80, 9.4, 4.6, true, 0.61 } }, heavy = { 14, 10.2, 4.0, false, 0.99 },
	swing = { "swing_muen", 0.95, 0.9 }, cut = { 1.05, 0.86 },
	ougi = { rise = 1.05, turn = 2.3, near = 2.6, clips = { { "muen_1", 0.46 }, { "muen_2", 0.53 } }, speed = 2.6, last = { "muen_3", 0.65, 0.9, 2.7 } },
}
-- 砕ける波の弧。刃の縁に灯りが走り、内側で波がしらが巻く
St.kumoi = {
	guard = "kumoi_guard", color = rgb(150, 206, 246), ink = rgb(14, 15, 21), core = rgb(236, 247, 255), hot = rgb(96, 186, 255), deep = rgb(30, 44, 78), life = 0.32, motes = "soot", tex = "fx_sl_kumoi", sanju = true,
	arc = { kumoi_1 = { 78, 8.4, 4.4, false, 0.40 }, kumoi_2 = { 8, 8.8, 4.2, true, 0.36 }, kumoi_3 = { 6, 9.0, 1.5, false, 0.46, thrust = 3.4 } }, heavy = { 14, 10.2, 4.2, false, 0.99 },
	swing = { "swing_kumoi", 0.95, 0.95 }, cut = { 1.06, 0.90 }, stamp = 1.15,
	ougi = { rise = 1.05, turn = 2.3, near = 2.6, clips = { { "kumoi_1", 0.42 }, { "kumoi_2", 0.40 }, { "kumoi_3", 0.48 } }, speed = 2.5, last = { "kumoi_1", 0.43, 0.70, 2.75 } },
}
St.kaeribi = {
	guard = "kaeribi_guard", color = rgb(196, 226, 236), ink = rgb(10, 18, 30), core = rgb(255, 240, 200), hot = rgb(255, 164, 62), deep = rgb(20, 58, 84), life = 0.32, motes = "ember", tex = "fx_sl_kaeribi",
	arc = { kaeribi_1 = { -55, 7.2, 3.8, false, 0.34 }, kaeribi_2 = { 10, 7.4, 3.6, true, 0.35 }, kaeribi_3 = { 66, 7.8, 3.8, false, 0.46 }, kaeribi_4 = { 80, 9.2, 4.6, true, 0.58 } }, heavy = { 14, 10.0, 4.0, false, 0.99 },
	swing = { "swing_kaeribi", 0.95, 0.95 }, cut = { 1.05, 0.90 }, stamp = 1.1,
	ougi = { rise = 1.05, turn = 2.3, near = 2.6, clips = { { "kaeribi_1", 0.38 }, { "kaeribi_2", 0.38 }, { "kaeribi_3", 0.49 } }, speed = 2.5, last = { "kaeribi_4", 0.61, 0.88, 2.7 } },
}
-- 障子の弧。桟が弧に沿って走り、破れた紙から灯りが射す
St.shirasawari = {
	guard = "shirasawari_guard", color = rgb(255, 214, 148), ink = rgb(16, 12, 12), core = rgb(255, 246, 224), hot = rgb(255, 184, 96), deep = rgb(96, 50, 18), life = 0.28, motes = "paper", tex = "fx_sl_shirasawari",
	arc = { shirasawari_1 = { -46, 6.6, 3.0, true, 0.24 }, shirasawari_2 = { 6, 6.8, 3.0, false, 0.22 }, shirasawari_3 = { 55, 6.8, 3.0, true, 0.28 }, shirasawari_4 = { 0, 8.4, 1.8, true, 0.34, thrust = 3.4 } }, heavy = { 14, 9.2, 3.2, false, 0.99 },
	swing = { "swing_shirasawari", 0.85, 1.0 }, cut = { 0.95, 1.05 },
	ougi = { rise = 0.95, turn = 2.0, near = 2.4, clips = { { "shirasawari_1", 0.32 }, { "shirasawari_2", 0.31 }, { "shirasawari_3", 0.34 } }, speed = 2.5, last = { "shirasawari_2", 0.31, 0.7, 2.6 } },
}
-- 細い弧に、糸でつないだ灯りが並ぶ。斬った所に、小さな灯籠がともる
St.yuibi = {
	guard = "yuibi_guard", color = rgb(255, 226, 178), ink = rgb(14, 18, 34), core = rgb(255, 244, 220), hot = rgb(255, 168, 72), deep = rgb(132, 52, 12), life = 0.30, motes = "ember", tex = "fx_sl_yuibi",
	arc = { yuibi_1 = { 55, 6.4, 2.4, true, 0.28 }, yuibi_2 = { -46, 6.2, 2.4, true, 0.24 }, yuibi_3 = { 14, 7.2, 2.6, true, 0.44 }, yuibi_4 = { -82, 8.4, 3.4, false, 0.45 } }, heavy = { 14, 9.2, 3.0, false, 0.99 },
	swing = { "swing_yuibi", 0.85, 1.0 }, cut = { 0.95, 1.02 },
	ougi = { rise = 1.2, turn = 2.3, near = 2.4, clips = { { "yuibi_1", 0.34 }, { "yuibi_2", 0.32 }, { "yuibi_3", 0.49 } }, speed = 2.4, last = { "yuibi_4", 0.52, 0.88, 2.6 } },
}
-- 長い白髪が、墨の筆のように弧を払う。熱がこもるほど、朱から金へ
St.guren = {
	guard = "guren_guard", color = rgb(255, 120, 40), ink = rgb(16, 8, 8), core = rgb(255, 224, 150), hot = rgb(255, 96, 28), deep = rgb(150, 20, 8), life = 0.30, motes = "ember", tex = "fx_sl_guren", homura = true,
	arc = { guren_1 = { 55, 6.8, 3.4, true, 0.24 }, guren_2 = { -16, 7.0, 3.4, false, 0.27 }, guren_3 = { 66, 7.2, 3.6, false, 0.33 }, guren_4 = { 80, 8.8, 4.4, true, 0.53 } }, heavy = { 14, 9.8, 3.8, false, 0.99 },
	swing = { "swing_guren", 0.95, 1.0 }, cut = { 1.05, 0.92 }, stamp = 1.2,
	ougi = { rise = 1.30, turn = 2.2, near = 2.5, clips = { { "guren_1", 0.30 }, { "guren_2", 0.33 }, { "guren_3", 0.38 } }, speed = 2.4, last = { "guren_4", 0.56, 0.85, 2.7 } },
}
-- 陽子の衣「妖狐・狐火」に付く刀。赤い狐火が、刃のあとへ流れる
St.mukaebi = {
	guard = "mukaebi_guard", color = rgb(255, 128, 92), ink = rgb(26, 8, 10), core = rgb(255, 234, 196), hot = rgb(255, 78, 44), deep = rgb(150, 16, 16), life = 0.32, motes = "ember", tex = "fx_sl_mukaebi",
	arc = { mukaebi_1 = { -55, 8.2, 4.4, false, 0.24 }, mukaebi_2 = { 10, 8.8, 4.4, true, 0.27 }, mukaebi_3 = { 66, 8.4, 4.3, false, 0.235 }, mukaebi_4 = { 80, 10.6, 5.4, true, 0.45 } }, heavy = { 14, 10.0, 4.2, false, 0.99 },
	swing = { "swing_mukaebi", 0.95, 1.0 }, cut = { 1.05, 0.98 }, stamp = 1.1,
	ougi = { rise = 1.10, turn = 2.3, near = 2.6, clips = { { "mukaebi_1", 0.25 }, { "mukaebi_2", 0.28 }, { "mukaebi_3", 0.245 } }, speed = 2.3, last = { "mukaebi_4", 0.46, 0.86, 2.7 } },
}
-- 段数えの刀。月の色と、段ごとに上る音
St.meigen = { -- 夜鳴きの刀。弦の光の色
	guard = "meigen_guard", color = rgb(196, 234, 255), ink = rgb(12, 18, 32), core = rgb(240, 251, 255), hot = rgb(104, 196, 255), deep = rgb(30, 62, 104), life = 0.30, tex = "fx_sl_meigen",
	arc = { meigen_1 = { -10, 7.4, 3.8, true, 0.29 }, meigen_2 = { -48, 7.4, 3.8, false, 0.29 }, meigen_3 = { 55, 7.6, 3.8, true, 0.33 }, meigen_4 = { 74, 9.0, 4.0, true, 0.52 } }, heavy = { 14, 10.2, 4.2, false, 0.99 },
	swing = { "swing_meigen", 0.95, 1.0 }, cut = { 1.0, 1.06 }, stamp = 1.1,
	ougi = { rise = 1.15, turn = 2.3, near = 2.7, clips = { { "meigen_1", 0.29 }, { "meigen_2", 0.29 }, { "meigen_3", 0.33 } }, speed = 2.4, last = { "meigen_4", 0.52, 0.86, 2.7 } },
}
St.jusanya = {
	guard = "jusanya_guard", color = rgb(255, 232, 176), ink = rgb(16, 16, 30), core = rgb(255, 250, 230), hot = rgb(240, 196, 104), deep = rgb(52, 50, 96), life = 0.30, tex = "fx_sl_jusanya",
	arc = { jusanya_1 = { -50, 7.4, 3.8, true, 0.28 }, jusanya_2 = { -14, 7.4, 3.8, false, 0.30 }, jusanya_3 = { 55, 7.6, 3.8, true, 0.33 }, jusanya_4 = { -82, 9.0, 4.0, false, 0.50 } }, heavy = { 14, 10.2, 4.2, false, 0.99 },
	swing = { "swing_jusanya", 0.95, 1.0 }, cut = { 1.05, 0.98 }, stamp = 1.1,
	ougi = { rise = 1.15, turn = 2.3, near = 2.7, clips = { { "jusanya_1", 0.28 }, { "jusanya_2", 0.30 }, { "jusanya_3", 0.33 } }, speed = 2.4, last = { "jusanya_4", 0.50, 0.86, 2.7 } },
}
-- 点呼の刀。夕焼けの色と、鐘
St.yugane = {
	guard = "yugane_guard", color = rgb(255, 176, 104), ink = rgb(22, 14, 20), core = rgb(255, 236, 184), hot = rgb(255, 138, 58), deep = rgb(110, 30, 30), life = 0.32, motes = "ember", tex = "fx_sl_yugane",
	arc = { yugane_1 = { -16, 7.4, 3.8, false, 0.33 }, yugane_2 = { 55, 7.4, 3.8, true, 0.35 }, yugane_3 = { 50, 7.8, 3.9, false, 0.42 }, yugane_4 = { 6, 8.8, 1.5, false, 0.55, thrust = 3.4 } }, heavy = { 14, 10.2, 4.2, false, 0.99 },
	swing = { "swing_yugane", 0.95, 0.95 }, cut = { 1.06, 0.88 }, stamp = 1.1,
	ougi = { rise = 1.20, turn = 2.3, near = 2.6, clips = { { "yugane_1", 0.34 }, { "yugane_2", 0.36 }, { "yugane_3", 0.43 } }, speed = 2.5, last = { "yugane_4", 0.55, 0.84, 2.7 } },
}
St.hatsuhi = {
	guard = "hatsuhi_guard", color = rgb(255, 238, 222), ink = rgb(26, 8, 8), core = rgb(255, 250, 236), hot = rgb(255, 104, 48), deep = rgb(150, 24, 12), life = 0.28, motes = "ember", tex = "fx_sl_hatsuhi",
	arc = { hatsuhi_1 = { 55, 6.8, 3.2, true, 0.28 }, hatsuhi_2 = { 50, 6.6, 3.0, false, 0.30 }, hatsuhi_3 = { 14, 7.6, 3.4, true, 0.44 }, hatsuhi_4 = { 80, 8.6, 4.2, true, 0.51 } }, heavy = { 0, 10.5, 2.6, false, 0.99 },
	swing = { "swing_hatsuhi", 0.9, 1.0 }, cut = { 1.0, 0.98 },
	ougi = { rise = 1.45, turn = 2.2, near = 2.4, clips = { { "hatsuhi_1", 0.34 }, { "hatsuhi_2", 0.37 }, { "hatsuhi_3", 0.49 } }, speed = 2.4, last = { "hatsuhi_4", 0.57, 0.85, 2.6 } },
}
-- 画面から、壊れた絵が前へ走る。太刀の弧は出さない（Glitch）
St.pc = {
	guard = "pc_guard", color = rgb(0, 236, 255), ink = rgb(12, 10, 30), core = rgb(240, 255, 255), hot = rgb(255, 24, 170), deep = rgb(60, 40, 220), life = 0.18, glitch = true,
	arc = { pc_1 = { 0, 5, 1, true, 0.33 }, pc_2 = { 0, 5, 1, false, 0.36 }, pc_3 = { 0, 6, 1, true, 0.50 } }, heavy = { 0, 8, 1.4, false, 0.97 },
	swing = { "swing_pc", 0.9, 1.0 }, cut = { 0.7, 1.2 },
	ougi = { type = true, rise = 1.74, turn = 0, near = 4.2, clips = { { "pc_guard", 0 } }, speed = 1, last = { "pc_3", 0.52, 0.8, 4.6 } },
}
-- 伝説の四振り。絵・粒・技は Shinken
St.kaminari = {
	shin = "kaminari", guard = "kaminari_guard", color = rgb(196, 186, 255), ink = rgb(16, 12, 34), core = rgb(250, 248, 255), hot = rgb(150, 126, 255), deep = rgb(52, 34, 128), life = 0.30, tex = "fx_ken_kaminari",
	arc = { kaminari_1 = { -50, 6.6, 3.6, true, 0.14 }, kaminari_2 = { -20, 6.8, 3.6, false, 0.19 }, kaminari_3 = { 40, 7.0, 3.6, true, 0.23 }, kaminari_4 = { 66, 8.4, 4.0, true, 0.51 } }, heavy = { 14, 6.6, 4.0, false, 0.99 },
	swing = { "swing_kaminari", 0.95, 1.05 }, cut = { 1.05, 1.08 }, stamp = 1.3,
	ougi = { rise = 1.15, turn = 2.3, near = 2.7, clips = { { "kaminari_1", 0.16 }, { "kaminari_2", 0.21 }, { "kaminari_3", 0.25 } }, speed = 2.3, last = { "kaminari_4", 0.53, 0.86, 2.7 } },
}
St.naraku = {
	shin = "naraku", guard = "naraku_guard", color = rgb(96, 190, 255), ink = rgb(8, 12, 22), core = rgb(224, 248, 255), hot = rgb(46, 150, 255), deep = rgb(10, 44, 120), life = 0.34, tex = "fx_ken_naraku", quake = true,
	arc = { naraku_1 = { -48, 7.4, 4.0, false, 0.45 }, naraku_2 = { 4, 7.8, 4.0, true, 0.46 }, naraku_3 = { 64, 8.8, 4.6, true, 0.65 } }, heavy = { 14, 6.8, 4.2, false, 0.99 },
	swing = { "swing_naraku", 1.0, 0.86 }, cut = { 1.15, 0.84 }, stamp = 1.9,
	ougi = { slow = true, rise = 1.15, turn = 1.9, near = 2.8, clips = { { "naraku_1", 0.50 }, { "naraku_2", 0.52 } }, speed = 1.7, last = { "naraku_3", 0.70, 0.82, 2.8 } },
}
St.namidaame = {
	shin = "namidaame", guard = "namidaame_guard", color = rgb(255, 176, 180), ink = rgb(28, 6, 12), core = rgb(255, 240, 240), hot = rgb(232, 46, 66), deep = rgb(110, 8, 24), life = 0.32, tex = "fx_ken_namidaame",
	arc = { namidaame_1 = { -20, 6.4, 3.2, true, 0.24 }, namidaame_2 = { 24, 6.4, 3.2, false, 0.09 }, namidaame_3 = { -46, 6.6, 3.2, true, 0.28 }, namidaame_4 = { 10, 6.8, 3.2, false, 0.25 }, namidaame_5 = { 4, 8.4, 3.8, true, 0.31 } }, heavy = { 14, 6.2, 3.6, false, 0.99 },
	swing = { "swing_namidaame", 0.85, 1.1 }, cut = { 0.95, 1.12 },
	ougi = { rise = 1.0, turn = 2.2, near = 2.5, clips = { { "namidaame_1", 0.27 }, { "namidaame_2", 0.13 }, { "namidaame_3", 0.32 }, { "namidaame_4", 0.30 } }, speed = 2.5, last = { "namidaame_5", 0.36, 0.84, 2.6 } },
}
St.ieji = {
	shin = "ieji", guard = "ieji_guard", color = rgb(255, 190, 104), ink = rgb(28, 12, 4), core = rgb(255, 244, 214), hot = rgb(255, 128, 38), deep = rgb(120, 36, 6), life = 0.34, tex = "fx_ken_ieji",
	arc = { ieji_1 = { -40, 7.0, 3.8, true, 0.28 }, ieji_2 = { 30, 7.0, 3.8, false, 0.23 }, ieji_3 = { 60, 7.4, 3.9, true, 0.26 }, ieji_4 = { 62, 8.6, 4.2, true, 0.54 } }, heavy = { 14, 6.6, 4.0, false, 0.99 },
	swing = { "swing_ieji", 0.95, 0.96 }, cut = { 1.05, 0.96 }, stamp = 1.4,
	ougi = { rise = 1.15, turn = 2.3, near = 2.7, clips = { { "ieji_1", 0.31 }, { "ieji_2", 0.26 }, { "ieji_3", 0.30 } }, speed = 2.3, last = { "ieji_4", 0.56, 0.86, 2.7 } },
}
-- 奥義と無双の切り込みの、筆の傾き
for k, v in { kaminari = -58, naraku = 70, namidaame = -18, ieji = 30, mumei = -24, shiranagashi = 8, uemura = 42, honeshigure = -76, tsujikaze = -4, yakusoku = 74, nureba = -50, yamaoroshi = 26, mizukagami = -12, yonaki = 58, hataori = 4, kyubi = -34, hyoka = -8, yuibi = 18, wadachi = 34, yatsuka = -62, muen = 66, kaeribi = -70, kumoi = 36, shirasawari = -16, hatsuhi = 12, guren = -44, mukaebi = -28, yugane = 48, jusanya = -40, meigen = 20, pc = 0 } do (St :: any)[k].brush = v end
function St.of(p: Player): any return St[(p:GetAttribute("Blade") or "mumei") :: string] or St.mumei end
return St
