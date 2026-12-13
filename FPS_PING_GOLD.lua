local shared = odh_shared_plugins

if not shared or type(shared.CreateTab) ~= "function" then
	warn("[MM2 Performance Monitor] Current ODH API not available.")
	return
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Terrain = Workspace:FindFirstChildOfClass("Terrain")

local isEnabled = false
local isFpsBoostEnabled = false

local updateConnection = nil
local boostThread = nil

local originalGlobalShadows = Lighting.GlobalShadows
local originalOutdoorAmbient = Lighting.OutdoorAmbient

local originalTerrainSettings = nil

if Terrain then
	originalTerrainSettings = {
		WaterWaveSize = Terrain.WaterWaveSize,
		WaterWaveSpeed = Terrain.WaterWaveSpeed,
		WaterReflectance = Terrain.WaterReflectance,
		WaterTransparency = Terrain.WaterTransparency
	}
end

----------------------------------------------------------------------
-- TEMA DORADO METALICO
----------------------------------------------------------------------

local GOLD_DARK = Color3.fromRGB(110, 74, 8)
local GOLD_MID = Color3.fromRGB(205, 150, 20)
local GOLD_LIGHT = Color3.fromRGB(255, 211, 60)
local GOLD_SHINE = Color3.fromRGB(255, 244, 190)

local COPPER_DARK = Color3.fromRGB(140, 60, 15)
local COPPER_LIGHT = Color3.fromRGB(255, 140, 60)
local COPPER_SHINE = Color3.fromRGB(255, 205, 150)

local CARD_WIDTH = 170
local CARD_HEIGHT = 34
local CARD_SPACING = 12

-- Borde: degradado dorado que gira alrededor de la tarjeta
local BORDER_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, GOLD_DARK),
	ColorSequenceKeypoint.new(0.25, GOLD_LIGHT),
	ColorSequenceKeypoint.new(0.5, GOLD_SHINE),
	ColorSequenceKeypoint.new(0.75, GOLD_LIGHT),
	ColorSequenceKeypoint.new(1, GOLD_DARK),
})

-- Fondo: negro con un leve tinte dorado arriba
local BACKGROUND_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 26, 6)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 10, 10)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
})

-- Texto "bueno": oro metalico con reflejo que barre
local TEXT_GOOD_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, GOLD_MID),
	ColorSequenceKeypoint.new(0.35, GOLD_LIGHT),
	ColorSequenceKeypoint.new(0.5, GOLD_SHINE),
	ColorSequenceKeypoint.new(0.65, GOLD_LIGHT),
	ColorSequenceKeypoint.new(1, GOLD_MID),
})

-- Texto "malo" (ping alto / FPS bajos): cobre/ambar metalico
local TEXT_BAD_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, COPPER_DARK),
	ColorSequenceKeypoint.new(0.35, COPPER_LIGHT),
	ColorSequenceKeypoint.new(0.5, COPPER_SHINE),
	ColorSequenceKeypoint.new(0.65, COPPER_LIGHT),
	ColorSequenceKeypoint.new(1, COPPER_DARK),
})

-- Franja de brillo diagonal (transparente salvo en el centro)
local SHINE_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.40, 1),
	NumberSequenceKeypoint.new(0.50, 0.6),
	NumberSequenceKeypoint.new(0.60, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local activeCards = {}

----------------------------------------------------------------------
-- PING (ida y vuelta, como el de las estadisticas de Roblox)
----------------------------------------------------------------------

local Stats = game:GetService("Stats")

-- Umbral de "ping bueno" (ahora es ida y vuelta, por eso es mayor que 80)
local PING_GOOD_MAX = 120

local pingStatsItem = nil

local function getPing()
	-- 1) Metodo principal: "Data Ping" de las estadisticas de red (RTT en ms)
	if not pingStatsItem or not pingStatsItem.Parent then
		local found, item = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]
		end)

		pingStatsItem = found and item or nil
	end

	if pingStatsItem then
		local ok, value = pcall(function()
			return pingStatsItem:GetValue()
		end)

		if ok and type(value) == "number" and value > 0 then
			return math.floor(value + 0.5)
		end
	end

	-- 2) Respaldo: GetNetworkPing() es solo la ida, asi que se duplica
	local ok, oneWay = pcall(function()
		return LocalPlayer:GetNetworkPing()
	end)

	if ok and type(oneWay) == "number" then
		return math.floor(oneWay * 2000 + 0.5)
	end

	return 0
end

local function new(className, properties, parent)
	local instance = Instance.new(className)

	for key, value in pairs(properties) do
		instance[key] = value
	end

	instance.Parent = parent

	return instance
end

local function smoothstep(x)
	x = math.clamp(x, 0, 1)

	return x * x * (3 - 2 * x)
end

local function createSparkle(parent, xScale, yScale, phase)
	local sparkle = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(xScale, yScale),
		Size = UDim2.fromOffset(4, 4),
		Rotation = 45,
		BackgroundColor3 = GOLD_SHINE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, parent)

	return {
		frame = sparkle,
		phase = phase,
	}
end

local function createCard(parent, title, yOffset, phase)
	-- Contenedor sin fondo (permite que el resplandor sobresalga)
	local holder = new("Frame", {
		Name = title .. "_Card",
		BackgroundTransparency = 1,
		Position = UDim2.new(0.75, 0, 0, yOffset),
		Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT),
	}, parent)

	-- Resplandor dorado que pulsa detras de la tarjeta
	local glow = new("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 10, 1, 10),
		BackgroundColor3 = GOLD_MID,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, holder)

	new("UICorner", { CornerRadius = UDim.new(0, 11) }, glow)

	-- Cuerpo negro de la tarjeta
	local body = new("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, holder)

	new("UICorner", { CornerRadius = UDim.new(0, 8) }, body)

	new("UIGradient", {
		Color = BACKGROUND_SEQUENCE,
		Rotation = 90,
	}, body)

	-- Borde dorado animado (UIGradient dentro de UIStroke)
	local stroke = new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, body)

	local borderGradient = new("UIGradient", {
		Color = BORDER_SEQUENCE,
	}, stroke)

	-- Brillo diagonal que cruza la tarjeta
	local shine = new("Frame", {
		Name = "Shine",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = GOLD_SHINE,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, body)

	new("UICorner", { CornerRadius = UDim.new(0, 8) }, shine)

	local shineGradient = new("UIGradient", {
		Transparency = SHINE_TRANSPARENCY,
		Rotation = 25,
		Offset = Vector2.new(-1, 0),
	}, shine)

	-- Titulo (PING / FPS) con sombra
	local titleShadow = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 11, 0, 1),
		Size = UDim2.new(0.4, 0, 1, 0),
		Font = Enum.Font.GothamBlack,
		Text = title,
		TextColor3 = Color3.fromRGB(35, 22, 0),
		TextTransparency = 0.3,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, body)

	local titleLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(0.4, 0, 1, 0),
		Font = Enum.Font.GothamBlack,
		Text = title,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	}, body)

	local titleGradient = new("UIGradient", {
		Color = TEXT_GOOD_SEQUENCE,
		Rotation = 20,
	}, titleLabel)

	-- Valor (Ping / FPS) con sombra
	local valueShadow = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.35, 0, 0, 1),
		Size = UDim2.new(0.65, -9, 1, 0),
		Font = Enum.Font.Code,
		Text = "...",
		TextColor3 = Color3.fromRGB(35, 22, 0),
		TextTransparency = 0.3,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, body)

	local valueLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.35, 0, 0, 0),
		Size = UDim2.new(0.65, -10, 1, 0),
		Font = Enum.Font.Code,
		Text = "...",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
	}, body)

	local valueGradient = new("UIGradient", {
		Color = TEXT_GOOD_SEQUENCE,
		Rotation = 20,
	}, valueLabel)

	-- Destellos pequenos que parpadean
	local sparkles = {
		createSparkle(body, 0.06, 0.2, phase),
		createSparkle(body, 0.93, 0.78, phase + 2.1),
		createSparkle(body, 0.5, 0.88, phase + 4.2),
	}

	return {
		holder = holder,
		glow = glow,
		stroke = stroke,
		borderGradient = borderGradient,
		shineGradient = shineGradient,
		titleGradient = titleGradient,
		valueGradient = valueGradient,
		valueLabel = valueLabel,
		valueShadow = valueShadow,
		sparkles = sparkles,
		phase = phase,
		isGood = true,
	}
end

local function setCardValue(card, text, isGood)
	card.valueLabel.Text = text
	card.valueShadow.Text = text

	if card.isGood ~= isGood then
		card.isGood = isGood

		local sequence = isGood and TEXT_GOOD_SEQUENCE or TEXT_BAD_SEQUENCE

		card.valueGradient.Color = sequence
		card.titleGradient.Color = sequence
	end
end

-- Opciones de rendimiento (se controlan desde el menu)
local isBorderFrozen = false
local areEffectsFrozen = false

-- Borde: rotacion del degradado + pulso del grosor
local function animateBorder(card, t)
	card.borderGradient.Rotation = (t * 90 + card.phase * 60) % 360
	card.stroke.Thickness = 2 + 0.4 * (0.5 + 0.5 * math.sin(t * 2.4 + card.phase))
end

-- Deja el borde quieto (dorado estatico, sin consumo por frame)
local function freezeBorder(card)
	card.borderGradient.Rotation = 35
	card.stroke.Thickness = 2
end

-- Efectos: brillo diagonal, reflejo del texto, resplandor y destellos
local function animateEffects(card, t)
	local phase = card.phase

	-- Brillo diagonal: barre la tarjeta y descansa un momento
	local cycle = (t + phase * 0.8) % 3.4
	local sweepX = 1

	if cycle < 1.2 then
		sweepX = -1 + 2 * smoothstep(cycle / 1.2)
	end

	card.shineGradient.Offset = Vector2.new(sweepX, 0)

	-- Reflejo que recorre el texto
	local textX = ((t * 0.55 + phase * 0.4) % 2) - 1
	local textOffset = Vector2.new(textX, 0)

	card.valueGradient.Offset = textOffset
	card.titleGradient.Offset = textOffset

	-- Resplandor pulsa suavemente
	local pulse = 0.5 + 0.5 * math.sin(t * 2.4 + phase)

	card.glow.BackgroundTransparency = 0.93 - 0.07 * pulse

	-- Destellos
	for _, sparkle in ipairs(card.sparkles) do
		local s = math.max(0, math.sin(t * 2.2 + sparkle.phase))
		s = s ^ 6

		local size = 2 + 5 * s

		sparkle.frame.Size = UDim2.fromOffset(size, size)
		sparkle.frame.BackgroundTransparency = 1 - s
	end
end

-- Deja los efectos quietos: texto con reflejo centrado, sin brillo ni destellos
local function freezeEffects(card)
	card.shineGradient.Offset = Vector2.new(1, 0)
	card.valueGradient.Offset = Vector2.new(0, 0)
	card.titleGradient.Offset = Vector2.new(0, 0)
	card.glow.BackgroundTransparency = 0.92

	for _, sparkle in ipairs(card.sparkles) do
		sparkle.frame.BackgroundTransparency = 1
	end
end

----------------------------------------------------------------------
-- MONITOR
----------------------------------------------------------------------

local function destroyMonitorGui()
	if updateConnection then
		updateConnection:Disconnect()
		updateConnection = nil
	end

	activeCards = {}

	local existing = game:GetService("CoreGui"):FindFirstChild("MM2_Performance_Monitor")

	if existing then
		existing:Destroy()
	end
end

local function createMonitorGui()
	destroyMonitorGui()

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "MM2_Performance_Monitor"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 999999
	ScreenGui.Parent = game:GetService("CoreGui")

	local pingCard = createCard(ScreenGui, "PING", 45, 0)
	local fpsCard = createCard(ScreenGui, "FPS", 45 + CARD_HEIGHT + CARD_SPACING, 1.3)

	activeCards = { pingCard, fpsCard }

	-- Si las opciones de rendimiento ya estaban activas, arrancar congelado
	for _, card in ipairs(activeCards) do
		if isBorderFrozen then
			freezeBorder(card)
		end

		if areEffectsFrozen then
			freezeEffects(card)
		end
	end

	local startTime = os.clock()
	local accumulated = 0
	local frameCount = 0
	local firstUpdate = true

	updateConnection = RunService.RenderStepped:Connect(function(dt)
		if not isEnabled then
			if updateConnection then
				updateConnection:Disconnect()
				updateConnection = nil
			end

			return
		end

		local t = os.clock() - startTime

		-- Animaciones (cada frame)
		for _, card in ipairs(activeCards) do
			if not isBorderFrozen then
				animateBorder(card, t)
			end

			if not areEffectsFrozen then
				animateEffects(card, t)
			end
		end

		-- Lectura de datos (promediada para que el numero sea legible)
		accumulated += dt
		frameCount += 1

		if firstUpdate or accumulated >= 0.25 then
			firstUpdate = false

			local rawPing = getPing()

			setCardValue(pingCard, rawPing .. "ms", rawPing <= PING_GOOD_MAX)

			local fps = math.floor(frameCount / math.max(accumulated, 0.001) + 0.5)

			setCardValue(fpsCard, tostring(fps), fps >= 55)

			accumulated = 0
			frameCount = 0
		end
	end)
end

local function setMonitorEnabled(state)
	isEnabled = state == true

	if isEnabled then
		createMonitorGui()
		shared.Notify("Monitor Enabled", 2)
	else
		destroyMonitorGui()
		shared.Notify("Monitor Disabled", 2)
	end
end

local function setBorderFrozen(state)
	isBorderFrozen = state == true

	if isBorderFrozen then
		for _, card in ipairs(activeCards) do
			freezeBorder(card)
		end

		shared.Notify("Border Animation Stopped", 2)
	else
		shared.Notify("Border Animation Resumed", 2)
	end
end

local function setEffectsFrozen(state)
	areEffectsFrozen = state == true

	if areEffectsFrozen then
		for _, card in ipairs(activeCards) do
			freezeEffects(card)
		end

		shared.Notify("Shine Effects Stopped", 2)
	else
		shared.Notify("Shine Effects Resumed", 2)
	end
end

----------------------------------------------------------------------
-- FPS BOOST
----------------------------------------------------------------------

local function optimizeObject(object)
	if object:IsA("VisualEffect")
		or object:IsA("PostEffect")
		or object:IsA("Smoke")
		or object:IsA("Sparkles") then

		object.Enabled = false

	elseif object:IsA("Texture")
		or object:IsA("Decal") then

		object.Transparency = 1
	end
end

local function restoreObject(object)
	if object:IsA("VisualEffect")
		or object:IsA("PostEffect")
		or object:IsA("Smoke")
		or object:IsA("Sparkles") then

		object.Enabled = true

	elseif object:IsA("Texture")
		or object:IsA("Decal") then

		object.Transparency = 0
	end
end

local function applyFpsBoost()
	Lighting.GlobalShadows = false
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)

	if Terrain then
		Terrain.WaterWaveSize = 0
		Terrain.WaterWaveSpeed = 0
		Terrain.WaterReflectance = 0
		Terrain.WaterTransparency = 0
	end

	local objects = Workspace:GetDescendants()

	for index, object in ipairs(objects) do
		if not isFpsBoostEnabled then
			break
		end

		optimizeObject(object)

		if index % 300 == 0 then
			task.wait()
		end
	end
end

local function restoreFpsSettings()
	Lighting.GlobalShadows = originalGlobalShadows
	Lighting.OutdoorAmbient = originalOutdoorAmbient

	if Terrain and originalTerrainSettings then
		Terrain.WaterWaveSize = originalTerrainSettings.WaterWaveSize
		Terrain.WaterWaveSpeed = originalTerrainSettings.WaterWaveSpeed
		Terrain.WaterReflectance = originalTerrainSettings.WaterReflectance
		Terrain.WaterTransparency = originalTerrainSettings.WaterTransparency
	end

	local objects = Workspace:GetDescendants()

	for index, object in ipairs(objects) do
		if isFpsBoostEnabled then
			break
		end

		restoreObject(object)

		if index % 300 == 0 then
			task.wait()
		end
	end
end

local function setFpsBoostEnabled(state)
	isFpsBoostEnabled = state == true

	if boostThread then
		boostThread = nil
	end

	if isFpsBoostEnabled then
		boostThread = task.spawn(function()
			applyFpsBoost()
		end)

		shared.Notify("FPS Boost Activated", 2)
	else
		boostThread = task.spawn(function()
			restoreFpsSettings()
		end)

		shared.Notify("FPS Boost Deactivated", 2)
	end
end

----------------------------------------------------------------------
-- MENU ODH
----------------------------------------------------------------------

local tab = shared.CreateTab(
	"MM2 Performance",
	"/1188studiooficial-hash/AstroFPS-And-Ping/refs/heads/main/FPS-Ping-Icon"
)

local section = tab:AddSection(
	"MM2 PERFORMANCE MONITOR",
	"PERFORMANCE"
)

section:AddToggle("Show MM2 Monitor", function(state)
	setMonitorEnabled(state)
end)

section:AddToggle("FPS Boost", function(state)
	setFpsBoostEnabled(state)
end)

section:AddToggle("Freeze Border (Performance)", function(state)
	setBorderFrozen(state)
end)

section:AddToggle("Freeze Shine Effects (Performance)", function(state)
	setEffectsFrozen(state)
end)

section:AddParagraph(
	"Credits:",
	"Made by @shadow | Optimized for MM2"
)

print("[MM2 Performance Monitor] Loaded with current ODH API")
