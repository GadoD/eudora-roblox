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

-- 8 raridades (v4). Stats sao a base do equipamento; o servidor sorteia
-- uma variacao de 85% a 125% em cima destes valores.
EudoraData.Rarities = {
	{ Name = "Comum", Color = rgb(200, 200, 200), Chance = 0.50, BonusDamage = 1,
		Defense = 0, Health = 4, Mana = 0, Speed = 0 },
	{ Name = "Incomum", Color = rgb(80, 220, 110), Chance = 0.25, BonusDamage = 2,
		Defense = 1, Health = 8, Mana = 4, Speed = 0 },
	{ Name = "Raro", Color = rgb(70, 140, 255), Chance = 0.13, BonusDamage = 4,
		Defense = 2, Health = 14, Mana = 8, Speed = 0 },
	{ Name = "Epico", Color = rgb(175, 85, 255), Chance = 0.07, BonusDamage = 7,
		Defense = 3, Health = 22, Mana = 14, Speed = 1 },
	{ Name = "Mitico", Color = rgb(255, 75, 120), Chance = 0.03, BonusDamage = 11,
		Defense = 5, Health = 34, Mana = 22, Speed = 1 },
	{ Name = "Lendario", Color = rgb(255, 185, 40), Chance = 0.014, BonusDamage = 16,
		Defense = 7, Health = 50, Mana = 32, Speed = 2 },
	{ Name = "Galactico", Color = rgb(70, 235, 255), Chance = 0.004, BonusDamage = 24,
		Defense = 10, Health = 75, Mana = 48, Speed = 2 },
	{ Name = "Ancestral", Color = rgb(255, 246, 205), Chance = 0.002, BonusDamage = 36,
		Defense = 15, Health = 115, Mana = 72, Speed = 3 },
}

EudoraData.RarityByName = {}
for i, rarity in ipairs(EudoraData.Rarities) do
	rarity.Tier = i
	EudoraData.RarityByName[rarity.Name] = rarity
end

-- Caixas da loja (tecla B). Weights = chance de cada raridade sair da
-- caixa (indice 1=Comum ... 8=Ancestral). Caixa melhor = raridade maior,
-- e sempre existe uma chance pequena de vir ACIMA do nivel da caixa.
EudoraData.Crates = {
	{ Name = "Caixa Comum", Price = 100, Tier = 1,
		Weights = { 70, 22, 6, 1.6, 0.3, 0.09, 0.009, 0.001 } },
	{ Name = "Caixa Incomum", Price = 250, Tier = 2,
		Weights = { 25, 55, 15, 4, 0.8, 0.18, 0.018, 0.002 } },
	{ Name = "Caixa Rara", Price = 600, Tier = 3,
		Weights = { 8, 27, 50, 12, 2.4, 0.5, 0.09, 0.01 } },
	{ Name = "Caixa Epica", Price = 1500, Tier = 4,
		Weights = { 2, 10, 30, 45, 10, 2.5, 0.45, 0.05 } },
	{ Name = "Caixa Mitica", Price = 4000, Tier = 5,
		Weights = { 0, 3, 14, 33, 38, 10, 1.8, 0.2 } },
	{ Name = "Caixa Lendaria", Price = 10000, Tier = 6,
		Weights = { 0, 0, 5, 20, 35, 33, 6, 1 } },
	{ Name = "Caixa Galactica", Price = 25000, Tier = 7,
		Weights = { 0, 0, 0, 6, 22, 38, 30, 4 } },
	{ Name = "Caixa Ancestral", Price = 60000, Tier = 8,
		Weights = { 0, 0, 0, 0, 8, 30, 42, 20 } },
}

-- Tipos de equipamento que saem das caixas e dos drops.
-- Focus = atributo principal do tipo (recebe o valor cheio da raridade).
EudoraData.EquipmentTypes = {
	{ Slot = "Arma", Names = { "Espada", "Machado", "Cajado", "Lanca", "Arco", "Adaga" }, Focus = "Damage" },
	{ Slot = "Armadura", Names = { "Peitoral", "Manto", "Cota de Malha", "Tunica" }, Focus = "Defense" },
	{ Slot = "Anel", Names = { "Anel", "Amuleto", "Talisman", "Cristal" }, Focus = "Mana" },
	{ Slot = "Botas", Names = { "Botas", "Grevas", "Sandalias Aladas" }, Focus = "Speed" },
	{ Slot = "Reliquia", Names = { "Reliquia", "Cinturao", "Diadema", "Orbe" }, Focus = "Health" },
}

EudoraData.ItemNames = {
	"Amuleto", "Anel", "Botas", "Manto", "Cristal", "Reliquia", "Talisman", "Cinturao",
}

function EudoraData.XPForLevel(level)
	return 40 + level * 35
end

----------------------------------------------------------------------
-- v6: mundos em caminho reto (ordem de desbloqueio), ovos/pets,
-- pecas de arma (roleta/craft), arvore de habilidades e renascer.
----------------------------------------------------------------------
-- Os 3 primeiros mundos sao as ilhas que ja existiam; os 4 novos
-- seguem o mesmo formato (centro a cada 600 studs no eixo X).
table.insert(EudoraData.Islands, { Id = "floresta", Name = "Floresta Encantada", Center = { 2400, 4, 0 }, MonsterColor = rgb(70, 190, 110), MonsterName = "Espirito da Mata", BaseHP = 240, BaseDamage = 19, XP = 125, Gold = 82, MiniBossName = "Ent Anciao", BossName = "Guardiao Primordial da Mata" })
table.insert(EudoraData.Islands, { Id = "deserto", Name = "Deserto das Ruinas", Center = { 3000, 4, 0 }, MonsterColor = rgb(235, 195, 110), MonsterName = "Escorpiao de Areia", BaseHP = 320, BaseDamage = 24, XP = 170, Gold = 115, MiniBossName = "Mumia do Templo", BossName = "Farao Eterno" })
table.insert(EudoraData.Islands, { Id = "cristal", Name = "Caverna de Cristal", Center = { 3600, 4, 0 }, MonsterColor = rgb(120, 230, 255), MonsterName = "Golem de Cristal", BaseHP = 430, BaseDamage = 30, XP = 230, Gold = 160, MiniBossName = "Aranha Prisma", BossName = "Dragao Prisma" })
table.insert(EudoraData.Islands, { Id = "cemiterio", Name = "Cemiterio Antigo", Center = { 4200, 4, 0 }, MonsterColor = rgb(180, 185, 200), MonsterName = "Cavaleiro Morto", BaseHP = 580, BaseDamage = 38, XP = 320, Gold = 230, MiniBossName = "Necromante Caido", BossName = "Ceifador Ancestral" })

-- Ovos: preco em ouro e pesos de raridade do pet (1=Comum..8=Ancestral)
EudoraData.Eggs = {
	{ Name = "Ovo da Vila", Price = 500, Weights = { 55, 28, 12, 4, 0.8, 0.18, 0.018, 0.002 } },
	{ Name = "Ovo das Ilhas", Price = 3000, Weights = { 15, 35, 30, 14, 4.5, 1.2, 0.27, 0.03 } },
	{ Name = "Ovo Ancestral", Price = 15000, Weights = { 0, 5, 20, 32, 25, 13, 4.4, 0.6 } },
}

-- Pets originais: bonus base por raridade (multiplica pelo tier)
EudoraData.PetTypes = {
	{ Name = "Slime", Color = rgb(90, 220, 130), BonusKind = "Gold", BonusPerTier = 3 },
	{ Name = "Fadinha", Color = rgb(255, 170, 220), BonusKind = "XP", BonusPerTier = 3 },
	{ Name = "Mini Dragao", Color = rgb(255, 120, 70), BonusKind = "Damage", BonusPerTier = 4 },
	{ Name = "Goleminho", Color = rgb(160, 160, 175), BonusKind = "Health", BonusPerTier = 12 },
	{ Name = "Fenix Filhote", Color = rgb(255, 190, 60), BonusKind = "Damage", BonusPerTier = 4 },
	{ Name = "Lobo Espectral", Color = rgb(150, 200, 255), BonusKind = "Speed", BonusPerTier = 0.4 },
	{ Name = "Coruja Arcana", Color = rgb(170, 110, 255), BonusKind = "Mana", BonusPerTier = 10 },
	{ Name = "Tartaruga de Cristal", Color = rgb(110, 235, 230), BonusKind = "Gold", BonusPerTier = 3 },
}

-- Pecas de arma da roleta/craft (tema fantasia)
EudoraData.PartSlots = {
	{ Slot = "Lamina", Names = { "Lamina", "Cristal de Cajado", "Corda de Violao", "Cabeca de Machado" } },
	{ Slot = "Cabo", Names = { "Cabo", "Haste", "Braco do Violao" } },
	{ Slot = "Guarda", Names = { "Guarda", "Foco Arcano", "Ponteira" } },
	{ Slot = "Runa", Names = { "Runa", "Municao Arcana", "Pedra de Afiar" } },
}

-- Arvore de habilidades: compra com ouro, ranks, pre-requisito opcional
EudoraData.SkillNodes = {
	{ Id = "dano1", Name = "Forca do Heroi", Desc = "+10% dano por rank", MaxRank = 5, BaseCost = 300, Kind = "DamagePct", PerRank = 10 },
	{ Id = "vida1", Name = "Coracao de Pedra", Desc = "+40 HP por rank", MaxRank = 5, BaseCost = 300, Kind = "Health", PerRank = 40 },
	{ Id = "ouro1", Name = "Olho de Mercador", Desc = "+10% ouro por rank", MaxRank = 5, BaseCost = 400, Kind = "GoldPct", PerRank = 10 },
	{ Id = "xp1", Name = "Mente Aberta", Desc = "+10% XP por rank", MaxRank = 5, BaseCost = 400, Kind = "XPPct", PerRank = 10 },
	{ Id = "crit1", Name = "Golpe Certeiro", Desc = "+3% critico por rank", MaxRank = 5, BaseCost = 600, Kind = "CritPct", PerRank = 3, Requires = "dano1" },
	{ Id = "mana1", Name = "Fonte Interior", Desc = "+25 mana por rank", MaxRank = 5, BaseCost = 350, Kind = "Mana", PerRank = 25 },
	{ Id = "vel1", Name = "Pes Leves", Desc = "+1 velocidade por rank", MaxRank = 3, BaseCost = 500, Kind = "Speed", PerRank = 1, Requires = "vida1" },
	{ Id = "cd1", Name = "Reflexos", Desc = "-5% recarga por rank", MaxRank = 4, BaseCost = 700, Kind = "CooldownPct", PerRank = 5, Requires = "crit1" },
	{ Id = "dano2", Name = "Furia Ancestral", Desc = "+20% dano por rank", MaxRank = 3, BaseCost = 3000, Kind = "DamagePct", PerRank = 20, Requires = "cd1" },
}

EudoraData.Rebirth = {
	RequiredLevel = 25, -- OU ter desbloqueado o 3o mundo (Ilha Sombria)
	RequiredWorld = 3,
	BonusPerRebirth = 0.5, -- +50% dano e ouro por renascimento
}

return EudoraData
