local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("LemonFrenzyRemotes")
local fireRemote = remotes:WaitForChild("FirePaintball")
local stateRemote = remotes:WaitForChild("MatchState")

local gui = Instance.new("ScreenGui")
gui.Name = "LemonFrenzyHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeLabel(name, size, position, text, textSize)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundColor3 = Color3.fromRGB(20, 25, 31)
	label.BackgroundTransparency = 0.12
	label.BorderSizePixel = 0
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	return label
end

local title = makeLabel("Title", UDim2.fromOffset(220, 42), UDim2.new(0, 18, 0, 18), "🍋 LEMONFRENZY", 20)
title.TextColor3 = Color3.fromRGB(255, 220, 65)

local score = makeLabel("Score", UDim2.fromOffset(260, 42), UDim2.new(0.5, -130, 0, 18), "RED  0   -   0  BLUE", 17)
local phase = makeLabel("Phase", UDim2.fromOffset(220, 34), UDim2.new(0.5, -110, 0, 66), "Waiting for match...", 14)
local status = makeLabel("Status", UDim2.fromOffset(190, 34), UDim2.new(0, 18, 0, 68), "MARKER READY  •  3 TAGS", 13)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Position = UDim2.new(0, 18, 0, 68)

local crosshair = Instance.new("TextLabel")
crosshair.Name = "Crosshair"
crosshair.Size = UDim2.fromOffset(32, 32)
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.BackgroundTransparency = 1
crosshair.Text = "+"
crosshair.TextColor3 = Color3.fromRGB(255, 255, 255)
crosshair.TextStrokeTransparency = 0.2
crosshair.Font = Enum.Font.GothamBlack
crosshair.TextSize = 30
crosshair.Parent = gui

local fireButton = Instance.new("TextButton")
fireButton.Name = "MobileFire"
fireButton.Size = UDim2.fromOffset(86, 86)
fireButton.AnchorPoint = Vector2.new(1, 1)
fireButton.Position = UDim2.new(1, -28, 1, -34)
fireButton.BackgroundColor3 = Color3.fromRGB(255, 205, 55)
fireButton.TextColor3 = Color3.fromRGB(35, 35, 35)
fireButton.Text = "FIRE"
fireButton.TextSize = 19
fireButton.Font = Enum.Font.GothamBlack
fireButton.Visible = UserInputService.TouchEnabled
fireButton.Parent = gui
local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(1, 0)
buttonCorner.Parent = fireButton
local buttonStroke = Instance.new("UIStroke")
buttonStroke.Thickness = 3
buttonStroke.Color = Color3.fromRGB(255, 255, 255)
buttonStroke.Parent = fireButton

local function fire()
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then return end
	local head = character:FindFirstChild("Head")
	if not head then return end

	local inset = GuiService:GetGuiInset()
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2 - inset.Y / 2)
	fireRemote:FireServer(head.Position, ray.Direction.Unit)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		fire()
	end
end)
fireButton.Activated:Connect(fire)

stateRemote.OnClientEvent:Connect(function(state)
	if typeof(state) ~= "table" then return end
	score.Text = string.format("RED  %d   -   %d  BLUE", state.redScore or 0, state.blueScore or 0)
	local seconds = math.max(0, state.timeLeft or 0)
	local minutes = math.floor(seconds / 60)
	local remainder = seconds % 60
	phase.Text = string.format("%s  •  %02d:%02d", state.phase or "Match", minutes, remainder)
	if state.winner then
		phase.Text = state.winner == "Draw" and "ROUND DRAW" or (state.winner .. " TEAM WINS!")
	end
end)

local function updateStats()
	local stats = player:FindFirstChild("leaderstats")
	local tags = stats and stats:FindFirstChild("Tags")
	if tags then status.Text = "MARKER READY  •  " .. tags.Value .. " TAGS" end
end
player.ChildAdded:Connect(function(child)
	if child.Name == "leaderstats" then
		child.ChildAdded:Connect(function(value)
			if value.Name == "Tags" then
				value.Changed:Connect(updateStats)
				updateStats()
			end
		end)
	end
end)
task.defer(updateStats)
