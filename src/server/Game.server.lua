local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Maps = require(Shared:WaitForChild("Maps"))
local Store = DataStoreService:GetDataStore(Config.DataStoreName)
Players.RespawnTime = Config.RespawnTime

local remotes = ReplicatedStorage:FindFirstChild("LemonFrenzyRemotes") or Instance.new("Folder")
remotes.Name = "LemonFrenzyRemotes"
remotes.Parent = ReplicatedStorage
local function remote(name)
	local item = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	item.Name = name
	item.Parent = remotes
	return item
end
local Fire = remote("FirePaintball")
local Reload = remote("Reload")
local Equip = remote("Equip")
local Queue = remote("Queue")
local VoteMap = remote("VoteMap")
local Customize = remote("Customize")
local State = remote("MatchState")
local Inventory = remote("Inventory")

local teamObjects = {}
for name, info in pairs(Config.TeamInfo) do
	local team = Teams:FindFirstChild(name) or Instance.new("Team")
	team.Name, team.TeamColor, team.AutoAssignable = name, info.BrickColor, false
	team.Parent = Teams
	teamObjects[name] = team
end

local profiles, ammo, lastShot, reloading = {}, {}, {}, {}
local queued, votes = {}, {}
local roundActive, roundStarting = false, false
local scores = {Red = 0, Blue = 0}
local roundNumber, currentMap = 0, "ContainerYard"
local arena

local function defaultProfile()
	return {Tags=0, Wins=0, Coins=0, Owned={Classic=true,Lemon=true}, Weapon="Classic", Cosmetic="Lemon"}
end

local function sanitizeProfile(data)
	local p = defaultProfile()
	if type(data) == "table" then
		for _, key in ipairs({"Tags","Wins","Coins"}) do
			if type(data[key]) == "number" then p[key] = math.max(0, math.floor(data[key])) end
		end
		if type(data.Owned) == "table" then
			for key, value in pairs(data.Owned) do
				if Config.Unlocks[key] and value == true then p.Owned[key] = true end
			end
		end
		if type(data.Weapon) == "string" and Weapons[data.Weapon] and p.Owned[data.Weapon] then p.Weapon = data.Weapon end
		if type(data.Cosmetic) == "string" and Config.Unlocks[data.Cosmetic] and p.Owned[data.Cosmetic] then p.Cosmetic = data.Cosmetic end
	end
	return p
end

local function sendProfile(player)
	local p = profiles[player]
	if not p then return end
	Inventory:FireClient(player, {coins=p.Coins, owned=p.Owned, weapon=p.Weapon, cosmetic=p.Cosmetic, weapons=Weapons})
end

local function saveProfile(player)
	local p = profiles[player]
	if not p then return end
	local snapshot = {Tags=p.Tags,Wins=p.Wins,Coins=p.Coins,Owned=p.Owned,Weapon=p.Weapon,Cosmetic=p.Cosmetic}
	local ok, err = pcall(function() Store:SetAsync("u_" .. player.UserId, snapshot) end)
	if not ok then warn("LemonFrenzy save failed for", player.UserId, err) end
end

local function setStats(player)
	local p = profiles[player]
	if not p then return end
	local folder = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player
	for _, name in ipairs({"Tags","Wins","Coins"}) do
		local value = folder:FindFirstChild(name) or Instance.new("IntValue")
		value.Name, value.Value, value.Parent = name, p[name], folder
	end
end

local function updateStat(player, name, amount)
	local p = profiles[player]
	if not p then return end
	p[name] = math.max(0, (p[name] or 0) + amount)
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild(name)
	if value then value.Value = p[name] end
end

local function broadcast(phase, timeLeft, winner)
	local queuedCount = 0
	for player, yes in pairs(queued) do if yes and player.Parent == Players then queuedCount += 1 end end
	local voteCounts = {}
	for mapName in pairs(Maps) do voteCounts[mapName] = 0 end
	for _, mapName in pairs(votes) do if voteCounts[mapName] then voteCounts[mapName] += 1 end end
	State:FireAllClients({phase=phase,timeLeft=timeLeft,redScore=scores.Red,blueScore=scores.Blue,scoreLimit=Config.ScoreLimit,round=roundNumber,winner=winner,queued=queuedCount,minimum=Config.MinimumPlayers,map=currentMap,votes=voteCounts})
end

local function makePart(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Position = name, size, position
	part.Anchored, part.TopSurface, part.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Color, part.Material, part.Parent = color, material or Enum.Material.SmoothPlastic, parent
	return part
end

local lobby = Workspace:FindFirstChild("LemonFrenzyLobby") or Instance.new("Folder")
lobby.Name = "LemonFrenzyLobby"
lobby.Parent = Workspace
if #lobby:GetChildren() == 0 then
	makePart(lobby,"LobbyPlatform",Vector3.new(150,3,100),Vector3.new(0,0,260),Color3.fromRGB(34,42,52),Enum.Material.Metal)
	makePart(lobby,"QueuePad",Vector3.new(24,1,18),Vector3.new(0,2,240),Color3.fromRGB(255,205,55),Enum.Material.Neon)
	makePart(lobby,"BackWall",Vector3.new(150,24,3),Vector3.new(0,12,310),Color3.fromRGB(22,28,36),Enum.Material.Metal)
end

local function clearArena()
	if arena then arena:Destroy() end
	arena = nil
end

local function buildArena(mapName)
	clearArena()
	local data = Maps[mapName] or Maps.ContainerYard
	arena = Instance.new("Folder")
	arena.Name = "LemonFrenzyArena"
	arena.Parent = Workspace
	makePart(arena,"ArenaFloor",data.Size,Vector3.new(0,-1,0),data.Floor,Enum.Material.Concrete)
	makePart(arena,"NorthWall",Vector3.new(data.Size.X,22,4),Vector3.new(0,10,-data.Size.Z/2-2),Color3.fromRGB(42,48,54),Enum.Material.Metal)
	makePart(arena,"SouthWall",Vector3.new(data.Size.X,22,4),Vector3.new(0,10,data.Size.Z/2+2),Color3.fromRGB(42,48,54),Enum.Material.Metal)
	makePart(arena,"EastWall",Vector3.new(4,22,data.Size.Z),Vector3.new(data.Size.X/2+2,10,0),Color3.fromRGB(42,48,54),Enum.Material.Metal)
	makePart(arena,"WestWall",Vector3.new(4,22,data.Size.Z),Vector3.new(-data.Size.X/2-2,10,0),Color3.fromRGB(42,48,54),Enum.Material.Metal)
	for index, item in ipairs(data.Cover) do
		makePart(arena,"Cover"..index,item[1],item[2],item[3],Enum.Material.Metal)
	end
	for teamName, z in pairs({Red= data.Size.Z/2-16, Blue= -data.Size.Z/2+16}) do
		local info = Config.TeamInfo[teamName]
		local spawn = Instance.new("SpawnLocation")
		spawn.Name, spawn.Size, spawn.Position = teamName.."Spawn", Vector3.new(18,1,18), Vector3.new(0,1,z)
		spawn.Anchored, spawn.Neutral, spawn.TeamColor = true, false, info.BrickColor
		spawn.AllowTeamChangeOnTouch, spawn.Duration, spawn.Color = false, 0, info.Color
		spawn.Material, spawn.Parent = Enum.Material.Neon, arena
	end
end

local function moveToLobby(player)
	player.Team = nil
	player.Neutral = true
	if player.Character then
		player.Character:PivotTo(CFrame.new(Config.LobbyPosition + Vector3.new(math.random(-12,12),0,math.random(-8,8))))
	end
end

local function assignTeams(playersInMatch)
	table.sort(playersInMatch,function(a,b) return a.UserId < b.UserId end)
	for index, player in ipairs(playersInMatch) do
		local teamName = index % 2 == 1 and "Red" or "Blue"
		player.Team = teamObjects[teamName]
		player.Neutral = false
	end
end

local function effect(startPosition, endPosition, color)
	local distance = (endPosition-startPosition).Magnitude
	if distance < 0.1 then return end
	local trail = Instance.new("Part")
	trail.Name, trail.Anchored, trail.CanCollide, trail.CanQuery = "PaintTrail", true, false, false
	trail.Material, trail.Color, trail.Size = Enum.Material.Neon, color, Vector3.new(0.13,0.13,distance)
	trail.CFrame, trail.Parent = CFrame.lookAt((startPosition+endPosition)/2,endPosition), Workspace
	Debris:AddItem(trail,0.07)
	local splat = Instance.new("Part")
	splat.Name, splat.Shape, splat.Size = "PaintSplat", Enum.PartType.Ball, Vector3.new(0.75,0.75,0.75)
	splat.Anchored, splat.CanCollide, splat.CanQuery = true, false, false
	splat.Material, splat.Color, splat.Position, splat.Parent = Enum.Material.Neon, color, endPosition, Workspace
	Debris:AddItem(splat,1.8)
end

local function loadCharacter(player)
	player:LoadCharacter()
end

local function startMatch()
	if roundStarting or roundActive then return end
	local participants = {}
	for player, yes in pairs(queued) do
		if yes and player.Parent == Players then table.insert(participants,player) end
	end
	if #participants < Config.MinimumPlayers then return end
	roundStarting = true
	for remaining=8,0,-1 do
		broadcast("Match starting",remaining)
		task.wait(1)
		local count=0
		for player,yes in pairs(queued) do if yes and player.Parent==Players then count+=1 end end
		if count < Config.MinimumPlayers then
			roundStarting=false
			broadcast("Waiting for players",0)
			return
		end
	end
	participants={}
	for player,yes in pairs(queued) do if yes and player.Parent==Players then table.insert(participants,player) end end
	if #participants < Config.MinimumPlayers then roundStarting=false return end
	local voteCounts={}
	for mapName in pairs(Maps) do voteCounts[mapName]=0 end
	for _,mapName in pairs(votes) do if voteCounts[mapName] then voteCounts[mapName]+=1 end end
	local choices={}
	for mapName,count in pairs(voteCounts) do table.insert(choices,{name=mapName,count=count}) end
	table.sort(choices,function(a,b) if a.count==b.count then return a.name<b.name end return a.count>b.count end)
	currentMap=choices[1] and choices[1].name or "ContainerYard"
	votes={}
	roundNumber+=1
	scores={Red=0,Blue=0}
	assignTeams(participants)
	buildArena(currentMap)
	roundActive=true
	for _,player in ipairs(participants) do
		ammo[player]={}
		local w=Weapons[profiles[player].Weapon] or Weapons.Classic
		ammo[player]={clip=w.Magazine,reserve=w.Reserve}
		Reload:FireClient(player,"Ammo",w.Magazine,w.Reserve)
		loadCharacter(player)
	end
	for remaining=Config.RoundLength,0,-1 do
		broadcast("In Progress",remaining)
		if scores.Red>=Config.ScoreLimit or scores.Blue>=Config.ScoreLimit then break end
		task.wait(1)
	end
	roundActive=false
	local winner=scores.Red>scores.Blue and "Red" or (scores.Blue>scores.Red and "Blue" or "Draw")
	if winner~="Draw" then
		for _,player in ipairs(participants) do
			if player.Team and player.Team.Name==winner then
				updateStat(player,"Wins",1)
				updateStat(player,"Coins",50)
			end
		end
	end
	broadcast(winner=="Draw" and "Round Draw" or (winner.." Wins!"),0,winner)
	task.wait(5)
	clearArena()
	for _,player in ipairs(Players:GetPlayers()) do
		queued[player]=false
		Queue:FireClient(player,false)
		player.Team=nil
		player.Neutral=true
		ammo[player]=nil
		loadCharacter(player)
		moveToLobby(player)
		saveProfile(player)
	end
	roundStarting=false
	broadcast("Lobby",0)
end

local function setupPlayer(player)
	local ok,data=pcall(function() return Store:GetAsync("u_"..player.UserId) end)
	if not ok then warn("LemonFrenzy load failed for",player.UserId,data) end
	profiles[player]=sanitizeProfile(ok and data or nil)
	setStats(player)
	queued[player]=false
	player.CharacterAdded:Connect(function(character)
		local humanoid=character:WaitForChild("Humanoid",8)
		if humanoid then
			humanoid.MaxHealth,humanoid.Health=100,100
			humanoid.Died:Connect(function()
				local attackerId=humanoid:GetAttribute("LastTaggedBy")
				local attacker=attackerId and Players:GetPlayerByUserId(attackerId)
				if attacker and attacker~=player and attacker.Team and player.Team and attacker.Team~=player.Team then
					updateStat(attacker,"Tags",1)
					if roundActive then scores[attacker.Team.Name]+=1 end
				end
			end)
		end
	end)
	task.defer(function() sendProfile(player) end)
	task.defer(function() moveToLobby(player) end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _,player in ipairs(Players:GetPlayers()) do task.spawn(setupPlayer,player) end
Players.PlayerRemoving:Connect(function(player)
	saveProfile(player)
	profiles[player],queued[player],ammo[player],lastShot[player],reloading[player],votes[player]=nil,nil,nil,nil,nil,nil
end)

Queue.OnServerEvent:Connect(function(player,join)
	if roundActive or roundStarting then return end
	queued[player]=join==true
	broadcast("Lobby",0)
	if join==true then task.spawn(startMatch) end
end)

VoteMap.OnServerEvent:Connect(function(player,mapName)
	if not queued[player] or roundActive or roundStarting then return end
	if type(mapName)=="string" and Maps[mapName] then votes[player]=mapName; broadcast("Map voting",0) end
end)

Equip.OnServerEvent:Connect(function(player,weaponName)
	local p=profiles[player]
	if not p or type(weaponName)~="string" or not Weapons[weaponName] or not p.Owned[weaponName] then return end
	p.Weapon=weaponName
	local w=Weapons[weaponName]
	ammo[player]={clip=w.Magazine,reserve=w.Reserve}
	Reload:FireClient(player,"Ammo",w.Magazine,w.Reserve)
	sendProfile(player)
end)

Customize.OnServerEvent:Connect(function(player,itemName)
	local p=profiles[player]
	if not p or type(itemName)~="string" or not Config.Unlocks[itemName] then return end
	local item=Config.Unlocks[itemName]
	if not p.Owned[itemName] then
		if p.Coins<item.Cost then return end
		updateStat(player,"Coins",-item.Cost)
		p.Owned[itemName]=true
	end
	if item.Type=="Cosmetic" then p.Cosmetic=itemName end
	if item.Type=="Weapon" then p.Weapon=itemName end
	sendProfile(player)
	saveProfile(player)
end)

Reload.OnServerEvent:Connect(function(player)
	if not roundActive or reloading[player] then return end
	local p=profiles[player]
	local weapon=p and Weapons[p.Weapon]
	local state=ammo[player]
	if not weapon or not state or state.clip>=weapon.Magazine or state.reserve<=0 then return end
	reloading[player]=true
	Reload:FireClient(player,"Started",weapon.ReloadTime)
	task.delay(weapon.ReloadTime,function()
		if player.Parent==Players and ammo[player] and profiles[player] then
			local needed=weapon.Magazine-ammo[player].clip
			local loaded=math.min(needed,ammo[player].reserve)
			ammo[player].clip+=loaded
			ammo[player].reserve-=loaded
			Reload:FireClient(player,"Finished",ammo[player].clip,ammo[player].reserve)
		end
		reloading[player]=nil
	end)
end)

Fire.OnServerEvent:Connect(function(player,origin,direction)
	if not roundActive or not player.Team or typeof(origin)~="Vector3" or typeof(direction)~="Vector3" then return end
	if direction.Magnitude<0.9 or direction.Magnitude>1.1 or reloading[player] then return end
	local p=profiles[player]
	local weapon=p and Weapons[p.Weapon]
	local state=ammo[player]
	if not weapon or not state or state.clip<=0 then return end
	local now=os.clock()
	if lastShot[player] and now-lastShot[player]<weapon.FireDelay*0.88 then return end
	lastShot[player]=now
	local character=player.Character
	local head=character and character:FindFirstChild("Head")
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid or humanoid.Health<=0 or (origin-head.Position).Magnitude>12 then return end
	state.clip-=1
	Reload:FireClient(player,"Ammo",state.clip,state.reserve)
	local spread=Vector3.new((math.random()-0.5)*weapon.Spread,(math.random()-0.5)*weapon.Spread,0)
	local shotDirection=(direction.Unit+spread).Unit
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={character}
	params.IgnoreWater=true
	local result=Workspace:Raycast(head.Position,shotDirection*weapon.Range,params)
	local finish=head.Position+shotDirection*weapon.Range
	if result then
		finish=result.Position
		local model=result.Instance:FindFirstAncestorOfClass("Model")
		local targetHumanoid=model and model:FindFirstChildOfClass("Humanoid")
		local targetPlayer=model and Players:GetPlayerFromCharacter(model)
		if targetHumanoid and targetPlayer and targetPlayer~=player and targetPlayer.Team~=player.Team then
			targetHumanoid:SetAttribute("LastTaggedBy",player.UserId)
			targetHumanoid:TakeDamage(weapon.Damage)
		end
	end
	local color=Config.TeamInfo[player.Team.Name].Color
	if p.Cosmetic=="Neon" then color=Color3.fromRGB(80,255,190) elseif p.Cosmetic=="Stripes" then color=Color3.fromRGB(255,130,190) end
	effect(head.Position,finish,color)
end)

task.spawn(function()
	while true do
		if not roundActive and not roundStarting then
			local count=0
			for player,yes in pairs(queued) do if yes and player.Parent==Players then count+=1 end end
			broadcast(count>=Config.MinimumPlayers and "Queue ready" or "Waiting for players",0)
		end
		task.wait(2)
	end
end)

task.spawn(function()
	while true do
		task.wait(90)
		for _,player in ipairs(Players:GetPlayers()) do saveProfile(player) end
	end
end)

game:BindToClose(function()
	for _,player in ipairs(Players:GetPlayers()) do saveProfile(player) end
	task.wait(2)
end)
