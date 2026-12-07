local Options = ... or {}
local Directory: string = shared.VapeDeveloper and "repprivate" or "repsix"
local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)

if shared.vape then
    pcall(function()
        shared.vape:Uninject()
    end)
    shared.vape = nil
end

if Queue and not shared.RepTeleportQueued then
    shared.RepTeleportQueued = true
    local Source: string = 'game:HttpGet("https://raw.githubusercontent.com/EyesOnAK/repsix/main/repsix/init.lua", true)'
    local Script: string = `loadstring({Source}, "init")()`
    pcall(Queue, Script)
end

local vape = loadstring(readfile(`{Directory}/guis/new.lua`), "newgui")(Options)
shared.vape = vape
_G.vape = vape
if getgenv then
    getgenv().used_init = true
end

local function RunFile(RelPath: string)
    local FullPath = `{Directory}/{RelPath}`
    if isfile(FullPath) then
        local Chunk, Err = loadstring(readfile(FullPath), RelPath)
        if not Chunk then
            warn(`[repsix] Failed to compile {RelPath}: {Err}`)
            return
        end
        Chunk()
    end
end

RunFile("games/universal.lua")

local startPlace = game.PlaceId
RunFile(`games/{startPlace}.lua`)
if vape.Place and vape.Place ~= startPlace then
    RunFile(`games/{vape.Place}.lua`)
end

if not vape.Loaded then
    vape:Load()
end

return vape
