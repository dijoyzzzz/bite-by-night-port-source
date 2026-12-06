-- Bite by Night Full Port - round finite state machine (Phase 0).
-- No combat logic lives here. Only state, timing and validated transitions.

BBN = BBN or {}
BBN.FullPort = BBN.FullPort or {}

local FP = BBN.FullPort
local Round = FP.Round
local S = FP.State

util.AddNetworkString(FP.Net.STATE_CHANGED)

local VALID_TRANSITIONS = {
    [S.WAITING] = {
        [S.WAITING] = true,
        [S.INTERMISSION] = true,
    },
    [S.INTERMISSION] = {
        [S.INTERMISSION] = true,
        [S.ACTIVE] = true,
        [S.WAITING] = true,
    },
    [S.ACTIVE] = {
        [S.ACTIVE] = true,
        [S.ENDED] = true,
        [S.WAITING] = true,
    },
    [S.ENDED] = {
        [S.ENDED] = true,
        [S.WAITING] = true,
        [S.INTERMISSION] = true,
    },
}

local DURATION_KEY = {
    [S.INTERMISSION] = "IntermissionSeconds",
    [S.ACTIVE] = "ActiveSeconds",
    [S.ENDED] = "EndedSeconds",
}

function Round.CanTransition(fromState, toState)
    local row = VALID_TRANSITIONS[fromState]
    return row ~= nil and row[toState] == true
end

function Round.GetRemaining()
    if not Round.EndsAt or Round.EndsAt <= 0 then
        return 0
    end
    return math.max(0, Round.EndsAt - CurTime())
end

function Round.Broadcast()
    net.Start(FP.Net.STATE_CHANGED)
    net.WriteString(Round.State)
    net.WriteFloat(Round.GetRemaining())
    net.Broadcast()
end

function Round.SetState(newState, reason)
    if type(newState) ~= "string" then
        return false, "state must be a string"
    end
    if not VALID_TRANSITIONS[newState] then
        return false, "unknown state: " .. newState
    end

    local oldState = Round.State
    if not Round.CanTransition(oldState, newState) then
        return false, string.format("invalid transition: %s -> %s", tostring(oldState), newState)
    end

    Round.State = newState
    Round.StartedAt = CurTime()

    local key = DURATION_KEY[newState]
    local seconds = key and FP.Config.Round[key] or 0
    Round.EndsAt = (seconds and seconds > 0) and (CurTime() + seconds) or 0

    Round.Broadcast()
    hook.Run("BBN.FullPort.StateChanged", oldState, newState, reason or "")

    if FP.Config.Debug then
        print(string.format("[BBN Full Port] state %s -> %s (%s)", oldState, newState, tostring(reason)))
    end

    return true
end

function Round.GetState()
    return Round.State
end

local function reply(ply, text)
    if IsValid(ply) then
        ply:ChatPrint("[BBN] " .. text)
    else
        print("[BBN] " .. text)
    end
end

concommand.Add("bbn_full_state", function(ply, _cmd, args)
    if IsValid(ply) and not ply:IsAdmin() and not ply:IsSuperAdmin() then
        reply(ply, "Недостаточно прав.")
        return
    end

    local target = tostring(args[1] or ""):upper()
    if target == "" then
        reply(ply, "Состояние: " .. Round.State .. ". Использование: bbn_full_state <WAITING|INTERMISSION|ACTIVE|ENDED>")
        return
    end

    local ok, err = Round.SetState(target, "concommand")
    if not ok then
        reply(ply, "Ошибка: " .. err)
    end
end)

concommand.Add("bbn_full_status", function(ply, _cmd, _args)
    local remaining = math.floor(Round.GetRemaining())
    reply(ply, string.format("state=%s remaining=%ds", tostring(Round.State), remaining))
end)
