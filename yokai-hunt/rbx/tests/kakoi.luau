-- 校舎の外囲い（Kakoi22）を本物の部品の作りで組み立てて確かめる。並びは /tmp/kakoi.json へ（下見は tools/kakoi_look.py）
local fs,rb,net=require("@lune/fs"),require("@lune/roblox"),require("@lune/serde")
local luau=require("@lune/luau")
local function load(p,env) return luau.load(fs.readFile(p),{environment=setmetatable(env,{__index=getfenv and getfenv() or _G}),debugName=p})() end
local base={}; for k,v in rb do base[k]=v end; base.math=math;base.string=string;base.table=table;base.ipairs=ipairs;base.pairs=pairs;base.setmetatable=setmetatable;base.print=print;base.error=error;base.tostring=tostring;base.type=type;base.next=next;base.select=select;base.assert=assert
base.Instance=rb.Instance
local D=load("src/shared/Stage22.luau",table.clone(base))
base.script={Parent={Config="c"}}; base.require=function() return {M=3.2} end
local K=load("src/shared/Kakoi22.luau",base)
local f=rb.Instance.new("Folder"); local kit={}
for n in D.mesh do local p=rb.Instance.new("MeshPart"); p.Name=n; p.TextureID='rbxassetid://'..n; rb.Instance.new("SurfaceAppearance").Parent=p; kit[n]=p end
local ks={}; local out={}
local function kf(n) ks[#ks+1]=n; return kit[n] end
K.build(f,kf,D.mesh)
local i=0
-- 写した部品の元の名を、置いた順に合わせる
local names={}
for _,n in ks do names[#names+1]=n end
local j=0
for _,p in f:GetChildren() do
 local c={p.CFrame:GetComponents()}; for k=1,3 do c[k]=math.round(c[k]*1e4)/1e4 end
 local src=nil; if p.ClassName=="MeshPart" then src=string.sub(p.TextureID,14); end
 local t=p:FindFirstChildOfClass("Texture")
 table.insert(out,{class=p.ClassName,src=src,cf=c,size={p.Size.X,p.Size.Y,p.Size.Z},color={p.Color.R,p.Color.G,p.Color.B},tex=t and t.Texture,tile=t and t.StudsPerTileU})
end
fs.writeFile("/tmp/kakoi.json",net.encode("json",{parts=out,wood=K.wood,mesh=D.mesh,list=D.list,set=D.set,calls=names}))

local n = { MeshPart = 0, Part = 0, WedgePart = 0 }
for _, o in out do n[o.class] += 1 end
assert(n.MeshPart == 25 and n.WedgePart == 4 and n.Part >= 15, "部品の数")
for _, o in out do for i, v in o.cf do assert(v == v and math.abs(v) < 5000) end; for _, v in o.size do assert(v > 0 and v < 2048) end end
for _, l in K.wood do assert(D.set[l[1]] or D.mesh[l[1]], l[1]); assert(l[2] < -5 or l[2] > 10 or l[3] < 390, "校舎の中に、木がある") end
print("校舎の囲い 合格", n.MeshPart, n.Part, n.WedgePart)
