-- Bite by Night Full Port - shared configuration.
-- Values live here so gameplay modules never hard-code balance numbers.

BBN = BBN or {}
BBN.FullPort = BBN.FullPort or {}

local FP = BBN.FullPort

FP.Config = {
    Identity = {
        Name = "Bite by Night Full Port",
        Version = "0.0.1",
        Scaffold = true,
    },

    Round = {
        IntermissionSeconds = 35,
        ActiveSeconds = 360,
        EndedSeconds = 10,
        MinimumPlayers = 2,
    },

    Map = {
        DefaultMap = "gm_construct",
    },

    Debug = false,
}

return FP.Config
