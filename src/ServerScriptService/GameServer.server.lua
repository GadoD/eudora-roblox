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

local FOUNTAIN = Vector3.new(0, 4, 16)
local VILLAGE_FIELD = Vector3.new(0, 4, -95)

local playerState = {} -- [player] = { HeroId, Cooldowns={}, Items={}, BonusDamage=0, PortalDebounce=0 }
local monsters = {}    -- [model] = { Humanoid, Root, Damage, XP, Gold, IslandId, Kind, LastHitBy, Home }
local recalcStats -- definido abaixo (stats dos equipamentos)
local islandState = {} -- [islandId] = { Kills=0, Phase="monsters"|"miniboss"|"boss"|"done" }

for _, island in ipairs(Data.Islands) do
	islandState[island.Id] = { Kills = 0, Phase = "monsters" }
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
	label.Text = tostring(math.floor(amount + 0.5))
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
	}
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
	if player:GetAttribute("Level") < hero.UnlockLevel then
		toast(player, hero.Name .. " desbloqueia no nivel " .. hero.UnlockLevel)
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
	local crit = math.random() < 0.15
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
	return (hero.Damage + playerState[player].BonusDamage) * mult * levelBonus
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
	state.Cooldowns[power.Key] = now + power.Cooldown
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
						if hum then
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
	local center = Vector3.new(island.Center[1], island.Center[2], island.Center[3])
	local offset = Vector3.new(math.random(-35, 35), 4, math.random(-35, 35))
	if kind == "miniboss" then
		makeMonster(island.MiniBossName, center + Vector3.new(0, 5, -20), colorOf(island.MonsterColor),
			island.BaseHP * 6, island.BaseDamage * 1.8, island.XP * 5, island.Gold * 5, 1.7, island.Id, "miniboss")
	elseif kind == "boss" then
		makeMonster(island.BossName, center + Vector3.new(0, 6, -25), colorOf(island.MonsterColor),
			island.BaseHP * 16, island.BaseDamage * 2.6, island.XP * 14, island.Gold * 14, 2.4, island.Id, "boss")
	else
		makeMonster(island.MonsterName, center + offset, colorOf(island.MonsterColor),
			island.BaseHP, island.BaseDamage, island.XP, island.Gold, 1, island.Id, "monster")
	end
end

onIslandKill = function(islandId, kind, killer)
	local island = islandById(islandId)
	local state = islandState[islandId]
	if not island or not state then
		return
	end
	if kind == "monster" and state.Phase == "monsters" then
		state.Kills = state.Kills + 1
		if state.Kills >= KILLS_FOR_MINIBOSS then
			state.Phase = "miniboss"
			spawnIslandMonster(island, "miniboss")
			if killer then
				toast(killer, "Mini-chefe apareceu: " .. island.MiniBossName .. "!")
			end
		else
			spawnIslandMonster(island, "monster")
		end
	elseif kind == "miniboss" then
		state.Phase = "boss"
		spawnIslandMonster(island, "boss")
		if killer then
			toast(killer, "CHEFÃO: " .. island.BossName .. "!")
		end
	elseif kind == "boss" then
		state.Phase = "monsters"
		state.Kills = 0
		if killer then
			toast(killer, "Ilha limpa! As ondas recomecam...")
		end
		for _ = 1, 5 do
			spawnIslandMonster(island, "monster")
		end
	end
end

-- monstros iniciais: campo da vila + cada ilha
local function spawnVillageMonster()
	local offset = Vector3.new(math.random(-45, 45), 4, math.random(-25, 25))
	makeMonster("Goblin da Vila", VILLAGE_FIELD + offset, Color3.fromRGB(95, 160, 80),
		55, 6, 26, 16, 1, nil, "monster")
end

for _ = 1, 6 do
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
		task.wait(12)
		local count = 0
		for _, info in pairs(monsters) do
			if not info.IslandId then
				count = count + 1
			end
		end
		if count < 6 then
			spawnVillageMonster()
		end
	end
end)

----------------------------------------------------------------------
-- Portais (Parts nomeadas no mapa: PortalGelo, PortalVulcao, PortalSombria, PortalVoltar)
----------------------------------------------------------------------
local PORTALS = {
	PortalGelo = { Dest = Vector3.new(600, 8, 38), Label = "Ilha do Gelo - mate 8 monstros p/ chamar o mini-chefe" },
	PortalVulcao = { Dest = Vector3.new(1200, 8, 38), Label = "Ilha do Vulcao - mate 8 monstros p/ chamar o mini-chefe" },
	PortalSombria = { Dest = Vector3.new(1800, 8, 38), Label = "Ilha Sombria - mate 8 monstros p/ chamar o mini-chefe" },
	PortalVoltar = { Dest = FOUNTAIN, Label = "Vila do Paulo" },
}

local function hookPortals()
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
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root then
			root.CFrame = CFrame.new(FOUNTAIN)
		end
		task.wait(0.2)
		applyHero(player)
		InventoryRemote:FireClient(player, playerState[player].Items)
		task.delay(1, function()
			toast(player, "Missao: derrote os goblins no campo ao norte da praca!")
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
end)

print("[Eudora] Servidor v4: animacoes, particulas, loja de caixas (tecla B), ondas e portais ativos.")
