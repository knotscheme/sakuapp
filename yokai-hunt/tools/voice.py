"""台詞の声を作る（VOICEVOX）。VOICEVOX エンジンを起動しておき、VV=http://… python tools/voice.py [名前…] → art/rbx/snd/vo_*.ogg
使う声は、規約で商用利用ができるものだけ。クレジット表記が要る（art/rbx/snd/CREDITS.txt と、ゲームの説明文）。"""
import os, sys, json, io, wave, subprocess, urllib.request, urllib.parse, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
VV = os.environ.get('VV', 'http://127.0.0.1:50021'); O = urllib.request.build_opener(urllib.request.ProxyHandler({}))
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/snd'; SR = 48000; R = np.random.default_rng(5)
# 名前: (声の番号, 読ませる文, 速さ, 高さ, 抑揚, 加工)。東北イタコ109（燈。里の長なので、年配の落ち着いた声へ寄せる）／玄野武宏11 ツンギレ40 悲しみ41／雀松朱司52
L = {
 'tomori1': (109, '霧の中で名前を呼ばれても、返事をしないで。', 1.04, -.05, .92, 'elder'),
 'tomori2': (109, '夜までに、戻ってきて。', 1.0, -.05, .95, 'elder'),
 'tomori3': (109, '気をつけて。', .98, -.05, .9, 'elder'),
 'yasuke1': (41, '……まだか。……まだ、こんのか。', .74, -.09, .8, 'oni'),
 'yasuke2': (11, '誰だ。……村の者か。', .78, -.10, 1.0, 'oni'),
 'yasuke3': (40, '約束したろうが！', .95, -.05, 1.5, 'rage'),
 'yasuke4': (41, '帰らせてくれ……。', .74, -.06, 1.1, 'half'),
 'yasuke5': (41, '……うちの子は、……飯、くえてるか。', .74, -.05, .95, 'man'),
 'nanashi1': (52, 'やすけ。', .80, -.05, .7, 'cloth'),
 'nanashi2': (52, 'くえている。', .82, -.05, .7, 'cloth'),
 # 二章：円慶＝麒ヶ島宗麟53、了念＝白上虎太郎12／三章：小夜＝東北きりたん108、おたき＝九州そら16、六郎太＝玄野武宏11
 'tomori4': (109, '……あの山のことは、聞いたことがないの。', .98, -.05, .85, 'elder'),
 'enkei1': (53, '……異議は、ないか。', .74, -.06, .9, 'oni'),
 'enkei2': (53, 'ある！ここに、ある！', .92, -.02, 1.6, 'rage'),
 'enkei3': (53, '……書いてくれ。十三人、いたと。', .80, -.04, 1.0, 'half'),
 'enkei4': (53, 'わたしは、反対だ。鐘は、おろさせぬ。', .88, -.03, 1.15, 'man'),
 'enkei5': (53, '名簿には、十二ではなく、十三と書け。', .90, -.03, 1.1, 'man'),
 'enkei6': (53, '……そうか。鐘は、なったか。', .80, -.03, .9, 'man'),
 'ryonen1': (12, '……えんけいさま。鐘を沈めたのは、わたしです。', .86, -.04, .8, 'man'),
 'ryonen2': (12, '止められませんでした。……せめて、鐘の中に、名を。', .84, -.04, .85, 'man'),
 'nanashi3': (52, 'えんけい。異議は、残った。', .82, -.05, .7, 'cloth'),
 'nanashi4': (52, '里まで、聞こえている。', .82, -.05, .7, 'cloth'),
 'rokurota1': (11, '俺は、ひとりもんだ。', .90, -.08, .75, 'near'),
 'otaki1': (16, '三つ目の節は、もう歌うんじゃないよ。', .90, -.09, .85, 'elder'),
 'otaki2': (16, '歌えば、あの子の父親が、思い出しちまう。', .90, -.09, .85, 'elder'),
 'sayo1': (108, '……だれか、きた。', .74, -.06, .6, 'ghost'),
 'sayo2': (108, 'よんで。……なまえを、よんで。', .76, -.04, .9, 'ghost'),
 'sayo3': (108, '……くらい。みずが、つめたい。', .76, -.03, .7, 'girl'),
 'sayo4': (108, 'よんだ？……おとう、ごはん、たいてる？', .86, 0, .95, 'girl'),
 'sayo5': (108, 'おとう。わたし、ここだよ。', .88, 0, .95, 'girl'),
 'nanashi5': (52, 'さよ。', .78, -.05, .7, 'cloth'),
 'nanashi6': (52, '毎晩、二人分だ。', .82, -.05, .7, 'cloth'),
 'rokurota2': (11, '……これは、どこで。', .86, -.09, .7, 'near'),
 'nanashi7': (52, '沼の底だ。', .84, -.05, .7, 'cloth'),
 'rokurota3': (11, 'そうか。', .84, -.10, .6, 'near'),
 'rokurota4': (11, '俺は、ひとりもんだ。なのに毎晩、ふたりぶん、たいちまう。', .90, -.09, .75, 'near'),
 'rokurota5': (11, 'さめたほうを捨てる時、いつも謝ってた。だれにかは、わからずに。', .88, -.09, .75, 'near'),
 'rokurota6': (11, '打つぞ。……離れてろ。煙が、目にはいる。', .86, -.09, .8, 'near'),
 'rokurota7': (41, '……さよ、か。', .76, -.08, .8, 'near'),
 # 章の終わりの、引きの場面
 'yasuke6': (41, '……おまえも、……呼ばれなかったのか。', .74, -.06, 1.0, 'half'),
 'nanashi9': (52, '……いま、だれか。', .82, -.05, .7, 'cloth'),
 'nanashi10': (52, 'だれかが、先に来ている。', .84, -.05, .7, 'cloth'),
 'sayo6': (108, '……よっつ、……やしろで、手をあわす。', .72, 0, .9, 'ghost'),
 'sayo7': (108, 'わたしのつぎは、……だれ？', .78, 0, 1.0, 'ghost'),
 # 始まりの映像。語り＝麒ヶ島宗麟53
 'kata1': (53, '国を守ってきた、五つの石が、砕けた。', .88, -.05, .85, 'near'),
 'kata2': (53, '霧が、村をひとつずつ、呑んでいく。', .88, -.05, .85, 'near'),
 'kata3': (53, '霧の中で名を呼ばれ、返事をした者は、帰ってこなかった。', .88, -.05, .85, 'near'),
 'kata4': (53, 'これは、名をなくした者の、話である。', .84, -.06, .8, 'near'),
 'tomori5': (109, '……生きて、いるの。', .92, -.05, .85, 'elder'),
 'tomori6': (109, 'あなた、名前は。', .96, -.05, .9, 'elder'),
 'nanashi11': (52, '……思い、出せない。', .80, -.05, .7, 'cloth'),
 'tomori7': (109, '……そう。', .84, -.06, .7, 'elder'),
 'tomori8': (109, 'なら、名無しと、呼ぶわ。', .94, -.05, .85, 'elder'),
 'nanashi8': (52, 'さよは、あんたの娘だ。', .84, -.05, .7, 'cloth'),
 # 書き物の朗読
 'tale_op1': (53, 'むかし、この国は、五つの大きな石に守られていた。……ある夜、石は残らず砕け、灰色の霧が、村をひとつずつ、呑んでいった。', .94, -.05, .9, 'near'),
 'tale_op2': (53, '霧の中では、だれかが名を呼ぶ。返事をした者は、そのまま、帰ってこない。……残った人々は、戸を閉め、声をひそめて暮らした。', .94, -.05, .9, 'near'),
 'tale_op3': (53, '最後の里、ひのさと。ほこらの前に、白い着物の者が倒れていた。自分の名も、顔も、思い出せない。里のおさ、ともりは、少し黙ってから、言った。なら、ななしと、呼ぶわ。', .94, -.05, .9, 'near'),
 'tale_a1': (53, '霧竹の森に、鬼が出る。ななしは、ひとり、森へ入った。……竹には、低い所に、斧の印。落ちていた紙には、子どもの字。おとうが、まよわないように。', .94, -.05, .9, 'near'),
 'tale_a2': (53, '森の奥に、だれもいない家があった。五人の家なのに、膳は、六つ。証文には、こうある。ひとりを、山へ。残る家族は、村が養う。', .94, -.05, .9, 'near'),
 'tale_a3': (53, '鬼は、木こりの、やすけだった。帰ると約束した家を、霧の中で、ずっと待ち続けていた。……名を呼ばれて、鬼は、人の声で答えた。', .94, -.05, .9, 'near'),
 'tale_a4': (53, 'うちの子は、飯、くえてるか。その答えは、里にあった。茶屋のハツは、いつも、ひとりぶん多く、団子を作る。だれのぶんなのかは、思い出せないまま。', .94, -.05, .9, 'near'),
 'tale_b1': (53, 'かねなし山の寺には、鐘が無かった。鐘の音を聞くと、忘れた名を、思い出す。だから、だれかが、鐘を隠した。', .94, -.05, .9, 'near'),
 'tale_b2': (53, '寺の書き付けには、僧十二人、異議なし、とある。けれど、座布団は、十三枚。最後まで、ひとりだけ、反対した僧がいた。えんけい、という。', .94, -.05, .9, 'near'),
 'tale_b3': (53, '鐘は、池の底に沈んでいた。内側に、のみで彫った文字。えんけい、ここに、いを、となう。……鐘を沈めた若い僧が、せめて、と残した、名だった。', .94, -.05, .9, 'near'),
 'tale_b4': (53, 'えんけいは、大天狗になって、山の上にいた。十三人いたと、書いてくれ。ななしは、その名を、帳面にしるした。鐘の音は、里まで届いた。', .94, -.05, .9, 'near'),
 'tale_c1': (53, '東の沼に、村がひとつ、沈んでいた。水が引くたびに、道が現れ、家が現れ、だれかの暮らしが、現れた。', .94, -.05, .9, 'near'),
 'tale_c2': (53, '村の子守唄は、三つ目の節だけ、墨で塗られていた。おたきは言う。歌えば、あの子の父親が、思い出しちまう。', .94, -.05, .9, 'near'),
 'tale_c3': (53, '消された節は、井戸の底で、待っている。鈴を順に鳴らすと、牛鬼が、子どもの声で言った。よんで。なまえを、よんで。……その子の名は、さよ。', .94, -.05, .9, 'near'),
 'tale_c4': (53, 'さよの父は、刀鍛冶の、ろくろうただった。娘のことは、忘れている。それでも毎晩、ふたりぶんの飯を、炊いていた。……膳は、いまも、二つ並んでいる。', .94, -.05, .9, 'near'),
 # 四章：お絹＝四国めたん2・ささやき36、糸乃＝東北ずん子107
 'itono1': (107, 'この谷の布だけは、どうしてか、捨てられないんです。', 0.92, -0.03, 0.85, 'near'),
 'okinu1': (2, '……切らせない。この糸は、まだ、織れる。', 0.78, -0.09, 0.9, 'witch'),
 'okinu2': (36, 'おいと……。どこへ、行ったの。', 0.76, -0.08, 0.9, 'witch'),
 'okinu3': (2, 'お願い。……このつるだけは、切らないで。', 0.8, -0.07, 1.05, 'witch'),
 'okinu4': (2, '一度だけ。……一度だけ、おいとの名を、書いたの。', 0.82, -0.07, 0.8, 'man'),
 'okinu5': (2, '夜が明ける前に、上から、わたしの名を書いた。', 0.84, -0.07, 0.8, 'man'),
 'okinu7': (36, '間に合ったはずなのに。……あの子の顔が、見られない。', 0.82, -0.06, 0.85, 'man'),
 'nanashi12': (52, 'おきぬ。つるは、織り上がった。', 0.82, -0.05, 0.7, 'cloth'),
 'okinu6': (2, '……おいとは。あの子は、わたしを、恨んでいたでしょう。', 0.8, -0.07, 0.8, 'man'),
 'nanashi13': (52, '孫の、その孫が、はぎれを、捨てられずにいる。', 0.84, -0.05, 0.7, 'cloth'),
 'okinu8': (36, '……灯りが、さんじゅういち。あなたの里の、紋でしょう。', 0.8, -0.07, 0.85, 'witch'),
 'nanashi14': (52, '里の家は、さんじゅう。……ひは、さんじゅういち。', 0.82, -0.05, 0.7, 'cloth'),
 'nanashi15': (52, 'おきぬは、一度だけ、妹の名を書いた。', 0.84, -0.05, 0.7, 'cloth'),
 'itono2': (107, '……そう。それでも、消して、自分の名にしたのね。', 0.86, -0.04, 0.75, 'near'),
 'itono3': (107, 'このつるの続きは、わたしが、織ります。', 0.9, -0.03, 0.85, 'near'),
 'itono4': (107, '着物、ほつれてる。……貸してください。繕いますから。', 0.92, -0.03, 0.85, 'near'),
 'tale_d1': (53, '西の谷は、大きな蜘蛛の巣に、覆われていた。粘らない糸だけを選び、ななしは、向こう岸の家へ渡った。', 0.94, -0.05, 0.9, 'near'),
 'tale_d2': (53, '祖母は麻の葉、母はうろこ、娘はつる。三人で、ひとがらずつ織った、長い反物。その最後のつるだけが、無かった。', 0.94, -0.05, 0.9, 'near'),
 'tale_d3': (53, '差し出す者を書く紙に、名がふたつ、重なっていた。姉のおきぬは、一度だけ、妹の名を書いた。そして夜が明ける前に、上から、自分の名を書いた。', 0.94, -0.05, 0.9, 'near'),
 'tale_d4': (53, 'じょろうぐもは、つるの袖だけを、最後までかばった。あの子は、わたしを、恨んでいたでしょう。……妹の子孫は、いまも、そのはぎれを、捨てられずにいる。', 0.94, -0.05, 0.9, 'near'),
}
def post(p, d=None): return O.open(urllib.request.Request(VV+p, data=json.dumps(d).encode() if d is not None else b'', headers={'Content-Type': 'application/json'}, method='POST')).read()
def flt(x, kind, *f): return sosfilt(butter(2, f if len(f) > 1 else f[0], kind, fs=SR, output='sos'), x)
def room(x, s, w, dark):
    n = int(s*SR); k = flt(R.normal(0, 1, n), 'low', dark)*np.exp(-np.arange(n)/SR*5.5/s); k[:int(.012*SR)] = 0; k /= np.sqrt((k**2).sum()); return np.pad(x, (0, n-1))+w*fftconvolve(x, k)
def lower(x, semi):  # 声の太さごと下げる：遅く回して、縮めた長さへ重ね合わせで戻す
    r = 2**(semi/12); q = np.interp(np.arange(0, len(x)-1, r), np.arange(len(x)), x); N, H = 2048, 512; w = np.hanning(N); out = np.zeros(int(len(q)*r)+N*2); nrm = out.copy(); p = 0; last = None; i = 0
    while i*H+N < len(out):
        a = int(i*H/r)
        if a+N+400 >= len(q): break
        if last is not None:  # 波の山が合う位置へずらす
            ref = q[last+H:last+H+800]; lo = max(0, a-300); c = np.correlate(q[lo:a+300+len(ref)], ref, 'valid') if len(ref) == 800 else [1]; a = lo+int(np.argmax(c))
        g = q[a:a+N]
        if len(g) < N: break
        out[i*H:i*H+N] += g*w; nrm[i*H:i*H+N] += w; last = a; i += 1
    return (out/np.maximum(nrm, .3))[:i*H]
def fit(n, *xs):
    o = np.zeros(n)
    for x in xs: m = min(n, len(x)); o[:m] += x[:m]
    return o
def treat(x, k):
    x = flt(x, 'high', 70); n = len(x)
    if k == 'near': return room(x+.25*flt(x, 'low', 260), .5, .10, 3000)
    if k == 'elder':  # 声の太さを少し下げ、かすれと、わずかなふるえを足す
        y = lower(x, -1.8); m = len(y); y = flt(y, 'low', 6500); e = flt(np.abs(y), 'low', 20); t = np.arange(m)/SR; y = y*(1+.07*np.sin(2*np.pi*5.2*t+1.5*np.sin(2*np.pi*.9*t)))+.28*np.maximum(e, 0)*flt(R.normal(0, 1, m), 'band', 1400, 5200); return room(y+.18*flt(y, 'low', 260), .45, .07, 2800)
    if k == 'cloth': return room(flt(x, 'low', 4200)+.4*flt(x, 'low', 240), .7, .12, 2200)  # 面布ごしの声
    if k == 'man': return room(x+.3*flt(x, 'low', 240), 1.6, .20, 2400)
    if k == 'girl': return room(flt(x, 'low', 5200), 1.9, .26, 2600)      # 井戸の底から届く、小さな声
    env = flt(np.abs(x), 'low', 18); t = np.arange(n)/SR
    if k == 'witch': y = fit(n, .95*x, .28*lower(x, -5)); return room(y+.10*env*flt(R.normal(0, 1, n), 'high', 2500), 2.0, .30, 2600)      # 声の下に、低いもう一人
    if k == 'ghost': y = fit(n, .7*x, .5*lower(x, -9)); y = y+.35*env*flt(R.normal(0, 1, n), 'band', 300, 1600); return room(y, 2.6, .42, 2000)      # 子どもの声の下に、獣の息
    if k == 'half': y = fit(n, .75*x, .55*lower(x, -5)); return room(y+.25*flt(y, 'low', 220), 2.0, .30, 2000)
    a, b = lower(x, -4), lower(x, -10); y = fit(n, .25*x, a, .75*b)  # 人の声の下に、太い喉を二つ重ねる
    y = y*(1+.35*np.sin(2*np.pi*31*t+2*np.sin(2*np.pi*3*t)))+.5*env*flt(R.normal(0, 1, n), 'band', 180, 900)
    y = np.tanh(y/np.abs(y).max()*(3.2 if k == 'rage' else 1.8)); y += .5*flt(y, 'low', 170)
    return room(y, 2.2, .34 if k == 'oni' else .28, 1700)
os.makedirs(OUT, exist_ok=True)
for name in sys.argv[1:] or L:
    sp, text, speed, pitch, into, kind = L[name]
    q = json.loads(post(f'/audio_query?speaker={sp}&text='+urllib.parse.quote(text)))
    q.update(speedScale=speed, pitchScale=pitch, intonationScale=into, prePhonemeLength=.08, postPhonemeLength=.25, outputSamplingRate=SR, outputStereo=False)
    w = wave.open(io.BytesIO(post(f'/synthesis?speaker={sp}', q))); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float)/32768
    y = treat(np.pad(x, (0, int(.1*SR))), kind); y /= np.abs(y).max(); y[-int(.1*SR):] *= np.linspace(1, 0, int(.1*SR))
    p = f'{OUT}/vo_{name}.wav'; o = wave.open(p, 'wb'); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((y*.89*32767).astype('<i2').tobytes()); o.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-af', 'loudnorm=I=-17:TP=-1.5', '-ar', '44100', '-c:a', 'libvorbis', '-q:a', '6', p[:-3]+'ogg'], check=True); os.remove(p)
    f = np.abs(np.fft.rfft(x*np.hanning(len(x)))); fr = np.fft.rfftfreq(len(x), 1/SR)
    def f0(z):
        r = []
        for i in range(0, len(z)-4096, 2400):
            g = z[i:i+4096]
            if np.sqrt((g**2).mean()) < .25*np.sqrt((z**2).mean())*1.5: continue
            c = np.correlate(g, g, 'full')[4095:]; lo, hi = SR//420, SR//45; j = lo+np.argmax(c[lo:hi]); r.append(SR/j) if c[j] > .4*c[0] else None
        return round(float(np.median(r))) if r else 0
    print(name, 'よみ', ''.join(m['text'] for a in q['accent_phrases'] for m in a['moras']), f'{len(y)/SR:.1f}秒 高さ {f0(x)}→{f0(y)}Hz', flush=True)
