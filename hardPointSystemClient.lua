local gui = script.Parent
local mainFrame = gui.Points
local holderFrame = mainFrame.holder
local notificationHolder = mainFrame.notificationHolder
local notificationTextTemplate = notificationHolder.Folder.messageText
local pointFrameTemplate = holderFrame.Folder.template

local tweenService = game:GetService("TweenService")
local plazas = workspace:WaitForChild("Plazas")
local arr = {}

local replicatedStorage = game:GetService("ReplicatedStorage")
local captureSystemNotification = replicatedStorage:WaitForChild("captureSystemNotification")

local GOVERNMENT_COLOR = BrickColor.new("Navy blue")

function sortAlphabeticallyCaseInsensitive(arr)
	table.sort(arr, function(a, b)
		return string.lower(a.Name) < string.lower(b.Name)
	end)
	return arr
end

for _, plaza in ipairs(plazas:GetChildren()) do
	if plaza:IsA("Model") then
		table.insert(arr, plaza)
	end
end

arr = sortAlphabeticallyCaseInsensitive(arr)

local function isGovernment(team)
	if not team then return false end
	return team.Name == "Government" or (team:FindFirstChild("isAlly") and team.Name ~= "Civil")
end

for _, plaza in ipairs(arr) do
	if plaza:IsA("Model") then
		local pointFrame = pointFrameTemplate:Clone()
		pointFrame.Name = plaza.Name
		pointFrame.Parent = holderFrame
		local plazaLetter = plaza.Name:sub(-1)
		pointFrame.TextLabel.Text = plazaLetter
		pointFrame.Visible = true

		local teamNameLabel = pointFrame.TextLabel.teamName
		local filler = pointFrame.filler
		local capturedPercentage = plaza:WaitForChild("capturedPercentage")
		local capturedBy = plaza:WaitForChild("capturedBy")
		local beingCaptured = plaza:WaitForChild("beingCapture")
		local wantsToCapture = plaza:WaitForChild("wantsToCapture")


		local function updateFillerColor(team)
			if isGovernment(team) then
				filler.BackgroundColor3 = GOVERNMENT_COLOR.Color
			elseif team then
				filler.BackgroundColor = team.TeamColor
			else
				filler.BackgroundColor3 = Color3.fromRGB(255, 255, 255) 
			end
		end

		local function updateUI()
			local percent = capturedPercentage.Value / 100
			filler.Size = UDim2.fromScale(1.5, percent)

			
			local activeTeam = capturedBy.Value or wantsToCapture.Value
		
			if activeTeam then
				teamNameLabel.Text = activeTeam.Name
				if isGovernment(activeTeam) then
					teamNameLabel.Text = "Gobierno"
				end
				updateFillerColor(activeTeam)
			else
				teamNameLabel.Text = ""
				updateFillerColor(nil)
			end
		end

		local function checkEnemyPresence()
			if wantsToCapture.Value and not beingCaptured.Value then
				local notificationText = notificationTextTemplate:Clone()
				notificationText.Text = "Libera el punto "..plazaLetter.." de enemigos para poder capturarlo"
				notificationText.Parent = notificationHolder
				notificationText.Visible = true

				local tweenIn = tweenService:Create(
					notificationText,
					TweenInfo.new(0.5, Enum.EasingStyle.Linear),
					{TextTransparency = 0}
				)

				local tweenOut = tweenService:Create(
					notificationText,
					TweenInfo.new(
						0.5, 
						Enum.EasingStyle.Linear, 
						Enum.EasingDirection.Out, 
						0, 
						false, 
						2  
					),
					{TextTransparency = 1}
				)

				tweenIn:Play()
				tweenOut:Play()
				tweenOut.Completed:Connect(function()
					notificationText:Destroy()
				end)
			end
		end


		capturedPercentage.Changed:Connect(updateUI)
		capturedBy.Changed:Connect(updateUI)

		updateUI()
	end
end

captureSystemNotification.OnClientEvent:Connect(function(type, text) 
	local n = notificationTextTemplate:Clone()
	n.Text = text
	n.Parent = notificationHolder
	n.Visible = true
	n.TextTransparency = 1

	
	local tweenIn = tweenService:Create(
		n,
		TweenInfo.new(
			0.5,
			Enum.EasingStyle.Linear,  
			Enum.EasingDirection.In
		),
		{TextTransparency = 0}
	)

	
	local tweenOut = tweenService:Create(
		n,
		TweenInfo.new(
			1,
			Enum.EasingStyle.Linear,  
			Enum.EasingDirection.Out,
			0,
			false,
			2  
		),
		{TextTransparency = 1}
	)

	tweenIn:Play()
	tweenIn.Completed:Wait()
	tweenOut:Play()

	tweenOut.Completed:Connect(function()
		n:Destroy()
	end)
end)