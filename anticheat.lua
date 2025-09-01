local players = game:GetService("Players")
local httpService = game:GetService("HttpService")
local webhookurl = "https://webhook.lewisakura.moe/api/webhooks/private:D"
local rs = game:GetService("ReplicatedStorage")
local w = rs.when
local flaggedPlayers = {}

players.PlayerRemoving:Connect(function(player)
	flaggedPlayers[player] = nil
end)

local function flagPlayer(data)
	local player = data.player
	local reason = data.reason

	-- Ensure the player is only flagged once
	if flaggedPlayers[player] then
		return
	end

	-- Mark the player as flagged
	flaggedPlayers[player] = true

	local jobId = game.JobId
	local hookData = {
		["embeds"] = {{
			["title"] = "FLAG",
			["description"] = "@everyone\n**UserName:** " .. player.Name .. "\n**Reason:** " .. reason .. "\n**JobId:** " .. jobId .."\n**Perfil:**https://www.roblox.com/users/"..player.UserId.."/profile"
		}}
	}

	-- Send the webhook
	local success, err = pcall(function()
		httpService:PostAsync(webhookurl, httpService:JSONEncode(hookData))
	end)

	if not success then
		warn("Failed to send webhook:", err)
	end

	print(player.Name, "has been flagged for", reason)
end

local function whitelist(player)
	repeat task.wait() until _G.Adonis ~= nil
	local AdminAccess = _G.Adonis.Access("YO", "Admin")
	return AdminAccess.GetLevel(player) >= 200
end
players.PlayerAdded:Connect(function(player)
	if whitelist(player) then
		player:SetAttribute("KM_IGNORE_PLAYER_TELEPORT_CHEAT", true)
		player:SetAttribute("KM_IGNORE_PLAYER_FLY_CHEAT", true)
	end
	player:GetPropertyChangedSignal("Team"):Connect(function()
		player:SetAttribute("KM_IGNORE_PLAYER_TELEPORT_CHEAT", true)

		task.delay(3, function() -- Grace period after team change
			if player:GetAttribute("KM_IGNORE_PLAYER_TELEPORT_CHEAT") ~= nil then return end
			player:SetAttribute("KM_IGNORE_PLAYER_TELEPORT_CHEAT", nil)
		end)
	end)
end)

w.Event:Connect(function(player, reason) 
	if flaggedPlayers[player] ~= nil then return end
	flagPlayer({player = player, reason = reason})
end)


