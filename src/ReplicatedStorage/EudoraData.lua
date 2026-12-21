-- EudoraData.lua (ModuleScript em ReplicatedStorage)
-- Dados dos herois e poderes. Compartilhado entre servidor e cliente.

local EudoraData = {}

-- Cores em RGB 0-255
local function rgb(r, g, b)
	return { r, g, b }
end

EudoraData.Heroes = {
	{
		Id = "francisco", Weapon = "sword", Name = "Francisco", Class = "Paladino", UnlockLevel = 1,
		Primary = rgb(245, 240, 225), Secondary = rgb(212, 175, 55), Accent = rgb(180, 30, 40),
		Accessory = "cape", AccessoryColor = rgb(245, 245, 245),
		MaxHealth = 180, MaxMana = 80, WalkSpeed = 17, Damage = 22, Ranged = false,
		Powers = {
			{ Key = "Q", Name = "Golpe Sagrado", Mana = 0, Cooldown = 0.6, DamageMult = 1.0, Kind = "melee" },
			{ Key = "E", Name = "Luz Curativa", Mana = 20, Cooldown = 8, DamageMult = 0, Kind = "heal" },
			{ Key = "R", Name = "Escudo de Fe", Mana = 15, Cooldown = 10, DamageMult = 0.8, Kind = "aoe" },
			{ Key = "F", Name = "Martelo Celeste", Mana = 25, Cooldown = 7, DamageMult = 2.0, Kind = "projectile" },
			{ Key = "G", Name = "Julgamento Dourado", Mana = 50, Cooldown = 25, DamageMult = 4.0, Kind = "signature" },
		},
	},
	{
		Id = "heroi_base", Weapon = "sword", Name = "Heroi Base", Class = "Cavaleiro", UnlockLevel = 1,
		Primary = rgb(190, 195, 205), Secondary = rgb(212, 175, 55), Accent = rgb(190, 30, 35),
		Accessory = "cape", AccessoryColor = rgb(190, 30, 35),
		MaxHealth = 170, MaxMana = 70, WalkSpeed = 17, Damage = 21, Ranged = false,
		Powers = {
			{ Key = "Q", Name = "Corte Heroico", Mana = 0, Cooldown = 0.6, DamageMult = 1.0, Kind = "melee" },
			{ Key = "E", Name = "Avanco", Mana = 10, Cooldown = 5, DamageMult = 1.2, Kind = "dash" },
			{ Key = "R", Name = "Giro de Lamina", Mana = 15, Cooldown = 8, DamageMult = 1.5, Kind = "aoe" },
			{ Key = "F", Name = "Lanca de Prata", Mana = 20, Cooldown = 6, DamageMult = 2.0, Kind = "projectile" },
			{ Key = "G", Name = "Investida Heroica", Mana = 45, Cooldown = 22, DamageMult = 3.6, Kind = "signature" },
		},
	},
	{
		Id = "thiago", Weapon = "axe", Name = "Thiago", Class = "Guerreiro", UnlockLevel = 5,
		Primary = rgb(170, 35, 35), Secondary = rgb(35, 35, 40), Accent = rgb(220, 50, 50),
		Accessory = "bandana", AccessoryColor = rgb(220, 40, 40),
		MaxHealth = 210, MaxMana = 60, WalkSpeed = 18, Damage = 26, Ranged = false,
		Powers = {
			{ Key = "Q", Name = "Machadada", Mana = 0, Cooldown = 0.7, DamageMult = 1.1, Kind = "melee" },
			{ Key = "E", Name = "Furia Vermelha", Mana = 12, Cooldown = 9, DamageMult = 1.4, Kind = "aoe" },
			{ Key = "R", Name = "Arremesso de Machado", Mana = 14, Cooldown = 5, DamageMult = 1.8, Kind = "projectile" },
			{ Key = "F", Name = "Pisao Brutal", Mana = 20, Cooldown = 8, DamageMult = 2.2, Kind = "aoe" },
			{ Key = "G", Name = "Terremoto Vermelho", Mana = 45, Cooldown = 24, DamageMult = 4.2, Kind = "signature" },
		},
	},
	{
		Id = "paulo", Weapon = "guitar", Name = "Paulo", Class = "Bardo", UnlockLevel = 10,
		Primary = rgb(105, 60, 160), Secondary = rgb(35, 30, 45), Accent = rgb(215, 45, 55),
		Accessory = "scarf", AccessoryColor = rgb(215, 45, 55),
		MaxHealth = 140, MaxMana = 120, WalkSpeed = 18, Damage = 19, Ranged = true,
		Powers = {
			{ Key = "Q", Name = "Nota Cortante", Mana = 0, Cooldown = 0.55, DamageMult = 1.0, Kind = "projectile" },
			{ Key = "E", Name = "Cancao da Cura", Mana = 22, Cooldown = 10, DamageMult = 0, Kind = "heal" },
			{ Key = "R", Name = "Acorde Atordoante", Mana = 18, Cooldown = 8, DamageMult = 1.3, Kind = "aoe" },
			{ Key = "F", Name = "Solo Veloz", Mana = 16, Cooldown = 6, DamageMult = 2.1, Kind = "burst" },
			{ Key = "G", Name = "Sinfonia das Ilhas", Mana = 55, Cooldown = 26, DamageMult = 4.0, Kind = "signature" },
		},
	},
	{
		Id = "francisca", Weapon = "staff", Name = "Francisca", Class = "Necromante", UnlockLevel = 15,
		Primary = rgb(35, 120, 70), Secondary = rgb(25, 35, 30), Accent = rgb(90, 230, 150),
		Accessory = "circlet", AccessoryColor = rgb(60, 220, 140),
		MaxHealth = 135, MaxMana = 140, WalkSpeed = 17, Damage = 23, Ranged = true,
		Powers = {
			{ Key = "Q", Name = "Seta Ossuda", Mana = 0, Cooldown = 0.6, DamageMult = 1.05, Kind = "projectile" },
			{ Key = "E", Name = "Drenar Vida", Mana = 18, Cooldown = 8, DamageMult = 1.4, Kind = "drain" },
			{ Key = "R", Name = "Nova Tumular", Mana = 20, Cooldown = 9, DamageMult = 1.6, Kind = "aoe" },
			{ Key = "F", Name = "Lancas de Osso", Mana = 22, Cooldown = 7, DamageMult = 2.2, Kind = "burst" },
			{ Key = "G", Name = "Chuva de Ossos", Mana = 60, Cooldown = 27, DamageMult = 4.4, Kind = "signature" },
		},
	},
	{
		Id = "timoteo", Weapon = "staff", Name = "Timoteo", Class = "Magico", UnlockLevel = 20,
		Primary = rgb(120, 55, 175), Secondary = rgb(150, 40, 55), Accent = rgb(170, 110, 255),
		Accessory = "circlet", AccessoryColor = rgb(170, 110, 255),
		MaxHealth = 130, MaxMana = 160, WalkSpeed = 17, Damage = 25, Ranged = true,
		Powers = {
			{ Key = "Q", Name = "Dardo Arcano", Mana = 0, Cooldown = 0.55, DamageMult = 1.1, Kind = "projectile" },
			{ Key = "E", Name = "Explosao Runica", Mana = 20, Cooldown = 7, DamageMult = 1.7, Kind = "aoe" },
			{ Key = "R", Name = "Teleporte Curto", Mana = 15, Cooldown = 6, DamageMult = 0, Kind = "dash" },
			{ Key = "F", Name = "Rajada Arcana", Mana = 24, Cooldown = 8, DamageMult = 2.4, Kind = "burst" },
			{ Key = "G", Name = "Meteoro Arcano", Mana = 65, Cooldown = 28, DamageMult = 4.8, Kind = "signature" },
		},
	},
}

EudoraData.HeroById = {}
for _, hero in ipairs(EudoraData.Heroes) do
	EudoraData.HeroById[hero.Id] = hero
end

-- Ilhas: posicao do centro da plataforma (bate com as Parts do mapa)
EudoraData.Islands = {
	{ Id = "gelo", Name = "Ilha do Gelo", Center = { 600, 4, 0 }, MonsterColor = rgb(150, 215, 255), MonsterName = "Lobo de Gelo", BaseHP = 90, BaseDamage = 9, XP = 45, Gold = 28, MiniBossName = "Yeti Anciao", BossName = "Dragao de Gelo Eterno" },
	{ Id = "vulcao", Name = "Ilha do Vulcao", Center = { 1200, 4, 0 }, MonsterColor = rgb(235, 110, 45), MonsterName = "Diabrete de Brasas", BaseHP = 130, BaseDamage = 12, XP = 65, Gold = 40, MiniBossName = "Golem de Lava", BossName = "Fenix de Brasas Primordial" },
	{ Id = "sombria", Name = "Ilha Sombria", Center = { 1800, 4, 0 }, MonsterColor = rgb(105, 70, 165), MonsterName = "Espectro Sombrio", BaseHP = 175, BaseDamage = 15, XP = 90, Gold = 58, MiniBossName = "Cavaleiro Sem Cabeca", BossName = "Lich Rei das Sombras" },
}

EudoraData.Rarities = {
	{ Name = "Comum", Color = rgb(200, 200, 200), Chance = 0.55, BonusDamage = 1 },
	{ Name = "Incomum", Color = rgb(80, 220, 110), Chance = 0.25, BonusDamage = 2 },
	{ Name = "Raro", Color = rgb(70, 140, 255), Chance = 0.12, BonusDamage = 4 },
	{ Name = "Epico", Color = rgb(175, 85, 255), Chance = 0.06, BonusDamage = 7 },
	{ Name = "Lendario", Color = rgb(255, 185, 40), Chance = 0.02, BonusDamage = 12 },
}

EudoraData.ItemNames = {
	"Amuleto", "Anel", "Botas", "Manto", "Cristal", "Reliquia", "Talisman", "Cinturao",
}

function EudoraData.XPForLevel(level)
	return 40 + level * 35
end

return EudoraData
