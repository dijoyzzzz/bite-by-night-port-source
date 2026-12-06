-- Bite by Night Full Port - server bootstrap.
-- Phase 0: loads shared config and the round state machine only.

AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("ui/cl_boot.lua")

include("shared.lua")
include("core/sh_loader.lua")

hook.Run("BBN.FullPort.ServerReady")

print("[BBN Full Port] Server scaffold loaded.")
