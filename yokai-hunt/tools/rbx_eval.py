"""公開した場所の中で、短い Luau を動かして確かめる。python3 tools/rbx_eval.py <universe> <place> <file.luau>。手元の client の部品は part("Puppet") で読める"""
import json, os, re, sys, time, urllib.request
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/rbx/src/client/'; U, P, F = sys.argv[1:4]; A = 'https://apis.roblox.com/cloud/v2/'
mods = ''.join(f"SRC['{f[:-5]}']=function(script,require)\n{open(R+f).read().replace('--!strict', '')}\nend\n" for f in ('Fx.luau', 'Sounds.luau', 'Aura.luau', 'Dangle.luau', 'Blaze.luau', 'Kami.luau', 'Puppet.luau'))
src = 'local SRC, cache = {}, {}\n'+mods+'''local out = {} local function say(...) local t = {} for _, v in {...} do t[#t+1] = tostring(v) end out[#out+1] = table.concat(t, " ") end
local par = setmetatable({ WaitForChild = function(_, n) return n end }, { __index = function(_, n) return n end })
local real = require local function part(m) if type(m) ~= "string" then return real(m) end if cache[m] == nil then cache[m] = SRC[m]({ Parent = par }, part) end return cache[m] end
if not workspace.CurrentCamera then local c = Instance.new("Camera") c.Parent = workspace workspace.CurrentCamera = c end
local ok, e = xpcall(function()
'''+open(F).read()+'''
end, function(e) return tostring(e) .. debug.traceback() end)
if not ok then say("✗", e) end return table.concat(out, "\\n")'''
def req(m, url, b=None):
    with urllib.request.urlopen(urllib.request.Request(url, data=b, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'}), timeout=60) as f: return json.loads(f.read() or b'{}')
t = req('POST', f'{A}universes/{U}/places/{P}/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '60s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(2); t = req('GET', f'{A}{path}?view=BASIC')
print(t['state'], t.get('error', '')); [print(v) for v in (t.get('output') or {}).get('results', [])]
