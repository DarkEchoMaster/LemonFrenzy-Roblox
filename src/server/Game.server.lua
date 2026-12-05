local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

Players.RespawnTime = Config.RespawnTime

local remotes = ReplicatedStorage:FindFirstChild("LemonFrenzyRemotes") or Instance.new("Folder")
remotes.Name = "LemonFrenzyRemotes"
remotes.Parent = ReplicatedStorage

local fireRemote = remotes:FindFirstChild("FirePaintball") or Instance.new("RemoteEvent")
fireRemote.Name = "FirePaintball"
fireRemote.Parent = remotes

local stateRemote = remotes:FindFirstChild("MatchState") or Instance.new("RemoteEvent")
stateRemote.Name = "MatchState"
stateRemote.Parent = remotes

local teamsByName = {}
for name, info in pairs(Config.TeamInfo) do
	local team = Teams:FindFirstChild(name) or Instance.new("Team")
	team.Name = name
	team.TeamColor = info.BrickColor
	team.AutoAssignable = false
	team.Parent = Teams
	teamsByName[name] = team
end

local oldMap = Workspace:FindFirstChild("LemonFrenzyArena")
if oldMap then oldMap:Destroy() end

local map = Instance.new("Folder")
map.Name = "LemonFrenzyArena"
map.Parent = Workspace

local function makePart(name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = map
	return part
end

-- First playable blockout: a bright container-yard arena.
makePart("ArenaFloor", Vector3.new(240, 2, 180), Vector3.new(0, -1, 0), Color3.fromRGB(94, 111, 94), Enum.Material.Concrete)
makePart("NorthWall", Vector3.new(240, 22, 4), Vector3.new(0, 10, -92), Color3.fromRGB(42, 48, 54), Enum.Material.Metal)
makePart("SouthWall", Vector3.new(240, 22, 4), Vector3.new(0, 10, 92), Color3.fromRGB(42, 48, 54), Enum.Material.Metal)
makePart("EastWall", Vector3.new(4, 22, 180), Vector3.new(122, 10, 0), Color3.fromRGB(42, 48, 54), Enum.Material.Metal)
makePart("WestWall", Vector3.new(4, 22, 180), Vector3.new(-122, 10, 0), Color3.fromRGB(42, 48, 54), Enum.Material.Metal)

local containerColors = {
	Color3.fromRGB(245, 190, 48),
	Color3.fromRGB(48, 142, 190),
	Color3.fromRGB(222, 87, 72),
	Color3.fromRGB(92, 166, 112),
}
local containers = {
	{Vector3.new(34, 12, 12), Vector3.new(-62, 6, -42)},
	{Vector3.new(34, 12, 12), Vector3.new(62, 6, 42)},
	{Vector3.new(12, 12, 34), Vector3.new(0, 6, -52)},
	{Vector3.new(12, 12, 34), Vector3.new(0, 6, 52)},
	{Vector3.new(26, 10, 10), Vector3.new(-38, 5, 22)},
	{Vector3.new(26, 10, 10), Vector3.new(38, 5, -22)},
	{Vector3.new(18, 8, 8), Vector3.new(-88, 4, 0)},
	{Vector3.new(18, 8, 8), Vector3.new(88, 4, 0)},
}
for index, item in ipairs(containers) do
	makePart("PaintContainer" .. index, item[1], item[2], containerColors[((index - 1) % #containerColors) + 1], Enum.Material.Metal)
end

for index = 1, 12 do
	local x = ((index - 1) % 4) * 48 - 72
	local z = math.floor((index - 1) / 4) * 42 - 42
	makePart("CoverBarrier" .. index, Vector3.new(12, 5, 3), Vector3.new(x, 2.5, z), Color3.fromRGB(235, 225, 195), Enum.Material.SmoothPlastic)
end

local spawnLocations = {}
for teamName, z in pairs({Red = 68, Blue = -68}) do
	local info = Config.TeamInfo[teamName]
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = teamName .. "Spawn"
	spawn.Size = Vector3.new(18, 1, 18)
	spawn.Position = Vector3.new(0, 1, z)
	spawn.Anchored = true
	spawn.Neutral = false
	spawn.TeamColor = info.BrickColor
	spawn.AllowTeamChangeOnTouch = false
	spawn.Duration = 0
	spawn.Color = info.Color
	spawn.Material = Enum.Material.Neon
	spawn.Parent = map
	spawnLocations[teamName] = spawn
end

local teamScores = {Red = 0, Blue = 0}
local lastShotAt = {}
local roundActive = false
local roundNumber = 0

local function broadcastState(phase, timeLeft, winner)
	stateRemote:FireAllClients({
		phase = phase,
		timeLeft = timeLeft,
		redScore = teamScores.Red,
		blueScore = teamScores.Blue,
		scoreLimit = Config.ScoreLimit,
		round = roundNumber,
		winner = winner,
	})
end

local function assignTeam(player)
	local redCount, blueCount = 0, 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Team then
			if other.Team.Name == "Red" then redCount += 1 end
			if other.Team.Name == "Blue" then blueCount += 1 end
		end
	end
	local teamName = redCount <= blueCount and "Red" or "Blue"
	player.Team = teamsByName[teamName]
	player.Neutral = false
end

local function setupPlayer(player)
	assignTeam(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player

	local kos = Instance.new("IntValue")
	kos.Name = "Tags"
	kos.Value = 0
	kos.Parent = stats

	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Value = 0
	wins.Parent = stats

	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.MaxHealth = 100
			humanoid.Health = 100
			humanoid.Died:Connect(function()
				local attackerId = humanoid:GetAttribute("LastTaggedBy")
				if attackerId then
					local attacker = Players:GetPlayerByUserId(attackerId)
					if attacker and attacker ~= player and attacker.Team then
						local attackerStats = attacker:FindFirstChild("leaderstats")
						local tagCount = attackerStats and attackerStats:FindFirstChild("Tags")
						if tagCount then tagCount.Value += 1 end
						local teamName = attacker.Team.Name
						if roundActive and teamScores[teamName] then
							teamScores[teamName] += 1
							broadcastState("In Progress", 0)
						end
					end
				end
			end)
		end
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
Players.PlayerRemoving:Connect(function(player)
	lastShotAt[player] = nil
end)

local function makePaintEffect(startPosition, endPosition, color)
	local distance = (endPosition - startPosition).Magnitude
	if distance < 1 then return end
	local tracer = Instance.new("Part")
	tracer.Name = "PaintTrail"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = color
	tracer.Size = Vector3.new(0.16, 0.16, distance)
	tracer.CFrame = CFrame.lookAt((startPosition + endPosition) / 2, endPosition)
	tracer.Parent = Workspace
	Debris:AddItem(tracer, 0.08)

	local splat = Instance.new("Part")
	splat.Name = "PaintSplat"
	splat.Shape = Enum.PartType.Ball
	splat.Size = Vector3.new(0.8, 0.8, 0.8)
	splat.Anchored = true
	splat.CanCollide = false
	splat.CanQuery = false
	splat.Material = Enum.Material.Neon
	splat.Color = color
	splat.Position = endPosition
	splat.Parent = Workspace
	Debris:AddItem(splat, 2)
end

fireRemote.OnServerEvent:Connect(function(player, clientOrigin, direction)
	if typeof(clientOrigin) ~= "Vector3" or typeof(direction) ~= "Vector3" then return end
	if direction.Magnitude < 0.9 or direction.Magnitude > 1.1 then return end
	if not roundActive or not player.Team then return end

	local now = os.clock()
	if lastShotAt[player] and now - lastShotAt[player] < Config.FireCooldown then return end
	lastShotAt[player] = now

	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not humanoid or humanoid.Health <= 0 or not head then return end
	if (clientOrigin - head.Position).Magnitude > 12 then return end

	local origin = head.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character, map}
	params.IgnoreWater = true

	local result = Workspace:Raycast(origin, direction.Unit * Config.PaintballRange, params)
	local endPosition = origin + direction.Unit * Config.PaintballRange
	if result then
		endPosition = result.Position
		local targetModel = result.Instance:FindFirstAncestorOfClass("Model")
		local targetHumanoid = targetModel and targetModel:FindFirstChildOfClass("Humanoid")
		local targetPlayer = targetModel and Players:GetPlayerFromCharacter(targetModel)
		if targetHumanoid and targetPlayer and targetPlayer ~= player and targetPlayer.Team ~= player.Team then
			targetHumanoid:SetAttribute("LastTaggedBy", player.UserId)
			targetHumanoid:TakeDamage(Config.PaintballDamage)
		end
	end

	makePaintEffect(origin, endPosition, Config.TeamInfo[player.Team.Name].Color)
end)

task.spawn(function()
	while true do
		roundActive = false
		for remaining = Config.IntermissionLength, 0, -1 do
			broadcastState("Intermission", remaining)
			task.wait(1)
		end

		roundNumber += 1
		teamScores.Red = 0
		teamScores.Blue = 0
		roundActive = true

		for _, player in ipairs(Players:GetPlayers()) do
			player:LoadCharacter()
		end

		local winner = nil
		for remaining = Config.RoundLength, 0, -1 do
			broadcastState("In Progress", remaining)
			if teamScores.Red >= Config.ScoreLimit then winner = "Red" break end
			if teamScores.Blue >= Config.ScoreLimit then winner = "Blue" break end
			task.wait(1)
		end

		roundActive = false
		if not winner then
			if teamScores.Red > teamScores.Blue then winner = "Red"
			elseif teamScores.Blue > teamScores.Red then winner = "Blue"
			else winner = "Draw" end
		end
		if winner ~= "Draw" then
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Team and player.Team.Name == winner then
					local stats = player:FindFirstChild("leaderstats")
					local wins = stats and stats:FindFirstChild("Wins")
					if wins then wins.Value += 1 end
				end
			end
		end
		broadcastState(winner == "Draw" and "Round Draw" or (winner .. " Wins!"), 0, winner)
		task.wait(6)
	end
end)
