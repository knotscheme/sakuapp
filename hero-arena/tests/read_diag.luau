-- 本番サーバーの しんだんログを よむ
local ds = game:GetService("DataStoreService"):GetDataStore("HA_Diag")
local ok, v = pcall(function() return ds:GetAsync("latest") end)
if not ok or typeof(v) ~= "table" then return "none " .. tostring(v) end
return ("job=%s t=%s\n"):format(tostring(v.job), tostring(v.t)) .. table.concat(v.log, "\n")
