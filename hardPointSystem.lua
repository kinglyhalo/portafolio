local plazas = workspace:WaitForChild("Plazas")
local replicatedStorage = game:GetService("ReplicatedStorage")
local modules = replicatedStorage:WaitForChild("Modules")
local zone = require(modules.Zone)
local runService = game:GetService("RunService")
local captureSystemNotification = replicatedStorage:WaitForChild("captureSystemNotification")

local CAPTURE_TIME = 10
local GOVERNMENT_NAME = "Government"
local DECAY_RATE = 10
local BASE_CAPTURE_SPEED = 100 / CAPTURE_TIME
local GOVERNMENT_COLOR = BrickColor.new("Navy blue")
local PASS_ID = 837960493
local CAPTURE_REWARD = 3000
local PERIODIC_REWARD = 2000
local REWARD_INTERVAL = 120

-- Funciones helper
local function roundNumber(num)
	return math.floor(num * 100) / 100
end

local function isGovernment(team)
	return team and (team.Name == GOVERNMENT_NAME or team:FindFirstChild("isAlly"))
end

local function getNormalizedTeam(team)
	return isGovernment(team) and (game.Teams:FindFirstChild(GOVERNMENT_NAME) or team) or team
end

local function calculateCaptureSpeed(playersInTeam)
	return BASE_CAPTURE_SPEED * (1 + (playersInTeam - 1) * 0.2)
end

local function updateFlagColor(flag, team)
	flag.default.BrickColor = isGovernment(team) and GOVERNMENT_COLOR or team.TeamColor

end

local function updateCaptureStatus(plaza, percentage, message, isCapturing)
	plaza.capturedPercentage.Value = percentage
	--plaza.flag.capturePoint.SurfaceGui.TeamName.Text = message
	plaza.beingCapture.Value = isCapturing
	for _, flag in pairs(plaza:GetChildren()) do
		if flag:IsA("Model") then
			flag.capturePoint.SurfaceGui.TeamName.Text = message
		end
	end
end

local function handleDecay(plaza, dt, currentPercentage)
	local newPercentage = math.max(currentPercentage - DECAY_RATE * dt, 0)
	updateCaptureStatus(plaza, newPercentage, "Perdiendo: " .. roundNumber(newPercentage) .. "%", false)
	return newPercentage
end

local function initializePlazaValues(plaza)
	local values = {
		capturedBy = Instance.new("ObjectValue"),
		wantsToCapture = Instance.new("ObjectValue"),
		capturedPercentage = Instance.new("NumberValue"),
		beingCaptured = Instance.new("BoolValue"),
		plazaLetter = plaza.Name:sub(-1)
	}

	values.capturedBy.Name = "capturedBy"
	values.wantsToCapture.Name = "wantsToCapture"
	values.capturedPercentage.Name = "capturedPercentage"
	values.capturedPercentage.Value = 0
	values.beingCaptured.Name = "beingCapture"
	values.beingCaptured.Value = false

	for _, value in pairs(values) do
		if typeof(value) ~= "string" then
			value.Parent = plaza
		end
	end

	return values
end

local function processPlayersInZone(playersInside)
	local teamCount = {}
	local differentTeams = false
	local firstTeam = nil
	local totalPlayers = 0

	for player in pairs(playersInside) do
		local team = getNormalizedTeam(player.Team)
		if team and team.Name ~= "Civil" then
			teamCount[team] = (teamCount[team] or 0) + 1
			totalPlayers = totalPlayers + 1

			if not firstTeam then
				firstTeam = team
			elseif firstTeam ~= team and not (isGovernment(firstTeam) and isGovernment(team)) then
				differentTeams = true
			end
		end
	end

	return {
		teamCount = teamCount,
		differentTeams = differentTeams,
		totalPlayers = totalPlayers,
		mainTeam = next(teamCount)
	}
end

local function sendLocalNotification(playersInside, message)
	for player in pairs(playersInside) do
		captureSystemNotification:FireClient(player, "Local", message)
	end
end

local function giveReward(player, amount)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local dinero = leaderstats:FindFirstChild("Dinero")
		if dinero then
			dinero.Value = dinero.Value + amount
			captureSystemNotification:FireClient(player, "Local", "Haz recibido $"..amount.."!")
		end
	end
end

local function calculateReward(player, baseAmount)
	local mk = game:GetService("MarketplaceService")
	local hasPass = mk:UserOwnsGamePassAsync(player.UserId, PASS_ID) or false
	if hasPass then
		return math.floor(baseAmount * 1.25)
	else
		return baseAmount
	end
end

local function handleRecapture(plaza, values, plazaData, dt, playersInside, lastNotificationState)
	local controllingTeam = values.capturedBy.Value
	if plazaData.totalPlayers > 0 then
		local capturingTeam = plazaData.mainTeam
		values.wantsToCapture.Value = capturingTeam

		if plazaData.differentTeams then
			if lastNotificationState ~= "disputed" then
				sendLocalNotification(playersInside, "Plaza " .. values.plazaLetter .. " en disputa")
				lastNotificationState = "disputed"
			end
			updateCaptureStatus(plaza, values.capturedPercentage.Value, ": " .. roundNumber(values.capturedPercentage.Value) .. "%", false)
			return lastNotificationState
		end

		if lastNotificationState == "disputed" then
			lastNotificationState = ""
		end

		if capturingTeam == controllingTeam or (isGovernment(capturingTeam) and isGovernment(controllingTeam)) then
			local teamName = isGovernment(controllingTeam) and "Gobierno" or controllingTeam.Name
			updateCaptureStatus(plaza, 100, teamName .. "", false)
		else
			local newPercentage = math.max(values.capturedPercentage.Value - DECAY_RATE * dt, 0)
			updateCaptureStatus(plaza, newPercentage, "Recapturando: " .. roundNumber(newPercentage) .. "%", false)
			if newPercentage == 0 then
				values.capturedBy.Value = nil
			end
		end
	else
		values.wantsToCapture.Value = nil
		local teamName = isGovernment(controllingTeam) and "Gobierno" or controllingTeam.Name
		updateCaptureStatus(plaza, 100, teamName .. " Captured!", false)
	end
	return lastNotificationState
end

local function handleNormalCapture(plaza, values, plazaData, dt, playersInside, lastNotificationState)
	if plazaData.differentTeams then
		if lastNotificationState ~= "disputed" then
			sendLocalNotification(playersInside, "Plaza " .. values.plazaLetter .. " en disputa")
			lastNotificationState = "disputed"
		end
		return lastNotificationState
	end

	if plazaData.totalPlayers > 0 and plazaData.mainTeam then
		if lastNotificationState ~= "capturing" then
			sendLocalNotification(playersInside, "Capturando Plaza " .. values.plazaLetter)
			lastNotificationState = "capturing"
		end
	else
		lastNotificationState = ""
	end

	if plazaData.totalPlayers == 0 then
		values.capturedPercentage.Value = handleDecay(plaza, dt, values.capturedPercentage.Value)
		return lastNotificationState
	end

	local capturingTeam = plazaData.mainTeam
	local playersInTeam = plazaData.teamCount[capturingTeam] or 0

	if not values.capturedBy.Value or values.capturedBy.Value == capturingTeam or (isGovernment(values.capturedBy.Value) and isGovernment(capturingTeam)) then
		local captureSpeed = calculateCaptureSpeed(playersInTeam)
		local newPercentage = math.min(values.capturedPercentage.Value + captureSpeed * dt, 100)
		updateCaptureStatus(plaza, newPercentage, "Capturando: " .. roundNumber(newPercentage) .. "%", true)

		if newPercentage >= 100 then
			values.capturedBy.Value = capturingTeam
			local teamName = isGovernment(capturingTeam) and "Gobierno" or capturingTeam.Name
			updateCaptureStatus(plaza, 100, teamName .. " Captured!", false)
			--updateFlagColor(plaza.flag, capturingTeam)
			for z, flag in pairs(plaza:GetChildren()) do
				if flag:IsA("Model") then
					updateFlagColor(flag, capturingTeam)
				end
			end
			captureSystemNotification:FireAllClients("Global", "Plaza " .. values.plazaLetter .. " capturada por " .. teamName)
			-- Recompensa por captura
			for player in pairs(playersInside) do
				if player.Team == capturingTeam then
					local reward = calculateReward(player, CAPTURE_REWARD)
					local daily = player:FindFirstChild("dailyTasks")
					if daily then
						local points = player.dailyTasks.pointsCaptured
						points.Value += 1
					end
					giveReward(player, reward)
				end
			end
		end
	else
		values.capturedPercentage.Value = handleDecay(plaza, dt, values.capturedPercentage.Value)
	end

	return lastNotificationState
end

-- Función para manejar la recompensa periódica
local function handlePeriodicRewards()
	while true do
		wait(REWARD_INTERVAL)
		for _, plaza in pairs(plazas:GetChildren()) do
			if plaza:IsA("Model") and plaza.capturedBy.Value then
				local team = plaza.capturedBy.Value
				for _, player in pairs(game.Players:GetPlayers()) do
					if player.Team == team then
						local reward = calculateReward(player, PERIODIC_REWARD)
						giveReward(player, reward)
					end
				end
			end
		end
	end
end

-- Iniciar el sistema de recompensas periódicas
spawn(handlePeriodicRewards)

for _, plaza in pairs(plazas:GetChildren()) do
	if plaza:IsA("Model") then
		local values = initializePlazaValues(plaza)
		local flag = plaza.flag
		local capturePoint = plaza.capturePoint
		capturePoint.CanCollide = false

		local capturePointZone = zone.new(capturePoint)
		local playersInside = {}
		local lastNotificationState = ""

		runService.Heartbeat:Connect(function(dt)
			local plazaData = processPlayersInZone(playersInside)
			if values.capturedBy.Value then
				lastNotificationState = handleRecapture(plaza, values, plazaData, dt, playersInside, lastNotificationState)
			else
				lastNotificationState = handleNormalCapture(plaza, values, plazaData, dt, playersInside, lastNotificationState)
			end
			values.wantsToCapture.Value = plazaData.mainTeam or nil
		end)

		capturePointZone.playerEntered:Connect(function(player)
			if player.Team ~= values.capturedBy.Value then
				playersInside[player] = true
			end
		end)

		capturePointZone.playerExited:Connect(function(player)
			playersInside[player] = nil
		end)
	end
end