local Config = {}

Config.GameName = "LEMONFRENZY"
Config.RoundLength = 180
Config.IntermissionLength = 15
Config.ScoreLimit = 30
Config.RespawnTime = 4
Config.FireCooldown = 0.38
Config.PaintballRange = 350
Config.PaintballDamage = 34

Config.TeamInfo = {
	Red = {
		Name = "Red",
		BrickColor = BrickColor.new("Really red"),
		Color = Color3.fromRGB(255, 75, 80),
	},
	Blue = {
		Name = "Blue",
		BrickColor = BrickColor.new("Really blue"),
		Color = Color3.fromRGB(70, 155, 255),
	},
}

return Config
