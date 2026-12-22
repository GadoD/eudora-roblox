-- HudClient.client.lua (LocalScript em StarterPlayerScripts)
-- HUD opaca e simples: barras HP/mana/XP, nivel, ouro, poderes com
-- recarga, escolha de heroi (tecla C) e inventario (tecla I).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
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
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "EudoraHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local DARK = Color3.fromRGB(28, 26, 38)
local PANEL = Color3.fromRGB(40, 38, 56)
local WHITE = Color3.fromRGB(255, 255, 255)

local function frame(parent, name, pos, size, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color or PANEL
	f.BorderSizePixel = 0
	f.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = f
	return f
end

local function label(parent, text, pos, size, textSize, color)
	local l = Instance.new("TextLabel")
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or WHITE
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize or 16
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function bar(parent, y, color, text)
	local back = frame(parent, "BarBack", UDim2.new(0, 14, 0, y), UDim2.new(0, 280, 0, 20), DARK)
	local fill = frame(back, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color)
	local l = label(back, text, UDim2.new(0, 8, 0, 0), UDim2.new(1, -8, 1, 0), 14)
	return fill, l
end

-- painel principal (canto inferior esquerdo)
local main = frame(gui, "Main", UDim2.new(0, 16, 1, -196), UDim2.new(0, 308, 0, 180))
local heroLabel = label(main, "Francisco - Paladino", UDim2.new(0, 14, 0, 8), UDim2.new(1, -20, 0, 24), 19)
local levelLabel = label(main, "Nivel 1   Ouro 100", UDim2.new(0, 14, 0, 34), UDim2.new(1, -20, 0, 20), 15,
	Color3.fromRGB(255, 215, 110))
local hpFill, hpLabel = bar(main, 60, Color3.fromRGB(215, 60, 60), "HP")
local manaFill, manaLabel = bar(main, 88, Color3.fromRGB(70, 130, 255), "Mana")
local xpFill, xpLabel = bar(main, 116, Color3.fromRGB(150, 90, 255), "XP")
label(main, "C herois | I itens | B loja | T arvore | P pets | K forja", UDim2.new(0, 14, 0, 146), UDim2.new(1, -20, 0, 18), 13,
	Color3.fromRGB(190, 190, 205))

-- barra de poderes (centro inferior)
local powerBar = frame(gui, "Powers", UDim2.new(0.5, -265, 1, -86), UDim2.new(0, 530, 0, 70))
local powerSlots = {}
for i = 1, 5 do
	local slot = frame(powerBar, "Slot" .. i, UDim2.new(0, 8 + (i - 1) * 104, 0, 8), UDim2.new(0, 96, 0, 54), DARK)
	local keyLabel = label(slot, "Q", UDim2.new(0, 6, 0, 2), UDim2.new(0, 30, 0, 20), 16,
		Color3.fromRGB(255, 215, 110))
	local nameLabel = label(slot, "Poder", UDim2.new(0, 6, 0, 24), UDim2.new(1, -10, 0, 28), 12)
	nameLabel.TextWrapped = true
	local cdLabel = label(slot, "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), 22,
		Color3.fromRGB(255, 120, 120))
	cdLabel.TextXAlignment = Enum.TextXAlignment.Center
	powerSlots[i] = { Slot = slot, Key = keyLabel, Name = nameLabel, Cooldown = cdLabel, ReadyAt = 0 }
end

-- aviso (toast) no topo
local toastLabel = label(gui, "", UDim2.new(0.5, -300, 0, 26), UDim2.new(0, 600, 0, 34), 20,
	Color3.fromRGB(255, 230, 150))
toastLabel.TextXAlignment = Enum.TextXAlignment.Center
toastLabel.TextStrokeTransparency = 0.4
local questLabel = label(gui, "Missao: derrote os goblins no campo ao norte da praca",
	UDim2.new(0.5, -300, 0, 62), UDim2.new(0, 600, 0, 24), 15, Color3.fromRGB(210, 225, 255))
questLabel.TextXAlignment = Enum.TextXAlignment.Center
questLabel.TextStrokeTransparency = 0.4
local toastUntil = 0
ToastRemote.OnClientEvent:Connect(function(text)
	toastLabel.Text = text
	toastUntil = os.clock() + 3.5
end)

-- painel de herois (tecla C)
local heroPanel = frame(gui, "HeroPanel", UDim2.new(0.5, -320, 0.5, -230), UDim2.new(0, 640, 0, 460))
heroPanel.Visible = false
label(heroPanel, "Escolha seu heroi (C fecha)", UDim2.new(0, 20, 0, 14), UDim2.new(1, -40, 0, 30), 22)
local function closeButton(panel)
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, -46, 0, 10)
	btn.Size = UDim2.new(0, 36, 0, 36)
	btn.BackgroundColor3 = Color3.fromRGB(180, 50, 55)
	btn.BorderSizePixel = 0
	btn.Text = "X"
	btn.TextColor3 = WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
	return btn
end
closeButton(heroPanel)
local heroButtons = {}
for i, hero in ipairs(Data.Heroes) do
	local col = (i - 1) % 3
	local row = math.floor((i - 1) / 3)
	local btn = Instance.new("TextButton")
	btn.Name = hero.Id
	btn.Position = UDim2.new(0, 20 + col * 205, 0, 60 + row * 185)
	btn.Size = UDim2.new(0, 190, 0, 170)
	btn.BackgroundColor3 = Color3.fromRGB(hero.Primary[1], hero.Primary[2], hero.Primary[3])
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = heroPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local nameL = label(btn, hero.Name, UDim2.new(0, 10, 0, 10), UDim2.new(1, -20, 0, 28), 20)
	local classL = label(btn, hero.Class, UDim2.new(0, 10, 0, 40), UDim2.new(1, -20, 0, 22), 15)
	local statsL = label(btn, "HP " .. hero.MaxHealth .. "  Mana " .. hero.MaxMana .. "\nDano " .. hero.Damage,
		UDim2.new(0, 10, 0, 70), UDim2.new(1, -20, 0, 44), 14)
	local lockL = label(btn, "", UDim2.new(0, 10, 0, 126), UDim2.new(1, -20, 0, 30), 16,
		Color3.fromRGB(255, 120, 120))
	heroButtons[hero.Id] = { Button = btn, Lock = lockL, Hero = hero }
	btn.MouseButton1Click:Connect(function()
		ChooseHeroRemote:FireServer(hero.Id)
		heroPanel.Visible = false
	end)
end

-- inventario (tecla I ou Tab): grade de itens, clique usa/equipa
local invPanel = frame(gui, "Inventory", UDim2.new(1, -396, 0.5, -250), UDim2.new(0, 380, 0, 500))
invPanel.Visible = false
label(invPanel, "Inventario (I fecha)", UDim2.new(0, 16, 0, 12), UDim2.new(1, -70, 0, 28), 20)
closeButton(invPanel)
local invBonus = label(invPanel, "Bonus dos equipamentos", UDim2.new(0, 16, 0, 44), UDim2.new(1, -32, 0, 22), 15,
	Color3.fromRGB(255, 215, 110))
label(invPanel, "Clique num item pra usar a pocao ou equipar/desequipar.",
	UDim2.new(0, 16, 0, 68), UDim2.new(1, -32, 0, 20), 13, Color3.fromRGB(190, 190, 205))
local invGrid = Instance.new("ScrollingFrame")
invGrid.Name = "Grid"
invGrid.Position = UDim2.new(0, 12, 0, 94)
invGrid.Size = UDim2.new(1, -24, 1, -106)
invGrid.BackgroundTransparency = 1
invGrid.BorderSizePixel = 0
invGrid.ScrollBarThickness = 6
invGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
invGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
invGrid.Parent = invPanel
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 168, 0, 74)
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = invGrid

local function renderInventory(items)
	for _, child in ipairs(invGrid:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if #items == 0 then
		local empty = Instance.new("TextButton")
		empty.Size = UDim2.new(0, 168, 0, 74)
		empty.BackgroundColor3 = DARK
		empty.BorderSizePixel = 0
		empty.Text = "Nenhum item ainda. Mate monstros e pegue os orbes coloridos!"
		empty.TextColor3 = WHITE
		empty.Font = Enum.Font.GothamBold
		empty.TextSize = 13
		empty.TextWrapped = true
		empty.Parent = invGrid
		return
	end
	for i, item in ipairs(items) do
		local btn = Instance.new("TextButton")
		btn.Name = "Item" .. i
		btn.LayoutOrder = i
		btn.BackgroundColor3 = DARK
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = true
		btn.Parent = invGrid
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn
		local rarityColor = item.Color and Color3.fromRGB(item.Color[1], item.Color[2], item.Color[3])
			or Color3.fromRGB(200, 200, 200)
		local stripe = frame(btn, "Stripe", UDim2.new(0, 0, 0, 0), UDim2.new(0, 8, 1, 0), rarityColor)
		stripe.ZIndex = 2
		local title = item.Name
		if item.Count and item.Count > 1 then
			title = title .. " x" .. item.Count
		end
		label(btn, title, UDim2.new(0, 14, 0, 6), UDim2.new(1, -20, 0, 34), 14).TextWrapped = true
		local detail
		if item.Kind == "potion" then
			detail = "Clique: cura 50% do HP"
		elseif item.Kind == "mana" then
			detail = "Clique: enche a mana"
		else
			local st = item.Stats or {}
			local parts = {}
			if (st.Damage or item.Bonus or 0) > 0 then table.insert(parts, "+" .. (st.Damage or item.Bonus) .. " dano") end
			if (st.Defense or 0) > 0 then table.insert(parts, "+" .. st.Defense .. " defesa") end
			if (st.Health or 0) > 0 then table.insert(parts, "+" .. st.Health .. " HP") end
			if (st.Mana or 0) > 0 then table.insert(parts, "+" .. st.Mana .. " mana") end
			if (st.Speed or 0) > 0 then table.insert(parts, "+" .. st.Speed .. " veloc.") end
			detail = (item.Rarity or "") .. " " .. (item.Slot or "") .. ": " .. table.concat(parts, " ")
				.. (item.Equipped and "  [EQUIPADO]" or "  [clique equipa]")
		end
		label(btn, detail, UDim2.new(0, 14, 0, 42), UDim2.new(1, -20, 0, 26), 12, rarityColor).TextWrapped = true
		local index = i
		btn.MouseButton1Click:Connect(function()
			UseItemRemote:FireServer(index)
		end)
	end
end

InventoryRemote.OnClientEvent:Connect(renderInventory)


-- loja (tecla B): caixas de equipamento por raridade + pocoes
local shopPanel = frame(gui, "Shop", UDim2.new(0.5, -330, 0.5, -265), UDim2.new(0, 660, 0, 530))
shopPanel.Visible = false
label(shopPanel, "Loja de Caixas (B fecha)", UDim2.new(0, 20, 0, 12), UDim2.new(1, -70, 0, 30), 23)
local shopGold = label(shopPanel, "Seu ouro: 0", UDim2.new(0, 20, 0, 44), UDim2.new(1, -40, 0, 22), 16,
	Color3.fromRGB(255, 215, 110))
label(shopPanel, "Ouro vem dos monstros. Caixa melhor = equipamento mais raro (pode vir acima!).",
	UDim2.new(0, 20, 0, 68), UDim2.new(1, -40, 0, 20), 13, Color3.fromRGB(190, 190, 205))
closeButton(shopPanel)

local function rarityColorOf(tier)
	local rarity = Data.Rarities[tier]
	return Color3.fromRGB(rarity.Color[1], rarity.Color[2], rarity.Color[3])
end

local crateButtons = {}
for i, crate in ipairs(Data.Crates) do
	local col = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	local btn = Instance.new("TextButton")
	btn.Name = "Crate" .. i
	btn.Position = UDim2.new(0, 20 + col * 158, 0, 98 + row * 138)
	btn.Size = UDim2.new(0, 146, 0, 126)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = shopPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local color = rarityColorOf(crate.Tier)
	frame(btn, "Topo", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 14), color)
	label(btn, "CAIXA", UDim2.new(0, 8, 0, 22), UDim2.new(1, -16, 0, 20), 14,
		Color3.fromRGB(190, 190, 205)).TextXAlignment = Enum.TextXAlignment.Center
	label(btn, Data.Rarities[crate.Tier].Name, UDim2.new(0, 8, 0, 42), UDim2.new(1, -16, 0, 28), 20, color)
		.TextXAlignment = Enum.TextXAlignment.Center
	local priceLabel = label(btn, crate.Price .. " ouro", UDim2.new(0, 8, 0, 76),
		UDim2.new(1, -16, 0, 24), 17, Color3.fromRGB(255, 215, 110))
	priceLabel.TextXAlignment = Enum.TextXAlignment.Center
	label(btn, "clique pra abrir", UDim2.new(0, 8, 0, 100), UDim2.new(1, -16, 0, 18), 12,
		Color3.fromRGB(170, 170, 190)).TextXAlignment = Enum.TextXAlignment.Center
	crateButtons[i] = { Button = btn, Price = priceLabel, Crate = crate }
	local index = i
	btn.MouseButton1Click:Connect(function()
		BuyCrateRemote:FireServer("crate", index)
	end)
end

-- pocoes na loja
for i, potion in ipairs({
	{ Action = "potion", Name = "Pocao de Vida", Price = 60, Color = Color3.fromRGB(80, 220, 110) },
	{ Action = "mana", Name = "Pocao de Mana", Price = 60, Color = Color3.fromRGB(70, 140, 255) },
}) do
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(0, 20 + (i - 1) * 316, 0, 382)
	btn.Size = UDim2.new(0, 304, 0, 56)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = potion.Name .. "  -  " .. potion.Price .. " ouro"
	btn.TextColor3 = potion.Color
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.AutoButtonColor = true
	btn.Parent = shopPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local action = potion.Action
	btn.MouseButton1Click:Connect(function()
		BuyCrateRemote:FireServer(action)
	end)
end
label(shopPanel, "Raridades: Comum > Incomum > Raro > Epico > Mitico > Lendario > Galactico > Ancestral",
	UDim2.new(0, 20, 0, 452), UDim2.new(1, -40, 0, 22), 13, Color3.fromRGB(200, 200, 220))
label(shopPanel, "O equipamento vai pro inventario (tecla I). Clique nele pra equipar.",
	UDim2.new(0, 20, 0, 478), UDim2.new(1, -40, 0, 22), 13, Color3.fromRGB(190, 190, 205))

-- revelacao da caixa: painel grande na cor da raridade + explosao de UI
local revealPanel = frame(gui, "CrateReveal", UDim2.new(0.5, -230, 0.5, -180), UDim2.new(0, 460, 0, 360))
revealPanel.Visible = false
revealPanel.ZIndex = 10
local revealStripe = frame(revealPanel, "Stripe", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 18),
	Color3.fromRGB(255, 255, 255))
revealStripe.ZIndex = 11
local revealCrate = label(revealPanel, "Caixa", UDim2.new(0, 20, 0, 34), UDim2.new(1, -40, 0, 26), 17,
	Color3.fromRGB(200, 200, 220))
revealCrate.TextXAlignment = Enum.TextXAlignment.Center
local revealRarity = label(revealPanel, "LENDARIO!", UDim2.new(0, 20, 0, 66), UDim2.new(1, -40, 0, 48), 40)
revealRarity.TextXAlignment = Enum.TextXAlignment.Center
local revealName = label(revealPanel, "Item", UDim2.new(0, 20, 0, 124), UDim2.new(1, -40, 0, 36), 26)
revealName.TextXAlignment = Enum.TextXAlignment.Center
revealName.TextWrapped = true
local revealStats = label(revealPanel, "", UDim2.new(0, 30, 0, 172), UDim2.new(1, -60, 0, 70), 18,
	Color3.fromRGB(230, 230, 245))
revealStats.TextXAlignment = Enum.TextXAlignment.Center
revealStats.TextWrapped = true
local revealClose = Instance.new("TextButton")
revealClose.Position = UDim2.new(0.5, -110, 1, -74)
revealClose.Size = UDim2.new(0, 220, 0, 52)
revealClose.BackgroundColor3 = Color3.fromRGB(70, 160, 90)
revealClose.BorderSizePixel = 0
revealClose.Text = "Pegar! (I equipa)"
revealClose.TextColor3 = WHITE
revealClose.Font = Enum.Font.GothamBold
revealClose.TextSize = 19
revealClose.ZIndex = 11
revealClose.Parent = revealPanel
local revealCorner = Instance.new("UICorner")
revealCorner.CornerRadius = UDim.new(0, 10)
revealCorner.Parent = revealClose
revealClose.MouseButton1Click:Connect(function()
	revealPanel.Visible = false
	invPanel.Visible = true
end)

local function uiBurst(color, count)
	for _ = 1, count do
		local dot = frame(gui, "Burst", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 12, 0, 12), color)
		dot.ZIndex = 9
		local angle = math.random() * math.pi * 2
		local dist = math.random(140, 340)
		local target = UDim2.new(0.5, math.cos(angle) * dist, 0.5, math.sin(angle) * dist)
		local tween = TweenService:Create(dot,
			TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = target, Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1 })
		tween:Play()
		tween.Completed:Connect(function()
			dot:Destroy()
		end)
	end
end

CrateResultRemote.OnClientEvent:Connect(function(crateName, item)
	local rarity = Data.RarityByName[item.Rarity] or Data.Rarities[1]
	local color = Color3.fromRGB(rarity.Color[1], rarity.Color[2], rarity.Color[3])
	revealStripe.BackgroundColor3 = color
	revealCrate.Text = "Voce abriu: " .. crateName
	revealRarity.Text = string.upper(item.Rarity) .. "!"
	revealRarity.TextColor3 = color
	revealName.Text = item.Name
	local st = item.Stats or {}
	local lines = {}
	if (st.Damage or 0) > 0 then table.insert(lines, "+" .. st.Damage .. " dano") end
	if (st.Defense or 0) > 0 then table.insert(lines, "+" .. st.Defense .. " defesa") end
	if (st.Health or 0) > 0 then table.insert(lines, "+" .. st.Health .. " HP") end
	if (st.Mana or 0) > 0 then table.insert(lines, "+" .. st.Mana .. " mana") end
	if (st.Speed or 0) > 0 then table.insert(lines, "+" .. st.Speed .. " velocidade") end
	revealStats.Text = (item.Slot or "Equipamento") .. "\n" .. table.concat(lines, "   ")
	revealPanel.Visible = true
	uiBurst(color, 18 + rarity.Tier * 8)
end)

-- botoes na tela (ajuda no celular)
local function screenButton(text, x)
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, x, 0, 16)
	btn.Size = UDim2.new(0, 110, 0, 44)
	btn.BackgroundColor3 = PANEL
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 16
	btn.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	return btn
end
screenButton("Herois (C)", -126).MouseButton1Click:Connect(function()
	heroPanel.Visible = not heroPanel.Visible
end)
screenButton("Itens (I)", -246).MouseButton1Click:Connect(function()
	invPanel.Visible = not invPanel.Visible
end)
screenButton("Loja (B)", -366).MouseButton1Click:Connect(function()
	shopPanel.Visible = not shopPanel.Visible
end)

-- entrada: ataque e poderes
local KEY_TO_POWER = {
	[Enum.KeyCode.Q] = 1, [Enum.KeyCode.E] = 2, [Enum.KeyCode.R] = 3,
	[Enum.KeyCode.F] = 4, [Enum.KeyCode.G] = 5,
}

local function currentHero()
	return Data.HeroById[player:GetAttribute("HeroId") or "francisco"]
end

local function tryPower(index)
	local hero = currentHero()
	local power = hero and hero.Powers[index]
	if not power then
		return
	end
	local slot = powerSlots[index]
	if os.clock() < slot.ReadyAt then
		return
	end
	slot.ReadyAt = os.clock() + power.Cooldown
	if index == 1 then
		AttackRemote:FireServer()
	else
		PowerRemote:FireServer(index)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		heroPanel.Visible = not heroPanel.Visible
		return
	elseif input.KeyCode == Enum.KeyCode.I or input.KeyCode == Enum.KeyCode.Tab then
		invPanel.Visible = not invPanel.Visible
		return
	elseif input.KeyCode == Enum.KeyCode.B then
		shopPanel.Visible = not shopPanel.Visible
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		tryPower(1)
		return
	end
	if KEY_TO_POWER[input.KeyCode] then
		tryPower(KEY_TO_POWER[input.KeyCode])
	end
end)

-- atualizacao da HUD
RunService.RenderStepped:Connect(function()
	local hero = currentHero()
	local level = player:GetAttribute("Level") or 1
	local xp = player:GetAttribute("XP") or 0
	local gold = player:GetAttribute("Gold") or 0
	local mana = player:GetAttribute("Mana") or 0
	local maxMana = player:GetAttribute("MaxMana") or 1
	if hero then
		heroLabel.Text = hero.Name .. " - " .. hero.Class
		for i, power in ipairs(hero.Powers) do
			local slot = powerSlots[i]
			slot.Key.Text = power.Key
			slot.Name.Text = power.Name
			local left = slot.ReadyAt - os.clock()
			slot.Cooldown.Text = left > 0.05 and string.format("%.1f", left) or ""
			slot.Slot.BackgroundColor3 = mana >= power.Mana and DARK or Color3.fromRGB(70, 35, 45)
		end
	end
	levelLabel.Text = "Nivel " .. level .. "    Ouro " .. gold
	manaFill.Size = UDim2.new(math.clamp(mana / maxMana, 0, 1), 0, 1, 0)
	manaLabel.Text = "Mana " .. math.floor(mana) .. "/" .. maxMana
	local xpNeed = Data.XPForLevel(level)
	xpFill.Size = UDim2.new(math.clamp(xp / xpNeed, 0, 1), 0, 1, 0)
	xpLabel.Text = "XP " .. xp .. "/" .. xpNeed
	invBonus.Text = "Bonus: +" .. (player:GetAttribute("BonusDamage") or 0) .. " dano  +"
		.. (player:GetAttribute("BonusDefense") or 0) .. " defesa  +"
		.. (player:GetAttribute("BonusHealth") or 0) .. " HP  +"
		.. (player:GetAttribute("BonusMana") or 0) .. " mana  +"
		.. (player:GetAttribute("BonusSpeed") or 0) .. " veloc."
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hpFill.Size = UDim2.new(math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1), 0, 1, 0)
		hpLabel.Text = "HP " .. math.ceil(humanoid.Health) .. "/" .. humanoid.MaxHealth
	end
	for _, entry in pairs(heroButtons) do
		local locked = level < entry.Hero.UnlockLevel
		entry.Lock.Text = locked and ("Bloqueado - nivel " .. entry.Hero.UnlockLevel) or "Liberado"
		entry.Button.BackgroundTransparency = locked and 0.45 or 0
	end
	shopGold.Text = "Seu ouro: " .. gold .. "   (mate monstros pra juntar mais)"
	for _, entry in ipairs(crateButtons) do
		entry.Price.TextColor3 = gold >= entry.Crate.Price
			and Color3.fromRGB(255, 215, 110) or Color3.fromRGB(255, 110, 110)
		entry.Button.BackgroundTransparency = gold >= entry.Crate.Price and 0 or 0.35
	end
	if os.clock() > toastUntil then
		toastLabel.Text = ""
	end
end)

----------------------------------------------------------------------
-- v6: paineis Arvore (T), Pets (P) e Forja/Roleta (K) + renascer.
-- Teclas livres: nao conflitam com Q/E/R/F/G, C, I/Tab nem B.
----------------------------------------------------------------------
local v6State = { Pets = {}, Eggs = { 0, 0, 0 }, Parts = {}, EquippedParts = {},
	Skills = {}, Training = 0, WorldUnlocked = 1, Rebirths = 0, FreeSpinIn = 0 }

local v6Info = label(main, "Mundo 1 | Forca 0 | Renascer x0",
	UDim2.new(0, 14, 0, 164), UDim2.new(1, -20, 0, 16), 13,
	Color3.fromRGB(160, 230, 190))

local function v6Panel(name, title)
	local panel = frame(gui, name, UDim2.new(0.5, -330, 0.5, -270), UDim2.new(0, 660, 0, 540))
	panel.Visible = false
	panel.ZIndex = 5
	label(panel, title, UDim2.new(0, 20, 0, 12), UDim2.new(1, -80, 0, 30), 22)
	local close = Instance.new("TextButton")
	close.Position = UDim2.new(1, -52, 0, 10)
	close.Size = UDim2.new(0, 40, 0, 36)
	close.BackgroundColor3 = Color3.fromRGB(150, 55, 65)
	close.BorderSizePixel = 0
	close.Text = "X"
	close.TextColor3 = WHITE
	close.Font = Enum.Font.GothamBold
	close.TextSize = 18
	close.Parent = panel
	close.MouseButton1Click:Connect(function() panel.Visible = false end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.new(0, 16, 0, 52)
	scroll.Size = UDim2.new(1, -32, 1, -68)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = scroll
	return panel, scroll
end

local function rowButton(parent, text, color, onClick)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -12, 0, 46)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = color or WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 15
	btn.TextWrapped = true
	btn.AutoButtonColor = true
	btn.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(onClick)
	return btn
end

local function clearRows(scroll)
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function rarityColor(name)
	local rarity = Data.RarityByName[name]
	if rarity then
		return Color3.fromRGB(rarity.Color[1], rarity.Color[2], rarity.Color[3])
	end
	return WHITE
end

local treePanel, treeScroll = v6Panel("Arvore", "Arvore de Habilidades (T fecha) - compra com ouro")
local petsPanel, petsScroll = v6Panel("Pets", "Pets e Ovos (P fecha) - ate 3 equipados")
local forgePanel, forgeScroll = v6Panel("Forja", "Forja: Roleta e Craft de Pecas (K fecha)")

local rebirthArmed = false
local function renderV6()
	v6Info.Text = "Mundo " .. (v6State.WorldUnlocked or 1) .. "/7 | Forca "
		.. (v6State.Training or 0) .. " | Renascer x" .. (v6State.Rebirths or 0)

	-- Arvore + renascer
	clearRows(treeScroll)
	for _, node in ipairs(Data.SkillNodes) do
		local rank = v6State.Skills[node.Id] or 0
		local cost = node.BaseCost * (rank + 1)
		local text = node.Name .. "  [" .. rank .. "/" .. node.MaxRank .. "]  "
			.. node.Desc .. (rank >= node.MaxRank and "  (MAX)"
				or ("  -  " .. cost .. " ouro"))
		if node.Requires and (v6State.Skills[node.Requires] or 0) < 1 then
			text = text .. "  (trancado: compre o no anterior)"
		end
		rowButton(treeScroll, text, nil, function()
			V6ActionRemote:FireServer("buySkill", node.Id)
		end)
	end
	local rebirthText = rebirthArmed
		and "CONFIRMAR RENASCER? Zera nivel/ouro/itens/arvore/treino/mundos. PETS FICAM. Clique de novo!"
		or ("RENASCER (x" .. (v6State.Rebirths or 0) .. "): zera tudo, mantem os pets, +50% dano/ouro pra sempre. Precisa nivel 25 ou Mundo 3.")
	rowButton(treeScroll, rebirthText, Color3.fromRGB(255, 220, 130), function()
		if rebirthArmed then
			rebirthArmed = false
			V6ActionRemote:FireServer("rebirth")
			treePanel.Visible = false
		else
			rebirthArmed = true
			renderV6()
		end
	end)

	-- Pets e ovos
	clearRows(petsScroll)
	for i, egg in ipairs(Data.Eggs) do
		local count = v6State.Eggs[i] or 0
		rowButton(petsScroll, egg.Name .. " - " .. egg.Price .. " ouro (voce tem "
			.. count .. ")  [clique: comprar]", Color3.fromRGB(255, 230, 170), function()
			V6ActionRemote:FireServer("buyEgg", i)
		end)
		if count > 0 then
			rowButton(petsScroll, "CHOCAR " .. egg.Name .. " (" .. count .. " guardado)",
				Color3.fromRGB(160, 255, 190), function()
					V6ActionRemote:FireServer("hatch", i)
				end)
		end
	end
	if #v6State.Pets == 0 then
		local l = label(petsScroll, "Nenhum pet ainda. Compre um ovo e choque!",
			UDim2.new(0, 4, 0, 0), UDim2.new(1, -12, 0, 30), 15)
		l.LayoutOrder = 99
	end
	for i, pet in ipairs(v6State.Pets) do
		rowButton(petsScroll, (pet.Equipped and "[EQUIPADO] " or "") .. pet.Name
			.. " " .. pet.Rarity .. "  (+" .. pet.Bonus .. " " .. pet.BonusKind
			.. ")  [clique: equipar/desequipar]", rarityColor(pet.Rarity), function()
				V6ActionRemote:FireServer("togglePet", i)
			end)
	end

	-- Forja: roleta + pecas + craft
	clearRows(forgeScroll)
	local spinText = (v6State.FreeSpinIn or 0) <= 0
		and "GIRAR ROLETA GRATIS! (peca de arma aleatoria)"
		or ("Girar roleta: 300 ouro (gratis em " .. math.ceil(v6State.FreeSpinIn) .. "s)")
	rowButton(forgeScroll, spinText, Color3.fromRGB(255, 220, 130), function()
		V6ActionRemote:FireServer("spin")
	end)
	local equippedText = "Equipadas: "
	for _, slotDef in ipairs(Data.PartSlots) do
		local part = v6State.EquippedParts[slotDef.Slot]
		equippedText = equippedText .. slotDef.Slot .. "="
			.. (part and (part.Rarity .. " +" .. part.Power) or "nada") .. "  "
	end
	local eqLabel = label(forgeScroll, equippedText, UDim2.new(0, 4, 0, 0),
		UDim2.new(1, -12, 0, 30), 14, Color3.fromRGB(190, 220, 255))
	eqLabel.TextWrapped = true
	for i, part in ipairs(v6State.Parts) do
		rowButton(forgeScroll, part.Name .. " " .. part.Rarity .. " (" .. part.Slot
			.. ", +" .. part.Power .. " dano)  [clique: equipar | craft: botao abaixo]",
			rarityColor(part.Rarity), function()
				V6ActionRemote:FireServer("equipPart", i)
			end)
		rowButton(forgeScroll, "Craft: fundir 3x " .. part.Slot .. " " .. part.Rarity
			.. " -> raridade acima", Color3.fromRGB(200, 200, 220), function()
				V6ActionRemote:FireServer("combine", i)
			end)
	end
end

V6UpdateRemote.OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		v6State = data
		renderV6()
	end
end)

-- Revelacao com animacao de roleta (gira os nomes e para no premio)
local spinLabel = label(gui, "", UDim2.new(0.5, -300, 0.32, 0), UDim2.new(0, 600, 0, 54), 30,
	Color3.fromRGB(255, 235, 170))
spinLabel.TextXAlignment = Enum.TextXAlignment.Center
spinLabel.TextStrokeTransparency = 0.3
V6ResultRemote.OnClientEvent:Connect(function(kind, prize)
	if type(prize) ~= "table" then return end
	task.spawn(function()
		for i = 1, 14 do
			local fake = Data.Rarities[math.random(1, #Data.Rarities)]
			spinLabel.Text = (kind == "pet" and "Chocando... " or "Roleta... ") .. fake.Name
			spinLabel.TextColor3 = rarityColor(fake.Name)
			task.wait(0.07 + i * 0.012)
		end
		spinLabel.Text = prize.Name .. " " .. prize.Rarity .. "!"
		spinLabel.TextColor3 = rarityColor(prize.Rarity)
		task.wait(2.4)
		spinLabel.Text = ""
	end)
end)

local function v6Button(text, x, panel)
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, x, 0, 68)
	btn.Size = UDim2.new(0, 110, 0, 44)
	btn.BackgroundColor3 = PANEL
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 15
	btn.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then renderV6() end
	end)
end
v6Button("Arvore (T)", -126, treePanel)
v6Button("Pets (P)", -246, petsPanel)
v6Button("Forja (K)", -366, forgePanel)

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.T then
		treePanel.Visible = not treePanel.Visible
	elseif input.KeyCode == Enum.KeyCode.P then
		petsPanel.Visible = not petsPanel.Visible
	elseif input.KeyCode == Enum.KeyCode.K then
		forgePanel.Visible = not forgePanel.Visible
	else
		return
	end
	renderV6()
end)

renderV6()
