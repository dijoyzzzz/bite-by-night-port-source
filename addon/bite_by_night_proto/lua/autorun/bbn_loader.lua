-- Bite by Night: Prototype loader
-- Shared config first, then server round logic or client HUD.

-- The legacy prototype must not run inside the full port gamemode.
if engine and engine.ActiveGamemode and engine.ActiveGamemode() == "bitebynight" then
    return
end

if SERVER then
    AddCSLuaFile("bbn/sh_config.lua")
    AddCSLuaFile("bbn/cl_hud.lua")

    AddCSLuaFile("entities/bbn_beartrap/shared.lua")
    AddCSLuaFile("entities/bbn_beartrap/cl_init.lua")

    AddCSLuaFile("weapons/weapon_bbn_springtrap.lua")
    AddCSLuaFile("weapons/weapon_bbn_taser.lua")
end

include("bbn/sh_config.lua")

if SERVER then
    include("bbn/sv_round.lua")
    include("bbn/sv_bots.lua")
else
    include("bbn/cl_hud.lua")
end
