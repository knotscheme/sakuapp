--!strict
-- 部屋と狩りで交わす御札の言葉。送るのは番号だけなので、受け取った人の言葉で見える
-- 日本語は絵（ui/fuda）に筆で書いてある。ほかの言葉は、字の無い札の上に載せる
local W = { cell = { 170, 256, 168, 248 }, cols = 6 }
W.ja = { "準備よし", "いくよ", "待って", "よろしく", "こっちだよ", "いくぞ", "助けて", "ありがとう", "すまない", "見事" }
W.of = {
	en = { "Ready", "Let's go", "Wait", "Good to meet you", "Over here", "Attack!", "Help!", "Thank you", "Sorry", "Well done" },
	ko = { "준비 완료", "가자", "기다려", "잘 부탁해", "이쪽이야", "공격!", "도와줘", "고마워", "미안해", "훌륭해" },
	zh = { "准备好了", "走吧", "等等", "请多关照", "这边", "上！", "救我", "谢谢", "抱歉", "漂亮" },
	zht = { "準備好了", "走吧", "等等", "請多關照", "這邊", "上！", "救我", "謝謝", "抱歉", "漂亮" },
	es = { "Listo", "Vamos", "Espera", "Un placer", "Por aquí", "¡Al ataque!", "¡Ayuda!", "Gracias", "Perdón", "Bien hecho" },
	pt = { "Pronto", "Vamos", "Espera", "Prazer", "Por aqui", "Atacar!", "Socorro!", "Obrigado", "Desculpa", "Muito bem" },
	fr = { "Prêt", "On y va", "Attends", "Enchanté", "Par ici", "À l'attaque !", "À l'aide !", "Merci", "Pardon", "Bien joué" },
	de = { "Bereit", "Los geht's", "Warte", "Freut mich", "Hierher", "Angriff!", "Hilfe!", "Danke", "Tut mir leid", "Gut gemacht" },
} :: { [string]: { string } }
W.blank = 11 -- 字の無い札
W.max = 16 -- 自分で書く言葉の長さ
-- その人の言葉。日本語なら nil（絵の字を使う）
function W.tongue(locale: string?): { string }?
	local l = string.lower(locale or "ja")
	local a = string.sub(l, 1, 2)
	if a == "ja" then return nil end
	if a == "zh" then return (string.find(l, "tw") or string.find(l, "hk") or string.find(l, "hant")) and W.of.zht or W.of.zh end
	return W.of[a] or W.of.en
end
function W.say(i: number, locale: string?): string return (W.tongue(locale) or W.ja)[i] end
-- "#5" なら御札の番号
function W.stamp(s: string): number? local n = tonumber(string.match(s, "^#(%d+)$") or ""); return n and W.ja[n] and n or nil end
-- 登録してよい言葉か（長さと、改行や印でないこと）。中身の良し悪しは、送る時に Roblox が見る
function W.fit(s: string): boolean
	if W.stamp(s) then return true end
	local n = utf8.len(s)
	return n ~= nil and n >= 1 and n <= W.max and string.sub(s, 1, 1) ~= "#" and not string.find(s, "%c") and string.find(s, "%S") ~= nil
end
return W
