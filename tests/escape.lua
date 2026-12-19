local function boot(percent)
    local game = {}
    local env = setmetatable({
        print = function() end,
        loadfile = percent and function() return function() return { RequiredPercent = percent } end end or loadfile,
        require = function()
            return { GetKismetSystemLibrary = function()
                return { IsStandalone = function(_, mode) return mode.standalone end }
            end }
        end,
        RegisterInitGameStatePostHook = function(cb) game.init = cb end,
        RegisterHook = function(path, cb)
            local name = path:match(":(.+)$")
            assert(not game[name])
            game[name] = cb
        end,
        LoopInGameThreadWithDelay = function(_, cb) assert(not game.tick); game.tick = cb end,
    }, { __index = _G })
    assert(loadfile("Mods/DumpsterEscape/scripts/main.lua", "t", env))()
    return game
end

local function param(value) return { get = function() return value end } end
local function valid() return true end
local function start(game, count, map, standalone)
    local state = {
        PlayerArray = {}, wins = 0, IsValid = valid, ["LevelHasStarted?"] = true, EscapeOpen = true,
        IsA = function(_, class) return class == "/Game/BP/BP_GameState.BP_GameState_C" end,
        GetAddress = function(self) return self end,
        GetFullName = function() return map or "/Game/Maps/Farm/Map_Farm_01.Map_Farm_01" end,
        RaccoonsWinThisLevel = function(self)
            assert(self.MissionSuccess)
            self.wins = self.wins + 1
            game.RaccoonsWinThisLevel(param(self))
        end,
    }
    for i = 1, count do state.PlayerArray[i] = { IsValid = valid, ["Escaped?"] = false } end
    game.init(param({ GameState = state, standalone = standalone }))
    return state
end

for _, case in ipairs({ {4, 3}, {8, 6}, {10, 8}, {2, 1, 50}, {5, 1, 1}, {250, 188} }) do
    local count, required, percent = table.unpack(case)
    local game = boot(percent)
    local state = start(game, count)
    for i = 1, required - 1 do state.PlayerArray[i]["Escaped?"] = true end
    game.tick()
    assert(state.wins == 0)
    state.EscapeOpen = false
    state.PlayerArray[required]["Escaped?"] = true
    game.tick()
    assert(state.wins == 0 and not state.MissionSuccess)
    state.EscapeOpen = true
    game.tick()
    game.tick()
    assert(state.wins == 1 and not state.PlayerArray[count]["Escaped?"])
end

local game = boot()
local state = start(game, 5)
local roster = state.PlayerArray
for i = 1, 3 do roster[i]["Escaped?"] = true end
roster[6] = { IsValid = valid, bOnlySpectator = true, ["Escaped?"] = true }
roster[7] = { IsValid = valid, bIsInactive = true, ["Escaped?"] = true }
game.tick()
assert(state.wins == 0)
roster[5].bIsInactive = true
game.tick()
assert(state.wins == 1)
local nextState = start(game, 4)
game.RaccoonsLoseThisLevel(param(state))
for i = 1, 3 do nextState.PlayerArray[i]["Escaped?"] = true end
nextState["LevelHasStarted?"] = false
game.tick()
assert(nextState.wins == 0)
nextState["LevelHasStarted?"] = true
game.tick()
assert(nextState.wins == 1)
for _, reason in ipairs({ "GameOver", "TravelCommitted", "RaccoonsWonTheLevel", "SinglePlayer", "loss", "lobby", "standalone", "win" }) do
    local s = start(game, 4, reason == "lobby" and "/Game/Maps/Map_Lobby.Map_Lobby", reason == "standalone")
    for i = 1, 3 do s.PlayerArray[i]["Escaped?"] = true end
    if reason == "loss" then game.RaccoonsLoseThisLevel(param(s))
    elseif reason == "win" then game.RaccoonsWinThisLevel(param(s))
    else s[reason] = true end
    game.tick()
    assert(s.wins == 0, reason)
end
local full = boot(100)
local s = start(full, 2)
s.PlayerArray[1]["Escaped?"] = true
full.tick()
s.PlayerArray[2]["Escaped?"] = true
full.tick()
assert(s.wins == 0, "vanilla handles full escape")
for _, bad in ipairs({0, 101, 1.5, "75"}) do assert(not boot(bad).init) end
print("escape: OK")
