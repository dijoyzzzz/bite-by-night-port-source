-- Saved by UniversalSynSaveInstance (Join to Copy Games) https://discord.gg/wx4ThpAsmw

if script.Parent:WaitForChild("Humanoid", 10) then
	local v1 = script.Parent:FindFirstChildOfClass("Humanoid")
	local v_u_2 = 0
	v1:WaitForChild("Animator").AnimationPlayed:Connect(function(p3)
		-- upvalues: (ref) v_u_2
		local v_u_5 = p3:GetMarkerReachedSignal("Step"):Connect(function()
			-- upvalues: (ref) v_u_2
			if not script.Parent:HasTag("UNDETECTABLE") then
				v_u_2 = v_u_2 + 1
				if v_u_2 > 3 then
					v_u_2 = 1
				end
				local v_u_4 = script.Steps:FindFirstChild(v_u_2):Clone()
				v_u_4.Parent = script.Parent:FindFirstChild("HumanoidRootPart")
				v_u_4.PlaybackSpeed = Random.new():NextNumber(0.9, 1.1)
				if not v_u_4.IsLoaded then
					v_u_4.Loaded:Wait()
				end
				v_u_4:Play()
				task.wait(0.1)
				task.delay(v_u_4.TimeLength, function()
					-- upvalues: (copy) v_u_4
					v_u_4:Destroy()
				end)
			end
		end)
		local v_u_7 = p3:GetMarkerReachedSignal("StepRush"):Connect(function()
			-- upvalues: (ref) v_u_2
			if not script.Parent:HasTag("INVIS") then
				v_u_2 = v_u_2 + 1
				if v_u_2 > 3 then
					v_u_2 = 1
				end
				local v_u_6 = script.Steps2:FindFirstChild(v_u_2):Clone()
				v_u_6.Parent = script.Parent:FindFirstChild("HumanoidRootPart")
				v_u_6.PlaybackSpeed = Random.new():NextNumber(0.9, 1.1)
				if not v_u_6.IsLoaded then
					v_u_6.Loaded:Wait()
				end
				v_u_6:Play()
				task.wait(0.1)
				task.delay(v_u_6.TimeLength, function()
					-- upvalues: (copy) v_u_6
					v_u_6:Destroy()
				end)
			end
		end)
		p3.Stopped:Once(function()
			-- upvalues: (ref) v_u_5, (ref) v_u_7
			v_u_5:Disconnect()
			v_u_7:Disconnect()
		end)
	end)
end