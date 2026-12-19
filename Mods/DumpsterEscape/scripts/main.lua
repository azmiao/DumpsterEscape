local function log(message, ...)
    print(string.format("[DumpsterEscape] " .. message .. "\n", ...))
end

local scriptDir = assert(debug.getinfo(1, "S").source:match("^@(.*[/\\])"))
local loadConfig = loadfile(scriptDir .. "config.lua", "t", {})
local ok, config
if loadConfig then ok, config = pcall(loadConfig) end
local percent = ok and type(config) == "table" and config.RequiredPercent
if type(percent) ~= "number" or percent % 1 ~= 0 or percent < 1 or percent > 100 then
    log("Disabled: expected RequiredPercent (1–100) in config.lua.")
    return
end

local UEHelpers = require("UEHelpers")
local STATE = "/Game/BP/BP_GameState.BP_GameState_C"
local round
local registered = false

local function finish(context)
    if round and context:get():GetAddress() == round.state:GetAddress() then round = nil end
end

local function checkEscape()
    local current = round
    if not current then return end
    local state = current.state
    if not state:IsValid() or state.GameOver or state.TravelCommitted or state.RaccoonsWonTheLevel then
        round = nil
        return
    end
    if state["LevelHasStarted?"] ~= true or state.EscapeOpen ~= true or state.SinglePlayer then return end

    local roster = state.PlayerArray
    local players, escaped = 0, 0
    for i = 1, #roster do
        local player = roster[i]
        if player and player:IsValid() and not player.bIsInactive and not player.bOnlySpectator then
            players = players + 1
            if player["Escaped?"] == true then escaped = escaped + 1 end
        end
    end
    if players == 0 then return end
    local required = (players * percent + 99) // 100
    if current.players ~= players or current.escaped ~= escaped then
        current.players, current.escaped = players, escaped
        log("ESCAPE_PROGRESS players=%d escaped=%d required=%d", players, escaped, required)
    end
    -- Leave a full-roster win to the normal CheckEscapeSuccessProgress branch.
    if escaped < required or escaped == #roster then return end
    round = nil
    log("ESCAPE_WIN players=%d escaped=%d required=%d", players, escaped, required)
    state.MissionSuccess = true
    state:RaccoonsWinThisLevel()
end

RegisterInitGameStatePostHook(function(context)
    round = nil
    local mode = context:get()
    local state = mode.GameState
    if not state or not state:IsValid() or not state:IsA(STATE) then return end
    if UEHelpers.GetKismetSystemLibrary():IsStandalone(mode) or state:GetFullName():find("/Map_Lobby.", 1, true) then return end
    if not registered then
        RegisterHook(STATE .. ":RaccoonsWinThisLevel", finish)
        RegisterHook(STATE .. ":RaccoonsLoseThisLevel", finish)
        LoopInGameThreadWithDelay(250, checkEscape)
        registered = true
    end
    round = { state = state }
    log("ESCAPE_WORLD state=%s", state:GetFullName())
end)

log("Ready: RequiredPercent=%d", percent)
