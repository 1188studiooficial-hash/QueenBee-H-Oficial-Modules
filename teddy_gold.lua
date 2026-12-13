local shared = odh_shared_plugins

if not shared or type(shared.CreateTab) ~= "function" then
	warn("[Teddy] Current ODH API not available.")
	return
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local ReplicateToy = ReplicatedStorage
	:WaitForChild("Remotes")
	:WaitForChild("Extras")
	:WaitForChild("ReplicateToy")

local teddyConnection = nil
local guardConnection = nil
local teddyEnabled = false
local safeCheck = false
local lastCheck = 0
local autoGetTeddy = false

-- Límite de altura
local refY = nil          -- última altura donde el personaje estaba pisando suelo
local lastWallTime = 0    -- última vez que se detectó una pared enfrente
local heightLimitDisabled = false

-- Ventana de pase: tiempo que el glitch (equipar/desequipar) puede correr por pared
local passTime = 0.5          -- segundos que dura el glitch en cada pared
local passCooldown = 0.5      -- segundos de pausa después de la ventana antes de otro intento
local passEnd = 0
local passReadyAt = 0

-- Impulso tipo FlingMe: un solo empujón hacia el frente al empezar el pase
local flingPower = 110        -- velocidad horizontal máxima del empujón (0 = apagado)
local flingDuration = 0.23    -- segundos que dura el empujón (baja poco a poco hasta 0)
local flingDir = nil          -- dirección bloqueada al inicio del empujón
local flingStart = 0
local flingEnd = 0
local flingConnection = nil
local debugEnabled = false
local lastDebugState = nil
local lastDebugTime = 0
local maxRise = 10         -- studs que puede subir sobre refY antes de ser regresado

local function getConfig()
	return {
		fallDistance = 12,
		wallProbeDistance = 25,
		checkCooldown = 0.03,
		guardTime = 1.5 -- segundos de vigilancia de altura después de tocar una pared
	}
end

local function getRoot(character)
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function isInvalidPart(part)
	return part.CanCollide == false or part.Transparency >= 1
end

local function raycastSolid(origin, direction, ignored)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local filter = {}

	for _, object in ipairs(ignored) do
		table.insert(filter, object)
	end

	local remaining = direction.Magnitude

	if remaining <= 0 then
		return nil
	end

	local unitDirection = direction.Unit
	local currentOrigin = origin

	while remaining > 0 do
		params.FilterDescendantsInstances = filter

		local distance = math.min(remaining, 500)

		local result = workspace:Raycast(
			currentOrigin,
			unitDirection * distance,
			params
		)

		if not result then
			return nil
		end

		if not isInvalidPart(result.Instance) then
			return result
		end

		table.insert(filter, result.Instance)

		local traveled = (result.Position - currentOrigin).Magnitude + 0.01

		currentOrigin = result.Position + unitDirection * 0.01
		remaining -= traveled
	end

	return nil
end

local function getPlayerHeight(character)
	local minimum = math.huge
	local maximum = -math.huge

	for _, object in ipairs(character:GetDescendants()) do
		if object:IsA("BasePart") then
			local top = object.Position.Y + object.Size.Y / 2
			local bottom = object.Position.Y - object.Size.Y / 2

			if top > maximum then
				maximum = top
			end

			if bottom < minimum then
				minimum = bottom
			end
		end
	end

	if maximum == -math.huge or minimum == math.huge then
		return 5
	end

	return maximum - minimum
end

local function getTeddy()
	local character = LocalPlayer.Character

	if not character then
		return nil
	end

	for _, object in ipairs(character:GetChildren()) do
		if object:IsA("Tool") and object.Name:lower():find("teddy") then
			return object
		end
	end

	return nil
end

local function getWallHit(character, root)
	return raycastSolid(
		root.Position,
		root.CFrame.LookVector * 2.5,
		{character}
	)
end

local function getWallBase(character, wall, lookVector)
	local config = getConfig()

	local position = wall.Position + lookVector * config.wallProbeDistance

	local result = raycastSolid(
		position,
		-lookVector * config.wallProbeDistance,
		{character, wall.Instance}
	)

	return result and result.Position or position
end

local function isOnTopOfWall(character, wall, lookVector)
	local config = getConfig()
	local playerHeight = getPlayerHeight(character)

	local base = getWallBase(character, wall, lookVector)
	local checkPosition = base + lookVector * 1.5

	local floor = raycastSolid(
		checkPosition,
		Vector3.new(0, -config.fallDistance, 0),
		{character}
	)

	if not floor then
		return false
	end

	local ceilingCheck = raycastSolid(
		Vector3.new(
			checkPosition.X,
			floor.Position.Y + 0.1,
			checkPosition.Z
		),
		Vector3.new(0, playerHeight, 0),
		{character}
	)

	return not ceilingCheck
end

local function isFalling(character)
	local root = getRoot(character)

	return root
		and root.CFrame.UpVector:Dot(Vector3.new(0, 1, 0)) < 0.5
end

--------------------------------------------------------------------
-- Límite de altura: si sube de más, lo regresa a donde estaba
--------------------------------------------------------------------
local function guardStep()
	if not teddyEnabled or heightLimitDisabled then
		return
	end

	local character = LocalPlayer.Character
	local root = getRoot(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if not root or not humanoid then
		return
	end

	-- Mientras pisa suelo, la altura de referencia sigue al personaje
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		refY = root.Position.Y
		return
	end

	if not refY then
		return
	end

	-- Solo vigila cerca de una pared (donde ocurre el glitch)
	if tick() - lastWallTime > getConfig().guardTime then
		return
	end

	local currentY = root.Position.Y

	if currentY > refY + maxRise then
		root.CFrame = root.CFrame + Vector3.new(0, refY - currentY, 0)

		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(
			velocity.X,
			math.min(velocity.Y, 0),
			velocity.Z
		)
	end
end

-- Impulso tipo FlingMe, pero controlado: un solo empujón corto hacia el
-- frente (dirección bloqueada al inicio) que baja suave hasta 0 y nunca
-- supera flingPower. Así no sale disparado ni se queda corriendo.
local function flingStep()
	if not teddyEnabled or not flingDir then
		return
	end

	local now = tick()

	if now > flingEnd then
		return
	end

	local root = getRoot(LocalPlayer.Character)

	if not root then
		return
	end

	local duration = math.max(flingEnd - flingStart, 0.01)
	local alpha = math.clamp(1 - (now - flingStart) / duration, 0, 1)
	local targetSpeed = flingPower * alpha

	local velocity = root.AssemblyLinearVelocity
	local forwardSpeed = velocity:Dot(flingDir)

	-- solo completa lo que falta hasta la velocidad objetivo, sin pasarse
	if forwardSpeed < targetSpeed then
		root.AssemblyLinearVelocity = velocity + flingDir * (targetSpeed - forwardSpeed)
	end
end

--------------------------------------------------------------------
-- Recuperación rápida: evita quedar en ragdoll y endereza al personaje
-- para poder saltar / moverte enseguida después del empujón
--------------------------------------------------------------------
local quickRecovery = false
local recoveryConnection = nil
local recoveryHumanoid = nil
local lastUprightLook = Vector3.new(0, 0, -1)

local function setRagdollStates(humanoid, enabled)
	if not humanoid then
		return
	end

	pcall(function()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, enabled)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, enabled)
	end)
end

local function recoveryStep()
	if not teddyEnabled or not quickRecovery then
		return
	end

	local character = LocalPlayer.Character
	local root = getRoot(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if not root or not humanoid then
		return
	end

	-- personaje nuevo (respawn): vuelve a desactivar el ragdoll
	if humanoid ~= recoveryHumanoid then
		setRagdollStates(recoveryHumanoid, true)
		recoveryHumanoid = humanoid
		setRagdollStates(humanoid, false)
	end

	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local tilted = root.CFrame.UpVector.Y < 0.6
	local state = humanoid:GetState()
	local ragdolled = state == Enum.HumanoidStateType.FallingDown
		or state == Enum.HumanoidStateType.Ragdoll
		or state == Enum.HumanoidStateType.PlatformStanding

	if not tilted and not ragdolled then
		if flat.Magnitude > 0.2 then
			lastUprightLook = flat.Unit
		end

		return
	end

	-- si está boca abajo/arriba la dirección plana no sirve: usa la última buena
	if flat.Magnitude > 0.2 then
		flat = flat.Unit
	else
		flat = lastUprightLook
	end

	root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	root.AssemblyAngularVelocity = Vector3.zero

	if humanoid.PlatformStand then
		humanoid.PlatformStand = false
	end

	if ragdolled then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function startTeddy()
	if teddyConnection then
		return
	end

	local root = getRoot(LocalPlayer.Character)
	refY = root and root.Position.Y or nil

	guardConnection = RunService.Heartbeat:Connect(guardStep)
	flingConnection = RunService.Heartbeat:Connect(flingStep)
	recoveryConnection = RunService.Heartbeat:Connect(recoveryStep)

	teddyConnection = RunService.Heartbeat:Connect(function()
		if not teddyEnabled then
			return
		end

		local teddy = getTeddy()

		if not teddy then
			return
		end

		local character = LocalPlayer.Character

		if not character then
			return
		end

		local root = getRoot(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")

		if not root or not humanoid then
			return
		end

		if isFalling(character) then
			humanoid:UnequipTools()
			return
		end

		local now = tick()
		local config = getConfig()

		if now - lastCheck >= config.checkCooldown then
			lastCheck = now

			local wall = getWallHit(character, root)

			if wall then
				lastWallTime = now
			end

			safeCheck = wall ~= nil
				and isOnTopOfWall(
					character,
					wall,
					root.CFrame.LookVector
				)
		end

		if debugEnabled then
			local state = safeCheck and "SAFE - cycling"
				or (now - lastWallTime < 0.1 and "wall found, NOT safe" or "no wall")

			if state ~= lastDebugState and now - lastDebugTime > 0.4 then
				lastDebugState = state
				lastDebugTime = now
				shared.Notify("Teddy: " .. state, 1)
			end
		end

		if not safeCheck then
			return
		end

		-- Empieza una ventana de pase nueva (una por pared, con pausa después)
		if now >= passReadyAt then
			passEnd = now + passTime
			passReadyAt = passEnd + passCooldown

			-- un solo empujón al empezar la ventana
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)

			if flingPower > 0 and look.Magnitude > 0.01 then
				flingDir = look.Unit
				flingStart = now
				flingEnd = now + flingDuration
			end
		end

		-- fuera de la ventana el glitch no corre (evita quedarse atrapado en la pared)
		if now > passEnd then
			return
		end

		humanoid:UnequipTools()

		task.wait(0.06)

		if teddyEnabled and teddy.Parent then
			humanoid:EquipTool(teddy)
		end
	end)
end

local function stopTeddy()
	if teddyConnection then
		teddyConnection:Disconnect()
		teddyConnection = nil
	end

	if guardConnection then
		guardConnection:Disconnect()
		guardConnection = nil
	end

	if flingConnection then
		flingConnection:Disconnect()
		flingConnection = nil
	end

	if recoveryConnection then
		recoveryConnection:Disconnect()
		recoveryConnection = nil
	end

	-- devuelve al personaje sus estados normales
	setRagdollStates(recoveryHumanoid, true)
	recoveryHumanoid = nil

	flingDir = nil
	flingEnd = 0
	passEnd = 0
	passReadyAt = 0

	safeCheck = false
	lastCheck = 0
	refY = nil
	lastWallTime = 0
end

--------------------------------------------------------------------
-- Botón flotante (mismo tamaño y funciones, borde dorado animado)
--------------------------------------------------------------------
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("TeddyShortcut")
if oldGui then
	oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "TeddyShortcut"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "TeddyButton"
button.Size = UDim2.new(0, 35, 0, 35)
button.Position = UDim2.new(0.5, -17, 0.2, 0)
button.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
button.BackgroundTransparency = 0.4
button.Text = "off"
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.SourceSansBold
button.TextSize = 14
button.Visible = false
button.ClipsDescendants = true
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = button

-- Borde metálico dorado
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.new(1, 1, 1) -- blanco para que el degradado se vea con sus colores reales
stroke.Thickness = 2
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

local goldGradient = Instance.new("UIGradient")
goldGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(120, 80, 10)),
	ColorSequenceKeypoint.new(0.18, Color3.fromRGB(212, 160, 40)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(255, 236, 150)),
	ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 255, 235)), -- reflejo brillante
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(255, 220, 110)),
	ColorSequenceKeypoint.new(0.70, Color3.fromRGB(184, 134, 11)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(255, 215, 90)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(120, 80, 10)),
})
goldGradient.Parent = stroke

-- Destello dorado que cruza el botón cada cierto tiempo
local shine = Instance.new("Frame")
shine.Name = "Shine"
shine.Size = UDim2.fromScale(1, 1)
shine.BackgroundColor3 = Color3.fromRGB(255, 235, 160)
shine.BorderSizePixel = 0
shine.Active = false
shine.ZIndex = 2
shine.Parent = button

local shineCorner = Instance.new("UICorner")
shineCorner.CornerRadius = UDim.new(0, 8)
shineCorner.Parent = shine

local shineGradient = Instance.new("UIGradient")
shineGradient.Rotation = 30
shineGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0.00, 1),
	NumberSequenceKeypoint.new(0.42, 1),
	NumberSequenceKeypoint.new(0.50, 0.55),
	NumberSequenceKeypoint.new(0.58, 1),
	NumberSequenceKeypoint.new(1.00, 1),
})
shineGradient.Offset = Vector2.new(-1, 0)
shineGradient.Parent = shine

local spin = 0
local startClock = os.clock()
local sweepPeriod = 2.4

local animConnection = nil

local function stopBorderAnimation()
	if animConnection then
		animConnection:Disconnect()
		animConnection = nil
	end

	-- borde dorado estático, sin destello ni pulso
	goldGradient.Rotation = 45
	stroke.Thickness = 2
	shine.Visible = false
end

local function startBorderAnimation()
	if animConnection then
		return
	end

	shine.Visible = true

	animConnection = RunService.RenderStepped:Connect(function(dt)
		if not button.Visible then
			return
		end

		-- el borde gira más rápido cuando el glitch está activado
		local speed = teddyEnabled and 220 or 90
		spin = (spin + dt * speed) % 360
		goldGradient.Rotation = spin

		local phase = ((os.clock() - startClock) % sweepPeriod) / sweepPeriod
		shineGradient.Offset = Vector2.new(-1 + phase * 2, 0)

		stroke.Thickness = 2 + math.sin(os.clock() * 3) * 0.25
	end)
end

startBorderAnimation()

gui.Destroying:Connect(function()
	if animConnection then
		animConnection:Disconnect()
		animConnection = nil
	end
end)

--------------------------------------------------------------------
-- Guardado de posición del botón
--------------------------------------------------------------------
local HttpService = game:GetService("HttpService")
local SAVE_FILE = "ODH_Teddy_Pos.json"
local DEFAULT_POSITION = UDim2.new(0.5, -17, 0.2, 0)

local saveQueued = false

local function savePosition()
	if saveQueued then
		return
	end

	saveQueued = true

	task.delay(0.15, function()
		saveQueued = false

		if not writefile then
			warn("[Teddy] writefile is not available in this executor.")
			return
		end

		-- se lee la posición al momento de escribir, así queda la más reciente
		local position = button.Position

		local encodeOk, encoded = pcall(HttpService.JSONEncode, HttpService, {
			xs = position.X.Scale,
			xo = position.X.Offset,
			ys = position.Y.Scale,
			yo = position.Y.Offset,
		})

		if not encodeOk then
			warn("[Teddy] JSONEncode failed: " .. tostring(encoded))
			return
		end

		local writeOk, writeErr = pcall(writefile, SAVE_FILE, encoded)

		if not writeOk then
			warn("[Teddy] writefile failed: " .. tostring(writeErr))
		end
	end)
end

local function loadPosition()
	if not (readfile and isfile) then
		return
	end

	local existsOk, exists = pcall(isfile, SAVE_FILE)

	if not (existsOk and exists) then
		return
	end

	local readOk, raw = pcall(readfile, SAVE_FILE)

	if not readOk or type(raw) ~= "string" then
		return
	end

	local decodeOk, data = pcall(HttpService.JSONDecode, HttpService, raw)

	if not decodeOk or type(data) ~= "table" then
		return
	end

	if type(data.xs) == "number" and type(data.ys) == "number" then
		button.Position = UDim2.new(
			math.clamp(data.xs, 0, 1),
			data.xo or 0,
			math.clamp(data.ys, 0, 1),
			data.yo or 0
		)
	end
end

local function resetPosition()
	button.Position = DEFAULT_POSITION

	if delfile and isfile then
		pcall(function()
			if isfile(SAVE_FILE) then
				delfile(SAVE_FILE)
			end
		end)
	end
end

loadPosition()

local function setTeddyState(state)
	teddyEnabled = state == true

	button.Text = teddyEnabled and "on" or "off"

	if teddyEnabled then
		startTeddy()
	else
		stopTeddy()
	end
end

local dragging = false
local dragInput = nil
local dragStart = nil
local startPosition = nil
local hasDragged = false

button.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	dragging = true
	hasDragged = false
	dragStart = input.Position
	startPosition = button.Position

	input.Changed:Connect(function()
		if input.UserInputState == Enum.UserInputState.End then
			dragging = false

			if not hasDragged then
				setTeddyState(not teddyEnabled)
			else
				savePosition()
			end
		end
	end)
end)

button.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input ~= dragInput or not dragging then
		return
	end

	local delta = input.Position - dragStart

	if delta.Magnitude > 3 then
		hasDragged = true
	end

	button.Position = UDim2.new(
		startPosition.X.Scale,
		startPosition.X.Offset + delta.X,
		startPosition.Y.Scale,
		startPosition.Y.Offset + delta.Y
	)
end)

task.spawn(function()
	while task.wait(2) do
		if autoGetTeddy
			and LocalPlayer.Character
			and LocalPlayer:FindFirstChild("Backpack") then

			local hasTeddy =
				LocalPlayer.Backpack:FindFirstChild("Teddy")
				or LocalPlayer.Character:FindFirstChild("Teddy")

			if not hasTeddy then
				pcall(function()
					ReplicateToy:InvokeServer("Teddy")
				end)
			end
		end
	end
end)

--------------------------------------------------------------------
-- Menú ODH
--------------------------------------------------------------------
local tab = shared.CreateTab(
	"Teddy",
	"/1188studiooficial-hash/Astro-TeddyGold/refs/heads/main/Teddy%20Gold%20Icon"
)

local section = tab:AddSection(
	"Teddy",
	"MM2 / MMV"
)

section:AddLabel("MM2 / MMV")

section:AddToggle("Auto Get Teddy", function(state)
	autoGetTeddy = state == true
end)

section:AddToggle("Teddy Glitch", function(state)
	setTeddyState(state)
end)

section:AddToggle("Shortcut Button", function(state)
	button.Visible = state == true
end)

section:AddToggle("Stop Border Animation", function(state)
	if state then
		stopBorderAnimation()
	else
		startBorderAnimation()
	end
end)

section:AddButton("Reset Button Position", function()
	resetPosition()
	shared.Notify("Teddy button position reset.", 1)
end)

section:AddToggle("Debug Wall Detection", function(state)
	debugEnabled = state == true
	lastDebugState = nil
end)

section:AddToggle("Disable Height Limit", function(state)
	heightLimitDisabled = state == true
end)

section:AddSlider("Pass Time (ms)", 100, 3000, 500, function(value)
	passTime = value / 1000
end)

section:AddSlider("Fling Power (speed)", 0, 120, 110, function(value)
	flingPower = value
end)

section:AddSlider("Fling Duration (ms)", 100, 600, 230, function(value)
	flingDuration = value / 1000
end)

local recoveryToggle = section:AddToggle("Quick Recovery", function(state)
	quickRecovery = state == true

	if not quickRecovery and recoveryHumanoid then
		setRagdollStates(recoveryHumanoid, true)
		recoveryHumanoid = nil
	end
end)

-- viene encendido por defecto (el toggle de la API empieza apagado)
if type(recoveryToggle) == "function" then
	pcall(recoveryToggle)
end

section:AddSlider("Max Height (studs)", 3, 40, 10, function(value)
	maxRise = value
end)

section:AddParagraph(
	"Límite de altura",
	"Si sube más de Max Height sobre donde estabas parado, te regresa a esa altura. Súbelo si te corta demasiado."
)

section:AddParagraph(
	"Sometimes you can go off the map",
	"To avoid this, use it on thin walls"
)

section:AddLabel("Credits: Arkineku")

print("[Teddy] Loaded with current ODH API")
