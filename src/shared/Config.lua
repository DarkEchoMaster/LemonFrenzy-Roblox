local Config = {}

Config.GameName = "LEMONFRENZY"
Config.RoundLength = 180
Config.IntermissionLength = 12
Config.MinimumPlayers = 2
Config.ScoreLimit = 30
Config.RespawnTime = 4
Config.DataStoreName = "LemonFrenzy_PlayerData_v1"
Config.DefaultLoadout = "Classic"
Config.DefaultCosmetic = "Lemon"
Config.LobbyPosition = Vector3.new(0, 8, 260)

Config.TeamInfo = {
	Red = { Name = "Red", BrickColor = BrickColor.new("Really red"), Color = Color3.fromRGB(255, 75, 80) },
	Blue = { Name = "Blue", BrickColor = BrickColor.new("Really blue"), Color = Color3.fromRGB(70, 155, 255) },
}

Config.Unlocks = {
	Classic = { Cost = 0, Type = "Weapon" },
	Rapid = { Cost = 150, Type = "Weapon" },
	Heavy = { Cost = 300, Type = "Weapon" },
	Lemon = { Cost = 0, Type = "Cosmetic" },
	Stripes = { Cost = 100, Type = "Cosmetic" },
	Neon = { Cost = 250, Type = "Cosmetic" },
}

return Config
