local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("LemonFrenzyRemotes")
local Fire = remotes:WaitForChild("FirePaintball")
local Reload = remotes:WaitForChild("Reload")
local Equip = remotes:WaitForChild("Equip")
local Queue = remotes:WaitForChild("Queue")
local VoteMap = remotes:WaitForChild("VoteMap")
local Customize = remotes:WaitForChild("Customize")
local State = remotes:WaitForChild("MatchState")
local Inventory = remotes:WaitForChild("Inventory")

local gui = Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.IgnoreGuiInset="LemonFrenzyHUD",false,true
gui.Parent=player:WaitForChild("PlayerGui")

local function corner(object,radius)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(0,radius or 10)
	c.Parent=object
end
local function label(parent,name,size,pos,text,textSize)
	local item=Instance.new("TextLabel")
	item.Name,item.Size,item.Position=name,size,pos
	item.BackgroundColor3=Color3.fromRGB(20,26,34)
	item.BackgroundTransparency=0.12
	item.BorderSizePixel=0
	item.Text = text or ""
	item.TextColor3=Color3.new(1,1,1)
	item.Font=Enum.Font.GothamBold
	item.TextSize=textSize or 15
	item.Parent=parent
	corner(item,9)
	return item
end
local function button(parent,name,size,pos,text)
	local item=Instance.new("TextButton")
	item.Name,item.Size,item.Position=name,size,pos
	item.BackgroundColor3=Color3.fromRGB(255,205,55)
	item.BorderSizePixel=0
	item.Text,text and text or ""
	item.TextColor3=Color3.fromRGB(28,32,38)
	item.Font=Enum.Font.GothamBold
	item.TextSize=14
	item.AutoButtonColor=true
	item.Parent=parent
	corner(item,9)
	return item
end

local top=label(gui,"TopBar",UDim2.fromOffset(300,42),UDim2.new(0.5,-150,0,14),"🍋  LEMONFRENZY",20)
top.TextColor3=Color3.fromRGB(255,218,80)
local score=label(gui,"Score",UDim2.fromOffset(250,38),UDim2.new(0.5,-125,0,62),"RED  0  —  0  BLUE",16)
local phase=label(gui,"Phase",UDim2.fromOffset(260,32),UDim2.new(0.5,-130,0,105),"LOBBY",13)
local ammoLabel=label(gui,"Ammo",UDim2.fromOffset(150,42),UDim2.new(1,-170,1,-65),"12 / 60",20)
local weaponLabel=label(gui,"Weapon",UDim2.fromOffset(150,28),UDim2.new(1,-170,1,-96),"CLASSIC",12)
local tagsLabel=label(gui,"Tags",UDim2.fromOffset(130,32),UDim2.new(0,16,0,16),"TAGS  0",14)

local cross=label(gui,"Crosshair",UDim2.fromOffset(36,36),UDim2.new(0.5,-18,0.5,-18),"+",30)
cross.BackgroundTransparency=1
cross.TextStrokeTransparency=0.25

local lobbyPanel=Instance.new("Frame")
lobbyPanel.Name="LobbyPanel"
lobbyPanel.Size=UDim2.fromOffset(330,300)
lobbyPanel.AnchorPoint=Vector2.new(0.5,0.5)
lobbyPanel.Position=UDim2.fromScale(0.5,0.55)
lobbyPanel.BackgroundColor3=Color3.fromRGB(22,29,38)
lobbyPanel.BackgroundTransparency=0.04
lobbyPanel.Parent=gui
corner(lobbyPanel,16)
local lobbyTitle=label(lobbyPanel,"LobbyTitle",UDim2.new(1,-24,0,34),UDim2.fromOffset(12,10),"MATCH LOBBY",18)
local queueButton=button(lobbyPanel,"QueueButton",UDim2.new(1,-24,0,42),UDim2.fromOffset(12,54),"JOIN MATCH QUEUE")
local mapTitle=label(lobbyPanel,"MapTitle",UDim2.new(1,-24,0,26),UDim2.fromOffset(12,106),"VOTE FOR THE NEXT ARENA",12)
local mapButtons={}
for index,mapName in ipairs({"ContainerYard","CandyPark","Depot"}) do
	local b=button(lobbyPanel,"Vote"..mapName,UDim2.new(1,-24,0,34),UDim2.fromOffset(12,136+(index-1)*40),mapName)
	mapButtons[mapName]=b
	b.Activated:Connect(function() VoteMap:FireServer(mapName) end)
end
local lockerButton=button(lobbyPanel,"LockerButton",UDim2.new(1,-24,0,34),UDim2.fromOffset(12,260),"OPEN LOADOUT / LOCKER")

local locker=Instance.new("Frame")
locker.Name="Locker"
locker.Size=UDim2.fromOffset(330,320)
locker.AnchorPoint=Vector2.new(0.5,0.5)
locker.Position=UDim2.fromScale(0.5,0.5)
locker.BackgroundColor3=Color3.fromRGB(22,29,38)
locker.Visible=false
locker.Parent=gui
corner(locker,16)
label(locker,"LockerTitle",UDim2.new(1,-24,0,36),UDim2.fromOffset(12,10),"LOADOUT & CUSTOMIZATION",15)
local coinsLabel=label(locker,"Coins",UDim2.new(1,-24,0,28),UDim2.fromOffset(12,50),"COINS  0",13)
local lockerButtons={}
local lockerItems={"Classic","Rapid","Heavy","Lemon","Stripes","Neon"}
for index,itemName in ipairs(lockerItems) do
	local b=button(locker,"Item"..itemName,UDim2.new(1,-24,0,32),UDim2.fromOffset(12,84+(index-1)*36),itemName)
	lockerButtons[itemName]=b
	b.Activated:Connect(function()
		if index<=3 then Equip:FireServer(itemName) else Customize:FireServer(itemName) end
	end)
end
local closeLocker=button(locker,"Close",UDim2.new(1,-24,0,30),UDim2.fromOffset(12,302),"CLOSE")

local mobileFire=button(gui,"MobileFire",UDim2.fromOffset(82,82),UDim2.new(1,-24,1,-28),"FIRE")
mobileFire.AnchorPoint=Vector2.new(1,1)
mobileFire.Visible=UserInputService.TouchEnabled
mobileFire.TextSize=18

local currentWeapon="Classic"
local weaponData={}
local clip,reserve=12,60
local equippedCosmetic="Lemon"
local queued=false
local isReloading=false
local fireReady=true
local recoil=0
local sway=0
local viewmodelParts={}
local currentMap="ContainerYard"

local function makeVMPart(name,size,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color=name,size,color
	p.Material=material or Enum.Material.SmoothPlastic
	p.Shape=shape or Enum.PartType.Block
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.CastShadow=false
	p.Parent=workspace.CurrentCamera
	table.insert(viewmodelParts,p)
	return p
end

local marker={}
local function buildViewmodel()
	for _,part in ipairs(viewmodelParts) do part:Destroy() end
	table.clear(viewmodelParts)
	local accent=equippedCosmetic=="Neon" and Color3.fromRGB(80,255,190) or (equippedCosmetic=="Stripes" and Color3.fromRGB(255,130,190) or Color3.fromRGB(255,205,55))
	marker.body=makeVMPart("MarkerBody",Vector3.new(0.28,0.32,1.05),Color3.fromRGB(40,47,58),Enum.Material.Metal)
	marker.grip=makeVMPart("MarkerGrip",Vector3.new(0.22,0.48,0.28),Color3.fromRGB(28,32,40))
	marker.barrel=makeVMPart("MarkerBarrel",Vector3.new(0.12,0.12,0.85),Color3.fromRGB(145,155,165),Enum.Material.Metal)
	marker.hopper=makeVMPart("MarkerHopper",Vector3.new(0.48,0.28,0.42),accent,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
	marker.sight=makeVMPart("MarkerSight",Vector3.new(0.16,0.12,0.18),accent,Enum.Material.Neon)
	marker.body.Transparency=0
end

local function updateAmmo()
	ammoLabel.Text=string.format("%d / %d",clip,reserve)
	weaponLabel.Text=string.upper(currentWeapon)
end

local function reload()
	if isReloading or clip>=((weaponData[currentWeapon] and weaponData[currentWeapon].Magazine) or 12) or reserve<=0 then return end
	Reload:FireServer()
end

local function fire()
	if not fireReady or isReloading or clip<=0 then
		if clip<=0 then reload() end
		return
	end
	local camera=workspace.CurrentCamera
	local character=player.Character
	local head=character and character:FindFirstChild("Head")
	if not camera or not head then return end
	fireReady=false
	local ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
	Fire:FireServer(head.Position,ray.Direction.Unit)
	recoil=math.min(recoil+0.12,0.32)
	local delayTime=(weaponData[currentWeapon] and weaponData[currentWeapon].FireDelay) or 0.38
	task.delay(delayTime,function() fireReady=true end)
end

queueButton.Activated:Connect(function()
	queued=not queued
	Queue:FireServer(queued)
	queueButton.Text=queued and "LEAVE MATCH QUEUE" or "JOIN MATCH QUEUE"
end)
Queue.OnClientEvent:Connect(function(value)
	queued=value==true
	queueButton.Text=queued and "LEAVE MATCH QUEUE" or "JOIN MATCH QUEUE"
end)
lockerButton.Activated:Connect(function() locker.Visible=true end)
closeLocker.Activated:Connect(function() locker.Visible=false end)
mobileFire.Activated:Connect(fire)

Inventory.OnClientEvent:Connect(function(data)
	if typeof(data)~="table" then return end
	weaponData=data.weapons or weaponData
	currentWeapon=data.weapon or currentWeapon
	equippedCosmetic=data.cosmetic or equippedCosmetic
	coinsLabel.Text="COINS  "..tostring(data.coins or 0)
	for name,b in pairs(lockerButtons) do
		local owned=data.owned and data.owned[name]
		b.Text=name..(owned and "  •  OWNED" or (name=="Rapid" and "  •  150 COINS" or name=="Heavy" and "  •  300 COINS" or name=="Stripes" and "  •  100 COINS" or name=="Neon" and "  •  250 COINS" or ""))
	end
	updateAmmo()
	buildViewmodel()
end)

Reload.OnClientEvent:Connect(function(status,a,b)
	if status=="Started" then
		isReloading=true
		recoil=recoil+0.08
	elseif status=="Finished" or status=="Ammo" then
		isReloading=false
		clip,reserve=a or clip,b or reserve
		updateAmmo()
	end
end)

State.OnClientEvent:Connect(function(data)
	if typeof(data)~="table" then return end
	score.Text=string.format("RED  %d  —  %d  BLUE",data.redScore or 0,data.blueScore or 0)
	local seconds=math.max(0,data.timeLeft or 0)
	phase.Text=string.format("%s  •  %02d:%02d",string.upper(data.phase or "MATCH"),math.floor(seconds/60),seconds%60)
	if data.winner then phase.Text=data.winner=="Draw" and "ROUND DRAW" or string.upper(data.winner.." TEAM WINS!") end
	if data.map then currentMap=data.map end
	local votes=data.votes or {}
	for mapName,b in pairs(mapButtons) do
		b.Text=mapName.."  •  "..tostring(votes[mapName] or 0)
	end
	lobbyPanel.Visible=not (data.phase=="In Progress" or data.phase=="Match starting")
	if data.phase=="In Progress" then locker.Visible=false end
	if data.phase=="Waiting for players" then
		lobbyTitle.Text="LOBBY  •  "..tostring(data.queued or 0).."/"..tostring(data.minimum or 2).." QUEUED"
	elseif data.phase=="Match starting" then
		lobbyTitle.Text="MATCH STARTING  •  "..tostring(data.timeLeft or 0)
	else
		lobbyTitle.Text="MATCH LOBBY"
	end
end)

local function updateTags()
	local stats=player:FindFirstChild("leaderstats")
	local tags=stats and stats:FindFirstChild("Tags")
	if tags then tagsLabel.Text="TAGS  "..tags.Value end
end
player.ChildAdded:Connect(function(child)
	if child.Name=="leaderstats" then
		local tags=child:WaitForChild("Tags",5)
		if tags then tags.Changed:Connect(updateTags);updateTags() end
	end
end)
task.defer(updateTags)

UserInputService.InputBegan:Connect(function(input,processed)
	if processed then return end
	if input.UserInputType==Enum.UserInputType.MouseButton1 then fire() end
	if input.KeyCode==Enum.KeyCode.R then reload() end
	if input.KeyCode==Enum.KeyCode.One then Equip:FireServer("Classic") end
	if input.KeyCode==Enum.KeyCode.Two then Equip:FireServer("Rapid") end
	if input.KeyCode==Enum.KeyCode.Three then Equip:FireServer("Heavy") end
	if input.KeyCode==Enum.KeyCode.B then locker.Visible=not locker.Visible end
end)

local function setFirstPerson()
	player.CameraMode=Enum.CameraMode.LockFirstPerson
	player.CameraMinZoomDistance=0.5
	player.CameraMaxZoomDistance=0.5
end
setFirstPerson()
player.CharacterAdded:Connect(function()
	task.wait(0.4)
	setFirstPerson()
	buildViewmodel()
end)

RunService.RenderStepped:Connect(function(dt)
	local camera=workspace.CurrentCamera
	if not camera or #viewmodelParts==0 then return end
	local move=UserInputService:GetMouseDelta()
	sway=sway+(math.clamp(-move.X*0.0015,-0.035,0.035)-sway)*math.min(dt*12,1)
	recoil=recoil*math.max(0,1-dt*8)
	local base=CFrame.new(0.72,-0.72-(isReloading and 0.18 or 0),-1.25)*CFrame.Angles(-0.08+recoil+(isReloading and 0.62 or 0),sway,isReloading and 0.12 or 0)
	local function place(part,offset) if part then part.CFrame=camera.CFrame*base*offset end end
	place(marker.body,CFrame.new(0,0,0))
	place(marker.grip,CFrame.new(0,-0.32,0.2)*CFrame.Angles(-0.18,0,0))
	place(marker.barrel,CFrame.new(0,0,-0.86))
	place(marker.hopper,CFrame.new(0,0.29,0.05))
	place(marker.sight,CFrame.new(0,0.22,-0.43))
end)

buildViewmodel()
