-- Bite by Night Full Port - shared enums and stable IDs.
-- This file must stay free of gameplay logic.

BBN = BBN or {}
BBN.FullPort = BBN.FullPort or {}

local FP = BBN.FullPort

FP.Name = "Bite by Night Full Port"
FP.Version = "0.0.1"
FP.Realm = SERVER and "server" or "client"

FP.State = {
    WAITING = "WAITING",
    INTERMISSION = "INTERMISSION",
    ACTIVE = "ACTIVE",
    ENDED = "ENDED",
}

FP.Role = {
    KILLER = "killer",
    SURVIVOR = "survivor",
    SPECTATOR = "spectator",
}

FP.Team = {
    KILLERS = 1,
    SURVIVORS = 2,
    SPECTATORS = 3,
}

FP.Net = {
    STATE_CHANGED = "BBN.FullPort.StateChanged",
}

FP.Round = FP.Round or {}
FP.Round.State = FP.Round.State or FP.State.WAITING
FP.Round.StartedAt = FP.Round.StartedAt or 0
FP.Round.EndsAt = FP.Round.EndsAt or 0
FP.Round.TimeLeft = FP.Round.TimeLeft or 0
