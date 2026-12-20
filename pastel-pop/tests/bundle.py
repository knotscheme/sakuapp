import re,json,sys
import os
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src') + '/'
mods={'Types':'shared/Types.luau','Validate':'shared/Validate.luau','RateLimiter':'shared/RateLimiter.luau','RemoteRegistry':'shared/Remotes/RemoteRegistry.luau',
'GameConfig':'shared/Config/GameConfig.luau','WeaponConfig':'shared/Config/WeaponConfig.luau','GachaConfig':'shared/Config/GachaConfig.luau','SpecialConfig':'shared/Config/SpecialConfig.luau','StageConfig':'shared/Config/StageConfig.luau',
'Wands':'shared/Wands.luau','Img':'shared/Img.luau',
'DataService':'server/Services/DataService.luau','EconomyService':'server/Services/EconomyService.luau','GachaService':'server/Services/GachaService.luau',
'RoomService':'server/Services/RoomService.luau','MatchService':'server/Services/MatchService.luau','CombatService':'server/Services/CombatService.luau','ArenaService':'server/Services/ArenaService.luau','ProgressConfig':'shared/Config/ProgressConfig.luau','ProgressService':'server/Services/ProgressService.luau','Bling':'shared/Bling.luau','CostumeConfig':'shared/Config/CostumeConfig.luau','CostumeService':'server/Services/CostumeService.luau','Costume':'shared/Costume.luau','PassService':'server/Services/PassService.luau','BotService':'server/Services/BotService.luau'}
def fix(s):
    return re.sub(r'require\([^\n]*?WaitForChild\("(\w+)"\)\)',r'__req("\1")',s)
out=['local __M, __C = {}, {}','local function __req(n) if __C[n]==nil then __C[n]=__M[n]() end return __C[n] end']
for n,p in mods.items():
    body=fix(open(SRC+p,encoding='utf-8').read())
    body=body.replace('local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")','local Shared = nil')
    body=body.replace('local Shared = ReplicatedStorage:WaitForChild("Shared")','local Shared = nil')
    body=body.replace('local Shared = script.Parent.Parent\n','local Shared = nil\n')
    out.append(f'__M["{n}"] = function()\n{body}\nend')
out.append(open(sys.argv[1],encoding='utf-8').read())
open('bundle.luau','w',encoding='utf-8').write('\n'.join(out))
