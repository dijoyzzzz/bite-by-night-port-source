-- Saved by UniversalSynSaveInstance (Join to Copy Games) https://discord.gg/wx4ThpAsmw

local v_u_1 = script.Parent
local v_u_2 = v_u_1:WaitForChild("Humanoid")
local v_u_3 = "Standing"
local _ = v_u_2.MaxHealth / 2
local v_u_4 = game:GetService("Workspace").CurrentCamera
local v_u_5 = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CameraShaker"))
local v_u_7 = v_u_5.new(Enum.RenderPriority.Camera.Value, function(p6)
	-- upvalues: (copy) v_u_4
	if v_u_4.CameraType ~= Enum.CameraType.Scriptable then
		v_u_4.CFrame = v_u_4.CFrame * p6
	end
end)
v_u_7:Start()
require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Warp")).Client("Shake"):Connect(function(p8)
	-- upvalues: (copy) v_u_7, (copy) v_u_5
	if game:GetService("Players").LocalPlayer:GetAttribute("CameraShake") == true then
		v_u_7:Shake(v_u_5.Presets[p8])
	end
end)
local v9, v10 = pcall(function()
	return UserSettings():IsUserFeatureEnabled("UserAnimateScaleRun")
end)
local v_u_11 = v9 and v10
local v_u_12 = ""
local v_u_13 = nil
local v_u_14 = nil
local v_u_15 = nil
local v_u_16 = 1
local v_u_17 = {}
local v_u_18 = {
	["idle"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=111206092344178",
			["weight"] = 9
		}
	},
	["runForward"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=99229206684005",
			["weight"] = 10
		}
	},
	["runLeft"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=116594370370892",
			["weight"] = 10
		}
	},
	["runRight"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=121144086704797",
			["weight"] = 10
		}
	},
	["walkForward"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=83194436771520",
			["weight"] = 10
		}
	},
	["walkForwardRight"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=79440273628948",
			["weight"] = 10
		}
	},
	["walkForwardLeft"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=95212567530101",
			["weight"] = 10
		}
	},
	["walkBackward"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=135669804668437",
			["weight"] = 10
		}
	},
	["walkBackwardLeft"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=136781081566870",
			["weight"] = 10
		}
	},
	["walkBackwardRight"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=133637044562709",
			["weight"] = 10
		}
	},
	["walkRight"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=136200360970677",
			["weight"] = 10
		}
	},
	["walkLeft"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=81765730161031",
			["weight"] = 10
		}
	},
	["jump"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["fall"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["climb"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["sit"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["toolnone"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["toolslash"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	},
	["toollunge"] = {
		{
			["id"] = "http://www.roblox.com/asset/?id=114118623643802",
			["weight"] = 10
		}
	}
}
local v_u_19 = {
	["wave"] = false,
	["point"] = false,
	["dance1"] = true,
	["dance2"] = true,
	["dance3"] = true,
	["laugh"] = false,
	["cheer"] = false
}
function configureAnimationSet(p_u_20, p_u_21)
	-- upvalues: (copy) v_u_17, (ref) v_u_14, (copy) v_u_2
	if v_u_17[p_u_20] ~= nil then
		for _, v22 in pairs(v_u_17[p_u_20].connections) do
			v22:disconnect()
		end
	end
	v_u_17[p_u_20] = {}
	v_u_17[p_u_20].count = 0
	v_u_17[p_u_20].totalWeight = 0
	v_u_17[p_u_20].connections = {}
	local v23 = script:FindFirstChild(p_u_20)
	if v23 ~= nil then
		local v24 = v_u_17[p_u_20].connections
		local v25 = v23.ChildAdded
		table.insert(v24, v25:connect(function(_)
			-- upvalues: (copy) p_u_20, (copy) p_u_21
			configureAnimationSet(p_u_20, p_u_21)
		end))
		local v26 = v_u_17[p_u_20].connections
		local v27 = v23.ChildRemoved
		table.insert(v26, v27:connect(function(_)
			-- upvalues: (copy) p_u_20, (copy) p_u_21
			configureAnimationSet(p_u_20, p_u_21)
		end))
		local v28 = 1
		for _, v_u_29 in pairs(v23:GetChildren()) do
			if v_u_29:IsA("Animation") then
				local v30 = v_u_17[p_u_20].connections
				local v31 = v_u_29.Changed
				local function v32(_)
					-- upvalues: (ref) v_u_14, (copy) v_u_29, (copy) p_u_20, (copy) p_u_21
					if v_u_14 and v_u_14.Animation == v_u_29 then
						stopAllAnimations()
					end
					configureAnimationSet(p_u_20, p_u_21)
					task.spawn(move, os.clock())
				end
				table.insert(v30, v31:connect(v32))
				v_u_17[p_u_20][v28] = {}
				v_u_17[p_u_20][v28].anim = v_u_29
				local v33 = v_u_29:FindFirstChild("Weight")
				if v33 == nil then
					v_u_17[p_u_20][v28].weight = 1
				else
					v_u_17[p_u_20][v28].weight = v33.Value
				end
				v_u_17[p_u_20].count = v_u_17[p_u_20].count + 1
				v_u_17[p_u_20].totalWeight = v_u_17[p_u_20].totalWeight + v_u_17[p_u_20][v28].weight
				v28 = v28 + 1
				if v_u_14 and v_u_14.Animation == v_u_29 then
					stopAllAnimations()
					playAnimation(p_u_20, 0, v_u_2)
				end
			end
		end
	end
	if v_u_17[p_u_20].count <= 0 then
		for v34, v35 in pairs(p_u_21) do
			v_u_17[p_u_20][v34] = {}
			v_u_17[p_u_20][v34].anim = Instance.new("Animation")
			v_u_17[p_u_20][v34].anim.Name = p_u_20
			v_u_17[p_u_20][v34].anim.AnimationId = v35.id
			v_u_17[p_u_20][v34].weight = v35.weight
			v_u_17[p_u_20].count = v_u_17[p_u_20].count + 1
			v_u_17[p_u_20].totalWeight = v_u_17[p_u_20].totalWeight + v35.weight
		end
	end
end
function scriptChildModified(p36)
	-- upvalues: (copy) v_u_18
	local v37 = v_u_18[p36.Name]
	if v37 ~= nil then
		configureAnimationSet(p36.Name, v37)
	end
end
script.ChildAdded:connect(scriptChildModified)
script.ChildRemoved:connect(scriptChildModified)
if v_u_2 then
	v_u_2:FindFirstChildOfClass("Animator")
end
local v_u_38 = v_u_14
for v39, v40 in pairs(v_u_18) do
	configureAnimationSet(v39, v40)
end
local v_u_41 = "None"
local v_u_42 = 0
local v_u_43 = 0
function stopAllAnimations()
	-- upvalues: (ref) v_u_12, (copy) v_u_19, (ref) v_u_13, (ref) v_u_15, (ref) v_u_38
	local v44 = v_u_12
	local v45 = v_u_19[v44] ~= nil and v_u_19[v44] == false and "idle" or v44
	v_u_12 = ""
	v_u_13 = nil
	if v_u_15 ~= nil then
		v_u_15:disconnect()
	end
	if v_u_38 ~= nil then
		v_u_38:Stop()
		v_u_38:Destroy()
		v_u_38 = nil
	end
	return v45
end
function setAnimationSpeed(p46)
	-- upvalues: (ref) v_u_16, (ref) v_u_38
	if p46 ~= v_u_16 and v_u_38 then
		v_u_16 = p46
		v_u_38:AdjustSpeed(v_u_16)
	end
end
function keyFrameReachedFunc(p47)
	-- upvalues: (ref) v_u_12, (copy) v_u_19, (ref) v_u_16, (copy) v_u_2
	if p47 == "End" then
		local v48 = v_u_12
		local v49 = v_u_19[v48] ~= nil and v_u_19[v48] == false and "idle" or v48
		local v50 = v_u_16
		playAnimation(v49, 0, v_u_2)
		setAnimationSpeed(v50)
	end
end
function playAnimation(p51, p52, p53)
	-- upvalues: (copy) v_u_17, (ref) v_u_13, (ref) v_u_38, (ref) v_u_12, (ref) v_u_16, (ref) v_u_15, (ref) v_u_3, (copy) v_u_7, (copy) v_u_5
	local v54 = math.random(1, v_u_17[p51].totalWeight)
	local v55 = 1
	while v_u_17[p51][v55].weight < v54 do
		v54 = v54 - v_u_17[p51][v55].weight
		v55 = v55 + 1
	end
	local v56 = v_u_17[p51][v55].anim
	if v56 ~= v_u_13 then
		if v_u_38 ~= nil then
			v_u_38:Stop(p52)
			v_u_38:Destroy()
		end
		local v57 = (not (v_u_12:match("walk") or v_u_12:match("run")) or v_u_12 == "stop") and 0 or v_u_38.TimePosition
		v_u_16 = 1
		v_u_38 = p53:LoadAnimation(v56)
		v_u_38.Priority = Enum.AnimationPriority.Core
		v_u_38:Play(p52)
		v_u_38.TimePosition = v57
		v_u_12 = p51
		v_u_13 = v56
		if v_u_15 ~= nil then
			v_u_15:disconnect()
		end
		local v_u_58 = v_u_38:GetMarkerReachedSignal("Step"):Connect(function()
			-- upvalues: (ref) v_u_3, (ref) v_u_7, (ref) v_u_5
			if v_u_3 == "Walking" then
				if game:GetService("Players").LocalPlayer:GetAttribute("CameraShake") == true then
					v_u_7:Shake(v_u_5.Presets.StepShake)
					return
				end
			elseif (v_u_3 == "Running" or v_u_3 == "RunningStart") and game:GetService("Players").LocalPlayer:GetAttribute("CameraShake") == true then
				v_u_7:Shake(v_u_5.Presets.RunningShake)
			end
		end)
		v_u_38.Stopped:Once(function()
			-- upvalues: (ref) v_u_58
			v_u_58:Disconnect()
		end)
		v_u_15 = v_u_38.KeyframeReached:connect(keyFrameReachedFunc)
	end
end
local v_u_59 = ""
local v_u_60 = nil
local v_u_61 = nil
local v_u_62 = nil
function toolKeyFrameReachedFunc(p63)
	-- upvalues: (ref) v_u_59, (copy) v_u_2
	if p63 == "End" then
		playToolAnimation(v_u_59, 0, v_u_2)
	end
end
function playToolAnimation(p64, p65, p66, p67)
	-- upvalues: (copy) v_u_17, (ref) v_u_61, (ref) v_u_60, (ref) v_u_59, (ref) v_u_62
	local v68 = math.random(1, v_u_17[p64].totalWeight)
	local v69 = 1
	while v_u_17[p64][v69].weight < v68 do
		v68 = v68 - v_u_17[p64][v69].weight
		v69 = v69 + 1
	end
	local v70 = v_u_17[p64][v69].anim
	if v_u_61 ~= v70 then
		if v_u_60 ~= nil then
			v_u_60:Stop()
			v_u_60:Destroy()
			p65 = 0
		end
		v_u_60 = p66:LoadAnimation(v70)
		if p67 then
			v_u_60.Priority = p67
		end
		v_u_60:Play(p65)
		v_u_59 = p64
		v_u_61 = v70
		v_u_62 = v_u_60.KeyframeReached:connect(toolKeyFrameReachedFunc)
	end
end
function stopToolAnimations()
	-- upvalues: (ref) v_u_59, (ref) v_u_62, (ref) v_u_61, (ref) v_u_60
	local v71 = v_u_59
	if v_u_62 ~= nil then
		v_u_62:disconnect()
	end
	v_u_59 = ""
	v_u_61 = nil
	if v_u_60 ~= nil then
		v_u_60:Stop()
		v_u_60:Destroy()
		v_u_60 = nil
	end
	return v71
end
function onDied()
	-- upvalues: (ref) v_u_3
	v_u_3 = "Dead"
end
function onJumping()
	-- upvalues: (copy) v_u_2, (ref) v_u_43, (ref) v_u_3
	playAnimation("jump", 0.1, v_u_2)
	v_u_43 = 0.3
	v_u_3 = "Jumping"
end
function onClimbing(p72)
	-- upvalues: (copy) v_u_11, (copy) v_u_1, (copy) v_u_2, (ref) v_u_3
	local v73 = p72 / (not v_u_11 and 1 or v_u_1:GetScale())
	playAnimation("climb", 0.1, v_u_2)
	setAnimationSpeed(v73 / 12)
	v_u_3 = "Climbing"
end
function onGettingUp()
	-- upvalues: (ref) v_u_3
	v_u_3 = "GettingUp"
end
function onFreeFall()
	-- upvalues: (ref) v_u_43, (copy) v_u_2, (ref) v_u_3
	if v_u_43 <= 0 then
		playAnimation("fall", 0.3, v_u_2)
	end
	v_u_3 = "FreeFall"
end
function onFallingDown()
	-- upvalues: (ref) v_u_3
	v_u_3 = "FallingDown"
end
function onSeated()
	-- upvalues: (ref) v_u_3
	v_u_3 = "Seated"
end
function onPlatformStanding()
	-- upvalues: (ref) v_u_3
	v_u_3 = "PlatformStanding"
end
function onSwimming(p74)
	-- upvalues: (ref) v_u_3
	if p74 > 0 then
		v_u_3 = "Running"
	else
		v_u_3 = "Standing"
	end
end
function getTool()
	-- upvalues: (copy) v_u_1
	for _, v75 in ipairs(v_u_1:GetChildren()) do
		if v75.className == "Tool" then
			return v75
		end
	end
	return nil
end
function getToolAnim(p76)
	for _, v77 in ipairs(p76:GetChildren()) do
		if v77.Name == "toolanim" and v77.className == "StringValue" then
			return v77
		end
	end
	return nil
end
function animateTool()
	-- upvalues: (ref) v_u_41, (copy) v_u_2
	if v_u_41 == "None" then
		playToolAnimation("toolnone", 0.1, v_u_2, Enum.AnimationPriority.Idle)
		return
	elseif v_u_41 == "Slash" then
		playToolAnimation("toolslash", 0, v_u_2, Enum.AnimationPriority.Action)
		return
	elseif v_u_41 == "Lunge" then
		playToolAnimation("toollunge", 0, v_u_2, Enum.AnimationPriority.Action)
	end
end
local v_u_78 = 0
local v_u_79 = v_u_2.Health
function move(p80)
	-- upvalues: (copy) v_u_1, (ref) v_u_3, (copy) v_u_2, (ref) v_u_78, (ref) v_u_43, (copy) v_u_7, (copy) v_u_19, (ref) v_u_12, (ref) v_u_38, (ref) v_u_79, (ref) v_u_41, (ref) v_u_42, (ref) v_u_61
	if v_u_1:HasTag("CantMove") or (v_u_1:GetAttribute("Stun") == true or (v_u_1:HasTag("StopAnim") or v_u_1:HasTag("KillAnims"))) then
		if v_u_3 ~= "Standing" then
			v_u_3 = "Standing"
			playAnimation("idle", 0.1, v_u_2)
		end
		if v_u_1:HasTag("KillAnims") then
			stopAllAnimations()
		end
		return
	else
		local v81 = p80 - v_u_78
		v_u_78 = p80
		if v_u_43 > 0 then
			v_u_43 = v_u_43 - v81
		end
		local v82 = (v_u_1:FindFirstChild("HumanoidRootPart").Velocity * Vector3.new(1, 0, 1)).Magnitude
		if v_u_2.FloorMaterial ~= Enum.Material.Air and (v_u_3 ~= "Stopping" or v_u_1:FindFirstChild("HumanoidRootPart").CFrame.LookVector:Dot(v_u_2.MoveDirection) > 0.45) then
			if v82 > 0.01 and (v82 <= 16 and v_u_2.MoveDirection ~= Vector3.new(0, 0, 0)) then
				v_u_7:StopSustained(0.5)
				v_u_3 = "Walking"
			elseif v82 > 16 and v_u_2.MoveDirection ~= Vector3.new(0, 0, 0) then
				v_u_3 = "Running"
			elseif v_u_19[v_u_12] == nil and (v_u_3 ~= "Standing" and v_u_3 ~= "Stopping") then
				playAnimation("idle", 0.1, v_u_2)
				v_u_3 = "Standing"
			end
		end
		if v_u_3 == "FreeFall" and v_u_43 <= 0 then
			playAnimation("idle", 0.1, v_u_2)
		else
			if v_u_3 == "Seated" then
				playAnimation("sit", 0.5, v_u_2)
				return
			end
			if v_u_3 == "Walking" then
				local v83 = v_u_1:FindFirstChild("HumanoidRootPart").CFrame:VectorToObjectSpace(v_u_2.MoveDirection)
				if v_u_1:HasTag("Confusion") then
					v83 = v83 * -1
				end
				if game:GetService("UserInputService").MouseBehavior == Enum.MouseBehavior.Default then
					playAnimation("walkForward", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(1, 0, -1)).Unit) > 0.95 then
					playAnimation("walkForwardRight", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(1, 0, 1)).Unit) > 0.95 then
					playAnimation("walkBackwardRight", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(-1, 0, 1)).Unit) > 0.95 then
					playAnimation("walkBackwardLeft", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(-1, 0, -1)).Unit) > 0.95 then
					playAnimation("walkForwardLeft", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(0, 0, -1)).Unit) > 0.95 then
					playAnimation("walkForward", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(1, 0, 0)).Unit) > 0.95 then
					playAnimation("walkRight", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(0, 0, 1)).Unit) > 0.95 then
					playAnimation("walkBackward", 0.3, v_u_2)
				elseif v83:Dot((Vector3.new(-1, 0, 0)).Unit) > 0.95 then
					playAnimation("walkLeft", 0.3, v_u_2)
				end
				if v_u_38 then
					v_u_38.Priority = Enum.AnimationPriority.Movement
				end
				setAnimationSpeed(v82 / 12)
			elseif v_u_3 == "Running" then
				local v84 = v_u_1:FindFirstChild("HumanoidRootPart").CFrame:VectorToObjectSpace(v_u_2.MoveDirection)
				if v_u_1:HasTag("Confusion") then
					v84 = v84 * -1
				end
				if game:GetService("UserInputService").MouseBehavior == Enum.MouseBehavior.Default then
					playAnimation("runForward", 0.3, v_u_2)
				elseif v84:Dot((Vector3.new(-1, 0, -1)).Unit) > 0.9 then
					playAnimation("runLeft", 0.3, v_u_2)
				elseif v84:Dot((Vector3.new(1, 0, -1)).Unit) > 0.9 then
					playAnimation("runRight", 0.3, v_u_2)
				else
					playAnimation("runForward", 0.3, v_u_2)
				end
				if v_u_38 then
					v_u_38.Priority = Enum.AnimationPriority.Movement
				end
				setAnimationSpeed(v82 / 24)
			elseif v_u_3 == "Dead" or (v_u_3 == "GettingUp" or (v_u_3 == "FallingDown" or (v_u_3 == "Seated" or v_u_3 == "PlatformStanding"))) then
				stopAllAnimations()
			end
		end
		v_u_79 = v_u_2.Health
		local v85 = getTool()
		if v85 and v85:FindFirstChild("Handle") then
			local v86 = getToolAnim(v85)
			if v86 then
				v_u_41 = v86.Value
				v86.Parent = nil
				v_u_42 = p80 + 0.3
			end
			if v_u_42 < p80 then
				v_u_42 = 0
				v_u_41 = "None"
			end
			animateTool()
		else
			stopToolAnimations()
			v_u_41 = "None"
			v_u_61 = nil
			v_u_42 = 0
		end
	end
end
v_u_2.Died:connect(onDied)
stopAllAnimations()
for _, v87 in v_u_2:FindFirstChildOfClass("Animator"):GetPlayingAnimationTracks() do
	v87:Stop()
end
playAnimation("idle", 0.1, v_u_2)
local _ = "Standing"
while v_u_1.Parent ~= nil do
	local _, v88 = wait()
	move(v88)
end