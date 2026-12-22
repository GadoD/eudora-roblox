-- GameServer.server.lua (Script em ServerScriptService)
-- Servidor da Eudora no Roblox: herois, combate, monstros, ondas,
-- portais, drops, XP/nivel, ouro, inventario e ciclo dia/noite.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Data = require(ReplicatedStorage:WaitForChild("EudoraData"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChooseHeroRemote = Remotes:WaitForChild("ChooseHero")
local AttackRemote = Remotes:WaitForChild("Attack")
local PowerRemote = Remotes:WaitForChild("Power")
local InventoryRemote = Remotes:WaitForChild("InventoryUpdate")
local ToastRemote = Remotes:WaitForChild("Toast")
local UseItemRemote = Remotes:WaitForChild("UseItem")
local BuyCrateRemote = Remotes:WaitForChild("BuyCrate")
local CrateResultRemote = Remotes:WaitForChild("CrateResult")
local V6ActionRemote = Remotes:WaitForChild("V6Action")
local V6UpdateRemote = Remotes:WaitForChild("V6Update")
local V6ResultRemote = Remotes:WaitForChild("V6Result")
local AdminRemote = Remotes:WaitForChild("AdminAction")

-- Hooks da v6 (definidos no bloco v6 no fim do arquivo): multiplicadores
-- de pets/arvore/treino/renascer, bonus de atributos e desbloqueio.
local v6Mult = function(player, kind) return 1 end
local v6StatBonus = function(player) return { Damage=0, Defense=0, Health=0, Mana=0, Speed=0 } end
local v6CritBonus = function(player) return 0 end
local v6CooldownMult = function(player) return 1 end
local v6OnBossKill = function(player, islandId) return false end
local v6Sync = function(player) end
local v6SavePlayer = function(player, reason) end -- ligado no bloco de salvamento

local FOUNTAIN = Vector3.new(0, 4, 16)
local VILLAGE_FIELD = Vector3.new(0, 4, -95)

local playerState = {} -- [player] = { HeroId, Cooldowns={}, Items={}, BonusDamage=0, PortalDebounce=0 }
local monsters = {}    -- [model] = { Humanoid, Root, Damage, XP, Gold, IslandId, Kind, LastHitBy, Home }
local recalcStats -- definido abaixo (stats dos equipamentos)
local islandState = {} -- [islandId] = { Kills=0, Phase="monsters"|"miniboss"|"boss"|"done" }

for _, island in ipairs(Data.Islands) do
	-- Phase: "monsters" | "miniboss" | "boss" | "done" (v6.7: chefao
	-- morto, portal do fim aberto e respawn pausado por um tempo)
	islandState[island.Id] = { Kills = 0, Phase = "monsters",
		PortalOpenUntil = 0, GateOpen = false }
end

local function colorOf(rgb)
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function toast(player, text)
	ToastRemote:FireClient(player, text)
end


----------------------------------------------------------------------
-- VFX: particulas, aneis de choque e numeros de dano (v4)
----------------------------------------------------------------------
local function particleBurst(position, color, count, speed, size, lifetime, gravity)
	local anchor = Instance.new("Part")
	anchor.Name = "VFX"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = position
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Parent = Workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 1
	emitter.Acceleration = Vector3.new(0, gravity or -18, 0)
	emitter.Drag = 2
	emitter.Shape = Enum.ParticleEmitterShape.Sphere
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, lifetime + 0.3)
	return emitter
end

local function shockwaveRing(position, radius, color)
	local ring = Instance.new("Part")
	ring.Name = "VFXAnel"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.35, 2, 2)
	ring.CFrame = CFrame.new(position.X, position.Y - 2.2, position.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = Workspace
	local tween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out), {
		Size = Vector3.new(0.35, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween:Play()
	Debris:AddItem(ring, 0.6)
end

local function damageNumber(position, amount, color, big)
	local anchor = Instance.new("Part")
	anchor.Name = "VFXDano"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = position + Vector3.new(math.random(-12, 12) / 10, 2.6, 0)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(big and 5 or 3.4, 0, big and 1.7 or 1.15, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = type(amount) == "string" and amount or tostring(math.floor(amount + 0.5))
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.15
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = anchor
	local tween = TweenService:Create(anchor, TweenInfo.new(0.85, Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 3.2, 0),
	})
	tween:Play()
	Debris:AddItem(anchor, 0.9)
end

----------------------------------------------------------------------
-- Jogador: atributos (nivel, XP, ouro, mana) e estado
----------------------------------------------------------------------
local function setupPlayer(player)
	player:SetAttribute("Level", 1)
	player:SetAttribute("XP", 0)
	player:SetAttribute("Gold", 100)
	player:SetAttribute("Mana", 80)
	player:SetAttribute("MaxMana", 80)
	player:SetAttribute("HeroId", "francisco")
	player:SetAttribute("BonusDamage", 3)
	player:SetAttribute("BonusDefense", 0)
	player:SetAttribute("BonusHealth", 0)
	player:SetAttribute("BonusMana", 0)
	player:SetAttribute("BonusSpeed", 0)
	player:SetAttribute("Forca", 0)
	player:SetAttribute("Renascer", 0)
	player:SetAttribute("Mundo", 1)
	playerState[player] = {
		HeroId = "francisco",
		Cooldowns = {},
		Items = {
			{ Name = "Espada Inicial", Bonus = 3, Kind = "equip", Slot = "Arma", Rarity = "Comum",
				Color = { 200, 200, 200 }, Equipped = true,
				Stats = { Damage = 3, Defense = 0, Health = 0, Mana = 0, Speed = 0 } },
			{ Name = "Pocao de Vida", Bonus = 0, Kind = "potion", Rarity = "Incomum",
				Color = { 80, 220, 110 }, Count = 3 },
			{ Name = "Pocao de Mana", Bonus = 0, Kind = "mana", Rarity = "Raro",
				Color = { 70, 140, 255 }, Count = 2 },
		},
		BonusDamage = 3,
		PortalDebounce = 0,
		ChestAt = 0,
		-- v6
		Pets = {}, Eggs = { 0, 0, 0 }, Parts = {}, EquippedParts = {},
		Skills = {}, Training = 0, WorldUnlocked = 1, Rebirths = 0,
		FreeSpinAt = 0, SaveOk = false, SaveLoaded = false,
	}
	local oldLs = player:FindFirstChild("leaderstats")
	if oldLs then oldLs:Destroy() end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local level = Instance.new("IntValue")
	level.Name = "Nivel"
	level.Value = 1
	level.Parent = leaderstats
	local gold = Instance.new("IntValue")
	gold.Name = "Ouro"
	gold.Value = 100
	gold.Parent = leaderstats
	leaderstats.Parent = player
end

local function syncLeaderstats(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Nivel.Value = player:GetAttribute("Level")
		ls.Ouro.Value = player:GetAttribute("Gold")
	end
end

local function gainXP(player, amount)
	amount = math.floor(amount * v6Mult(player, "XP") + 0.5)
	local level = player:GetAttribute("Level")
	local xp = player:GetAttribute("XP") + amount
	while xp >= Data.XPForLevel(level) do
		xp = xp - Data.XPForLevel(level)
		level = level + 1
		toast(player, "Nivel " .. level .. "!")
		for _, hero in ipairs(Data.Heroes) do
			if hero.UnlockLevel == level then
				toast(player, "Novo heroi desbloqueado: " .. hero.Name .. " (tecla C)")
			end
		end
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				particleBurst(root.Position + Vector3.new(0, 2, 0),
					Color3.fromRGB(255, 220, 90), 60, 16, 0.55, 1.1, 6)
				shockwaveRing(root.Position, 9, Color3.fromRGB(255, 220, 90))
			end
		end
	end
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", xp)
	syncLeaderstats(player)
end

local function gainGold(player, amount)
	amount = math.floor(amount * v6Mult(player, "Gold") + 0.5)
	player:SetAttribute("Gold", player:GetAttribute("Gold") + amount)
	syncLeaderstats(player)
end

----------------------------------------------------------------------
-- Aparencia do heroi (morph simples: cores + acessorio + nome)
----------------------------------------------------------------------
local function clearAccessories(character)
	for _, obj in ipairs(character:GetChildren()) do
		if obj:GetAttribute("EudoraAccessory") then
			obj:Destroy()
		end
	end
	local head = character:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("HeroTag")
		if tag then
			tag:Destroy()
		end
	end
end

local function weldPart(character, basePart, name, size, offset, color, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	if shape then
		part.Shape = shape
	end
	part:SetAttribute("EudoraAccessory", true)
	part.CFrame = basePart.CFrame * offset
	part.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = basePart
	weld.Part1 = part
	weld.Parent = part
	return part
end

-- Ombro direito: pose de prontidao (v4.1) + animacao de golpe (v4).
local animToken = {} -- [character] = numero da animacao atual
local shoulderBase = {} -- [Motor6D] = C0 da pose de prontidao (repouso)
local shoulderOriginal = {} -- [Motor6D] = C0 original, sem a pose

local function findShoulder(character)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then
		return nil
	end
	return torso:FindFirstChild("RightShoulder") or torso:FindFirstChild("Right Shoulder")
end

local function applyHero(player)
	local state = playerState[player]
	local hero = Data.HeroById[state.HeroId]
	local character = player.Character
	if not character or not hero then
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then
		return
	end
	clearAccessories(character)
	-- cores do corpo (funciona em R6 e R15)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			local n = part.Name
			if n == "Head" then
				part.Color = Color3.fromRGB(245, 205, 170)
			elseif string.find(n, "Leg") or string.find(n, "Foot") then
				part.Color = colorOf(hero.Secondary)
			elseif n ~= "HumanoidRootPart" then
				part.Color = colorOf(hero.Primary)
			end
		end
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local head = character:FindFirstChild("Head")
	if hero.Accessory == "cape" and torso then
		weldPart(character, torso, "Capa", Vector3.new(1.9, 3.4, 0.15),
			CFrame.new(0, -0.7, 0.65) * CFrame.Angles(math.rad(8), 0, 0), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "bandana" and head then
		weldPart(character, head, "Bandana", Vector3.new(1.25, 0.45, 1.25),
			CFrame.new(0, 0.35, 0), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "scarf" and torso then
		weldPart(character, torso, "Lenco", Vector3.new(1.5, 0.5, 1.1),
			CFrame.new(0, 0.85, 0), colorOf(hero.AccessoryColor))
		weldPart(character, torso, "LencoCauda", Vector3.new(0.5, 2.2, 0.12),
			CFrame.new(0.45, -0.4, 0.6) * CFrame.Angles(math.rad(10), 0, math.rad(-6)), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "circlet" and head then
		weldPart(character, head, "Diadema", Vector3.new(1.2, 0.22, 1.2),
			CFrame.new(0, 0.42, 0), colorOf(hero.AccessoryColor))
		weldPart(character, head, "Gema", Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(0, 0.42, -0.62), colorOf(hero.Accent), Enum.PartType.Ball)
	end
	-- Arma visual na mao direita (pecas soldadas, separadas do corpo).
	-- v4.1: na v4 os deslocamentos eram em Y NEGATIVO, entao a arma
	-- inteira se estendia PRA BAIXO da mao (espada apontada pro chao).
	-- Agora a arma sobe a partir do punho (+Y), com inclinacao de
	-- prontidao pra frente (-Z e a frente do personagem).
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if hand and hero.Weapon then
		-- punho: no R15 a mao e a peca; no R6 o punho fica na ponta
		-- inferior do braco (centro do braco deixava a arma "fixa")
		local gripY = (hand.Name == "RightHand") and -0.15 or -0.85
		local grip = CFrame.new(0, gripY, 0)
		if hero.Weapon == "sword" or hero.Weapon == "axe" then
			local tilt = grip * CFrame.Angles(math.rad(-32), 0, math.rad(-6))
			if hero.Weapon == "sword" then
				weldPart(character, hand, "ArmaCabo", Vector3.new(0.28, 1.3, 0.28),
					tilt * CFrame.new(0, 0.1, 0), Color3.fromRGB(110, 72, 40))
				weldPart(character, hand, "ArmaGuarda", Vector3.new(0.9, 0.22, 0.7),
					tilt * CFrame.new(0, 0.8, 0), colorOf(hero.Accent))
				weldPart(character, hand, "ArmaLamina", Vector3.new(0.16, 3.4, 0.55),
					tilt * CFrame.new(0, 2.5, 0), Color3.fromRGB(215, 220, 230))
			else
				weldPart(character, hand, "ArmaCabo", Vector3.new(0.3, 2.4, 0.3),
					tilt * CFrame.new(0, 0.6, 0), Color3.fromRGB(110, 72, 40))
				weldPart(character, hand, "ArmaCabeca", Vector3.new(0.25, 1.5, 1.7),
					tilt * CFrame.new(0, 1.55, -0.55), Color3.fromRGB(90, 90, 100))
			end
		elseif hero.Weapon == "staff" then
			-- cajado quase vertical, cristal no topo acima da cabeca
			local tilt = grip * CFrame.Angles(math.rad(-10), 0, math.rad(-4))
			weldPart(character, hand, "ArmaCajado", Vector3.new(0.26, 4.4, 0.26),
				tilt * CFrame.new(0, 1.2, 0), Color3.fromRGB(95, 65, 45))
			weldPart(character, hand, "ArmaCristal", Vector3.new(0.85, 0.85, 0.85),
				tilt * CFrame.new(0, 3.75, 0), colorOf(hero.Accent), Enum.PartType.Ball)
		elseif hero.Weapon == "guitar" then
			-- violao atravessado na frente do corpo, braco subindo
			-- pra esquerda em direcao ao ombro
			weldPart(character, hand, "ArmaViolaoCorpo", Vector3.new(1.7, 2.1, 0.45),
				grip * CFrame.new(-0.55, -0.35, -0.55) * CFrame.Angles(math.rad(-12), 0, math.rad(24)),
				Color3.fromRGB(165, 105, 55))
			weldPart(character, hand, "ArmaViolaoBraco", Vector3.new(0.35, 2.3, 0.3),
				grip * CFrame.new(-1.45, 0.75, -0.55) * CFrame.Angles(math.rad(-12), 0, math.rad(42)),
				Color3.fromRGB(110, 72, 40))
		end
		-- pose de prontidao: braco levemente pra frente e pra fora,
		-- pra arma nao ficar colada/rigida ao lado do corpo. E so um
		-- deslocamento no C0 do ombro: andar/pular continua normal e
		-- o golpe (v4) volta pra esta pose no fim.
		local shoulder = findShoulder(character)
		if shoulder then
			if not shoulderOriginal[shoulder] then
				shoulderOriginal[shoulder] = shoulder.C0
			end
			local idle = shoulderOriginal[shoulder]
				* CFrame.Angles(math.rad(20), 0, math.rad(8))
			shoulderBase[shoulder] = idle
			shoulder.C0 = idle
		end
	end
	-- rastro (Trail) na ponta da arma: acende durante o golpe (v4)
	local tipPart = character:FindFirstChild("ArmaLamina") or character:FindFirstChild("ArmaCristal")
		or character:FindFirstChild("ArmaCabeca") or character:FindFirstChild("ArmaViolaoCorpo")
	if tipPart then
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailA"
		a0.Position = Vector3.new(0, tipPart.Size.Y / 2, 0)
		a0.Parent = tipPart
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailB"
		a1.Position = Vector3.new(0, -tipPart.Size.Y / 2, 0)
		a1.Parent = tipPart
		local trail = Instance.new("Trail")
		trail.Name = "RastroArma"
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(colorOf(hero.Accent))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Lifetime = 0.28
		trail.LightEmission = 1
		trail.Enabled = false
		trail.Parent = tipPart
	end
	-- etiqueta com nome do heroi (pequena, em studs, sem AlwaysOnTop)
	if head then
		local gui = Instance.new("BillboardGui")
		gui.Name = "HeroTag"
		gui.Size = UDim2.new(4.6, 0, 1.15, 0)
		gui.StudsOffset = Vector3.new(0, 2.1, 0)
		gui.AlwaysOnTop = false
		gui.MaxDistance = 60
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = hero.Name .. " - " .. hero.Class
		label.TextColor3 = colorOf(hero.Accent)
		label.TextStrokeTransparency = 0.4
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Parent = gui
		gui.Parent = head
	end
	-- atributos de combate (inclui bonus dos equipamentos equipados)
	local levelBonus = (player:GetAttribute("Level") - 1) * 6
	humanoid.MaxHealth = hero.MaxHealth + levelBonus + (player:GetAttribute("BonusHealth") or 0)
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed = hero.WalkSpeed + (player:GetAttribute("BonusSpeed") or 0)
	local maxMana = hero.MaxMana + (player:GetAttribute("BonusMana") or 0)
	player:SetAttribute("MaxMana", maxMana)
	player:SetAttribute("Mana", maxMana)
	player:SetAttribute("HeroId", hero.Id)
end


----------------------------------------------------------------------
-- Animacao de golpe (v4): gira o ombro direito (Motor6D) com Tween.
-- Arma de mao (espada/machado): levanta e corta pra baixo/de lado.
-- Cajado (Francisca/Timoteo): levanta o cajado pra CIMA e varre pro LADO.
-- Violao (Paulo): dedilha rapido. Assinatura (G): giro completo.
----------------------------------------------------------------------
local function setTrail(character, enabled)
	for _, obj in ipairs(character:GetDescendants()) do
		if obj:IsA("Trail") and obj.Name == "RastroArma" then
			obj.Enabled = enabled
		end
	end
end

local function animateAttack(player, hero, power)
	local character = player.Character
	if not character then
		return
	end
	local shoulder = findShoulder(character)
	if not shoulder then
		return
	end
	if not shoulderBase[shoulder] then
		shoulderBase[shoulder] = shoulder.C0
	end
	local base = shoulderBase[shoulder]
	animToken[character] = (animToken[character] or 0) + 1
	local token = animToken[character]
	local signature = power.Kind == "signature"
	local staff = hero.Weapon == "staff"
	local guitar = hero.Weapon == "guitar"

	-- sequencia de poses: { anguloX, anguloY, anguloZ, duracao }
	local poses
	if signature then
		poses = { { -3.0, 0, -0.6, 0.22 }, { -1.2, 0, 1.4, 0.30 }, { 0.6, 0, 0.4, 0.22 } }
	elseif staff then
		-- cajado pra cima, depois varre pro lado
		poses = { { -2.9, 0, -0.35, 0.16 }, { -1.5, 0, 1.5, 0.18 }, { -0.4, 0, 0.5, 0.16 } }
	elseif guitar then
		poses = { { -1.1, 0, -0.7, 0.09 }, { -0.3, 0, 0.7, 0.09 },
			{ -1.1, 0, -0.7, 0.09 }, { -0.3, 0, 0.7, 0.09 } }
	elseif power.Kind == "heal" then
		poses = { { -2.6, 0, 0, 0.28 }, { -2.6, 0, 0, 0.30 } }
	else
		-- espada/machado: arma pra tras/cima e corta pra frente e pro lado
		poses = { { -2.3, 0, -0.8, 0.13 }, { 0.9, 0, 0.9, 0.15 }, { 0.2, 0, 0.3, 0.12 } }
	end

	setTrail(character, true)
	task.spawn(function()
		for _, pose in ipairs(poses) do
			if animToken[character] ~= token or not shoulder.Parent then
				return
			end
			local target = base * CFrame.Angles(pose[1], pose[2], pose[3])
			local tween = TweenService:Create(shoulder,
				TweenInfo.new(pose[4], Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ C0 = target })
			tween:Play()
			task.wait(pose[4])
		end
		if animToken[character] == token and shoulder.Parent then
			local back = TweenService:Create(shoulder,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ C0 = base })
			back:Play()
			task.wait(0.22)
			setTrail(character, false)
		end
	end)
	-- assinatura: giro do corpo inteiro
	if signature then
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			task.spawn(function()
				local start = root.CFrame
				for i = 1, 12 do
					if not root.Parent then
						return
					end
					root.CFrame = start * CFrame.Angles(0, math.rad(30 * i), 0)
					task.wait(0.035)
				end
				if root.Parent then
					root.CFrame = start
				end
			end)
		end
	end
end

ChooseHeroRemote.OnServerEvent:Connect(function(player, heroId)
	local hero = Data.HeroById[heroId]
	if not hero then
		return
	end
	local state = playerState[player]
	if player:GetAttribute("Level") < hero.UnlockLevel
		and not (state and state.TestHeroes) then
		toast(player, hero.Name .. " desbloqueia no nivel " .. hero.UnlockLevel
			.. " (junte XP no Cantinho de XP, a leste da vila)")
		return
	end
	playerState[player].HeroId = heroId
	applyHero(player)
	toast(player, "Voce agora e " .. hero.Name .. " (" .. hero.Class .. ")")
end)

----------------------------------------------------------------------
-- Efeitos e dano
----------------------------------------------------------------------
local function effectSphere(position, radius, color)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Color = color
	part.Transparency = 0.35
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Parent = Workspace
	local tween = TweenService:Create(part, TweenInfo.new(0.45), {
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		part:Destroy()
	end)
end

local function damageMonster(model, amount, attacker)
	local info = monsters[model]
	if not info or info.Humanoid.Health <= 0 then
		return
	end
	info.LastHitBy = attacker
	local crit = math.random() < 0.15 + (attacker and v6CritBonus(attacker) or 0)
	local final = crit and amount * 1.6 or amount
	info.Humanoid:TakeDamage(final)
	if info.Root then
		damageNumber(info.Root.Position, final,
			crit and Color3.fromRGB(255, 90, 60) or Color3.fromRGB(255, 235, 170), crit)
		particleBurst(info.Root.Position + Vector3.new(0, 1, 0),
			Color3.fromRGB(255, 200, 110), crit and 26 or 14, 13, 0.42, 0.55)
		-- flash branco rapido pra confirmar o acerto (v4.2)
		if info.Color then
			info.FlashToken = (info.FlashToken or 0) + 1
			local token = info.FlashToken
			info.Root.Color = Color3.fromRGB(255, 255, 255)
			task.delay(0.12, function()
				if info.FlashToken == token and info.Root.Parent then
					info.Root.Color = info.Color
				end
			end)
		end
		-- empurraozinho pra longe de quem bateu (v4.2)
		local char = attacker and attacker.Character
		local aroot = char and char:FindFirstChild("HumanoidRootPart")
		if aroot then
			local away = info.Root.Position - aroot.Position
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude > 0.1 then
				info.Root.AssemblyLinearVelocity =
					away.Unit * (crit and 22 or 14) + Vector3.new(0, 6, 0)
			end
		end
	end
end

-- Distancia no chao (ignora altura): monstro grande/voador nao escapa
-- do golpe so por estar mais alto que o jogador. (v4.2)
local function flatDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function aoeDamage(player, center, radius, amount)
	local hits = 0
	for model, info in pairs(monsters) do
		if info.Root and info.Humanoid.Health > 0
			and flatDist(info.Root.Position, center) <= radius
			and math.abs(info.Root.Position.Y - center.Y) <= 10 + radius * 0.5 then
			damageMonster(model, amount, player)
			hits = hits + 1
		end
	end
	return hits
end

local function nearestMonster(position, maxDist)
	local best, bestDist = nil, maxDist
	for model, info in pairs(monsters) do
		if info.Root and info.Humanoid.Health > 0 then
			local dist = flatDist(info.Root.Position, position)
			if dist < bestDist then
				best, bestDist = model, dist
			end
		end
	end
	return best, bestDist
end

-- Golpe basico corpo a corpo (v4.2): antes era uma esfera de raio 6
-- a 4 studs na frente -- monstro do lado/atras errava sempre, e o
-- clique nao vira o personagem pro alvo. Agora: alcance 10, arco
-- bem largo (dot > -0.2, ~200 graus) acertando TODOS no arco, e se
-- ninguem estiver no arco, o monstro mais perto ate 11 studs leva
-- o golpe mesmo assim (mira assistida).
local MELEE_RANGE = 10
local function meleeDamage(player, root, amount)
	local look = root.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 0.01 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit
	local hits = 0
	for model, info in pairs(monsters) do
		if info.Root and info.Humanoid.Health > 0 then
			local to = info.Root.Position - root.Position
			local dist = flatDist(info.Root.Position, root.Position)
			local dot = dist > 0.1
				and (Vector3.new(to.X, 0, to.Z).Unit:Dot(look)) or 1
			if dist <= MELEE_RANGE and (dot > -0.2 or dist <= 4.5) then
				damageMonster(model, amount, player)
				hits = hits + 1
			end
		end
	end
	if hits == 0 then
		local model = nearestMonster(root.Position, 11)
		if model then
			damageMonster(model, amount, player)
			hits = 1
		end
	end
	return hits
end

local function fireProjectile(player, hero, damage, speed, color, size)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(size, size, size)
	part.Color = color
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.Anchored = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(0, 0.5, -2)
	-- Mira assistida (v4.2): o clique nao vira o personagem, entao o
	-- projetil sai na direcao do monstro mais perto a ate 65 studs
	-- na metade da frente; sem alvo, vai pra onde o heroi olha.
	local direction = root.CFrame.LookVector
	local lookFlat = Vector3.new(direction.X, 0, direction.Z)
	local bestModel, bestScore = nil, -1
	for model, info in pairs(monsters) do
		if info.Root and info.Humanoid.Health > 0 then
			local to = info.Root.Position - root.Position
			local dist = flatDist(info.Root.Position, root.Position)
			if dist <= 65 and dist > 0.1 and lookFlat.Magnitude > 0.01 then
				local dot = Vector3.new(to.X, 0, to.Z).Unit:Dot(lookFlat.Unit)
				if dot > -0.1 then
					local score = dot - dist / 130
					if score > bestScore then
						bestModel, bestScore = model, score
					end
				end
			end
		end
	end
	if bestModel and monsters[bestModel] then
		local target = monsters[bestModel].Root.Position + Vector3.new(0, 0.5, 0)
		direction = (target - part.Position).Unit
	end
	part.AssemblyLinearVelocity = direction * speed
	part.Parent = Workspace
	-- rastro de particulas do projetil
	local trailEmitter = Instance.new("ParticleEmitter")
	trailEmitter.Rate = 60
	trailEmitter.Lifetime = NumberRange.new(0.3, 0.55)
	trailEmitter.Speed = NumberRange.new(0.5, 2)
	trailEmitter.SpreadAngle = Vector2.new(180, 180)
	trailEmitter.Color = ColorSequence.new(color)
	trailEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.75),
		NumberSequenceKeypoint.new(1, 0),
	})
	trailEmitter.LightEmission = 1
	trailEmitter.Parent = part
	particleBurst(part.Position, color, 12, 8, 0.45, 0.45, 0)
	local hit = false
	local function explode(at)
		if hit then
			return
		end
		hit = true
		effectSphere(at, 3.5, color)
		particleBurst(at, color, 30, 17, 0.5, 0.65)
		-- respingo: quem estiver colado no impacto tambem leva (v4.2)
		aoeDamage(player, at, 5, damage)
		if part.Parent then
			part:Destroy()
		end
	end
	part.Touched:Connect(function(other)
		local model = other:FindFirstAncestorOfClass("Model")
		if model and monsters[model] then
			explode(part.Position)
		end
	end)
	-- Checagem manual de proximidade (v4.2): a 75-95 studs/s o
	-- Touched sozinho atravessava o monstro sem registrar.
	task.spawn(function()
		local started = os.clock()
		while not hit and part.Parent and os.clock() - started < 2.5 do
			local model, dist = nearestMonster(part.Position, 4.5)
			if model and monsters[model]
				and math.abs(monsters[model].Root.Position.Y - part.Position.Y) <= 6 then
				explode(part.Position)
				break
			end
			task.wait(0.03)
		end
		if part.Parent then
			part:Destroy()
		end
	end)
end

local function heroDamage(player, hero, mult)
	local levelBonus = 1 + (player:GetAttribute("Level") - 1) * 0.08
	return (hero.Damage + playerState[player].BonusDamage) * mult * levelBonus * v6Mult(player, "Damage")
end

local function usePower(player, powerIndex)
	local state = playerState[player]
	local hero = Data.HeroById[state.HeroId]
	local power = hero and hero.Powers[powerIndex]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not power or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if (state.Cooldowns[power.Key] or 0) > now then
		return
	end
	local mana = player:GetAttribute("Mana")
	if mana < power.Mana then
		toast(player, "Mana insuficiente para " .. power.Name)
		return
	end
	state.Cooldowns[power.Key] = now + power.Cooldown * v6CooldownMult(player)
	player:SetAttribute("Mana", mana - power.Mana)
	local damage = heroDamage(player, hero, power.DamageMult)
	local color = colorOf(hero.Accent)
	animateAttack(player, hero, power)

	if power.Kind == "melee" then
		local center = root.Position + root.CFrame.LookVector * 5
		effectSphere(center, 5, color)
		particleBurst(center, color, 22, 15, 0.48, 0.5)
		meleeDamage(player, root, damage)
	elseif power.Kind == "projectile" then
		fireProjectile(player, hero, damage, 90, color, 1.1)
	elseif power.Kind == "burst" then
		for i = 1, 3 do
			task.delay((i - 1) * 0.15, function()
				fireProjectile(player, hero, damage / 2, 95, color, 0.9)
			end)
		end
	elseif power.Kind == "aoe" then
		effectSphere(root.Position, 14, color)
		shockwaveRing(root.Position, 15, color)
		particleBurst(root.Position + Vector3.new(0, 1.5, 0), color, 55, 22, 0.6, 0.8)
		aoeDamage(player, root.Position, 15, damage)
	elseif power.Kind == "heal" then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.35)
		effectSphere(root.Position, 5, Color3.fromRGB(120, 255, 160))
		particleBurst(root.Position + Vector3.new(0, 1, 0),
			Color3.fromRGB(130, 255, 170), 45, 7, 0.5, 1.2, 9)
		damageNumber(root.Position, humanoid.MaxHealth * 0.35,
			Color3.fromRGB(130, 255, 170), false)
	elseif power.Kind == "drain" then
		effectSphere(root.Position, 13, color)
		shockwaveRing(root.Position, 14, color)
		particleBurst(root.Position + Vector3.new(0, 1.5, 0), color, 50, 19, 0.58, 0.85, 4)
		local before = 0
		for model, info in pairs(monsters) do
			if info.Root and flatDist(info.Root.Position, root.Position) <= 15 then
				before = before + 1
				damageMonster(model, damage, player)
			end
		end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + before * 12)
	elseif power.Kind == "dash" then
		particleBurst(root.Position + Vector3.new(0, 1.5, 0), color, 30, 11, 0.52, 0.6, 0)
		root.CFrame = root.CFrame + root.CFrame.LookVector * 18
		effectSphere(root.Position, 4, color)
		particleBurst(root.Position + Vector3.new(0, 1.5, 0), color, 36, 14, 0.55, 0.65, 0)
		aoeDamage(player, root.Position, 10, damage)
	elseif power.Kind == "signature" then
		effectSphere(root.Position, 24, color)
		shockwaveRing(root.Position, 25, color)
		particleBurst(root.Position + Vector3.new(0, 2.5, 0), color, 130, 30, 0.75, 1.15, -6)
		particleBurst(root.Position + Vector3.new(0, 6, 0),
			Color3.fromRGB(255, 255, 255), 45, 18, 0.6, 0.9, -10)
		aoeDamage(player, root.Position, 26, damage)
		for i = 1, 5 do
			task.delay(i * 0.12, function()
				fireProjectile(player, hero, damage / 3, 80, color, 1.4)
			end)
		end
		toast(player, power.Name .. "!")
	end
end

AttackRemote.OnServerEvent:Connect(function(player)
	usePower(player, 1)
end)

PowerRemote.OnServerEvent:Connect(function(player, powerIndex)
	if type(powerIndex) == "number" and powerIndex >= 1 and powerIndex <= 5 then
		usePower(player, powerIndex)
	end
end)

----------------------------------------------------------------------
-- Drops e inventario
----------------------------------------------------------------------
local function rollRarity(kind)
	-- kind: "monster" | "miniboss" | "boss"
	local roll = math.random()
	if kind == "boss" then
		-- chefao: sempre Lendario pra cima
		if roll < 0.04 then
			return Data.Rarities[8] -- Ancestral
		elseif roll < 0.22 then
			return Data.Rarities[7] -- Galactico
		end
		return Data.Rarities[6] -- Lendario
	elseif kind == "miniboss" then
		if roll < 0.03 then
			return Data.Rarities[7]
		elseif roll < 0.25 then
			return Data.Rarities[6]
		elseif roll < 0.65 then
			return Data.Rarities[5] -- Mitico
		end
		return Data.Rarities[4] -- Epico
	end
	local acc = 0
	for _, rarity in ipairs(Data.Rarities) do
		acc = acc + rarity.Chance
		if roll <= acc then
			return rarity
		end
	end
	return Data.Rarities[1]
end

local function rollFromWeights(weights)
	local total = 0
	for _, w in ipairs(weights) do
		total = total + w
	end
	local roll = math.random() * total
	local acc = 0
	for i, w in ipairs(weights) do
		acc = acc + w
		if roll <= acc then
			return Data.Rarities[i]
		end
	end
	return Data.Rarities[1]
end

-- Gera um equipamento com stats da raridade (variacao 85%-125%).
-- O atributo foco do tipo recebe o valor cheio; os outros, metade.
local function makeEquipment(rarity)
	local equipType = Data.EquipmentTypes[math.random(1, #Data.EquipmentTypes)]
	local baseName = equipType.Names[math.random(1, #equipType.Names)]
	local function scaled(value, focus)
		if value == 0 then
			return 0
		end
		local factor = focus and 1 or 0.5
		return math.max(focus and 1 or 0,
			math.floor(value * factor * (0.85 + math.random() * 0.4) + 0.5))
	end
	local stats = {
		Damage = scaled(rarity.BonusDamage, equipType.Focus == "Damage"),
		Defense = scaled(rarity.Defense, equipType.Focus == "Defense"),
		Health = scaled(rarity.Health, equipType.Focus == "Health"),
		Mana = scaled(rarity.Mana, equipType.Focus == "Mana"),
		Speed = scaled(rarity.Speed, equipType.Focus == "Speed"),
	}
	return {
		Name = baseName .. " " .. rarity.Name,
		Bonus = stats.Damage,
		Kind = "equip",
		Slot = equipType.Slot,
		Rarity = rarity.Name,
		Color = rarity.Color,
		Equipped = false,
		Stats = stats,
	}
end

local function dropItem(position, kind)
	local rarity = rollRarity(kind)
	local item = makeEquipment(rarity)
	local itemName = item.Name
	local orb = Instance.new("Part")
	orb.Name = "Drop"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(1.4, 1.4, 1.4)
	orb.Position = position + Vector3.new(0, 2, 0)
	orb.Color = colorOf(rarity.Color)
	orb.Material = Enum.Material.Neon
	orb.Anchored = true
	orb.CanCollide = false
	orb.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(5, 0, 1.2, 0)
	gui.StudsOffset = Vector3.new(0, 1.8, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 55
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = itemName
	label.TextColor3 = colorOf(rarity.Color)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = orb
	local taken = false
	orb.Touched:Connect(function(other)
		if taken then
			return
		end
		local player = Players:GetPlayerFromCharacter(other:FindFirstAncestorOfClass("Model"))
		if not player then
			return
		end
		taken = true
		local state = playerState[player]
		item.Equipped = true
		table.insert(state.Items, item)
		recalcStats(player)
		InventoryRemote:FireClient(player, state.Items)
		particleBurst(orb.Position, colorOf(rarity.Color), 34, 13, 0.52, 0.8, 5)
		toast(player, "Pegou " .. itemName .. " (equipado, tecla I)")
		orb:Destroy()
	end)
	task.delay(60, function()
		if orb.Parent then
			orb:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- Monstros
----------------------------------------------------------------------
local onIslandKill -- definido abaixo (ondas)

local function makeMonster(name, position, color, hp, damage, xp, gold, scale, islandId, kind)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.2 * scale, 2.6 * scale, 1.4 * scale)
	root.Color = color
	root.Material = Enum.Material.SmoothPlastic
	root.Position = position
	root.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.5 * scale, 1.5 * scale, 1.5 * scale)
	head.Color = color
	head.Material = Enum.Material.SmoothPlastic
	head.CanCollide = false
	head.CFrame = root.CFrame * CFrame.new(0, 2.1 * scale, 0)
	head.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = head
	-- olhos brilhantes
	for _, side in ipairs({ -0.35, 0.35 }) do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.28 * scale, 0.28 * scale, 0.28 * scale)
		eye.Color = Color3.fromRGB(255, 60, 60)
		eye.Material = Enum.Material.Neon
		eye.CanCollide = false
		eye.CFrame = head.CFrame * CFrame.new(side * scale, 0.1 * scale, -0.65 * scale)
		eye.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = eye
		w.Parent = eye
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = hp
	humanoid.Health = hp
	humanoid.WalkSpeed = 10 + scale * 2
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model.PrimaryPart = root
	-- barra de HP
	local gui = Instance.new("BillboardGui")
	gui.Name = "HPBar"
	gui.Size = UDim2.new(4.6, 0, 1.25, 0)
	gui.StudsOffset = Vector3.new(0, 3.4 * scale, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 75
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.new(1, 0, 0.55, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Position = UDim2.new(0.1, 0, 0.6, 0)
	back.Size = UDim2.new(0.8, 0, 0.28, 0)
	back.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = head
	humanoid.HealthChanged:Connect(function(health)
		fill.Size = UDim2.new(math.clamp(health / hp, 0, 1), 0, 1, 0)
	end)
	model.Parent = Workspace
	local info = {
		Humanoid = humanoid, Root = root, Damage = damage, XP = xp, Gold = gold,
		IslandId = islandId, Kind = kind, LastHitBy = nil, Home = position, AttackCooldown = 0,
		Color = color,
	}
	monsters[model] = info
	humanoid.Died:Connect(function()
		monsters[model] = nil
		particleBurst(root.Position + Vector3.new(0, 1.5, 0), color, 55, 18, 0.65, 0.9)
		shockwaveRing(root.Position, 7, color)
		local killer = info.LastHitBy
		if killer and killer.Parent then
			gainXP(killer, xp)
			gainGold(killer, gold)
			toast(killer, "+" .. xp .. " XP  +" .. gold .. " ouro")
		end
		if math.random() < 0.45 or kind ~= "monster" then
			dropItem(root.Position, kind)
		end
		if islandId then
			onIslandKill(islandId, kind, killer)
		end
		task.delay(1.5, function()
			model:Destroy()
		end)
	end)
	return model
end

local function nearestPlayer(position, maxDist)
	local best, bestDist = nil, maxDist
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local dist = (root.Position - position).Magnitude
			if dist < bestDist then
				best, bestDist = player, dist
			end
		end
	end
	return best, bestDist
end

-- IA simples: persegue e ataca
task.spawn(function()
	while true do
		task.wait(0.25)
		for model, info in pairs(monsters) do
			if info.Humanoid.Health > 0 and info.Root.Parent then
				local player, dist = nearestPlayer(info.Root.Position, 90)
				if player then
					local target = player.Character.HumanoidRootPart.Position
					info.Humanoid:MoveTo(target)
					if dist < 6 and os.clock() >= info.AttackCooldown then
						info.AttackCooldown = os.clock() + 1.1
						local hum = player.Character:FindFirstChildOfClass("Humanoid")
						local pstate = playerState[player]
						if hum and not (pstate and pstate.God) then
							local defense = player:GetAttribute("BonusDefense") or 0
							local reduced = math.max(1, info.Damage - defense * 0.55)
							hum:TakeDamage(reduced)
							local proot = player.Character:FindFirstChild("HumanoidRootPart")
							if proot then
								particleBurst(proot.Position + Vector3.new(0, 1, 0),
									Color3.fromRGB(255, 95, 80), 12, 10, 0.4, 0.5)
							end
						end
					end
				else
					info.Humanoid:MoveTo(info.Home)
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Ondas das ilhas: monstros -> mini-chefe -> chefao
----------------------------------------------------------------------
local KILLS_FOR_MINIBOSS = 8

local function islandById(id)
	for _, island in ipairs(Data.Islands) do
		if island.Id == id then
			return island
		end
	end
	return nil
end

local function spawnIslandMonster(island, kind)
	-- v6: mundo = caminho reto (z de +40 ate -55), chefao no portao final
	local center = Vector3.new(island.Center[1], island.Center[2], island.Center[3])
	local offset = Vector3.new(math.random(-8, 8), 4, math.random(-52, 34))
	if kind == "miniboss" or kind == "event" then
		return makeMonster(island.MiniBossName, center + Vector3.new(0, 5, -18), colorOf(island.MonsterColor),
			island.BaseHP * 6, island.BaseDamage * 1.8, island.XP * 5, island.Gold * 5, 1.7, island.Id, kind)
	elseif kind == "boss" then
		return makeMonster(island.BossName, center + Vector3.new(0, 6, -56), colorOf(island.MonsterColor),
			island.BaseHP * 16, island.BaseDamage * 2.6, island.XP * 14, island.Gold * 14, 2.4, island.Id, "boss")
	else
		return makeMonster(island.MonsterName, center + offset, colorOf(island.MonsterColor),
			island.BaseHP, island.BaseDamage, island.XP, island.Gold, 1, island.Id, "monster")
	end
end

-- v6.3: quem esta dentro do mundo (pra objetivo/desbloqueio em grupo)
local function playersInIsland(island)
	local present = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart")
		if root and math.abs(root.Position.X - island.Center[1]) < 80
			and math.abs(root.Position.Z) < 90 then
			table.insert(present, player)
		end
	end
	return present
end

----------------------------------------------------------------------
-- v6.7: portal no fim do caminho (portao do chefao).
-- Antes o portao era so decoracao: matar o chefao resetava a fase
-- na hora, spawnava 5 monstros e o unico caminho era voltar pra
-- vila. Agora a barreira some, o portal acende e leva DIRETO pro
-- proximo mundo. Quem ja desbloqueou o proximo mundo (save) ja
-- encontra o portal aberto; quem nao desbloqueou recebe o aviso
-- ao chegar perto (checagem por jogador, no servidor).
----------------------------------------------------------------------
local PORTAL_OPEN_SECONDS = 90

local function islandIndex(island)
	for i, other in ipairs(Data.Islands) do
		if other.Id == island.Id then
			return i
		end
	end
	return 1
end

local function nextIslandOf(island)
	return Data.Islands[islandIndex(island) + 1]
end

local function nextWorldName(island)
	local nxt = nextIslandOf(island)
	return nxt and nxt.Name or "Vila do Paulo"
end

-- o jogador ja pode passar pelo portal do fim deste mundo?
local function playerCanUseEndPortal(player, island)
	local idx = islandIndex(island)
	if idx >= #Data.Islands then
		-- ultimo mundo: portal pra vila abre ao derrotar o chefao
		return islandState[island.Id].Phase == "done"
	end
	local state = playerState[player]
	return state ~= nil and (state.WorldUnlocked or 1) > idx
end

local gateParts = {} -- [idx] = { Barrier, Portal, SignLabel, Light, Emitter }
local function findGateParts()
	for _, obj in ipairs(Workspace:GetDescendants()) do
		local idx = tonumber(string.match(obj.Name, "^BarreiraPortao(%d+)$"))
		if idx and obj:IsA("BasePart") then
			gateParts[idx] = gateParts[idx] or {}
			gateParts[idx].Barrier = obj
		end
		idx = tonumber(string.match(obj.Name, "^PortalFim(%d+)$"))
		if idx and obj:IsA("BasePart") then
			gateParts[idx] = gateParts[idx] or {}
			gateParts[idx].Portal = obj
			gateParts[idx].Light = obj:FindFirstChildOfClass("PointLight")
			gateParts[idx].Emitter = obj:FindFirstChildOfClass("ParticleEmitter")
		end
		idx = tonumber(string.match(obj.Name, "^PlacaPortalFim(%d+)$"))
		if idx then
			local gui = obj:FindFirstChildOfClass("BillboardGui")
			local label = gui and gui:FindFirstChildOfClass("TextLabel")
			if label then
				gateParts[idx] = gateParts[idx] or {}
				gateParts[idx].SignLabel = label
			end
		end
	end
end
findGateParts()

local function setGateVisual(island, open)
	local idx = islandIndex(island)
	local state = islandState[island.Id]
	state.GateOpen = open
	local gate = gateParts[idx]
	if not gate then return end
	if gate.Barrier then
		gate.Barrier.CanCollide = not open
		TweenService:Create(gate.Barrier,
			TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Transparency = open and 1 or 0.12 }):Play()
	end
	if gate.Portal then
		TweenService:Create(gate.Portal,
			TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Transparency = open and 0.25 or 1 }):Play()
	end
	if gate.Light then gate.Light.Enabled = open end
	if gate.Emitter then gate.Emitter.Enabled = open end
	if gate.SignLabel then
		if open then
			gate.SignLabel.Text = "→ " .. nextWorldName(island) .. " (aberto!)"
			gate.SignLabel.TextColor3 = Color3.fromRGB(140, 255, 170)
		else
			gate.SignLabel.Text = "Derrote o chefao para abrir o portal!"
			gate.SignLabel.TextColor3 = Color3.fromRGB(255, 205, 140)
		end
	end
end

-- visual do portao: aberto se o chefao acabou de morrer (fase done)
-- ou se alguem presente ja desbloqueou o proximo mundo no save
local function refreshGateVisual(island)
	local state = islandState[island.Id]
	local open = state.Phase == "done"
	if not open then
		for _, player in ipairs(playersInIsland(island)) do
			if playerCanUseEndPortal(player, island) then
				open = true
				break
			end
		end
	end
	if open ~= state.GateOpen then
		setGateVisual(island, open)
	end
end

for _, island in ipairs(Data.Islands) do
	setGateVisual(island, false) -- comeca fechado; o vigia abre se preciso
end

-- v6.3: progresso do mundo vai pro cliente em atributos (o painel de
-- objetivo mostra "Monstros: 3/8" e a seta aponta pro alvo certo)
local function syncObjective(player, island)
	local state = islandState[island.Id]
	if not state then return end
	local target = Vector3.new(island.Center[1], 4, -56)
	local name = island.BossName
	if state.Phase == "done" then
		-- v6.7: chefao morto -> objetivo e o portal aberto no fim
		target = Vector3.new(island.Center[1], 4, -64)
		name = nextWorldName(island)
	elseif state.Phase == "miniboss" then
		name = island.MiniBossName
		local model = state.MinibossModel
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then target = root.Position end
	elseif state.Phase == "boss" then
		local model = state.BossModel
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then target = root.Position end
	else
		name = island.MonsterName
	end
	player:SetAttribute("ObjIlha", island.Id)
	player:SetAttribute("ObjFase", state.Phase)
	player:SetAttribute("ObjMortes", state.Kills)
	player:SetAttribute("ObjMeta", KILLS_FOR_MINIBOSS)
	player:SetAttribute("ObjAlvoX", target.X)
	player:SetAttribute("ObjAlvoZ", target.Z)
	player:SetAttribute("ObjNome", name)
end

local function syncObjectivePresent(island)
	for _, player in ipairs(playersInIsland(island)) do
		syncObjective(player, island)
	end
end

onIslandKill = function(islandId, kind, killer)
	local island = islandById(islandId)
	local state = islandState[islandId]
	if not island or not state then
		return
	end
	if kind == "event" then
		if killer then
			toast(killer, "Chefao do evento derrotado! Bonus de ouro e XP ja caiu.")
		end
		return
	end
	if state.Phase == "done" then
		-- v6.7: portal aberto, mundo em pausa: nada respawna aqui
		return
	end
	if kind == "monster" and state.Phase == "monsters" then
		state.Kills = state.Kills + 1
		if state.Kills >= KILLS_FOR_MINIBOSS then
			state.Phase = "miniboss"
			state.MinibossModel = spawnIslandMonster(island, "miniboss")
			for _, player in ipairs(playersInIsland(island)) do
				toast(player, "Mini-chefe apareceu: " .. island.MiniBossName
					.. "! Siga a seta do objetivo!")
			end
		else
			spawnIslandMonster(island, "monster")
			if killer then
				toast(killer, "Monstros: " .. state.Kills .. "/"
					.. KILLS_FOR_MINIBOSS .. " - faltam "
					.. (KILLS_FOR_MINIBOSS - state.Kills)
					.. " pro mini-chefe " .. island.MiniBossName)
			end
		end
	elseif kind == "miniboss" and state.Phase == "miniboss" then
		state.MinibossModel = nil
		state.Phase = "boss"
		state.BossModel = spawnIslandMonster(island, "boss")
		for _, player in ipairs(playersInIsland(island)) do
			toast(player, "CHEFÃO no fim do caminho: " .. island.BossName
				.. "! Derrote ele pra abrir o portal pro proximo mundo!")
		end
	elseif kind == "boss" and state.Phase == "boss" then
		state.BossModel = nil
		-- v6.7: NAO reseta a fase na hora (era isso que fazia os
		-- monstros respawnarem e o portal nunca abrir). O mundo fica
		-- "done": portal do fim aberto e respawn pausado por
		-- PORTAL_OPEN_SECONDS ou ate todo mundo sair do mundo.
		state.Phase = "done"
		state.Kills = 0
		state.PortalOpenUntil = os.clock() + PORTAL_OPEN_SECONDS
		-- limpa os monstros que sobraram no caminho (sem drop/XP)
		for model, info in pairs(monsters) do
			if info.IslandId == islandId then
				monsters[model] = nil
				model:Destroy()
			end
		end
		setGateVisual(island, true)
		local gatePos = Vector3.new(island.Center[1], 8, -63)
		particleBurst(gatePos, Color3.fromRGB(140, 255, 190), 90, 18, 0.7, 1.2, 3)
		shockwaveRing(gatePos, 14, Color3.fromRGB(140, 255, 190))
		-- desbloqueia pra TODOS que estao no mundo (nao so quem deu o
		-- ultimo golpe) e pro matador, mesmo se ele tiver saido
		local rewarded = {}
		local function reward(player)
			local newly = v6OnBossKill(player, islandId)
			-- respiro pra ver o portal abrir e pegar o drop do chefao
			-- antes de a proximidade teleportar
			local ps = playerState[player]
			if ps then
				ps.PortalDebounce = math.max(ps.PortalDebounce or 0,
					os.clock() + 2.5)
			end
			toast(player, "PORTAL ABERTO! Entre no portal no fim do caminho → "
				.. nextWorldName(island)
				.. (newly and "  (+1 Ovo das Ilhas, tecla P)" or ""))
		end
		for _, player in ipairs(playersInIsland(island)) do
			rewarded[player] = true
			reward(player)
		end
		if killer and not rewarded[killer] then
			reward(killer)
		end
	end
	syncObjectivePresent(island)
	if killer then syncObjective(killer, island) end
end

-- v6.3: vigia anti-travamento. Se o mini-chefe/chefao sumir (empurrado
-- pra fora do caminho, caiu da ilha) a fase NAO fica presa: ele volta.
-- Monstro longe demais/caiu: teleporta de volta pra casa.
task.spawn(function()
	while true do
		task.wait(1)
		for model, info in pairs(monsters) do
			local root = info.Root
			if root and root.Parent and info.Humanoid.Health > 0 then
				local island = info.IslandId and islandById(info.IslandId)
				local center = island
					and Vector3.new(island.Center[1], 4, 0) or VILLAGE_FIELD
				if root.Position.Y < -10
					or flatDist(root.Position, center) > 115 then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = CFrame.new(info.Home)
				end
			end
		end
		for _, island in ipairs(Data.Islands) do
			local state = islandState[island.Id]
			local alive = { monster = 0, miniboss = 0, boss = 0 }
			for _, info in pairs(monsters) do
				if info.IslandId == island.Id and alive[info.Kind] ~= nil
					and info.Humanoid.Health > 0 then
					alive[info.Kind] = alive[info.Kind] + 1
				end
			end
			if state.Phase == "done" then
				-- v6.7: portal aberto e respawn pausado. So volta a
				-- spawnar quando o tempo acaba ou todo mundo sai do
				-- mundo (ai o farm recomeca do zero).
				if os.clock() >= (state.PortalOpenUntil or 0)
					or #playersInIsland(island) == 0 then
					state.Phase = "monsters"
					state.Kills = 0
					for _ = 1, 5 do
						spawnIslandMonster(island, "monster")
					end
				end
			elseif state.Phase == "miniboss" and alive.miniboss == 0 then
				state.MinibossModel = spawnIslandMonster(island, "miniboss")
			elseif state.Phase == "boss" and alive.boss == 0 then
				state.BossModel = spawnIslandMonster(island, "boss")
			elseif state.Phase == "monsters" and alive.monster == 0 then
				for _ = 1, 5 do
					spawnIslandMonster(island, "monster")
				end
			end
			refreshGateVisual(island)
			syncObjectivePresent(island)
		end
	end
end)

-- monstros iniciais: campo da vila + cada ilha
local function spawnVillageMonster()
	local offset = Vector3.new(math.random(-34, 34), 4, math.random(-20, 20))
	makeMonster("Goblin da Vila", VILLAGE_FIELD + offset, Color3.fromRGB(95, 160, 80),
		55, 6, 26, 16, 1, nil, "monster")
end

for _ = 1, 8 do
	spawnVillageMonster()
end
for _, island in ipairs(Data.Islands) do
	for _ = 1, 5 do
		spawnIslandMonster(island, "monster")
	end
end
-- reposicao no campo da vila
task.spawn(function()
	while true do
		task.wait(5)
		local count = 0
		for _, info in pairs(monsters) do
			if not info.IslandId then
				count = count + 1
			end
		end
		while count < 8 do
			spawnVillageMonster()
			count = count + 1
		end
	end
end)

----------------------------------------------------------------------
-- Portais (Parts nomeadas no mapa: PortalGelo, PortalVulcao, PortalSombria, PortalVoltar)
----------------------------------------------------------------------
local PORTALS = {
	PortalGelo = { World = 1, Dest = Vector3.new(600, 8, 46), Label = "Mundo 1: Ilha do Gelo - siga o caminho e derrote o chefao no fim!" },
	PortalVulcao = { World = 2, Dest = Vector3.new(1200, 8, 46), Label = "Mundo 2: Ilha do Vulcao - siga o caminho e derrote o chefao no fim!" },
	PortalSombria = { World = 3, Dest = Vector3.new(1800, 8, 46), Label = "Mundo 3: Ilha Sombria - siga o caminho e derrote o chefao no fim!" },
	PortalFloresta = { World = 4, Dest = Vector3.new(2400, 8, 46), Label = "Mundo 4: Floresta Encantada - siga o caminho e derrote o chefao no fim!" },
	PortalDeserto = { World = 5, Dest = Vector3.new(3000, 8, 46), Label = "Mundo 5: Deserto das Ruinas - siga o caminho e derrote o chefao no fim!" },
	PortalCristal = { World = 6, Dest = Vector3.new(3600, 8, 46), Label = "Mundo 6: Caverna de Cristal - siga o caminho e derrote o chefao no fim!" },
	PortalCemiterio = { World = 7, Dest = Vector3.new(4200, 8, 46), Label = "Mundo 7: Cemiterio Antigo - siga o caminho e derrote o chefao no fim!" },
	PortalVoltar = { Dest = FOUNTAIN, Label = "Vila do Paulo" },
}

local function hookPortals()

-- v6.1: entrada por PROXIMIDADE (nao depende so do Touched na lamina
-- fina do portal): chegou perto do portal, entra. Mundo 1 (Gelo) e
-- aberto desde o comeco; trancado avisa qual chefao desbloqueia.
local PORTAL_POS = {
	PortalGelo = Vector3.new(-34, 4, 88), PortalVulcao = Vector3.new(0, 4, 96),
	PortalSombria = Vector3.new(34, 4, 88), PortalFloresta = Vector3.new(-68, 4, 88),
	PortalDeserto = Vector3.new(68, 4, 88), PortalCristal = Vector3.new(-17, 4, 112),
	PortalCemiterio = Vector3.new(17, 4, 112),
}
for i, island in ipairs(Data.Islands) do
	PORTAL_POS["Voltar" .. i] = Vector3.new(island.Center[1], 4, 56)
end
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, player in ipairs(Players:GetPlayers()) do
			local state = playerState[player]
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart")
			if state and root and os.clock() >= (state.PortalDebounce or 0) then
				-- v6.7: portal no fim do caminho de cada mundo. Chegou
				-- perto do portao do chefao: se ja desbloqueou o
				-- proximo mundo, teleporta DIRETO pra la; se nao,
				-- avisa que precisa derrotar o chefao.
				local usedEndPortal = false
				for _, island in ipairs(Data.Islands) do
					local gatePos = Vector3.new(island.Center[1], 4, -64)
					local flatGate = Vector3.new(root.Position.X - gatePos.X, 0,
						root.Position.Z - gatePos.Z)
					if flatGate.Magnitude <= 6.5 then
						usedEndPortal = true
						if playerCanUseEndPortal(player, island) then
							local nxt = nextIslandOf(island)
							local dest = nxt
								and Vector3.new(nxt.Center[1], 8, 46) or FOUNTAIN
							state.PortalDebounce = os.clock() + 3
							root.CFrame = CFrame.new(dest)
							particleBurst(dest + Vector3.new(0, 2, 0),
								Color3.fromRGB(140, 255, 190), 40, 13, 0.6, 0.9, 2)
							toast(player, nxt
								and ("Mundo " .. islandIndex(nxt) .. ": " .. nxt.Name
									.. " - siga o caminho e derrote o chefao no fim!")
								or "Vila do Paulo")
						else
							state.PortalDebounce = os.clock() + 4
							toast(player, "Portal fechado! Derrote o chefao "
								.. island.BossName .. " no fim do caminho de "
								.. island.Name .. " para abrir.")
						end
						break
					end
				end
				if not usedEndPortal then
				for name, pos in pairs(PORTAL_POS) do
					local flat = Vector3.new(root.Position.X - pos.X, 0,
						root.Position.Z - pos.Z)
					if flat.Magnitude <= 9.5 then
						local info = PORTALS[name]
							or { Dest = FOUNTAIN, Label = "Vila do Paulo" }
						if info.World and (state.WorldUnlocked or 1) < info.World then
							state.PortalDebounce = os.clock() + 4
							local prev = Data.Islands[info.World - 1]
							toast(player, "Mundo " .. info.World .. " trancado! Derrote "
								.. (prev and prev.BossName or "o chefao anterior")
								.. " no fim do caminho de "
								.. (prev and prev.Name or "mundo anterior")
								.. " pra desbloquear este portal.")
						else
							state.PortalDebounce = os.clock() + 3
							root.CFrame = CFrame.new(info.Dest)
							particleBurst(info.Dest + Vector3.new(0, 2, 0),
								Color3.fromRGB(170, 220, 255), 36, 13, 0.6, 0.9, 2)
							toast(player, info.Label)
						end
						break
					end
				end
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Cantinho de XP (leste da vila): orbes infinitas pra grind tranquilo
-- e pra testar os herois (Thiago 5, Paulo 10, Francisca 15,
-- Timoteo 20). Respawn continuo, no maximo 12 vivas.
----------------------------------------------------------------------
local XP_CORNER = Vector3.new(85, 3, -35)
local xpOrbs = {}
local function spawnXPOrb()
	local angle = math.random() * math.pi * 2
	local dist = math.random(2, 13)
	local pos = XP_CORNER + Vector3.new(math.cos(angle) * dist, 1.6,
		math.sin(angle) * dist)
	local orb = Instance.new("Part")
	orb.Name = "OrbeXP"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(1.7, 1.7, 1.7)
	orb.Position = pos
	orb.Color = Color3.fromRGB(170, 110, 255)
	orb.Material = Enum.Material.Neon
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanQuery = false
	orb.Parent = Workspace
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(180, 130, 255)
	light.Brightness = 1.4
	light.Range = 12
	light.Parent = orb
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(2.6, 0, 0.9, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 70
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = "XP"
	label.TextColor3 = Color3.fromRGB(225, 200, 255)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = orb
	xpOrbs[orb] = pos
	local bob = TweenService:Create(orb,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = pos + Vector3.new(0, 0.9, 0) })
	bob:Play()
	local collected = false
	orb.Touched:Connect(function(other)
		if collected then return end
		local player = Players:GetPlayerFromCharacter(
			other:FindFirstAncestorOfClass("Model"))
		if not player then return end
		collected = true
		xpOrbs[orb] = nil
		local level = player:GetAttribute("Level") or 1
		local state = playerState[player]
		local amount = math.floor((30 + level * 4)
			* (1 + 0.25 * ((state and state.Rebirths) or 0)) + 0.5)
		gainXP(player, amount)
		damageNumber(orb.Position, "+" .. amount .. " XP",
			Color3.fromRGB(205, 170, 255), false)
		particleBurst(orb.Position, Color3.fromRGB(180, 130, 255),
			22, 11, 0.5, 0.7, 3)
		orb:Destroy()
	end)
end
for _ = 1, 12 do
	spawnXPOrb()
end
task.spawn(function()
	while true do
		task.wait(1.2)
		local alive = 0
		for _ in pairs(xpOrbs) do alive = alive + 1 end
		if alive < 12 then
			spawnXPOrb()
		end
	end
end)
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and PORTALS[obj.Name] then
			local info = PORTALS[obj.Name]
			obj.Touched:Connect(function(other)
				local player = Players:GetPlayerFromCharacter(other:FindFirstAncestorOfClass("Model"))
				if not player then
					return
				end
				local state = playerState[player]
				if not state or os.clock() < state.PortalDebounce then
					return
				end
				state.PortalDebounce = os.clock() + 2
				if info.World and (state.WorldUnlocked or 1) < info.World then
					local prev = Data.Islands[info.World - 1]
					toast(player, "Mundo trancado! Derrote o chefao no fim do caminho de "
						.. (prev and prev.Name or "mundo anterior") .. " pra desbloquear.")
					return
				end
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					root.CFrame = CFrame.new(info.Dest)
					toast(player, info.Label)
				end
			end)
		end
	end
end
hookPortals()

----------------------------------------------------------------------
-- Regeneracao de mana + ciclo dia/noite
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local mana = player:GetAttribute("Mana")
			local maxMana = player:GetAttribute("MaxMana")
			if mana and maxMana and mana < maxMana then
				player:SetAttribute("Mana", math.min(maxMana, mana + 4))
			end
		end
	end
end)

Lighting.ClockTime = 16.5
task.spawn(function()
	while true do
		task.wait(2)
		Lighting.ClockTime = (Lighting.ClockTime + 0.02) % 24
	end
end)

----------------------------------------------------------------------
-- Usar item do inventario (pocao / equipar-desequipar)
----------------------------------------------------------------------
recalcStats = function(player)
	local state = playerState[player]
	if not state then
		return
	end
	local totals = { Damage = 0, Defense = 0, Health = 0, Mana = 0, Speed = 0 }
	for _, item in ipairs(state.Items) do
		if item.Kind == "equip" and item.Equipped then
			local stats = item.Stats or { Damage = item.Bonus or 0 }
			for key, value in pairs(totals) do
				totals[key] = value + (stats[key] or 0)
			end
		end
	end
	local extra = v6StatBonus(player)
	for key, value in pairs(totals) do
		totals[key] = value + (extra[key] or 0)
	end
	state.BonusDamage = totals.Damage
	player:SetAttribute("BonusDamage", totals.Damage)
	player:SetAttribute("BonusDefense", totals.Defense)
	player:SetAttribute("BonusHealth", totals.Health)
	player:SetAttribute("BonusMana", totals.Mana)
	player:SetAttribute("BonusSpeed", totals.Speed)
	-- aplica HP/mana/velocidade mantendo a proporcao atual
	local hero = Data.HeroById[state.HeroId]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if hero and humanoid then
		local levelBonus = (player:GetAttribute("Level") - 1) * 6
		local fraction = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
		humanoid.MaxHealth = hero.MaxHealth + levelBonus + totals.Health
		humanoid.Health = math.max(1, humanoid.MaxHealth * fraction)
		humanoid.WalkSpeed = hero.WalkSpeed + totals.Speed
		player:SetAttribute("MaxMana", hero.MaxMana + totals.Mana)
	end
end

UseItemRemote.OnServerEvent:Connect(function(player, index)
	local state = playerState[player]
	if not state or type(index) ~= "number" then
		return
	end
	local item = state.Items[index]
	if not item then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if item.Kind == "potion" and humanoid and humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.5)
		item.Count = (item.Count or 1) - 1
		if item.Count <= 0 then
			table.remove(state.Items, index)
		end
		toast(player, "Usou Pocao de Vida")
	elseif item.Kind == "mana" then
		player:SetAttribute("Mana", player:GetAttribute("MaxMana"))
		item.Count = (item.Count or 1) - 1
		if item.Count <= 0 then
			table.remove(state.Items, index)
		end
		toast(player, "Usou Pocao de Mana")
	elseif item.Kind == "equip" then
		item.Equipped = not item.Equipped
		if item.Equipped then
			-- v6.2: 1 item equipado por espaco (o antigo sai sozinho)
			for _, other in ipairs(state.Items) do
				if other ~= item and other.Kind == "equip"
					and other.Slot == item.Slot then
					other.Equipped = false
				end
			end
		end
		recalcStats(player)
		toast(player, (item.Equipped and "Equipou " or "Desequipou ") .. item.Name)
	end
	InventoryRemote:FireClient(player, state.Items)
end)


----------------------------------------------------------------------
-- Loja (tecla B): caixas de equipamento + pocoes. Servidor manda no
-- ouro e no sorteio (cliente so pede; nao da pra trapacear).
----------------------------------------------------------------------
local POTION_PRICES = { potion = 60, mana = 60 }

BuyCrateRemote.OnServerEvent:Connect(function(player, action, index)
	local state = playerState[player]
	if not state then
		return
	end
	local gold = player:GetAttribute("Gold") or 0
	if action == "potion" or action == "mana" then
		local price = POTION_PRICES[action]
		if gold < price then
			toast(player, "Ouro insuficiente: pocao custa " .. price .. " (voce tem " .. gold .. ")")
			return
		end
		player:SetAttribute("Gold", gold - price)
		syncLeaderstats(player)
		local name = action == "potion" and "Pocao de Vida" or "Pocao de Mana"
		local found = nil
		for _, item in ipairs(state.Items) do
			if item.Kind == action then
				found = item
				break
			end
		end
		if found then
			found.Count = (found.Count or 1) + 1
		else
			table.insert(state.Items, { Name = name, Bonus = 0, Kind = action,
				Rarity = action == "potion" and "Incomum" or "Raro",
				Color = action == "potion" and { 80, 220, 110 } or { 70, 140, 255 }, Count = 1 })
		end
		InventoryRemote:FireClient(player, state.Items)
		toast(player, "Comprou " .. name .. " por " .. price .. " ouro")
		return
	end
	if action ~= "crate" or type(index) ~= "number" then
		return
	end
	local crate = Data.Crates[index]
	if not crate then
		return
	end
	if gold < crate.Price then
		toast(player, "Ouro insuficiente: " .. crate.Name .. " custa " .. crate.Price
			.. " (voce tem " .. gold .. "). Mate monstros pra juntar ouro!")
		return
	end
	player:SetAttribute("Gold", gold - crate.Price)
	syncLeaderstats(player)
	local rarity = rollFromWeights(crate.Weights)
	local item = makeEquipment(rarity)
	table.insert(state.Items, item)
	InventoryRemote:FireClient(player, state.Items)
	CrateResultRemote:FireClient(player, crate.Name, item)
	-- explosao de particulas na cor da raridade, na frente do jogador
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local pos = root.Position + root.CFrame.LookVector * 4 + Vector3.new(0, 2, 0)
		local count = 30 + rarity.Tier * 18
		particleBurst(pos, colorOf(rarity.Color), count, 15 + rarity.Tier * 2, 0.62, 1.1, 3)
		if rarity.Tier >= 6 then
			shockwaveRing(root.Position, 10 + rarity.Tier, colorOf(rarity.Color))
			particleBurst(pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 255, 255),
				50, 17, 0.58, 1.0, -4)
		end
	end
	toast(player, crate.Name .. ": veio " .. item.Name .. "! (equipe no inventario, tecla I)")
end)

----------------------------------------------------------------------
-- Aldeoes da vila (NPCs simples passeando na praca)
----------------------------------------------------------------------
local function makeVillager(name, color, home)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Color = color
	root.Material = Enum.Material.SmoothPlastic
	root.Position = home
	root.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.3, 1.3, 1.3)
	head.Color = Color3.fromRGB(245, 205, 170)
	head.CanCollide = false
	head.CFrame = root.CFrame * CFrame.new(0, 1.8, 0)
	head.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = head
	for _, side in ipairs({ -1, 1 }) do
		local leg = Instance.new("Part")
		leg.Name = "Perna"
		leg.Size = Vector3.new(0.8, 1.6, 0.8)
		leg.Color = Color3.fromRGB(90, 75, 65)
		leg.CanCollide = false
		leg.CFrame = root.CFrame * CFrame.new(side * 0.5, -1.7, 0)
		leg.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = leg
		w.Parent = leg
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = 7
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model.PrimaryPart = root
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(4.2, 0, 1.05, 0)
	gui.StudsOffset = Vector3.new(0, 1.9, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 55
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.fromRGB(255, 240, 200)
	label.TextStrokeTransparency = 0.35
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = head
	model.Parent = Workspace
	task.spawn(function()
		while model.Parent do
			local target = Vector3.new(math.random(-24, 24), 3, math.random(-24, 28))
			humanoid:MoveTo(target)
			task.wait(math.random(5, 10))
		end
	end)
end

makeVillager("Aldeao Tomas", Color3.fromRGB(120, 150, 90), Vector3.new(-14, 4, 20))
makeVillager("Aldea Maria", Color3.fromRGB(190, 110, 140), Vector3.new(16, 4, -12))
makeVillager("Ferreiro Bruno", Color3.fromRGB(110, 100, 95), Vector3.new(-20, 4, -16))

----------------------------------------------------------------------
-- Bau da fonte: recompensa ao encostar (recarga por jogador)
----------------------------------------------------------------------
local chest = Workspace:FindFirstChild("Bau", true)
local chestPart = chest and chest:FindFirstChild("BauFonte", true)
if chestPart then
	chestPart.Touched:Connect(function(other)
		local player = Players:GetPlayerFromCharacter(other:FindFirstAncestorOfClass("Model"))
		if not player then
			return
		end
		local state = playerState[player]
		if not state or os.clock() < (state.ChestAt or 0) then
			return
		end
		state.ChestAt = os.clock() + 120
		gainGold(player, 150)
		table.insert(state.Items, { Name = "Pocao de Vida", Bonus = 0, Kind = "potion",
			Rarity = "Incomum", Color = { 80, 220, 110 }, Count = 1 })
		InventoryRemote:FireClient(player, state.Items)
		particleBurst(chestPart.Position + Vector3.new(0, 2, 0),
			Color3.fromRGB(255, 210, 80), 55, 15, 0.55, 1.0, 5)
		toast(player, "Bau aberto: +150 ouro e 1 Pocao de Vida!")
	end)
end

-- protecao contra queda: volta pra fonte
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < -40 then
				root.CFrame = CFrame.new(FOUNTAIN)
			end
		end
	end
end)

----------------------------------------------------------------------
-- Entrada / respawn
----------------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	setupPlayer(player)
	-- Comando de teste do DONO (ou no Studio): /testarherois libera
	-- todos os herois so nesta sessao, pra testar cada personagem.
	player.Chatted:Connect(function(message)
		if string.lower(message) ~= "/testarherois" then return end
		local isOwner = player.UserId == game.CreatorId
			or game:GetService("RunService"):IsStudio()
		if not isOwner then
			toast(player, "Comando so do dono do jogo.")
			return
		end
		local state = playerState[player]
		if state then
			state.TestHeroes = true
			player:SetAttribute("TestHeroes", true)
			toast(player, "Modo teste: TODOS os herois liberados nesta sessao (tecla C)!")
		end
	end)
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root then
			root.CFrame = CFrame.new(FOUNTAIN)
		end
		task.wait(0.2)
		applyHero(player)
		InventoryRemote:FireClient(player, playerState[player].Items)
		task.delay(1, function()
			toast(player, "Objetivo no topo da tela com seta! Comece pelos goblins ao NORTE. Portais dos mundos ficam ao SUL.")
		end)
	end)
end)

print("[Eudora] Servidor v6: mundos em caminho, treino, pets/ovos, roleta/craft, arvore (T), renascer e salvamento.")

----------------------------------------------------------------------
-- v6: mundos em caminho, treino, ovos/pets, roleta/craft de pecas,
-- arvore de habilidades, renascer e salvamento (DataStore).
-- Servidor manda em ouro, sorteios, chocada, compras e renascimento.
----------------------------------------------------------------------
local TRAIN_POS = Vector3.new(-85, 3, -35) -- area de treino na vila (mapa)
local TRAIN_RADIUS = 16
local SPIN_PRICE = 300
local FREE_SPIN_SECONDS = 120

local function skillRank(state, id)
	return (state and state.Skills and state.Skills[id]) or 0
end

local function skillTotal(state, kind)
	local total = 0
	for _, node in ipairs(Data.SkillNodes) do
		if node.Kind == kind then
			total = total + skillRank(state, node.Id) * node.PerRank
		end
	end
	return total
end

local function petBonus(state, kind)
	local total = 0
	for _, pet in ipairs(state.Pets or {}) do
		if pet.Equipped and pet.BonusKind == kind then
			total = total + (pet.Bonus or 0)
		end
	end
	return total
end

v6Mult = function(player, kind)
	local state = playerState[player]
	if not state then return 1 end
	local mult = 1
	if kind == "Damage" then
		mult = mult + skillTotal(state, "DamagePct") / 100
		mult = mult + petBonus(state, "Damage") / 100
		-- treino: +2% por raiz da Forca, teto +200%
		mult = mult + math.min(2, math.sqrt(state.Training or 0) * 0.02)
		mult = mult + (state.Rebirths or 0) * Data.Rebirth.BonusPerRebirth
	elseif kind == "Gold" then
		mult = mult + skillTotal(state, "GoldPct") / 100
		mult = mult + petBonus(state, "Gold") / 100
		mult = mult + (state.Rebirths or 0) * Data.Rebirth.BonusPerRebirth
	elseif kind == "XP" then
		mult = mult + skillTotal(state, "XPPct") / 100
		mult = mult + petBonus(state, "XP") / 100
	end
	return mult
end

v6StatBonus = function(player)
	local state = playerState[player]
	local totals = { Damage = 0, Defense = 0, Health = 0, Mana = 0, Speed = 0 }
	if not state then return totals end
	totals.Health = skillTotal(state, "Health") + petBonus(state, "Health")
	totals.Mana = skillTotal(state, "Mana") + petBonus(state, "Mana")
	totals.Speed = skillTotal(state, "Speed") + petBonus(state, "Speed")
	-- pecas de arma equipadas (roleta/craft): dano direto
	for _, part in pairs(state.EquippedParts or {}) do
		totals.Damage = totals.Damage + (part.Power or 0)
	end
	return totals
end

v6CritBonus = function(player)
	local state = playerState[player]
	return state and skillTotal(state, "CritPct") / 100 or 0
end

v6CooldownMult = function(player)
	local state = playerState[player]
	local pct = state and skillTotal(state, "CooldownPct") or 0
	return math.max(0.5, 1 - pct / 100)
end

v6OnBossKill = function(player, islandId)
	local state = playerState[player]
	if not state then return false end
	for i, island in ipairs(Data.Islands) do
		if island.Id == islandId and i < #Data.Islands
			and (state.WorldUnlocked or 1) <= i then
			state.WorldUnlocked = i + 1
			player:SetAttribute("Mundo", state.WorldUnlocked)
			state.Eggs[2] = (state.Eggs[2] or 0) + 1
			v6Sync(player)
			-- v6.7: salva NA HORA (antes so no ciclo de 2,5 min/sair;
			-- fechar o Studio logo apos o chefao perdia o desbloqueio)
			task.spawn(v6SavePlayer, player, "chefao derrotado")
			return true
		end
	end
	return false
end

local function publicState(player)
	local state = playerState[player]
	if not state then return nil end
	local partsCopy = {}
	for i, part in ipairs(state.Parts) do
		local copy = {}
		for k, v in pairs(part) do copy[k] = v end
		copy.Equipped = state.EquippedParts[part.Slot] == part
		partsCopy[i] = copy
	end
	return {
		Pets = state.Pets, Eggs = state.Eggs, Parts = partsCopy,
		EquippedParts = state.EquippedParts, Skills = state.Skills,
		Training = state.Training, WorldUnlocked = state.WorldUnlocked,
		Rebirths = state.Rebirths,
		FreeSpinIn = math.max(0, (state.FreeSpinAt or 0) - os.time()),
		Gold = player:GetAttribute("Gold"), Level = player:GetAttribute("Level"),
	}
end

v6Sync = function(player)
	local data = publicState(player)
	if data then
		V6UpdateRemote:FireClient(player, data)
	end
end

----------------------------------------------------------------------
-- Pets seguindo o heroi (pecas flutuantes simples, ate 3 equipados)
----------------------------------------------------------------------
local petModels = {} -- [player] = { Model, ... }

local function clearPetModels(player)
	for _, model in ipairs(petModels[player] or {}) do
		model:Destroy()
	end
	petModels[player] = {}
end

local function rebuildPets(player)
	clearPetModels(player)
	local state = playerState[player]
	if not state then return end
	local slot = 0
	for _, pet in ipairs(state.Pets) do
		if pet.Equipped and slot < 3 then
			slot = slot + 1
			local model = Instance.new("Model")
			model.Name = "Pet_" .. pet.Name
			local body = Instance.new("Part")
			body.Name = "Corpo"
			body.Shape = Enum.PartType.Ball
			body.Size = Vector3.new(1.5, 1.5, 1.5)
			body.Color = colorOf(pet.Color)
			body.Material = Enum.Material.Neon
			body.Anchored = true
			body.CanCollide = false
			body.CanQuery = false
			body.Parent = model
			for _, side in ipairs({ -0.32, 0.32 }) do
				local eye = Instance.new("Part")
				eye.Shape = Enum.PartType.Ball
				eye.Size = Vector3.new(0.28, 0.28, 0.28)
				eye.Color = Color3.fromRGB(25, 25, 35)
				eye.Anchored = true
				eye.CanCollide = false
				eye.CanQuery = false
				eye.Parent = model
				eye:SetAttribute("EyeSide", side)
			end
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.new(4.4, 0, 1.0, 0)
			gui.StudsOffset = Vector3.new(0, 1.5, 0)
			gui.AlwaysOnTop = false
			gui.MaxDistance = 60
			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, 0, 1, 0)
			label.BackgroundTransparency = 1
			label.Text = pet.Name .. " (" .. pet.Rarity .. ")"
			label.TextColor3 = colorOf(Data.RarityByName[pet.Rarity].Color)
			label.TextStrokeTransparency = 0.3
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.Parent = gui
			gui.Parent = body
			model.Parent = Workspace
			table.insert(petModels[player], model)
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.08)
		local t = os.clock()
		for player, models in pairs(petModels) do
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart")
			for i, model in ipairs(models) do
				local body = model:FindFirstChild("Corpo")
				if root and body then
					local angle = (i - 1) * (math.pi * 2 / 3)
					local offset = root.CFrame:VectorToWorldSpace(
						Vector3.new(math.sin(angle) * 3.4, 2.6 + math.sin(t * 3 + i) * 0.45,
							math.cos(angle) * 3.4))
					body.CFrame = CFrame.new(root.Position + offset, root.Position)
					for _, child in ipairs(model:GetChildren()) do
						local side = child:GetAttribute("EyeSide")
						if side then
							child.CFrame = body.CFrame * CFrame.new(side, 0.18, -0.68)
						end
					end
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Area de treino: ficar nela ganha Forca (dano) com o tempo
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local state = playerState[player]
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart")
			if state and root and flatDist(root.Position, TRAIN_POS) <= TRAIN_RADIUS
				and math.abs(root.Position.Y - TRAIN_POS.Y) <= 10 then
				local before = state.Training or 0
				state.Training = math.min(10000, before + 2)
				player:SetAttribute("Forca", state.Training)
				if state.Training % 20 == 0 and state.Training ~= before then
					particleBurst(root.Position + Vector3.new(0, 2, 0),
						Color3.fromRGB(255, 170, 70), 24, 10, 0.5, 0.8, 4)
					toast(player, "Treinando! Forca " .. state.Training
						.. " (dano +" .. math.floor(math.min(200,
							math.sqrt(state.Training) * 2)) .. "%)")
					v6Sync(player)
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Chefao de evento: a cada ~20s pode aparecer num mundo com jogador
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(20)
		for _, island in ipairs(Data.Islands) do
			local cx = island.Center[1]
			local present = {}
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character
					and player.Character:FindFirstChild("HumanoidRootPart")
				if root and math.abs(root.Position.X - cx) < 80
					and math.abs(root.Position.Z) < 80 then
					table.insert(present, player)
				end
			end
			local hasEvent = false
			for _, info in pairs(monsters) do
				if info.IslandId == island.Id and info.Kind == "event" then
					hasEvent = true
				end
			end
			if #present > 0 and not hasEvent and math.random() < 0.4
				and islandState[island.Id].Phase ~= "done" then
				spawnIslandMonster(island, "event")
				for _, player in ipairs(present) do
					toast(player, "EVENTO: " .. island.MiniBossName
						.. " apareceu no caminho de " .. island.Name .. "!")
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Acoes v6 do cliente (servidor valida tudo)
----------------------------------------------------------------------
local function spendGold(player, amount)
	local gold = player:GetAttribute("Gold") or 0
	if gold < amount then
		toast(player, "Ouro insuficiente: precisa de " .. amount
			.. " (voce tem " .. gold .. ")")
		return false
	end
	player:SetAttribute("Gold", gold - amount)
	syncLeaderstats(player)
	return true
end

local function rollPart()
	local slotDef = Data.PartSlots[math.random(1, #Data.PartSlots)]
	local rarity = rollFromWeights({ 45, 28, 15, 7, 3, 1.4, 0.45, 0.15 })
	return {
		Slot = slotDef.Slot,
		Name = slotDef.Names[math.random(1, #slotDef.Names)],
		Rarity = rarity.Name, Tier = rarity.Tier,
		Power = rarity.Tier * rarity.Tier + math.random(0, rarity.Tier),
	}
end

local function doRebirth(player)
	local state = playerState[player]
	local level = player:GetAttribute("Level") or 1
	if level < Data.Rebirth.RequiredLevel
		and (state.WorldUnlocked or 1) < Data.Rebirth.RequiredWorld then
		toast(player, "Pra renascer: nivel " .. Data.Rebirth.RequiredLevel
			.. " OU desbloquear o Mundo " .. Data.Rebirth.RequiredWorld
			.. " (" .. Data.Islands[Data.Rebirth.RequiredWorld].Name .. ").")
		return
	end
	-- zera tudo, mantem os pets (e o contador de renascimentos)
	local pets = state.Pets
	local rebirths = (state.Rebirths or 0) + 1
	setupPlayer(player)
	state = playerState[player]
	state.Pets = pets
	state.Rebirths = rebirths
	player:SetAttribute("Renascer", rebirths)
	player:SetAttribute("Mundo", 1)
	player:SetAttribute("Forca", 0)
	recalcStats(player)
	applyHero(player)
	rebuildPets(player)
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = CFrame.new(FOUNTAIN)
		particleBurst(root.Position + Vector3.new(0, 3, 0),
			Color3.fromRGB(255, 240, 180), 120, 22, 0.7, 1.3, -4)
		shockwaveRing(root.Position, 16, Color3.fromRGB(255, 220, 120))
	end
	InventoryRemote:FireClient(player, state.Items)
	v6Sync(player)
	toast(player, "RENASCEU! Renascer x" .. rebirths .. ": +"
		.. (rebirths * 50) .. "% dano e ouro permanentes. Pets mantidos!")
end


-- v6.3: EQUIPAR MELHORES (1 clique, sem ler nada)
local function itemScore(item)
	local st = item.Stats or {}
	local rarity = Data.RarityByName[item.Rarity]
	local tier = rarity and rarity.Tier or 1
	return (st.Damage or item.Bonus or 0) * 3 + (st.Defense or 0) * 2.5
		+ (st.Health or 0) * 0.35 + (st.Mana or 0) * 0.25
		+ (st.Speed or 0) * 4 + tier * 0.001
end

local function equipBestItems(player)
	local state = playerState[player]
	local best, before = {}, { Damage = 0, Defense = 0, Health = 0, Mana = 0, Speed = 0 }
	for _, item in ipairs(state.Items) do
		if item.Kind == "equip" then
			if item.Equipped then
				local st = item.Stats or {}
				for key in pairs(before) do before[key] += st[key] or 0 end
			end
			local cur = best[item.Slot]
			if not cur or itemScore(item) > itemScore(cur) then
				best[item.Slot] = item
			end
		end
	end
	local changed, after = 0, { Damage = 0, Defense = 0, Health = 0, Mana = 0, Speed = 0 }
	for _, item in ipairs(state.Items) do
		if item.Kind == "equip" then
			local shouldEquip = best[item.Slot] == item
			if shouldEquip and not item.Equipped then changed += 1 end
			item.Equipped = shouldEquip
			if shouldEquip then
				local st = item.Stats or {}
				for key in pairs(after) do after[key] += st[key] or 0 end
			end
		end
	end
	recalcStats(player)
	InventoryRemote:FireClient(player, state.Items)
	if changed == 0 then
		toast(player, "Ja esta com os MELHORES itens equipados!")
	else
		local parts = {}
		local labels = { Damage = "dano", Defense = "defesa", Health = "HP",
			Mana = "mana", Speed = "veloc." }
		for _, key in ipairs({ "Damage", "Defense", "Health", "Mana", "Speed" }) do
			local d = after[key] - before[key]
			if d ~= 0 then
				table.insert(parts, (d > 0 and "+" or "") .. d .. " " .. labels[key])
			end
		end
		toast(player, "Equipou " .. changed .. " item(ns) melhor(es)!"
			.. (#parts > 0 and " (" .. table.concat(parts, " ") .. ")" or ""))
	end
end

local function equipBestParts(player)
	local state = playerState[player]
	local best, before = {}, 0
	for _, part in pairs(state.EquippedParts or {}) do
		before += part.Power or 0
	end
	for _, part in ipairs(state.Parts) do
		local cur = best[part.Slot]
		if not cur or (part.Power or 0) > (cur.Power or 0)
			or ((part.Power or 0) == (cur.Power or 0)
				and (part.Tier or 1) > (cur.Tier or 1)) then
			best[part.Slot] = part
		end
	end
	local changed, after = 0, 0
	for slot, part in pairs(best) do
		if state.EquippedParts[slot] ~= part then changed += 1 end
		state.EquippedParts[slot] = part
		after += part.Power or 0
	end
	recalcStats(player)
	if changed == 0 then
		toast(player, "Ja esta com as MELHORES pecas equipadas (+" .. after .. " dano)!")
	else
		toast(player, "Equipou " .. changed .. " peca(s) melhor(es)! Dano das pecas: +"
			.. before .. " -> +" .. after)
	end
end

local PET_KIND_WEIGHT = { Damage = 1.2, Gold = 1, XP = 1, Health = 0.8,
	Mana = 0.8, Speed = 0.7 }
local function petScore(pet)
	local perTier = 1
	for _, petType in ipairs(Data.PetTypes) do
		if petType.Name == pet.Name then perTier = petType.BonusPerTier end
	end
	return ((pet.Bonus or 0) / perTier)
		* (PET_KIND_WEIGHT[pet.BonusKind] or 1) + (pet.Tier or 1) * 0.001
end

local function equipBestPets(player)
	local state = playerState[player]
	local sorted = {}
	for _, pet in ipairs(state.Pets) do table.insert(sorted, pet) end
	table.sort(sorted, function(a, b) return petScore(a) > petScore(b) end)
	local changed = 0
	for i, pet in ipairs(sorted) do
		local shouldEquip = i <= 3
		if shouldEquip and not pet.Equipped then changed += 1 end
		pet.Equipped = shouldEquip
	end
	rebuildPets(player)
	recalcStats(player)
	if #sorted == 0 then
		toast(player, "Nenhum pet ainda. Choque um ovo aqui no painel Pets (P)!")
	elseif changed == 0 then
		toast(player, "Ja esta com os 3 MELHORES pets equipados!")
	else
		local names = {}
		for i = 1, math.min(3, #sorted) do
			table.insert(names, sorted[i].Name .. " " .. sorted[i].Rarity)
		end
		toast(player, "Melhores pets equipados: " .. table.concat(names, ", ") .. "!")
	end
end

V6ActionRemote.OnServerEvent:Connect(function(player, action, arg)
	local state = playerState[player]
	if not state or type(action) ~= "string" then return end

	if action == "buyEgg" and type(arg) == "number" and Data.Eggs[arg] then
		local egg = Data.Eggs[arg]
		if spendGold(player, egg.Price) then
			state.Eggs[arg] = (state.Eggs[arg] or 0) + 1
			toast(player, "Comprou " .. egg.Name .. "! Choque no painel Pets (P).")
		end
	elseif action == "hatch" and type(arg) == "number" and Data.Eggs[arg] then
		if (state.Eggs[arg] or 0) < 1 then
			toast(player, "Voce nao tem esse ovo. Compre no painel Pets (P).")
			return
		end
		state.Eggs[arg] = state.Eggs[arg] - 1
		local rarity = rollFromWeights(Data.Eggs[arg].Weights)
		local petType = Data.PetTypes[math.random(1, #Data.PetTypes)]
		local pet = {
			Name = petType.Name, Rarity = rarity.Name, Tier = rarity.Tier,
			Color = petType.Color, BonusKind = petType.BonusKind,
			Bonus = math.floor(petType.BonusPerTier * rarity.Tier * 10 + 0.5) / 10,
			Equipped = false,
		}
		local equippedCount = 0
		for _, p in ipairs(state.Pets) do
			if p.Equipped then equippedCount = equippedCount + 1 end
		end
		pet.Equipped = equippedCount < 3
		table.insert(state.Pets, pet)
		rebuildPets(player)
		recalcStats(player)
		V6ResultRemote:FireClient(player, "pet", pet)
		local root = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			particleBurst(root.Position + Vector3.new(0, 3, 0),
				colorOf(rarity.Color), 40 + rarity.Tier * 14, 14, 0.6, 1.1, 2)
		end
		toast(player, "Chocou: " .. pet.Name .. " " .. pet.Rarity .. "!")
	elseif action == "togglePet" and type(arg) == "number" and state.Pets[arg] then
		local pet = state.Pets[arg]
		if pet.Equipped then
			pet.Equipped = false
		else
			local count = 0
			for _, p in ipairs(state.Pets) do
				if p.Equipped then count = count + 1 end
			end
			if count >= 3 then
				toast(player, "Maximo de 3 pets equipados. Desequipe um antes.")
				return
			end
			pet.Equipped = true
		end
		rebuildPets(player)
		recalcStats(player)
	elseif action == "spin" then
		-- v6.3: cooldown no servidor - clicar mil vezes nao empilha giros
		if os.clock() < (state.SpinCooldownUntil or 0) then
			toast(player, "Roleta girando... espera a roda parar!")
			return
		end
		state.SpinCooldownUntil = os.clock() + 3.4
		local now = os.time()
		if now >= (state.FreeSpinAt or 0) then
			state.FreeSpinAt = now + FREE_SPIN_SECONDS
			toast(player, "Giro gratis da roleta!")
		elseif not spendGold(player, SPIN_PRICE) then
			return
		end
		local part = rollPart()
		table.insert(state.Parts, part)
		V6ResultRemote:FireClient(player, "part", part, "spin")
		toast(player, "Roleta: " .. part.Name .. " " .. part.Rarity
			.. " (+" .. part.Power .. " dano) - equipe na Forja (K)")
	elseif action == "equipPart" and type(arg) == "number" and state.Parts[arg] then
		local part = state.Parts[arg]
		if state.EquippedParts[part.Slot] == part then
			state.EquippedParts[part.Slot] = nil
			recalcStats(player)
			toast(player, "Desequipou " .. part.Name .. " " .. part.Rarity
				.. " do espaco " .. part.Slot)
		else
			state.EquippedParts[part.Slot] = part
			recalcStats(player)
			toast(player, "Equipou " .. part.Name .. " " .. part.Rarity
				.. " no espaco " .. part.Slot)
		end
	elseif action == "combine" and type(arg) == "number" and state.Parts[arg] then
		local part = state.Parts[arg]
		if part.Tier >= 8 then
			toast(player, "Essa peca ja e Ancestral, nao da pra fundir mais.")
			return
		end
		local indexes = {}
		for i, p in ipairs(state.Parts) do
			if p.Slot == part.Slot and p.Tier == part.Tier then
				table.insert(indexes, i)
			end
		end
		if #indexes < 3 then
			toast(player, "Craft: precisa de 3 pecas " .. part.Slot .. " "
				.. part.Rarity .. " (voce tem " .. #indexes .. ").")
			return
		end
		-- remove 3 (de tras pra frente) e cria 1 da raridade acima
		local removed = { indexes[1], indexes[2], indexes[3] }
		table.sort(removed, function(a, b) return a > b end)
		for _, i in ipairs(removed) do
			local gone = state.Parts[i]
			if state.EquippedParts[gone.Slot] == gone then
				state.EquippedParts[gone.Slot] = nil
			end
			table.remove(state.Parts, i)
		end
		local rarity = Data.Rarities[part.Tier + 1]
		local newPart = {
			Slot = part.Slot, Name = part.Name, Rarity = rarity.Name,
			Tier = rarity.Tier,
			Power = rarity.Tier * rarity.Tier + math.random(0, rarity.Tier),
		}
		table.insert(state.Parts, newPart)
		recalcStats(player)
		V6ResultRemote:FireClient(player, "part", newPart, "combine")
		toast(player, "Craft: fundiu 3x " .. part.Rarity .. " em "
			.. newPart.Name .. " " .. newPart.Rarity .. "!")
	elseif action == "buySkill" and type(arg) == "string" then
		for _, node in ipairs(Data.SkillNodes) do
			if node.Id == arg then
				local rank = skillRank(state, node.Id)
				if rank >= node.MaxRank then
					toast(player, node.Name .. " ja esta no rank maximo.")
					return
				end
				if node.Requires and skillRank(state, node.Requires) < 1 then
					toast(player, "Desbloqueie o no anterior da arvore antes.")
					return
				end
				local cost = node.BaseCost * (rank + 1)
				if spendGold(player, cost) then
					state.Skills[node.Id] = rank + 1
					recalcStats(player)
					toast(player, node.Name .. " rank " .. (rank + 1)
						.. "/" .. node.MaxRank .. "!")
				end
				break
			end
		end
	elseif action == "equipBestItems" then
		equipBestItems(player)
	elseif action == "equipBestParts" then
		equipBestParts(player)
	elseif action == "equipBestPets" then
		equipBestPets(player)
	elseif action == "rebirth" then
		doRebirth(player)
	else
		return
	end
	v6Sync(player)
end)

----------------------------------------------------------------------
-- Salvamento completo (DataStore): nivel/XP/ouro/heroi/inventario +
-- pets, ovos, pecas, arvore, treino, mundos e renascimentos.
-- Salva ao sair, a cada 2,5 min e no fechamento (BindToClose).
-- Se o carregamento falhar, a sessao NAO salva (nunca apaga save bom).
----------------------------------------------------------------------
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local SAVE_STORE_NAME = "EudoraSave_v1"
local SAVE_KEY_PREFIX = "EudoraSave_v1_"
local saveStore = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(SAVE_STORE_NAME)
	end)
	if ok then
		saveStore = result
	else
		warn("[Eudora][Save] DataStore indisponivel: " .. tostring(result))
	end
end

local function clampInt(value, min, max, fallback)
	if type(value) ~= "number" or value ~= value then return fallback end
	return math.clamp(math.floor(value), min, max)
end

local VALID_KINDS = { equip = true, potion = true, mana = true }
local function sanitizeItem(raw)
	if type(raw) ~= "table" or not VALID_KINDS[raw.Kind]
		or type(raw.Name) ~= "string" or raw.Name == "" then
		return nil
	end
	local rarity = Data.RarityByName[raw.Rarity] or Data.Rarities[1]
	local item = { Name = string.sub(raw.Name, 1, 80), Kind = raw.Kind,
		Rarity = rarity.Name, Color = { rarity.Color[1], rarity.Color[2], rarity.Color[3] },
		Bonus = 0 }
	if raw.Kind == "equip" then
		item.Slot = type(raw.Slot) == "string" and raw.Slot or "Reliquia"
		item.Equipped = raw.Equipped == true
		local rs = type(raw.Stats) == "table" and raw.Stats or {}
		item.Stats = {
			Damage = clampInt(rs.Damage, 0, 500, 0),
			Defense = clampInt(rs.Defense, 0, 200, 0),
			Health = clampInt(rs.Health, 0, 2000, 0),
			Mana = clampInt(rs.Mana, 0, 1000, 0),
			Speed = clampInt(rs.Speed, 0, 20, 0),
		}
		item.Bonus = item.Stats.Damage
	else
		item.Count = clampInt(raw.Count, 1, 999, 1)
	end
	return item
end

local function snapshot(player, state)
	local items, pets, parts = {}, {}, {}
	for _, item in ipairs(state.Items) do
		local clean = sanitizeItem(item)
		if clean and #items < 300 then table.insert(items, clean) end
	end
	for _, pet in ipairs(state.Pets) do
		if #pets < 200 then
			table.insert(pets, { Name = pet.Name, Rarity = pet.Rarity,
				Tier = pet.Tier, Color = pet.Color, BonusKind = pet.BonusKind,
				Bonus = pet.Bonus, Equipped = pet.Equipped })
		end
	end
	for _, part in ipairs(state.Parts) do
		if #parts < 300 then
			table.insert(parts, { Slot = part.Slot, Name = part.Name,
				Rarity = part.Rarity, Tier = part.Tier, Power = part.Power,
				Equipped = state.EquippedParts[part.Slot] == part })
		end
	end
	return {
		Version = 2, SavedAt = os.time(),
		Level = clampInt(player:GetAttribute("Level"), 1, 500, 1),
		XP = clampInt(player:GetAttribute("XP"), 0, 1000000, 0),
		Gold = clampInt(player:GetAttribute("Gold"), 0, 999999999, 0),
		HeroId = state.HeroId, Items = items, Pets = pets, Parts = parts,
		Eggs = state.Eggs, Skills = state.Skills,
		Training = clampInt(state.Training, 0, 10000, 0),
		WorldUnlocked = clampInt(state.WorldUnlocked, 1, #Data.Islands, 1),
		Rebirths = clampInt(state.Rebirths, 0, 1000, 0),
	}
end

local function applySave(player, state, raw)
	local level = clampInt(raw.Level, 1, 500, 1)
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", clampInt(raw.XP, 0, 1000000, 0))
	player:SetAttribute("Gold", clampInt(raw.Gold, 0, 999999999, 100))
	local hero = Data.HeroById[raw.HeroId]
	state.HeroId = (hero and hero.UnlockLevel <= level) and hero.Id or "francisco"
	if type(raw.Items) == "table" then
		local items = {}
		for _, rawItem in ipairs(raw.Items) do
			local item = sanitizeItem(rawItem)
			if item and #items < 300 then table.insert(items, item) end
		end
		if #items > 0 then state.Items = items end
	end
	state.Pets = {}
	if type(raw.Pets) == "table" then
		local equipped = 0
		for _, rawPet in ipairs(raw.Pets) do
			if type(rawPet) == "table" and type(rawPet.Name) == "string" and #state.Pets < 200 then
				local rarity = Data.RarityByName[rawPet.Rarity] or Data.Rarities[1]
				local pet = { Name = string.sub(rawPet.Name, 1, 40),
					Rarity = rarity.Name, Tier = rarity.Tier,
					Color = type(rawPet.Color) == "table" and rawPet.Color or { 200, 200, 200 },
					BonusKind = type(rawPet.BonusKind) == "string" and rawPet.BonusKind or "Damage",
					Bonus = type(rawPet.Bonus) == "number" and rawPet.Bonus or 0,
					Equipped = false }
				if rawPet.Equipped and equipped < 3 then
					pet.Equipped = true
					equipped = equipped + 1
				end
				table.insert(state.Pets, pet)
			end
		end
	end
	state.Parts, state.EquippedParts = {}, {}
	if type(raw.Parts) == "table" then
		for _, rawPart in ipairs(raw.Parts) do
			if type(rawPart) == "table" and type(rawPart.Slot) == "string" and #state.Parts < 300 then
				local rarity = Data.RarityByName[rawPart.Rarity] or Data.Rarities[1]
				local part = { Slot = rawPart.Slot,
					Name = type(rawPart.Name) == "string" and rawPart.Name or "Peca",
					Rarity = rarity.Name, Tier = rarity.Tier,
					Power = clampInt(rawPart.Power, 0, 500, rarity.Tier) }
				table.insert(state.Parts, part)
				if rawPart.Equipped then
					state.EquippedParts[part.Slot] = part
				end
			end
		end
	end
	if type(raw.Eggs) == "table" then
		for i = 1, #Data.Eggs do
			state.Eggs[i] = clampInt(raw.Eggs[i], 0, 999, 0)
		end
	end
	state.Skills = {}
	if type(raw.Skills) == "table" then
		for _, node in ipairs(Data.SkillNodes) do
			state.Skills[node.Id] = clampInt(raw.Skills[node.Id], 0, node.MaxRank, 0)
		end
	end
	state.Training = clampInt(raw.Training, 0, 10000, 0)
	state.WorldUnlocked = clampInt(raw.WorldUnlocked, 1, #Data.Islands, 1)
	state.Rebirths = clampInt(raw.Rebirths, 0, 1000, 0)
	player:SetAttribute("Forca", state.Training)
	player:SetAttribute("Mundo", state.WorldUnlocked)
	player:SetAttribute("Renascer", state.Rebirths)
	syncLeaderstats(player)
	recalcStats(player)
	if player.Character then applyHero(player) end
	rebuildPets(player)
	InventoryRemote:FireClient(player, state.Items)
	v6Sync(player)
end

local function savePlayer(player, reason)
	local state = playerState[player]
	if not state or not state.SaveOk or not saveStore then return false end
	if state.Saving then
		state.SaveQueued = true
		return false
	end
	state.Saving = true
	local success = false
	repeat
		state.SaveQueued = false
		local data = snapshot(player, state)
		success = false
		for attempt = 1, 3 do
			local ok, err = pcall(function()
				saveStore:UpdateAsync(SAVE_KEY_PREFIX .. player.UserId, function(old)
					if type(old) == "table" and type(old.SavedAt) == "number"
						and old.SavedAt > data.SavedAt then
						return old
					end
					return data
				end)
			end)
			if ok then success = true break end
			warn("[Eudora][Save] Falha ao salvar " .. player.Name .. ": " .. tostring(err))
			if attempt < 3 then task.wait(attempt * 2) end
		end
	until not state.SaveQueued
	state.Saving = false
	if success then
		print("[Eudora][Save] Progresso de " .. player.Name .. " salvo (" .. reason .. ").")
	end
	return success
end

v6SavePlayer = savePlayer -- v6.7: desbloqueio de mundo salva na hora

local function loadPlayer(player, state)
	if not saveStore then
		state.SaveLoaded, state.SaveOk = true, false
		return
	end
	local data, loaded = nil, false
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return saveStore:GetAsync(SAVE_KEY_PREFIX .. player.UserId)
		end)
		if ok then data, loaded = result, true break end
		if playerState[player] ~= state then return end
		if attempt < 3 then task.wait(attempt) end
	end
	if playerState[player] ~= state then return end
	state.SaveLoaded = true
	if not loaded then
		state.SaveOk = false
		warn("[Eudora][Save] Nao carreguei " .. player.Name
			.. "; esta sessao NAO vai salvar, pra nao apagar o save guardado.")
		if RunService:IsStudio() then
			warn("[Eudora][Save] Studio: publique o jogo e ligue Home > Game Settings"
				.. " > Security > 'Enable Studio Access to API Services'.")
		end
		task.delay(3, function()
			if player.Parent then
				toast(player, "Aviso: salvamento indisponivel nesta sessao.")
			end
		end)
		return
	end
	state.SaveOk = true
	if type(data) == "table" then
		applySave(player, state, data)
		task.delay(2, function()
			if player.Parent then
				toast(player, "Progresso carregado! Nivel "
					.. player:GetAttribute("Level") .. ", Mundo "
					.. state.WorldUnlocked .. ", Renascer x" .. state.Rebirths)
			end
		end)
	else
		v6Sync(player)
	end
end

Players.PlayerAdded:Connect(function(player)
	local state = playerState[player]
	if state then
		task.spawn(loadPlayer, player, state)
	end
	player.CharacterAdded:Connect(function()
		task.delay(1, function()
			if player.Parent then
				rebuildPets(player)
				v6Sync(player)
			end
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	savePlayer(player, "saiu")
	clearPetModels(player)
	petModels[player] = nil
	playerState[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(150)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(savePlayer, player, "autosave")
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayer(player, "fechamento")
	end
end)


----------------------------------------------------------------------
-- ADM (tecla F8 no cliente; F9 e o console do Roblox): SO o dono do
-- jogo (UserId == CreatorId) ou teste no Studio. O servidor confere
-- em TODA acao; jogador normal nao consegue usar.
----------------------------------------------------------------------
local function isAdmin(player)
	return player.UserId == game.CreatorId
		or game:GetService("RunService"):IsStudio()
end

AdminRemote.OnServerEvent:Connect(function(player, action, arg)
	if not isAdmin(player) then
		toast(player, "ADM: so o dono do jogo pode usar.")
		return
	end
	local state = playerState[player]
	if not state or type(action) ~= "string" then return end
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart")

	if action == "unlockAll" then
		state.TestHeroes = true
		player:SetAttribute("TestHeroes", true)
		state.WorldUnlocked = #Data.Islands
		player:SetAttribute("Mundo", state.WorldUnlocked)
		v6Sync(player)
		toast(player, "ADM: todos os herois e mundos liberados!")
	elseif action == "level10" then
		for _ = 1, 10 do
			gainXP(player, Data.XPForLevel(player:GetAttribute("Level") or 1))
		end
		toast(player, "ADM: +10 niveis (agora nivel "
			.. (player:GetAttribute("Level") or 1) .. ")")
	elseif action == "gold" then
		gainGold(player, 100000)
		toast(player, "ADM: +100.000 de ouro!")
	elseif action == "xpfull" then
		gainXP(player, Data.XPForLevel(player:GetAttribute("Level") or 1))
		toast(player, "ADM: XP cheio, subiu de nivel!")
	elseif action == "eggpet" then
		state.Eggs[3] = (state.Eggs[3] or 0) + 1
		local rarity = rollFromWeights(Data.Eggs[3].Weights)
		local petType = Data.PetTypes[math.random(1, #Data.PetTypes)]
		local pet = {
			Name = petType.Name, Rarity = rarity.Name, Tier = rarity.Tier,
			Color = petType.Color, BonusKind = petType.BonusKind,
			Bonus = math.floor(petType.BonusPerTier * rarity.Tier * 10 + 0.5) / 10,
			Equipped = false,
		}
		local equippedCount = 0
		for _, pp in ipairs(state.Pets) do
			if pp.Equipped then equippedCount = equippedCount + 1 end
		end
		pet.Equipped = equippedCount < 3
		table.insert(state.Pets, pet)
		rebuildPets(player)
		recalcStats(player)
		v6Sync(player)
		toast(player, "ADM: +1 Ovo Ancestral e pet " .. pet.Name
			.. " " .. pet.Rarity .. "!")
	elseif action == "god" then
		state.God = not state.God
		player:SetAttribute("God", state.God)
		toast(player, state.God and "ADM: INVENCIVEL ligado!"
			or "ADM: invencivel desligado.")
	elseif action == "teleport" and type(arg) == "number" and root then
		state.PortalDebounce = os.clock() + 3
		if arg == 0 then
			root.CFrame = CFrame.new(FOUNTAIN)
			toast(player, "ADM: Vila do Paulo")
		elseif Data.Islands[arg] then
			local island = Data.Islands[arg]
			root.CFrame = CFrame.new(island.Center[1], 8, 46)
			toast(player, "ADM: Mundo " .. arg .. " " .. island.Name)
		end
	elseif action == "killNear" and root then
		local killed = 0
		for model, info in pairs(monsters) do
			if info.Root and info.Root.Parent
				and (info.Root.Position - root.Position).Magnitude <= 70
				and info.Humanoid.Health > 0 then
				damageMonster(model, info.Humanoid.MaxHealth * 10, player)
				killed = killed + 1
			end
		end
		toast(player, "ADM: " .. killed .. " monstros proximos derrotados!")
	elseif action == "spin" then
		if os.clock() < (state.SpinCooldownUntil or 0) then
			toast(player, "ADM: roleta girando, espera parar.")
			return
		end
		state.SpinCooldownUntil = os.clock() + 3.4
		local part = rollPart()
		table.insert(state.Parts, part)
		V6ResultRemote:FireClient(player, "part", part, "spin")
		v6Sync(player)
		toast(player, "ADM: giro gratis: " .. part.Name .. " "
			.. part.Rarity .. " (+" .. part.Power .. " dano)")
	end
end)
