"""公開の前に、全部の音が実際に読み込めるか確かめる。審査が済んでいない音は、端末で無音になる。
python3 tools/rbx_sounds_ok.py <universe> <place>　一つでも駄目なら、終了の値が 1"""
import os, re, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
s = open(f'{R}/rbx/src/shared/Assets.luau').read(); s = s[s.index('snd = {'):s.index('img = {')]
q = dict(re.findall(r'\["(\w+)"\] = (\d+)', s))
code = '''local L, l, bad = game:GetService("LogService"), {}, {}
for n, id in { %s } do local s = Instance.new("Sound") s.SoundId = "rbxassetid://" .. id s.Parent = game:GetService("SoundService") l[n] = s end
local t0 = os.clock()
repeat task.wait(0.5) local left = 0 for _, s in l do if not s.IsLoaded then left += 1 end end until left == 0 or os.clock() - t0 > 35
local n_ = 0
for n, s in l do n_ += 1 if not s.IsLoaded or s.TimeLength <= 0 then table.insert(bad, n) end end
table.sort(bad)
local why = {}
for _, m in L:GetLogHistory() do if string.find(m.message, "sound") or string.find(m.message, "Asset") then table.insert(why, m.message) end end
return "音 " .. n_ .. " 駄目 " .. #bad .. " " .. table.concat(bad, " ") .. "\\n" .. table.concat(why, "\\n")''' % ', '.join(f'["{k}"] = {v}' for k, v in q.items())
f = tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False); f.write(code); f.close()
o = subprocess.run([sys.executable, f'{R}/tools/rbx_exec.py', f.name, *sys.argv[1:3]], capture_output=True, text=True).stdout; os.unlink(f.name)
print(o); sys.exit(0 if ' 駄目 0 ' in o else 1)
