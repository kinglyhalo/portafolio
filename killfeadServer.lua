
local replicatedStorage = game:GetService("ReplicatedStorage")
local playersService = game:GetService("Players")

local Remotes = replicatedStorage:WaitForChild("Remotes")
local killEvent = replicatedStorage:WaitForChild("KillNotification")
local globalKillEvent = Remotes:WaitForChild("globalKillNotification")

local registerEvent = Remotes:WaitForChild("serverRegisterEvent")
local marketPlaceService = game:GetService("MarketplaceService")


playersService.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")

		humanoid.Died:Connect(function()
			local creator = humanoid:FindFirstChild("creator")

			if creator then
				local killer = creator.Value

				if killer then
						globalKillEvent:FireAllClients(killer, player)

					
					
						local d = killer:FindFirstChild("dailyTasks")
						if d then
							local v = killer.dailyTasks.kills
							v.Value +=1							
						end

					
						killEvent:FireClient(killer, player, "Single")
						local hasPass = marketPlaceService:UserOwnsGamePassAsync(killer.UserId, 840723494)
						local amountDinero = 575
						local xpValue = 375
						if hasPass then
							amountDinero = math.floor(amountDinero * 1.25)
							xpValue = math.floor(xpValue* 1.25)
						end
						killer.leaderstats.Kills.Value += 1
						killer.leaderstats.Dinero.Value += amountDinero
						killer.leaderstats.XP.Value += xpValue
					registerEvent:FireClient(player, amountDinero)
					end
				end
		end)
	end)
end)
