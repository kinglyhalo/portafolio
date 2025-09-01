
local replicatedStorage = game:GetService("ReplicatedStorage")
local dataStoreService = game:GetService("DataStoreService")
local marketPlaceService = game:GetService("MarketplaceService")
local players = game:GetService("Players")


local remotes = replicatedStorage:WaitForChild("Remotes")


local devProductRemote = remotes:WaitForChild("devProductDeal")


local playerJoinData = dataStoreService:GetDataStore("playerJoinDates")


local secondsTime =  48 * 60 * 60

local function setUp(player)
	local success, joinDate = pcall(function()
		return playerJoinData:GetAsync(player.UserId)
	end)
	
	local currentTime = os.time()
	local timeDifference = currentTime - joinDate
	

	
	if timeDifference > secondsTime then
		player:SetAttribute("48HoursDeal", false)
	else
		player:SetAttribute("48HoursDeal", true)	
		local timeLeft = secondsTime - timeDifference
		devProductRemote:FireClient(player, timeLeft)
	end
	
end


players.PlayerAdded:Connect(function(player)	
	local success, joinDate = pcall(function()
		return playerJoinData:GetAsync(player.UserId)
	end)

	if joinDate ~= nil  then
		
		
		
		setUp(player)
	elseif joinDate == nil  then
	
		player:GetPropertyChangedSignal("Team"):Connect(function()
			playerJoinData:SetAsync(player.UserId, os.time())
			
			setUp(player)
		end)	
		
	end
end)


devProductRemote.OnServerEvent:Connect(function(player)
	if player:GetAttribute("48HoursDeal") == true then
		marketPlaceService:PromptProductPurchase(player, 2816225236)
	end
end)
