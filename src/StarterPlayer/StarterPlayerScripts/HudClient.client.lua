-- HudClient.client.lua (LocalScript em StarterPlayerScripts) - v6.6 objetivo compacto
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
local AdminRemote = Remotes:WaitForChild("AdminAction")
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "EudoraHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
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


-- ===== Icones desenhados com Frames (sem imagem externa) =====
local function shape(parent, x, y, w, h, color, rot, round)
	local f = Instance.new("Frame")
	f.Position = UDim2.new(0, x, 0, y)
	f.Size = UDim2.new(0, w, 0, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = parent
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, round)
		c.Parent = f
	end
	return f
end

local function strokeOf(inst, color, thick)
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = thick or 2
	st.Parent = inst
	return st
end

local STEEL = Color3.fromRGB(215, 222, 235)
local STEEL_D = Color3.fromRGB(140, 150, 170)
local WOOD = Color3.fromRGB(140, 95, 55)
local WOOD_D = Color3.fromRGB(95, 62, 35)
local GOLD = Color3.fromRGB(255, 200, 70)
local SKIN = Color3.fromRGB(245, 200, 160)

-- Desenha um icone centrado em (cx, cy) com tamanho s dentro de parent.
local function drawIcon(parent, kind, cx, cy, s, color)
	color = color or GOLD
	local u = s / 100 -- unidade
	local function sh(x, y, w, h, c, rot, round)
		return shape(parent, cx + x * u, cy + y * u, w * u, h * u, c, rot, round and round * u)
	end
	if kind == "sword" then
		sh(-6, -46, 12, 58, STEEL, 0, 4)          -- lamina
		sh(-6, -52, 12, 12, STEEL, 45, 2)         -- ponta
		sh(-2, -46, 4, 58, STEEL_D)               -- fio/sombra
		sh(-24, 12, 48, 9, GOLD, 0, 3)            -- guarda
		sh(-5, 21, 10, 22, WOOD_D, 0, 3)          -- cabo
		sh(-8, 42, 16, 12, color, 0, 6)           -- pomo (cor da raridade)
	elseif kind == "axe" then
		sh(-5, -40, 10, 88, WOOD, 18, 4)          -- cabo inclinado
		sh(2, -48, 34, 40, STEEL, 18, 10)         -- cabeca
		sh(26, -44, 12, 32, STEEL_D, 18, 6)       -- fio
		sh(-2, -34, 14, 14, color, 18, 4)
	elseif kind == "staff" then
		sh(-4, -30, 8, 80, WOOD_D, 0, 3)          -- haste
		sh(-16, -54, 32, 32, color, 45, 6)        -- cristal
		sh(-8, -46, 16, 16, WHITE, 45, 4)         -- brilho
		sh(-10, -24, 20, 8, GOLD, 0, 3)           -- anel
	elseif kind == "guitar" then
		sh(-30, 2, 52, 52, Color3.fromRGB(185, 120, 65), 0, 26)  -- corpo
		sh(-18, 14, 28, 28, Color3.fromRGB(90, 55, 30), 0, 14)   -- boca
		sh(8, -46, 12, 58, WOOD_D, 32, 3)         -- braco
		sh(30, -56, 16, 18, WOOD, 32, 4)          -- mao
	elseif kind == "shield" then
		sh(-28, -42, 56, 62, color, 0, 14)
		sh(-28, 8, 56, 40, color, 45, 10)
		sh(-20, -34, 40, 54, STEEL_D, 0, 10)
		sh(-4, -30, 8, 62, GOLD)
		sh(-16, -8, 32, 8, GOLD)
	elseif kind == "armor" then
		sh(-30, -40, 60, 70, STEEL_D, 0, 12)      -- peitoral
		sh(-42, -42, 22, 34, STEEL, 0, 10)        -- ombreira E
		sh(20, -42, 22, 34, STEEL, 0, 10)         -- ombreira D
		sh(-18, -30, 36, 44, color, 0, 10)        -- emblema
		sh(-30, 30, 60, 10, GOLD, 0, 3)           -- cinto
	elseif kind == "ring" then
		local ring = sh(-26, -8, 52, 52, GOLD, 0, 26)
		strokeOf(ring, GOLD, 7 * u)
		ring.BackgroundTransparency = 1
		sh(-14, -46, 28, 28, color, 45, 5)        -- gema
		sh(-6, -38, 12, 12, WHITE, 45, 3)
	elseif kind == "boots" then
		sh(-34, -42, 24, 62, WOOD_D, 0, 6)
		sh(-34, 12, 40, 16, WOOD_D, 0, 6)         -- pe E
		sh(8, -42, 24, 62, WOOD, 0, 6)
		sh(8, 12, 40, 16, WOOD, 0, 6)            -- pe D
		sh(-34, -46, 24, 12, color, 0, 4)
		sh(8, -46, 24, 12, color, 0, 4)
	elseif kind == "potion" or kind == "mana" then
		sh(-7, -48, 14, 16, WOOD)                 -- rolha
		sh(-8, -34, 16, 18, STEEL_D)              -- gargalo
		sh(-28, -18, 56, 62, Color3.fromRGB(190, 225, 245), 0, 24) -- vidro
		sh(-22, -2, 44, 42, color, 0, 18)         -- liquido
		sh(-14, -12, 10, 26, WHITE, 0, 5)         -- brilho
	elseif kind == "egg" then
		sh(-28, -44, 56, 84, color, 0, 28)
		sh(-28, -44, 56, 84, WHITE, 0, 28).BackgroundTransparency = 0.75
		sh(-16, -20, 12, 12, GOLD, 45, 3)
		sh(6, 2, 12, 12, GOLD, 45, 3)
		sh(-8, 22, 12, 12, GOLD, 45, 3)
	elseif kind == "crate" then
		sh(-42, -34, 84, 72, WOOD, 0, 6)          -- corpo
		sh(-46, -46, 92, 24, WOOD_D, 0, 6)        -- tampa
		sh(-6, -46, 12, 84, color)                -- faixa vertical
		sh(-42, -4, 84, 12, color)                -- faixa horizontal
		sh(-11, -14, 22, 26, GOLD, 0, 4)          -- fecho
		sh(-4, -7, 8, 10, WOOD_D, 0, 4)
	elseif kind == "pet" then
		sh(-30, -18, 60, 52, color, 0, 26)        -- corpo
		sh(-34, -44, 20, 26, color, -18, 8)       -- orelha E
		sh(14, -44, 20, 26, color, 18, 8)         -- orelha D
		sh(-18, -6, 11, 14, DARK, 0, 5)          -- olho E
		sh(7, -6, 11, 14, DARK, 0, 5)            -- olho D
		sh(-5, 12, 10, 8, Color3.fromRGB(255, 140, 160), 0, 4) -- focinho
	elseif kind == "gem" then
		sh(-24, -30, 48, 48, color, 45, 8)
		sh(-12, -18, 24, 24, WHITE, 45, 5)
	elseif kind == "bow" then
		sh(-30, -48, 12, 96, WOOD, 0, 6)
		sh(-18, -48, 4, 96, WHITE)
		sh(-16, -3, 52, 6, STEEL_D)               -- flecha
		sh(30, -9, 14, 14, color, 45, 3)
	elseif kind == "dagger" then
		sh(-5, -44, 10, 46, STEEL, 0, 4)
		sh(-5, -50, 10, 10, STEEL, 45, 2)
		sh(-18, 2, 36, 8, GOLD, 0, 3)
		sh(-4, 10, 8, 26, WOOD_D, 0, 3)
		sh(-7, 34, 14, 12, color, 0, 6)
	elseif kind == "spear" then
		sh(-4, -20, 8, 70, WOOD, 0, 3)
		sh(-10, -52, 20, 34, STEEL, 45, 4)
		sh(-12, -22, 24, 9, color, 0, 3)
	elseif kind == "cape" or kind == "cloak" then
		sh(-30, -44, 60, 88, color, 0, 18)
		sh(-30, -44, 60, 16, GOLD, 0, 8)
		sh(-8, -20, 16, 16, GOLD, 45, 4)
	elseif kind == "belt" then
		sh(-44, -14, 88, 28, WOOD_D, 0, 8)
		sh(-16, -20, 32, 40, GOLD, 0, 6)
		sh(-8, -12, 16, 24, color, 0, 4)
	elseif kind == "crown" then
		sh(-36, -6, 72, 34, GOLD, 0, 6)
		sh(-36, -38, 16, 36, GOLD, 0, 4)
		sh(-8, -46, 16, 44, GOLD, 0, 4)
		sh(20, -38, 16, 36, GOLD, 0, 4)
		sh(-8, 2, 16, 16, color, 45, 4)
	else -- generico: orbe
		sh(-28, -28, 56, 56, color, 0, 28)
		sh(-16, -20, 18, 18, WHITE, 0, 9)
	end
end

-- Escolhe o desenho pelo nome/espaco do item
local function iconKindFor(item)
	if not item then return "gem" end
	if item.Kind == "potion" then return "potion" end
	if item.Kind == "mana" then return "mana" end
	local name = string.lower(item.Name or "")
	local function has(w) return string.find(name, w, 1, true) ~= nil end
	if has("machado") or has("cabeca de machado") then return "axe" end
	if has("cajado") or has("cristal de cajado") or has("haste") then return "staff" end
	if has("violao") or has("corda") then return "guitar" end
	if has("lanca") then return "spear" end
	if has("arco") then return "bow" end
	if has("adaga") then return "dagger" end
	if has("espada") or has("lamina") or has("cabo") or has("braco") then return "sword" end
	if has("peitoral") or has("cota") or has("tunica") then return "armor" end
	if has("manto") then return "cloak" end
	if has("anel") or has("amuleto") or has("talisman") then return "ring" end
	if has("botas") or has("grevas") or has("sandalias") then return "boots" end
	if has("cinturao") then return "belt" end
	if has("diadema") then return "crown" end
	if has("escudo") or has("guarda") or has("foco") or has("ponteira") then return "shield" end
	if has("runa") or has("municao") or has("pedra") or has("cristal") or has("orbe") then return "gem" end
	if item.Slot == "Arma" then return "sword" end
	if item.Slot == "Armadura" then return "armor" end
	if item.Slot == "Anel" then return "ring" end
	if item.Slot == "Botas" then return "boots" end
	if item.Slot == "Reliquia" then return "gem" end
	return "gem"
end

local function iconBox(parent, kind, x, y, size, color)
	local box = frame(parent, "Icone", UDim2.new(0, x, 0, y), UDim2.new(0, size, 0, size),
		Color3.fromRGB(22, 20, 32))
	strokeOf(box, color or GOLD, 2)
	drawIcon(box, kind, size / 2, size / 2, size * 0.92, color)
	return box
end

-- Mini personagem do heroi desenhado com Frames (cabeca, tronco, pernas,
-- acessorio e arma), pra ele VER o personagem no cartao.
local function heroFigure(parent, hero, cx, cy, s)
	local primary = Color3.fromRGB(hero.Primary[1], hero.Primary[2], hero.Primary[3])
	local secondary = Color3.fromRGB(hero.Secondary[1], hero.Secondary[2], hero.Secondary[3])
	local accent = Color3.fromRGB(hero.Accent[1], hero.Accent[2], hero.Accent[3])
	local accColor = Color3.fromRGB(hero.AccessoryColor[1], hero.AccessoryColor[2], hero.AccessoryColor[3])
	local u = s / 100
	local function sh(x, y, w, h, c, rot, round)
		return shape(parent, cx + x * u, cy + y * u, w * u, h * u, c, rot, round and round * u)
	end
	if hero.Accessory == "cape" then
		sh(-30, -34, 60, 82, accColor, 0, 16)     -- capa atras
	end
	sh(-22, 18, 17, 34, secondary, 0, 5)          -- perna E
	sh(5, 18, 17, 34, secondary, 0, 5)            -- perna D
	sh(-24, 48, 20, 9, WOOD_D, 0, 3)              -- bota E
	sh(4, 48, 20, 9, WOOD_D, 0, 3)                -- bota D
	sh(-26, -24, 52, 46, primary, 0, 10)          -- tronco
	sh(-26, 12, 52, 9, GOLD, 0, 3)                -- cinto
	sh(-8, -14, 16, 16, accent, 45, 4)            -- emblema
	sh(-40, -22, 15, 40, primary, 8, 7)           -- braco E
	sh(25, -22, 15, 40, primary, -8, 7)           -- braco D
	sh(-40, 14, 14, 14, SKIN, 0, 7)               -- mao E
	sh(26, 14, 14, 14, SKIN, 0, 7)                -- mao D
	sh(-17, -56, 34, 34, SKIN, 0, 12)             -- cabeca
	sh(-10, -44, 6, 8, DARK, 0, 3)                -- olho E
	sh(4, -44, 6, 8, DARK, 0, 3)                  -- olho D
	sh(-6, -32, 12, 4, Color3.fromRGB(170, 100, 90), 0, 2) -- boca
	if hero.Accessory == "bandana" then
		sh(-19, -58, 38, 13, accColor, 0, 5)
		sh(14, -52, 10, 24, accColor, 14, 4)      -- ponta da bandana
	elseif hero.Accessory == "scarf" then
		sh(-20, -28, 40, 13, accColor, 0, 6)      -- cachecol
		sh(8, -16, 13, 30, accColor, 6, 5)
	elseif hero.Accessory == "circlet" then
		sh(-19, -58, 38, 9, GOLD, 0, 4)           -- tiara
		sh(-6, -56, 12, 12, accColor, 45, 3)      -- gema
	else
		sh(-19, -58, 38, 10, GOLD, 0, 4)          -- faixa dourada
	end
	local weaponKind = hero.Weapon == "axe" and "axe"
		or hero.Weapon == "staff" and "staff"
		or hero.Weapon == "guitar" and "guitar" or "sword"
	drawIcon(parent, weaponKind, cx + 52 * u, cy - 6 * u, 78 * u, accent)
end

-- Auto-checagem: avisa no Output se um painel abrir sem conteudo visivel
local function checkPanel(panel, name)
	task.defer(function()
		if not panel.Visible then return end
		local visible = 0
		for _, d in ipairs(panel:GetDescendants()) do
			if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 2
				and d.AbsoluteSize.Y > 2 then
				visible += 1
			end
		end
		if visible < 3 then
			warn("[Eudora] Painel " .. name .. " abriu com " .. visible
				.. " elementos visiveis - conteudo pode estar quebrado!")
		else
			print("[Eudora] Painel " .. name .. " ok: " .. visible .. " elementos visiveis")
		end
	end)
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
local toastLabel = label(gui, "", UDim2.new(0.5, -300, 0, 66), UDim2.new(0, 600, 0, 34), 20,
	Color3.fromRGB(255, 230, 150))
toastLabel.TextXAlignment = Enum.TextXAlignment.Center
toastLabel.TextStrokeTransparency = 0.4
local questLabel = label(gui, "Missao: derrote os goblins no campo ao norte da praca",
	UDim2.new(0.5, -300, 0, 62), UDim2.new(0, 600, 0, 24), 15, Color3.fromRGB(210, 225, 255))
questLabel.TextXAlignment = Enum.TextXAlignment.Center
questLabel.TextStrokeTransparency = 0.4
questLabel.Visible = false -- substituido pelo painel de objetivo v6.1
-- v6.6: objetivo vira barrinha fina no topo (antes era um banner
-- enorme de 660x74 tampando a tela). Max ~55% da largura, 1 linha,
-- semitransparente; a bussola so aparece na vila, bem pequena.
local objectivePanel = frame(gui, "Objetivo", UDim2.new(0.5, 0, 0, 8),
	UDim2.new(0.55, 0, 0, 34), Color3.fromRGB(24, 22, 34))
objectivePanel.AnchorPoint = Vector2.new(0.5, 0)
objectivePanel.BackgroundTransparency = 0.25
objectivePanel.ZIndex = 4
strokeOf(objectivePanel, GOLD, 1)
local objectiveSize = Instance.new("UISizeConstraint")
objectiveSize.MinSize = Vector2.new(300, 34)
objectiveSize.MaxSize = Vector2.new(720, 34)
objectiveSize.Parent = objectivePanel
local objectiveArrow = label(objectivePanel, ">", UDim2.new(0, 4, 0, 3),
	UDim2.new(0, 28, 0, 28), 26, Color3.fromRGB(255, 215, 110))
objectiveArrow.TextXAlignment = Enum.TextXAlignment.Center
local objectiveLabel = label(objectivePanel, "...",
	UDim2.new(0, 36, 0, 3), UDim2.new(1, -42, 0, 28), 15)
objectiveLabel.TextWrapped = false
objectiveLabel.TextTruncate = Enum.TextTruncate.AtEnd
local objectiveHint = label(gui,
	"Norte: goblins | Sul: portais | Oeste: treino | Leste: Cantinho de XP",
	UDim2.new(0.5, -260, 0, 44), UDim2.new(0, 520, 0, 16), 11,
	Color3.fromRGB(190, 200, 225))
objectiveHint.TextXAlignment = Enum.TextXAlignment.Center
objectiveHint.TextStrokeTransparency = 0.4
local PORTAL_POS_CLIENT = {
	Vector3.new(-34, 4, 88), Vector3.new(0, 4, 96), Vector3.new(34, 4, 88),
	Vector3.new(-68, 4, 88), Vector3.new(68, 4, 88), Vector3.new(-17, 4, 112),
	Vector3.new(17, 4, 112),
}
local objectiveCache = nil
local function updateObjective()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local pos = root.Position
	local level = player:GetAttribute("Level") or 1
	local target, text
	if pos.X > 300 then
		local idx = math.clamp(math.floor(pos.X / 600 + 0.5), 1, #Data.Islands)
		local island = Data.Islands[idx]
		-- v6.3: progresso real do servidor (atributos Obj*)
		local fase = player:GetAttribute("ObjIlha") == island.Id
			and player:GetAttribute("ObjFase") or nil
		if fase == "done" then
			-- v6.7: chefao morto, portal do fim aberto
			target = Vector3.new(player:GetAttribute("ObjAlvoX")
				or island.Center[1], 4,
				player:GetAttribute("ObjAlvoZ") or -64)
			text = "PORTAL ABERTO! \u{2192} "
				.. (player:GetAttribute("ObjNome") or "proximo mundo")
		elseif fase == "miniboss" or fase == "boss" then
			target = Vector3.new(player:GetAttribute("ObjAlvoX")
				or island.Center[1], 4,
				player:GetAttribute("ObjAlvoZ") or -56)
			local nome = player:GetAttribute("ObjNome") or island.BossName
			text = fase == "boss"
				and "CHEFÃO no fim do caminho!"
				or ("Mini-chefe: " .. nome .. "!")
		elseif fase == "monsters" then
			local mortes = player:GetAttribute("ObjMortes") or 0
			local meta = player:GetAttribute("ObjMeta") or 8
			-- seta pro monstro vivo mais perto (scan com cache de 0,5s)
			local now = os.clock()
			if not objectiveCache or objectiveCache.Island ~= island.Id
				or now - objectiveCache.At > 0.5 then
				local bestPos, bestDist = nil, math.huge
				for _, model in ipairs(workspace:GetChildren()) do
					if model:IsA("Model") and model.Name == island.MonsterName then
						local mroot = model:FindFirstChild("HumanoidRootPart")
						local mhum = model:FindFirstChildOfClass("Humanoid")
						if mroot and mhum and mhum.Health > 0
							and math.abs(mroot.Position.X - island.Center[1]) < 80 then
							local d = (mroot.Position - pos).Magnitude
							if d < bestDist then
								bestDist, bestPos = d, mroot.Position
							end
						end
					end
				end
				objectiveCache = { Island = island.Id, At = now, Pos = bestPos }
			end
			target = objectiveCache.Pos
				or Vector3.new(island.Center[1], 4, -20)
			text = "Monstros: " .. mortes .. "/" .. meta .. " \u{2192} mini-chefe"
		else
			target = Vector3.new(island.Center[1], 4, -20)
			text = "Mate os monstros do caminho \u{2192} mini-chefe"
		end
	elseif level < 3 then
		target = Vector3.new(0, 4, -95)
		text = "Derrote os goblins ao norte da praca"
	else
		local world = math.clamp(player:GetAttribute("Mundo") or 1, 1, #Data.Islands)
		target = PORTAL_POS_CLIENT[world]
		text = "Entre no portal do Mundo " .. world .. " ("
			.. Data.Islands[world].Name .. ")"
	end
	local flat = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
	local dist = math.floor(flat.Magnitude + 0.5)
	objectiveLabel.Text = text .. "  (" .. dist .. " studs)"
	objectiveHint.Visible = pos.X <= 300 -- bussola so na vila
	local camera = workspace.CurrentCamera
	if camera and flat.Magnitude > 1 then
		local localDir = camera.CFrame:VectorToObjectSpace(flat.Unit)
		objectiveArrow.Rotation = math.deg(math.atan2(localDir.X, -localDir.Z)) - 90
	end
	objectiveArrow.TextColor3 = dist <= 12
		and Color3.fromRGB(120, 255, 150) or Color3.fromRGB(255, 215, 110)
end
local toastUntil = 0
ToastRemote.OnClientEvent:Connect(function(text)
	toastLabel.Text = text
	toastUntil = os.clock() + 3.5
end)

-- painel de herois (tecla C)
local heroPanel = frame(gui, "HeroPanel", UDim2.new(0.5, -320, 0.5, -240), UDim2.new(0, 640, 0, 480))
heroPanel.ZIndex = 5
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
	btn.Position = UDim2.new(0, 20 + col * 205, 0, 58 + row * 198)
	btn.Size = UDim2.new(0, 190, 0, 188)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = heroPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local primary = Color3.fromRGB(hero.Primary[1], hero.Primary[2], hero.Primary[3])
	strokeOf(btn, primary, 3)
	frame(btn, "FundoFigura", UDim2.new(0, 8, 0, 8), UDim2.new(1, -16, 0, 104),
		Color3.fromRGB(52, 60, 88))
	heroFigure(btn, hero, 82, 62, 96)
	local nameL = label(btn, hero.Name, UDim2.new(0, 10, 0, 116), UDim2.new(1, -20, 0, 26), 20, primary)
	nameL.TextXAlignment = Enum.TextXAlignment.Center
	local classL = label(btn, hero.Class, UDim2.new(0, 10, 0, 140), UDim2.new(1, -20, 0, 20), 15)
	classL.TextXAlignment = Enum.TextXAlignment.Center
	local statsL = label(btn, "HP " .. hero.MaxHealth .. "  Mana " .. hero.MaxMana .. "  Dano " .. hero.Damage,
		UDim2.new(0, 6, 0, 158), UDim2.new(1, -12, 0, 18), 13,
		Color3.fromRGB(200, 205, 225))
	statsL.TextXAlignment = Enum.TextXAlignment.Center
	local lockL = label(btn, "", UDim2.new(0, 10, 0, 172), UDim2.new(1, -20, 0, 16), 14,
		Color3.fromRGB(255, 120, 120))
	lockL.TextXAlignment = Enum.TextXAlignment.Center
	heroButtons[hero.Id] = { Button = btn, Lock = lockL, Hero = hero }
	btn.MouseButton1Click:Connect(function()
		ChooseHeroRemote:FireServer(hero.Id)
		heroPanel.Visible = false
	end)
end

-- inventario (tecla I ou Tab) v6.2: area EQUIPADO no topo com os 5
-- espacos, total de bonus, selo EQUIPADO/EQUIPAR em cada cartao e
-- comparacao com o item equipado do mesmo espaco.
local EQUIP_SLOTS = { "Arma", "Armadura", "Anel", "Botas", "Reliquia" }
local GREEN = Color3.fromRGB(70, 200, 110)
local GREEN_DARK = Color3.fromRGB(30, 62, 42)

local function statsOf(item)
	local st = (item and item.Stats) or {}
	return {
		Damage = st.Damage or (item and item.Bonus) or 0,
		Defense = st.Defense or 0, Health = st.Health or 0,
		Mana = st.Mana or 0, Speed = st.Speed or 0,
	}
end
local STAT_LABELS = {
	{ "Damage", "dano" }, { "Defense", "defesa" }, { "Health", "HP" },
	{ "Mana", "mana" }, { "Speed", "veloc." },
}
local function statsText(item)
	local st = statsOf(item)
	local parts = {}
	for _, def in ipairs(STAT_LABELS) do
		if st[def[1]] > 0 then
			table.insert(parts, "+" .. st[def[1]] .. " " .. def[2])
		end
	end
	return #parts > 0 and table.concat(parts, "  ") or "sem bonus"
end

-- selo (pill) no canto superior direito do cartao
local function badge(parent, text, bgColor)
	local b = frame(parent, "Selo", UDim2.new(1, -104, 0, 6), UDim2.new(0, 98, 0, 22), bgColor)
	b.ZIndex = 8
	local l = label(b, text, UDim2.new(0, 0, 0, 1), UDim2.new(1, 0, 1, -2), 12,
		Color3.fromRGB(18, 24, 18))
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.ZIndex = 9
	return b
end

local invPanel = frame(gui, "Inventory", UDim2.new(1, -616, 0.5, -282), UDim2.new(0, 600, 0, 564))
invPanel.Visible = false
invPanel.ZIndex = 5
strokeOf(invPanel, GOLD, 2)
label(invPanel, "Inventario (I fecha)", UDim2.new(0, 16, 0, 10), UDim2.new(1, -70, 0, 28), 21)
closeButton(invPanel)
local invBonus = label(invPanel, "Bonus total equipado: nenhum ainda",
	UDim2.new(0, 16, 0, 40), UDim2.new(1, -248, 0, 24), 16, Color3.fromRGB(160, 255, 190))
-- v6.3: 1 clique equipa o melhor de cada espaco, sem ler nada
local equipBestBtn = Instance.new("TextButton")
equipBestBtn.Name = "EquiparMelhores"
equipBestBtn.Position = UDim2.new(1, -224, 0, 34)
equipBestBtn.Size = UDim2.new(0, 208, 0, 30)
equipBestBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 80)
equipBestBtn.BorderSizePixel = 0
equipBestBtn.Text = "EQUIPAR MELHORES"
equipBestBtn.TextColor3 = WHITE
equipBestBtn.Font = Enum.Font.GothamBold
equipBestBtn.TextSize = 16
equipBestBtn.ZIndex = 7
equipBestBtn.Parent = invPanel
local ebc = Instance.new("UICorner")
ebc.CornerRadius = UDim.new(0, 8)
ebc.Parent = equipBestBtn
strokeOf(equipBestBtn, Color3.fromRGB(160, 255, 190), 2)
equipBestBtn.MouseButton1Click:Connect(function()
	V6ActionRemote:FireServer("equipBestItems")
end)

-- area EQUIPADO: 1 cartao por espaco, clique no cartao desequipa
local equippedBox = frame(invPanel, "EquipadoBox", UDim2.new(0, 12, 0, 68),
	UDim2.new(1, -24, 0, 162), Color3.fromRGB(26, 44, 34))
equippedBox.ZIndex = 6
strokeOf(equippedBox, GREEN, 2)
local equippedTitle = label(equippedBox, "EQUIPADO AGORA (clique num cartao pra desequipar)",
	UDim2.new(0, 12, 0, 6), UDim2.new(1, -24, 0, 22), 15, Color3.fromRGB(160, 255, 190))
equippedTitle.ZIndex = 7
local equippedCards = frame(equippedBox, "Cartoes", UDim2.new(0, 8, 0, 32),
	UDim2.new(1, -16, 0, 122), Color3.fromRGB(26, 44, 34))
equippedCards.ZIndex = 6

label(invPanel, "MOCHILA - clique pra EQUIPAR (ou usar pocao). Verde = ja equipado.",
	UDim2.new(0, 16, 0, 238), UDim2.new(1, -32, 0, 20), 14, Color3.fromRGB(210, 215, 235))
local invGrid = Instance.new("ScrollingFrame")
invGrid.Name = "Grid"
invGrid.Position = UDim2.new(0, 12, 0, 262)
invGrid.Size = UDim2.new(1, -24, 1, -274)
invGrid.BackgroundTransparency = 1
invGrid.BorderSizePixel = 0
invGrid.ScrollBarThickness = 6
invGrid.CanvasSize = UDim2.new(1, 0, 0, 0) -- largura 1: sem isso filhos colapsam
invGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
invGrid.Parent = invPanel
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 182, 0, 104)
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = invGrid

local function rarityColorItem(item)
	if item and item.Color then
		return Color3.fromRGB(item.Color[1], item.Color[2], item.Color[3])
	end
	return Color3.fromRGB(200, 200, 200)
end

local function renderInventory(items)
	items = items or {}
	-- quem esta equipado em cada espaco + bonus total
	local equippedBySlot, totals = {}, { Damage = 0, Defense = 0, Health = 0, Mana = 0, Speed = 0 }
	for i, item in ipairs(items) do
		if item.Kind == "equip" and item.Equipped then
			equippedBySlot[item.Slot] = { Item = item, Index = i }
			local st = statsOf(item)
			for key in pairs(totals) do totals[key] += st[key] end
		end
	end
	local totalParts = {}
	for _, def in ipairs(STAT_LABELS) do
		if totals[def[1]] > 0 then
			table.insert(totalParts, "+" .. totals[def[1]] .. " " .. def[2])
		end
	end
	invBonus.Text = "Bonus total equipado: "
		.. (#totalParts > 0 and table.concat(totalParts, "   ") or "nenhum - equipe algo da mochila!")

	-- cartoes da area EQUIPADO
	for _, child in ipairs(equippedCards:GetChildren()) do
		child:Destroy()
	end
	for sIdx, slotName in ipairs(EQUIP_SLOTS) do
		local entry = equippedBySlot[slotName]
		local card = Instance.new("TextButton")
		card.Name = "Slot" .. slotName
		card.Position = UDim2.new(0, (sIdx - 1) * 112, 0, 0)
		card.Size = UDim2.new(0, 106, 0, 122)
		card.BackgroundColor3 = entry and GREEN_DARK or DARK
		card.BorderSizePixel = 0
		card.Text = ""
		card.AutoButtonColor = entry ~= nil
		card.ZIndex = 7
		card.Parent = equippedCards
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = card
		local slotLabel = label(card, string.upper(slotName),
			UDim2.new(0, 4, 0, 4), UDim2.new(1, -8, 0, 18), 12, GOLD)
		slotLabel.TextXAlignment = Enum.TextXAlignment.Center
		slotLabel.ZIndex = 8
		if entry then
			local item = entry.Item
			local rc = rarityColorItem(item)
			strokeOf(card, GREEN, 3)
			iconBox(card, iconKindFor(item), 27, 24, 52, rc).ZIndex = 8
			local nameL = label(card, item.Name, UDim2.new(0, 4, 0, 78),
				UDim2.new(1, -8, 0, 28), 12)
			nameL.TextWrapped = true
			nameL.TextXAlignment = Enum.TextXAlignment.Center
			nameL.ZIndex = 8
			local stL = label(card, (item.Rarity or "") .. " " .. statsText(item),
				UDim2.new(0, 4, 0, 104), UDim2.new(1, -8, 0, 16), 11, rc)
			stL.TextXAlignment = Enum.TextXAlignment.Center
			stL.ZIndex = 8
			local index = entry.Index
			card.MouseButton1Click:Connect(function()
				UseItemRemote:FireServer(index) -- desequipa
			end)
		else
			strokeOf(card, Color3.fromRGB(90, 95, 120), 1)
			iconBox(card, iconKindFor({ Slot = slotName }), 27, 24, 52,
				Color3.fromRGB(110, 115, 140)).ZIndex = 8
			local emptyL = label(card, "vazio", UDim2.new(0, 4, 0, 82),
				UDim2.new(1, -8, 0, 22), 14, Color3.fromRGB(150, 155, 180))
			emptyL.TextXAlignment = Enum.TextXAlignment.Center
			emptyL.ZIndex = 8
		end
	end

	-- mochila
	for _, child in ipairs(invGrid:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if #items == 0 then
		local empty = Instance.new("TextButton")
		empty.Size = UDim2.new(0, 182, 0, 104)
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
		btn.BackgroundColor3 = item.Equipped and GREEN_DARK or DARK
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = true
		btn.Parent = invGrid
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn
		local rarityColor = rarityColorItem(item)
		local stripe = frame(btn, "Stripe", UDim2.new(0, 0, 0, 0), UDim2.new(0, 8, 1, 0),
			item.Equipped and GREEN or rarityColor)
		stripe.ZIndex = 2
		strokeOf(btn, item.Equipped and GREEN or rarityColor, item.Equipped and 3 or 1)
		local iconColor = (item.Kind == "potion" and Color3.fromRGB(80, 220, 110))
			or (item.Kind == "mana" and Color3.fromRGB(70, 140, 255)) or rarityColor
		iconBox(btn, iconKindFor(item), 14, 12, 58, iconColor)
		if item.Kind == "potion" or item.Kind == "mana" then
			badge(btn, "USAR", Color3.fromRGB(120, 200, 255))
		elseif item.Equipped then
			badge(btn, "EQUIPADO", GREEN)
		else
			badge(btn, "EQUIPAR", GOLD)
		end
		local title = item.Name
		if item.Count and item.Count > 1 then
			title = title .. " x" .. item.Count
		end
		label(btn, title, UDim2.new(0, 80, 0, 30), UDim2.new(1, -86, 0, 34), 14).TextWrapped = true
		local detail, detailColor
		if item.Kind == "potion" then
			detail, detailColor = "Clique: cura 50% do HP", rarityColor
		elseif item.Kind == "mana" then
			detail, detailColor = "Clique: enche a mana", rarityColor
		else
			detail = (item.Rarity or "") .. " " .. (item.Slot or "") .. ": " .. statsText(item)
			detailColor = rarityColor
			if item.Equipped then
				detail = detail .. "\nClique pra DESEQUIPAR"
			else
				local current = equippedBySlot[item.Slot]
				if not current then
					detail = detail .. "\nEspaco vazio: equipa direto"
				else
					local mine, theirs = statsOf(item), statsOf(current.Item)
					local diffs, net = {}, 0
					for _, def in ipairs(STAT_LABELS) do
						local d = mine[def[1]] - theirs[def[1]]
						net += d
						if d ~= 0 then
							table.insert(diffs, (d > 0 and "+" or "") .. d .. " " .. def[2])
						end
					end
					detail = detail .. "\nvs equipado: "
						.. (#diffs > 0 and table.concat(diffs, " ") or "igual")
					detailColor = net >= 0 and Color3.fromRGB(140, 255, 170)
						or Color3.fromRGB(255, 150, 140)
				end
			end
		end
		label(btn, detail, UDim2.new(0, 14, 0, 72), UDim2.new(1, -20, 0, 30), 11,
			detailColor).TextWrapped = true
		local index = i
		btn.MouseButton1Click:Connect(function()
			UseItemRemote:FireServer(index)
		end)
	end
end

InventoryRemote.OnClientEvent:Connect(renderInventory)

-- loja (tecla B): caixas de equipamento por raridade + pocoes
local shopPanel = frame(gui, "Shop", UDim2.new(0.5, -330, 0.5, -278), UDim2.new(0, 660, 0, 556))
shopPanel.ZIndex = 5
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
	btn.Position = UDim2.new(0, 20 + col * 158, 0, 98 + row * 166)
	btn.Size = UDim2.new(0, 146, 0, 156)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = shopPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local color = rarityColorOf(crate.Tier)
	strokeOf(btn, color, 2)
	frame(btn, "Topo", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 12), color)
	iconBox(btn, "crate", 38, 18, 70, color)
	label(btn, "CAIXA " .. string.upper(Data.Rarities[crate.Tier].Name),
		UDim2.new(0, 4, 0, 92), UDim2.new(1, -8, 0, 24), 17, color)
		.TextXAlignment = Enum.TextXAlignment.Center
	local priceLabel = label(btn, crate.Price .. " ouro", UDim2.new(0, 8, 0, 116),
		UDim2.new(1, -16, 0, 22), 17, Color3.fromRGB(255, 215, 110))
	priceLabel.TextXAlignment = Enum.TextXAlignment.Center
	label(btn, "clique pra abrir", UDim2.new(0, 8, 0, 136), UDim2.new(1, -16, 0, 16), 12,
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
	btn.Position = UDim2.new(0, 20 + (i - 1) * 316, 0, 438)
	btn.Size = UDim2.new(0, 304, 0, 56)
	btn.BackgroundColor3 = DARK
	btn.BorderSizePixel = 0
	btn.Text = "      " .. potion.Name .. "  -  " .. potion.Price .. " ouro"
	btn.TextColor3 = potion.Color
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.AutoButtonColor = true
	btn.Parent = shopPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	iconBox(btn, potion.Action, 8, 6, 44, potion.Color)
	local action = potion.Action
	btn.MouseButton1Click:Connect(function()
		BuyCrateRemote:FireServer(action)
	end)
end
label(shopPanel, "Raridades: Comum > Incomum > Raro > Epico > Mitico > Lendario > Galactico > Ancestral",
	UDim2.new(0, 20, 0, 502), UDim2.new(1, -40, 0, 22), 13, Color3.fromRGB(200, 200, 220))
label(shopPanel, "O equipamento vai pro inventario (tecla I). Clique nele pra equipar.",
	UDim2.new(0, 20, 0, 526), UDim2.new(1, -40, 0, 22), 13, Color3.fromRGB(190, 190, 205))

-- revelacao da caixa: painel grande na cor da raridade + explosao de UI
local revealPanel = frame(gui, "CrateReveal", UDim2.new(0.5, -240, 0.5, -230), UDim2.new(0, 480, 0, 460))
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
local revealIcon = frame(revealPanel, "IconeGrande", UDim2.new(0.5, -80, 0, 118),
	UDim2.new(0, 160, 0, 160), Color3.fromRGB(22, 20, 32))
revealIcon.ZIndex = 11
local revealName = label(revealPanel, "Item", UDim2.new(0, 20, 0, 286), UDim2.new(1, -40, 0, 36), 27)
revealName.TextXAlignment = Enum.TextXAlignment.Center
revealName.TextWrapped = true
local revealStats = label(revealPanel, "", UDim2.new(0, 30, 0, 326), UDim2.new(1, -60, 0, 56), 18,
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
	for _, child in ipairs(revealIcon:GetChildren()) do
		if not child:IsA("UICorner") then child:Destroy() end
	end
	strokeOf(revealIcon, color, 4)
	drawIcon(revealIcon, iconKindFor(item), 80, 80, 148, color)
	checkPanel(revealPanel, "RevelacaoCaixa")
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
	checkPanel(heroPanel, "Herois")
end)
screenButton("Itens (I)", -246).MouseButton1Click:Connect(function()
	invPanel.Visible = not invPanel.Visible
	checkPanel(invPanel, "Inventario")
end)
screenButton("Loja (B)", -366).MouseButton1Click:Connect(function()
	shopPanel.Visible = not shopPanel.Visible
	checkPanel(shopPanel, "Loja")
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
		checkPanel(heroPanel, "Herois")
		return
	elseif input.KeyCode == Enum.KeyCode.I or input.KeyCode == Enum.KeyCode.Tab then
		invPanel.Visible = not invPanel.Visible
		checkPanel(invPanel, "Inventario")
		return
	elseif input.KeyCode == Enum.KeyCode.B then
		shopPanel.Visible = not shopPanel.Visible
		checkPanel(shopPanel, "Loja")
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
			and not player:GetAttribute("TestHeroes")
		entry.Lock.Text = locked and ("Bloqueado - nivel " .. entry.Hero.UnlockLevel)
			or (player:GetAttribute("TestHeroes") and level < entry.Hero.UnlockLevel
				and "Liberado (teste)" or "Liberado")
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
	updateObjective()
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
	local titleLabel = label(panel, title, UDim2.new(0, 20, 0, 12), UDim2.new(1, -80, 0, 30), 22)
	titleLabel.ZIndex = 6
	strokeOf(panel, Color3.fromRGB(255, 215, 110), 2)
	local close = Instance.new("TextButton")
	close.Position = UDim2.new(1, -52, 0, 10)
	close.Size = UDim2.new(0, 40, 0, 36)
	close.BackgroundColor3 = Color3.fromRGB(150, 55, 65)
	close.BorderSizePixel = 0
	close.Text = "X"
	close.TextColor3 = WHITE
	close.Font = Enum.Font.GothamBold
	close.TextSize = 18
	close.ZIndex = 7
	close.Parent = panel
	close.MouseButton1Click:Connect(function() panel.Visible = false end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.new(0, 16, 0, 52)
	scroll.Size = UDim2.new(1, -32, 1, -68)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	-- CORRECAO v6.1: CanvasSize X precisa ser 1 (escala). Com X=0 a
	-- largura da tela de rolagem era ZERO e toda linha com largura em
	-- escala colapsava pra nada: sobrava so o quadrado preto do painel.
	scroll.CanvasSize = UDim2.new(1, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 110)
	scroll.ZIndex = 6
	scroll.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	return panel, scroll
end

local rowOrder = 0
local function rowButton(parent, iconKind, iconColor, title, subtitle, titleColor, onClick, opts)
	rowOrder += 1
	local btn = Instance.new("TextButton")
	btn.Name = "Row" .. rowOrder
	btn.LayoutOrder = rowOrder
	btn.Size = UDim2.new(1, -14, 0, 62)
	btn.BackgroundColor3 = (opts and opts.Highlight) and GREEN_DARK or DARK
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.ZIndex = 6
	btn.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	strokeOf(btn, (opts and opts.Highlight) and GREEN
		or iconColor or Color3.fromRGB(90, 90, 120), (opts and opts.Highlight) and 3 or 1)
	iconBox(btn, iconKind or "gem", 7, 7, 48, iconColor)
	if opts and opts.Badge then
		badge(btn, opts.Badge, opts.BadgeColor or GOLD).ZIndex = 9
	end
	local titleLabel = label(btn, title, UDim2.new(0, 64, 0, 6),
		UDim2.new(1, (opts and opts.Badge) and -176 or -72, 0, 26), 16,
		titleColor or WHITE)
	titleLabel.ZIndex = 7
	local subLabel = label(btn, subtitle or "", UDim2.new(0, 64, 0, 32),
		UDim2.new(1, -72, 0, 26), 13, Color3.fromRGB(195, 200, 220))
	subLabel.ZIndex = 7
	subLabel.TextWrapped = true
	btn.MouseButton1Click:Connect(onClick)
	return btn
end

local function sectionLabel(parent, text)
	rowOrder += 1
	local l = label(parent, text, UDim2.new(0, 4, 0, 0), UDim2.new(1, -14, 0, 28), 17,
		Color3.fromRGB(255, 215, 110))
	l.LayoutOrder = rowOrder
	l.ZIndex = 6
	return l
end

local function clearRows(scroll)
	rowOrder = 0
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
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

----------------------------------------------------------------------
-- ROLETA VISIVEL da Forja: roda circular com 8 segmentos nas cores
-- das raridades (Comum -> Ancestral), ponteiro no topo, botao GIRAR.
-- Ao girar, a roda roda desacelerando e para no segmento do premio.
----------------------------------------------------------------------
forgeScroll.Position = UDim2.new(0, 16, 0, 268)
forgeScroll.Size = UDim2.new(1, -32, 1, -284)

local wheelBox = frame(forgePanel, "RoletaBox", UDim2.new(0, 16, 0, 50),
	UDim2.new(0, 212, 0, 212), Color3.fromRGB(22, 20, 32))
wheelBox.ZIndex = 6
strokeOf(wheelBox, GOLD, 2)
local wheel = Instance.new("Frame")
wheel.Name = "Roda"
wheel.AnchorPoint = Vector2.new(0.5, 0.5)
wheel.Position = UDim2.new(0.5, 0, 0.5, 6)
wheel.Size = UDim2.new(0, 184, 0, 184)
wheel.BackgroundColor3 = DARK
wheel.BorderSizePixel = 0
wheel.ClipsDescendants = true
wheel.ZIndex = 6
wheel.Parent = wheelBox
local wheelCorner = Instance.new("UICorner")
wheelCorner.CornerRadius = UDim.new(0.5, 0)
wheelCorner.Parent = wheel
-- CORRECAO v6.4: antes cada segmento era um retangulo ancorado no
-- centro e girado no proprio eixo; os 8 ficavam empilhados no mesmo
-- lugar e so o ultimo (Ancestral) aparecia, com a roda vazia.
-- Agora cada segmento fica dentro de um suporte do tamanho da roda,
-- ancorado e girado em torno do CENTRO da roda: o segmento nasce no
-- topo (apontando pra cima) e o suporte o leva pro seu setor de 45
-- graus. Tamanhos fixos em pixels, sem nenhum layout interferindo.
local SEG_ABBR = { "Com", "Inc", "Rar", "Epi", "Mit", "Len", "Gal", "Anc" }
local function wheelHolder(name, angle, zIndex)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0.5, 0)
	holder.Size = UDim2.new(0, 184, 0, 184)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Rotation = angle
	holder.ZIndex = zIndex
	holder.Parent = wheel
	return holder
end
-- cada fatia e montada com faixas que estreitam pro centro, pra
-- imitar o setor de 45 graus sem um segmento cobrir o vizinho
local SEG_BANDS = {
	{ Y = 3, H = 24, W = 66 }, { Y = 27, H = 20, W = 50 },
	{ Y = 47, H = 20, W = 34 }, { Y = 67, H = 25, W = 18 },
}
for tier, rarity in ipairs(Data.Rarities) do
	local segColor = Color3.fromRGB(rarity.Color[1], rarity.Color[2], rarity.Color[3])
	local holder = wheelHolder("SegHolder" .. tier, (tier - 1) * 45, 6)
	for bandIndex, band in ipairs(SEG_BANDS) do
		local seg = Instance.new("Frame")
		seg.Name = "Seg" .. tier .. "_" .. bandIndex
		seg.AnchorPoint = Vector2.new(0.5, 0)
		seg.Position = UDim2.new(0.5, 0, 0, band.Y)
		seg.Size = UDim2.new(0, band.W, 0, band.H)
		seg.BackgroundColor3 = segColor
		seg.BorderSizePixel = 0
		seg.ZIndex = 6
		seg.Parent = holder
		if bandIndex == 1 then
			local segCorner = Instance.new("UICorner")
			segCorner.CornerRadius = UDim.new(0, 20)
			segCorner.Parent = seg
		end
	end
end
-- rotulos por cima de todos os segmentos, perto da borda da roda
for tier, rarity in ipairs(Data.Rarities) do
	local holder = wheelHolder("SegLabelHolder" .. tier, (tier - 1) * 45, 7)
	local darkText = tier ~= 3 and tier ~= 4 and tier ~= 5
	local segLabel = label(holder, SEG_ABBR[tier] or string.sub(rarity.Name, 1, 3),
		UDim2.new(0.5, -28, 0, 12), UDim2.new(0, 56, 0, 20), 14,
		darkText and DARK or WHITE)
	segLabel.TextXAlignment = Enum.TextXAlignment.Center
	segLabel.TextStrokeTransparency = 0.35
	segLabel.ZIndex = 7
end
-- aro dourado por cima das bordas dos segmentos
strokeOf(wheel, GOLD, 3)
local hub = shape(wheelBox, 76, 82, 60, 60, PANEL, 0, 30)
hub.ZIndex = 8
strokeOf(hub, GOLD, 3)
local hubLabel = label(hub, "FORJA", UDim2.new(0, 0, 0, 19), UDim2.new(1, 0, 0, 22), 14, GOLD)
hubLabel.TextXAlignment = Enum.TextXAlignment.Center
hubLabel.ZIndex = 9
local pointer = shape(wheelBox, 94, -4, 24, 24, Color3.fromRGB(255, 70, 70), 45, 4)
pointer.ZIndex = 9
strokeOf(pointer, WHITE, 2)
label(forgePanel, "A roda para na cor da raridade da peca ganha!",
	UDim2.new(0, 240, 0, 56), UDim2.new(1, -260, 0, 24), 15,
	Color3.fromRGB(200, 205, 225)).ZIndex = 6
local spinInfoLabel = label(forgePanel, "Giro gratis pronto!",
	UDim2.new(0, 240, 0, 84), UDim2.new(1, -260, 0, 26), 17,
	Color3.fromRGB(160, 255, 190))
spinInfoLabel.ZIndex = 6
spinInfoLabel.TextWrapped = true
local spinButton = Instance.new("TextButton")
spinButton.Position = UDim2.new(0, 240, 0, 116)
spinButton.Size = UDim2.new(1, -260, 0, 66)
spinButton.BackgroundColor3 = Color3.fromRGB(70, 160, 90)
spinButton.BorderSizePixel = 0
spinButton.Text = "GIRAR A ROLETA"
spinButton.TextColor3 = WHITE
spinButton.Font = Enum.Font.GothamBold
spinButton.TextSize = 26
spinButton.ZIndex = 7
spinButton.Parent = forgePanel
local spinCorner = Instance.new("UICorner")
spinCorner.CornerRadius = UDim.new(0, 12)
spinCorner.Parent = spinButton
strokeOf(spinButton, GOLD, 2)
local spinResultLabel = label(forgePanel, "Pecas equipadas somam dano na sua arma.",
	UDim2.new(0, 240, 0, 192), UDim2.new(1, -260, 0, 64), 16,
	Color3.fromRGB(255, 235, 170))
spinResultLabel.ZIndex = 6
spinResultLabel.TextWrapped = true

-- v6.3: roleta travada do clique ate a roda parar (~3s no total).
-- Cliques durante o giro sao ignorados, o botao desabilita e so existe
-- UM tween por vez (antes os tweens se cancelavam e abria instantaneo).
local wheelSpinning = false
local spinToken = 0
local spinStartedAt = 0
local spinTween = nil
local SPIN_MIN_SECONDS = 3.0

local function setSpinButton(spinning)
	spinButton.Active = not spinning
	spinButton.AutoButtonColor = not spinning
	spinButton.BackgroundColor3 = spinning
		and Color3.fromRGB(90, 95, 110) or Color3.fromRGB(70, 160, 90)
	spinButton.Text = spinning and "GIRANDO..." or "GIRAR A ROLETA"
end

local function unlockSpin(token)
	if token ~= spinToken then return end
	wheelSpinning = false
	spinTween = nil
	setSpinButton(false)
end

spinButton.MouseButton1Click:Connect(function()
	if wheelSpinning then return end
	wheelSpinning = true
	spinToken += 1
	local token = spinToken
	spinStartedAt = os.clock()
	setSpinButton(true)
	spinResultLabel.Text = "Girando a roleta..."
	spinResultLabel.TextColor3 = Color3.fromRGB(255, 235, 170)
	-- giro de antecipacao (um tween so; a parada final cancela este)
	spinTween = TweenService:Create(wheel,
		TweenInfo.new(SPIN_MIN_SECONDS, Enum.EasingStyle.Quad,
			Enum.EasingDirection.InOut),
		{ Rotation = wheel.Rotation + 1080 })
	spinTween:Play()
	V6ActionRemote:FireServer("spin")
	task.delay(6, function()
		if wheelSpinning and token == spinToken then
			-- sem premio (ex.: sem ouro): destrava e avisa
			if spinTween then spinTween:Cancel() end
			unlockSpin(token)
			spinResultLabel.Text = "Nao girou (ouro insuficiente?). Tente de novo!"
		end
	end)
end)

local function spinWheelToTier(tier, prize)
	if not wheelSpinning then
		-- premio sem giro (craft/admin): so mostra, nao mexe na roda
		spinResultLabel.Text = "Voce ganhou: " .. prize.Name .. " "
			.. prize.Rarity .. " (+" .. (prize.Power or 0)
			.. " dano) - equipe na lista abaixo!"
		spinResultLabel.TextColor3 = rarityColor(prize.Rarity)
		uiBurst(rarityColor(prize.Rarity), 24)
		return
	end
	local token = spinToken
	-- a revelacao so acontece depois de ~3s de giro, desacelerando
	local elapsed = os.clock() - spinStartedAt
	local settleSeconds = math.max(0.9, SPIN_MIN_SECONDS - elapsed)
	if spinTween then spinTween:Cancel() end
	local current = wheel.Rotation
	-- v6.4: o segmento do tier 1 nasce no topo (angulo 0) e cada tier
	-- soma 45 graus no sentido horario; pra parar sob o ponteiro do
	-- topo, a roda gira o contrario: -(tier - 1) * 45 (mod 360).
	local target = -(tier - 1) * 45
	while target < current + 720 do
		target += 360
	end
	spinTween = TweenService:Create(wheel,
		TweenInfo.new(settleSeconds, Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out),
		{ Rotation = target })
	spinTween.Completed:Connect(function(playbackState)
		if playbackState ~= Enum.PlaybackState.Completed then return end
		if token ~= spinToken then return end
		unlockSpin(token)
		spinResultLabel.Text = "Voce ganhou: " .. prize.Name .. " "
			.. prize.Rarity .. " (+" .. (prize.Power or 0)
			.. " dano) - equipe na lista abaixo!"
		spinResultLabel.TextColor3 = rarityColor(prize.Rarity)
		uiBurst(rarityColor(prize.Rarity), 24)
	end)
	spinTween:Play()
end

local SKILL_ICONS = {
	dano1 = "sword", vida1 = "armor", ouro1 = "crate", xp1 = "gem",
	crit1 = "dagger", mana1 = "mana", vel1 = "boots", cd1 = "bow", dano2 = "axe",
}
local BONUS_PT = {
	Damage = "dano", Gold = "ouro", XP = "XP", Health = "HP",
	Mana = "mana", Speed = "velocidade",
}

local rebirthArmed = false
local function renderV6()
	v6Info.Text = "Mundo " .. (v6State.WorldUnlocked or 1) .. "/7 | Forca "
		.. (v6State.Training or 0) .. " | Renascer x" .. (v6State.Rebirths or 0)

	-- Arvore + renascer
	clearRows(treeScroll)
	sectionLabel(treeScroll, "Compre com o ouro dos monstros (clique no no):")
	for _, node in ipairs(Data.SkillNodes) do
		local rank = v6State.Skills[node.Id] or 0
		local cost = node.BaseCost * (rank + 1)
		local title = node.Name .. "  [" .. rank .. "/" .. node.MaxRank .. "]"
		local subtitle = node.Desc
		if rank >= node.MaxRank then
			subtitle = subtitle .. "  -  RANK MAXIMO"
		elseif node.Requires and (v6State.Skills[node.Requires] or 0) < 1 then
			subtitle = subtitle .. "  -  TRANCADO: compre o no anterior"
		else
			subtitle = subtitle .. "  -  clique: " .. cost .. " ouro"
		end
		local iconColor = rank >= node.MaxRank and GOLD
			or (rank > 0 and Color3.fromRGB(80, 220, 110) or Color3.fromRGB(150, 155, 180))
		rowButton(treeScroll, SKILL_ICONS[node.Id] or "gem", iconColor,
			title, subtitle, nil, function()
				V6ActionRemote:FireServer("buySkill", node.Id)
			end)
	end
	sectionLabel(treeScroll, "Renascer (prestigio):")
	local rebirthTitle = rebirthArmed and "CONFIRMAR RENASCER? Clique de novo!"
		or ("RENASCER  (atual: x" .. (v6State.Rebirths or 0) .. ")")
	local rebirthSub = "Zera nivel/ouro/itens/pecas/arvore/treino/mundos. "
		.. "PETS FICAM. +50% dano e ouro pra sempre. Precisa nivel 25 ou Mundo 3."
	rowButton(treeScroll, "gem", GOLD, rebirthTitle, rebirthSub,
		Color3.fromRGB(255, 220, 130), function()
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
	rowButton(petsScroll, "pet", GREEN, "EQUIPAR MELHORES PETS",
		"Um clique: equipa os 3 pets mais fortes, sem ler nada!",
		Color3.fromRGB(160, 255, 190), function()
			V6ActionRemote:FireServer("equipBestPets")
		end, { Badge = "1 CLIQUE", BadgeColor = GREEN, Highlight = true })
	sectionLabel(petsScroll, "Ovos: compre, choque e equipe ate 3 pets:")
	local eggColors = {
		Color3.fromRGB(255, 230, 200), Color3.fromRGB(150, 215, 255),
		Color3.fromRGB(255, 200, 90),
	}
	for i, egg in ipairs(Data.Eggs) do
		local count = v6State.Eggs[i] or 0
		rowButton(petsScroll, "egg", eggColors[i] or GOLD,
			egg.Name .. "  -  " .. egg.Price .. " ouro",
			"Voce tem " .. count .. " guardado(s). Clique pra comprar outro.",
			Color3.fromRGB(255, 230, 170), function()
				V6ActionRemote:FireServer("buyEgg", i)
			end)
		if count > 0 then
			rowButton(petsScroll, "pet", Color3.fromRGB(160, 255, 190),
				"CHOCAR " .. egg.Name .. " (" .. count .. ")",
				"Clique pra chocar: sai um pet com raridade e bonus!",
				Color3.fromRGB(160, 255, 190), function()
					V6ActionRemote:FireServer("hatch", i)
				end)
		end
	end
	local equippedPets = {}
	for i, pet in ipairs(v6State.Pets) do
		if pet.Equipped then
			table.insert(equippedPets, { Pet = pet, Index = i })
		end
	end
	sectionLabel(petsScroll, "PETS EQUIPADOS (" .. #equippedPets
		.. "/3) - clique num cartao pra desequipar:")
	rowOrder += 1
	local petSlots = frame(petsScroll, "PetSlots", UDim2.new(0, 0, 0, 0),
		UDim2.new(1, -14, 0, 104), Color3.fromRGB(26, 44, 34))
	petSlots.LayoutOrder = rowOrder
	petSlots.ZIndex = 6
	strokeOf(petSlots, GREEN, 2)
	for slotIdx = 1, 3 do
		local entry = equippedPets[slotIdx]
		local card = Instance.new("TextButton")
		card.Name = "PetSlot" .. slotIdx
		card.Position = UDim2.new(0, 10 + (slotIdx - 1) * 202, 0, 8)
		card.Size = UDim2.new(0, 192, 0, 88)
		card.BackgroundColor3 = entry and GREEN_DARK or DARK
		card.BorderSizePixel = 0
		card.Text = ""
		card.AutoButtonColor = entry ~= nil
		card.ZIndex = 7
		card.Parent = petSlots
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 8)
		cc.Parent = card
		local slotL = label(card, "PET " .. slotIdx, UDim2.new(0, 8, 0, 4),
			UDim2.new(1, -16, 0, 18), 12, GOLD)
		slotL.ZIndex = 8
		if entry then
			local pet = entry.Pet
			local petColor = pet.Color
				and Color3.fromRGB(pet.Color[1], pet.Color[2], pet.Color[3])
				or rarityColor(pet.Rarity)
			strokeOf(card, GREEN, 3)
			iconBox(card, "pet", 10, 26, 52, petColor).ZIndex = 8
			local nm = label(card, pet.Name .. " " .. pet.Rarity,
				UDim2.new(0, 70, 0, 24), UDim2.new(1, -76, 0, 34), 14,
				rarityColor(pet.Rarity))
			nm.TextWrapped = true
			nm.ZIndex = 8
			local bn = label(card, "+" .. pet.Bonus .. " "
				.. (BONUS_PT[pet.BonusKind] or pet.BonusKind) .. " - seguindo voce",
				UDim2.new(0, 70, 0, 58), UDim2.new(1, -76, 0, 26), 12,
				Color3.fromRGB(160, 255, 190))
			bn.TextWrapped = true
			bn.ZIndex = 8
			local index = entry.Index
			card.MouseButton1Click:Connect(function()
				V6ActionRemote:FireServer("togglePet", index)
			end)
		else
			strokeOf(card, Color3.fromRGB(90, 95, 120), 1)
			iconBox(card, "egg", 10, 26, 52, Color3.fromRGB(110, 115, 140)).ZIndex = 8
			local em = label(card, "vazio - equipe um pet da lista abaixo",
				UDim2.new(0, 70, 0, 30), UDim2.new(1, -76, 0, 40), 13,
				Color3.fromRGB(150, 155, 180))
			em.TextWrapped = true
			em.ZIndex = 8
		end
	end
	sectionLabel(petsScroll, "Seus pets (verde = equipado; clique pra equipar/desequipar):")
	if #v6State.Pets == 0 then
		sectionLabel(petsScroll, "Nenhum pet ainda. Compre um ovo acima e choque!")
	end
	for i, pet in ipairs(v6State.Pets) do
		local petColor = pet.Color
			and Color3.fromRGB(pet.Color[1], pet.Color[2], pet.Color[3])
			or rarityColor(pet.Rarity)
		rowButton(petsScroll, "pet", petColor,
			pet.Name .. " " .. pet.Rarity,
			"Bonus: +" .. pet.Bonus .. " " .. (BONUS_PT[pet.BonusKind] or pet.BonusKind)
				.. (pet.Equipped and "  -  seguindo voce (clique pra desequipar)"
					or "  -  clique pra equipar"),
			rarityColor(pet.Rarity), function()
				V6ActionRemote:FireServer("togglePet", i)
			end, { Badge = pet.Equipped and "EQUIPADO" or "EQUIPAR",
				BadgeColor = pet.Equipped and GREEN or GOLD,
				Highlight = pet.Equipped })
	end

	-- Forja: roleta (acima) + pecas equipadas + lista + craft
	if (v6State.FreeSpinIn or 0) <= 0 then
		spinInfoLabel.Text = "Giro GRATIS pronto! (novo gratis a cada 2 min)"
		spinInfoLabel.TextColor3 = Color3.fromRGB(160, 255, 190)
	else
		spinInfoLabel.Text = "Giro: 300 ouro (gratis em "
			.. math.ceil(v6State.FreeSpinIn) .. "s)"
		spinInfoLabel.TextColor3 = Color3.fromRGB(255, 215, 110)
	end
	clearRows(forgeScroll)
	rowButton(forgeScroll, "sword", GREEN, "EQUIPAR MELHORES PECAS",
		"Um clique: equipa a peca mais forte de cada espaco, sem ler nada!",
		Color3.fromRGB(160, 255, 190), function()
			V6ActionRemote:FireServer("equipBestParts")
		end, { Badge = "1 CLIQUE", BadgeColor = GREEN, Highlight = true })
	local partsTotal = 0
	for _, slotDef in ipairs(Data.PartSlots) do
		local p = v6State.EquippedParts[slotDef.Slot]
		if p then partsTotal += (p.Power or 0) end
	end
	sectionLabel(forgeScroll, "PECAS EQUIPADAS (1 por espaco) - total: +"
		.. partsTotal .. " dano. Clique pra desequipar:")
	for _, slotDef in ipairs(Data.PartSlots) do
		local part = v6State.EquippedParts[slotDef.Slot]
		if part then
			-- acha o indice da peca equipada na lista pra poder desequipar
			local equippedIndex
			for i, p in ipairs(v6State.Parts) do
				if p.Equipped and p.Slot == slotDef.Slot then equippedIndex = i end
			end
			rowButton(forgeScroll, iconKindFor(part), rarityColor(part.Rarity),
				slotDef.Slot .. ": " .. part.Name .. " " .. part.Rarity,
				"+" .. part.Power .. " dano - clique pra DESEQUIPAR",
				rarityColor(part.Rarity), function()
					if equippedIndex then
						V6ActionRemote:FireServer("equipPart", equippedIndex)
					end
				end, { Badge = "EQUIPADA", BadgeColor = GREEN, Highlight = true })
		else
			rowButton(forgeScroll, iconKindFor({ Name = slotDef.Slot, Slot = slotDef.Slot }),
				Color3.fromRGB(120, 125, 150),
				slotDef.Slot .. ": nada equipado",
				"Gire a roleta pra ganhar uma peca deste espaco",
				Color3.fromRGB(170, 175, 200), function() end,
				{ Badge = "VAZIO", BadgeColor = Color3.fromRGB(150, 155, 180) })
		end
	end
	sectionLabel(forgeScroll, "Suas pecas (verde = equipada; clique pra equipar/desequipar):")
	if #v6State.Parts == 0 then
		sectionLabel(forgeScroll, "Nenhuma peca ainda. Aperte GIRAR A ROLETA acima!")
	end
	for i, part in ipairs(v6State.Parts) do
		-- v6.2: servidor manda part.Equipped (comparar tabelas pela rede
		-- nao funciona: viram copias separadas)
		local equipped = part.Equipped == true
		local current = v6State.EquippedParts[part.Slot]
		local compare
		if equipped then
			compare = "clique pra DESEQUIPAR"
		elseif not current then
			compare = "espaco vazio: equipa direto"
		else
			local d = (part.Power or 0) - (current.Power or 0)
			compare = "vs equipada: " .. (d >= 0 and "+" or "") .. d .. " dano"
		end
		rowButton(forgeScroll, iconKindFor(part), rarityColor(part.Rarity),
			part.Name .. " " .. part.Rarity,
			"Espaco " .. part.Slot .. "  -  +" .. part.Power .. " dano  -  " .. compare,
			rarityColor(part.Rarity), function()
				V6ActionRemote:FireServer("equipPart", i)
			end, { Badge = equipped and "EQUIPADA" or "EQUIPAR",
				BadgeColor = equipped and GREEN or GOLD, Highlight = equipped })
		rowButton(forgeScroll, "gem", Color3.fromRGB(200, 200, 220),
			"Craft: fundir 3x " .. part.Slot .. " " .. part.Rarity,
			"Vira 1 peca da raridade acima (precisa ter 3 iguais)",
			Color3.fromRGB(200, 200, 220), function()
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
V6ResultRemote.OnClientEvent:Connect(function(kind, prize, source)
	if type(prize) ~= "table" then return end
	local color = rarityColor(prize.Rarity)
	if kind == "part" then
		-- a roda gira e para no segmento da raridade ganha (so no giro;
		-- craft mostra o premio sem empilhar animacao na roda)
		if not forgePanel.Visible then forgePanel.Visible = true end
		if source == "combine" and not wheelSpinning then
			spinResultLabel.Text = "Craft pronto: " .. prize.Name .. " "
				.. prize.Rarity .. " (+" .. (prize.Power or 0) .. " dano)!"
			spinResultLabel.TextColor3 = color
			uiBurst(color, 24)
		else
			spinWheelToTier(prize.Tier or 1, prize)
		end
	elseif kind == "pet" then
		task.spawn(function()
			for i = 1, 10 do
				local fake = Data.Rarities[math.random(1, #Data.Rarities)]
				spinLabel.Text = "Chocando o ovo... " .. fake.Name
				spinLabel.TextColor3 = rarityColor(fake.Name)
				task.wait(0.07 + i * 0.012)
			end
			spinLabel.Text = ""
			revealStripe.BackgroundColor3 = color
			revealCrate.Text = "O ovo chocou!"
			revealRarity.Text = string.upper(prize.Rarity) .. "!"
			revealRarity.TextColor3 = color
			revealName.Text = prize.Name
			for _, child in ipairs(revealIcon:GetChildren()) do
				if not child:IsA("UICorner") then child:Destroy() end
			end
			strokeOf(revealIcon, color, 4)
			local petColor = prize.Color
				and Color3.fromRGB(prize.Color[1], prize.Color[2], prize.Color[3])
				or color
			drawIcon(revealIcon, "pet", 80, 80, 148, petColor)
			revealStats.Text = "Pet novo! Bonus: +" .. (prize.Bonus or 0) .. " "
				.. (BONUS_PT[prize.BonusKind] or prize.BonusKind or "")
				.. "\nEquipe no painel Pets (tecla P)"
			revealPanel.Visible = true
			uiBurst(color, 26)
			checkPanel(revealPanel, "RevelacaoPet")
		end)
	end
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
		checkPanel(panel, text)
	end)
end
v6Button("Arvore (T)", -126, treePanel)
v6Button("Pets (P)", -246, petsPanel)
v6Button("Forja (K)", -366, forgePanel)

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then return end
	local panel, panelName
	if input.KeyCode == Enum.KeyCode.T then
		panel, panelName = treePanel, "Arvore"
	elseif input.KeyCode == Enum.KeyCode.P then
		panel, panelName = petsPanel, "Pets"
	elseif input.KeyCode == Enum.KeyCode.K then
		panel, panelName = forgePanel, "Forja"
	else
		return
	end
	panel.Visible = not panel.Visible
	renderV6()
	checkPanel(panel, panelName)
end)

renderV6()


----------------------------------------------------------------------
-- ADM (tecla F8; F9 e o console do Roblox): painel so aparece pro
-- dono do jogo ou no Studio. Servidor confere de novo em cada acao.
----------------------------------------------------------------------
local isAdminClient = player.UserId == game.CreatorId
	or RunService:IsStudio()
if isAdminClient then
	local adminPanel, adminScroll = v6Panel("ADM",
		"ADM do dono (F8 fecha) - F9 e o console do Roblox")
	local function adminRow(icon, color, title, subtitle, action, arg)
		rowButton(adminScroll, icon, color, title, subtitle, nil, function()
			AdminRemote:FireServer(action, arg)
		end)
	end
	local function renderAdmin()
		clearRows(adminScroll)
		sectionLabel(adminScroll, "Progresso:")
		adminRow("crown", GOLD, "Liberar TUDO",
			"Todos os herois + todos os mundos", "unlockAll")
		adminRow("gem", Color3.fromRGB(170, 110, 255), "+10 niveis",
			"Sobe 10 niveis de uma vez", "level10")
		adminRow("crate", Color3.fromRGB(255, 215, 110), "+100.000 ouro",
			"Pra testar loja, ovos e arvore", "gold")
		adminRow("gem", Color3.fromRGB(205, 170, 255), "XP cheio",
			"Enche a barra e sobe 1 nivel", "xpfull")
		adminRow("egg", Color3.fromRGB(255, 200, 90), "Dar ovo + pet",
			"+1 Ovo Ancestral e 1 pet aleatorio", "eggpet")
		adminRow("shield", Color3.fromRGB(120, 255, 150),
			"Invencivel liga/desliga",
			"Monstros nao te dao dano", "god")
		adminRow("sword", Color3.fromRGB(255, 110, 110),
			"Matar monstros proximos",
			"Derrota todos num raio de 70 studs", "killNear")
		adminRow("gem", Color3.fromRGB(255, 220, 130), "Girar roleta gratis",
			"Ganha uma peca sem custo (abre a Forja)", "spin")
		sectionLabel(adminScroll, "Teleportar:")
		adminRow("cape", Color3.fromRGB(200, 205, 225), "Vila do Paulo",
			"Volta pra praca da fonte", "teleport", 0)
		for i, island in ipairs(Data.Islands) do
			local mc = island.MonsterColor
			adminRow("gem", Color3.fromRGB(mc[1], mc[2], mc[3]),
				"Mundo " .. i .. ": " .. island.Name,
				"Teleporta pro inicio do caminho", "teleport", i)
		end
	end
	renderAdmin()
	local admButton = Instance.new("TextButton")
	admButton.Position = UDim2.new(1, -126, 0, 120)
	admButton.Size = UDim2.new(0, 110, 0, 44)
	admButton.BackgroundColor3 = Color3.fromRGB(120, 40, 50)
	admButton.BorderSizePixel = 0
	admButton.Text = "ADM (F8)"
	admButton.TextColor3 = WHITE
	admButton.Font = Enum.Font.GothamBold
	admButton.TextSize = 16
	admButton.Parent = gui
	local admCorner = Instance.new("UICorner")
	admCorner.CornerRadius = UDim.new(0, 8)
	admCorner.Parent = admButton
	strokeOf(admButton, GOLD, 2)
	admButton.MouseButton1Click:Connect(function()
		adminPanel.Visible = not adminPanel.Visible
		if adminPanel.Visible then renderAdmin() end
		checkPanel(adminPanel, "ADM")
	end)
	UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == Enum.KeyCode.F8 then
			adminPanel.Visible = not adminPanel.Visible
			if adminPanel.Visible then renderAdmin() end
			checkPanel(adminPanel, "ADM")
		end
	end)
end
