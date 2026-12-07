--!nocheck

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if getgenv then
    getgenv().used_init = true
end

local Directory: string = shared.VapeDeveloper and "repprivate" or "repsix"
local Options = ... or {}

local cloneref = cloneref or function(Reference: any) return Reference end
local isfile = isfile or function(File: string): boolean
    local Success, Result = pcall(function()
        return readfile(File)
    end)
    return Success and Result ~= nil and Result ~= ""
end

local HttpService: HttpService = cloneref(game:GetService("HttpService"))

local REPO = "EyesOnAK/repsix"
local BRANCH = "main"

local function EnsureFolders(FilePath: string): ()
    local parts = string.split(FilePath, "/")
    local current = ""
    for i = 1, #parts - 1 do
        current = current == "" and parts[i] or (current .. "/" .. parts[i])
        if not isfolder(current) then
            makefolder(current)
        end
    end
end

local function DownloadFile(Commit: string, RepoPath: string, RelPath: string): boolean
    local Success, Body = pcall(function()
        return game:HttpGet(`https://raw.githubusercontent.com/{REPO}/{Commit}/{RepoPath}`, true)
    end)

    if Success and type(Body) == "string" then
        local FilePath: string = `{Directory}/{RelPath}`
        EnsureFolders(FilePath)
        if not isfile(FilePath) or readfile(FilePath) ~= Body then
            writefile(FilePath, Body)
        end
        return true
    end

    return false
end

for _, Folder: string in {
    Directory,
    `{Directory}/games`,
    `{Directory}/guis`,
    `{Directory}/libraries`,
    `{Directory}/profiles`,
    `{Directory}/assets`,
    `{Directory}/replays`,
    `{Directory}/replay-data`,
} do
    if not isfolder(Folder) then
        makefolder(Folder)
    end
end

if not (shared.VapeDeveloper or shared.RepDeveloper) then
    local Commit: string? = Options.Commit
    if not Commit then
        local Success, Result = pcall(function()
            return game:HttpGet(`https://api.github.com/repos/{REPO}/commits/{BRANCH}`, true)
        end)

        if Success then
            local SuccessJSON, JSON = pcall(HttpService.JSONDecode, HttpService, Result)
            if SuccessJSON and type(JSON) == "table" and JSON.sha then
                Commit = JSON.sha
            end
        end
    end

    local NewUser: boolean = not isfile(`{Directory}/commit.txt`) or #listfiles(Directory) < 4 or not isfile(`{Directory}/main.lua`)
    if Commit and (NewUser or readfile(`{Directory}/commit.txt`) ~= Commit) then
        local Success, TreeResult = pcall(function()
            return game:HttpGet(`https://api.github.com/repos/{REPO}/git/trees/{Commit}?recursive=1`, true)
        end)

        local Updated = false
        if Success then
            local SuccessJSON, TreeJSON = pcall(HttpService.JSONDecode, HttpService, TreeResult)
            if SuccessJSON and type(TreeJSON) == "table" and type(TreeJSON.tree) == "table" then
                local AllOk = true
                for _, item in TreeJSON.tree do
                    if item.type ~= "blob" or type(item.path) ~= "string" then
                        continue
                    end

                    local relPath: string = item.path:gsub("^src/", ""):gsub("^repsix/", ""):gsub("^repsix/", "")
                    local wanted = relPath == "main.lua"
                        or relPath == "features.json"
                        or relPath == "packages.json"
                        or relPath == "replay-materials.json"
                        or relPath:find("^games/") ~= nil
                        or relPath:find("^guis/") ~= nil
                        or relPath:find("^libraries/") ~= nil
                        or relPath:find("^profiles/") ~= nil
                        or relPath:find("^assets/") ~= nil
                        or relPath:find("^replays/") ~= nil
                        or relPath:find("^replay%-data/") ~= nil

                    if not wanted then
                        continue
                    end
                    if not NewUser and relPath:find("^profiles/") and isfile(`{Directory}/{relPath}`) then
                        continue
                    end

                    if not DownloadFile(Commit, item.path, relPath) then
                        AllOk = false
                    end
                end
                Updated = AllOk
            end
        end

        if Updated then
            warn(`[repsix] Successfully updated to {Commit}`)
            writefile(`{Directory}/commit.txt`, Commit)
        else
            warn(`[repsix] Failed to update to {Commit}`)
        end
    end
end

return loadstring(readfile(`{Directory}/main.lua`), "main")(Options)
