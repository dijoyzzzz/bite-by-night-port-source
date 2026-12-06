-- Bite by Night Full Port - shared bootstrap.
-- Loaded on both realms by init.lua / cl_init.lua. Safe against double include.

BBN = BBN or {}
BBN.FullPort = BBN.FullPort or {}

if BBN.FullPort.SharedLoaded then
    return
end
BBN.FullPort.SharedLoaded = true

include("core/sh_enums.lua")
include("core/sh_config.lua")
