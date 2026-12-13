--> Shiftlock Texture v3 | Plugin para Overdrive H (ODH)
--> Cambia la textura del shiftlock desde el cliente, con IDs de prueba, ID personalizado y color personalizado.

local shared = odh_shared_plugins

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

--------------------------------------------------------------------
-- CONFIGURACION
--------------------------------------------------------------------

local PRESETS = {
	["Kitten"]   = "5998624788",
	["Heart"]    = "11754490336",
	["Kitty"]    = "11351620355",
	["Star"]     = "11716557686",
	["Crucifix"] = "11767037107",
}
local PRESET_ORDER = { "Kitten", "Heart", "Kitty", "Star", "Crucifix" }

local WHITE = Color3.fromRGB(255, 255, 255)

local state = {
	enabled           = false,
	force             = false,   -- modo prueba: muestra el icono sin shiftlock
	showOriginal      = false,   -- si es true, no se oculta el icono original
	hideInFirstPerson = false,   -- si es true, no se muestra en primera persona
	fpMethod          = "auto",  -- como saber si el shiftlock esta activo en 1a persona
	imageId           = PRESETS.Kitten,
	colorEnabled      = false,
	color             = WHITE,
	size              = 28,
}

--------------------------------------------------------------------
-- GUI
--------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "ShiftLockTextureGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local okHui, hui = pcall(function()
	return gethui and gethui()
end)
local okParent = pcall(function()
	gui.Parent = (okHui and hui) or playerGui
end)
if not okParent or not gui.Parent then
	gui.Parent = playerGui
end

local icon = Instance.new("ImageLabel")
icon.Name = "ShiftLockIcono"
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Position = UDim2.fromScale(0.5, 0.5)
icon.Size = UDim2.fromOffset(state.size, state.size)
icon.BackgroundTransparency = 1
icon.ImageTransparency = 0
icon.ZIndex = 100
icon.Visible = false
icon.Parent = gui

--------------------------------------------------------------------
-- RESOLVER IMAGEN
-- Muchos IDs son de Decal y no de Image. Un ImageLabel no muestra un
-- Decal directamente, asi que se resuelve su textura real con GetObjects.
--------------------------------------------------------------------

local resolveCache = {}

local function resolveImage(id)
	if resolveCache[id] then
		return resolveCache[id]
	end

	local uri = "rbxassetid://" .. id
	local result = uri

	local ok, objs = pcall(function()
		return game:GetObjects(uri)
	end)

	if ok and type(objs) == "table" and objs[1] then
		local obj = objs[1]
		if obj:IsA("Decal") or obj:IsA("Texture") then
			if obj.Texture and obj.Texture ~= "" then
				result = obj.Texture
			end
		elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
			if obj.Image and obj.Image ~= "" then
				result = obj.Image
			end
		end
		pcall(function()
			obj:Destroy()
		end)
	end

	resolveCache[id] = result
	return result
end

--------------------------------------------------------------------
-- DETECCION DE SHIFTLOCK
--------------------------------------------------------------------

local gameSettings
pcall(function()
	gameSettings = UserSettings():GetService("UserGameSettings")
end)

local function getRotationType()
	if not gameSettings then
		return nil
	end
	local ok, rt = pcall(function()
		return gameSettings.RotationType
	end)
	return ok and rt or nil
end

-- Con margen (histeresis): al saltar la camara se aleja un instante de la
-- cabeza y no debe contarse como salir de primera persona.
local fpLatched = false
local fpExitSince = nil

local function isFirstPerson()
	local camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not camera or not head then
		return fpLatched
	end

	local dist = (camera.CFrame.Position - head.Position).Magnitude

	if dist <= 1 then
		fpLatched = true
		fpExitSince = nil
	elseif fpLatched then
		if dist > 3 then
			fpExitSince = fpExitSince or os.clock()
			if os.clock() - fpExitSince > 0.3 then
				fpLatched = false
				fpExitSince = nil
			end
		else
			fpExitSince = nil
		end
	end

	return fpLatched
end

--------------------------------------------------------------------
-- SHIFTLOCK REAL EN PRIMERA PERSONA
-- En primera persona Roblox bloquea el mouse siempre, asi que
-- MouseBehavior no sirve. Se usa el Crosshair del juego (solo visible
-- con shiftlock activo) o el estado del mouse lock nativo.
--------------------------------------------------------------------

local crosshair = nil
local lastCrosshairLookup = 0

local function getCrosshair()
	if crosshair and crosshair.Parent ~= nil then
		return crosshair
	end
	crosshair = nil

	if os.clock() - lastCrosshairLookup < 1 then
		return nil
	end
	lastCrosshairLookup = os.clock()

	local topbar = playerGui:FindFirstChild("GameTopbar")
	local c = topbar and topbar:FindFirstChild("Crosshair", true)
	if c and (c:IsA("ImageLabel") or c:IsA("ImageButton")) then
		crosshair = c
	end
	return crosshair
end

local function guiShown(obj)
	local cur = obj
	while cur and cur ~= game do
		if cur:IsA("GuiObject") then
			if not cur.Visible then
				return false
			end
		elseif cur:IsA("ScreenGui") then
			if not cur.Enabled then
				return false
			end
		end
		cur = cur.Parent
	end
	return true
end

local mouseLockController = nil
local mouseLockTried = false

local function getNativeMouseLock()
	if not mouseLockTried then
		mouseLockTried = true
		pcall(function()
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local pm = scripts and scripts:FindFirstChild("PlayerModule")
			if pm then
				mouseLockController = require(pm):GetCameras():GetMouseLockController()
			end
		end)
	end

	if not mouseLockController then
		return nil
	end

	local ok, locked = pcall(function()
		return mouseLockController:GetIsMouseLocked()
	end)
	if ok then
		return locked
	end
	return nil
end

local function isShiftlock()
	-- "and" corta en cuanto la primera condicion falla
	if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		and getRotationType() ~= Enum.RotationType.CameraRelative
	then
		return false
	end

	if state.hideInFirstPerson and isFirstPerson() then
		return false
	end

	local method = state.fpMethod

	-- El Crosshair del juego es la senal mas fiable: solo esta visible con
	-- shiftlock activo, en primera y en tercera persona (no depende de la
	-- distancia de la camara, asi que saltar no lo afecta).
	if method == "crosshair" or method == "auto" then
		local c = getCrosshair()
		if c then
			return guiShown(c)
		end
	end

	-- Sin crosshair: en primera persona se consulta el mouse lock nativo
	if method ~= "always" and isFirstPerson() then
		local locked = getNativeMouseLock()
		if locked ~= nil then
			return locked
		end
	end

	return true
end

--------------------------------------------------------------------
-- APLICAR APARIENCIA
--------------------------------------------------------------------

local function applyAppearance()
	local id = state.imageId
	icon.Size = UDim2.fromOffset(state.size, state.size)
	icon.ImageColor3 = state.colorEnabled and state.color or WHITE

	-- Se resuelve en segundo plano para no congelar el juego
	task.spawn(function()
		local img = resolveImage(id)
		if state.imageId == id and icon.Image ~= img then
			icon.Image = img
			-- Precarga la imagen para que no haya tirones al mostrarla
			pcall(function()
				ContentProvider:PreloadAsync({ icon })
			end)
		end
	end)
end

local BLANK_CURSOR = "rbxasset://textures/Blank.png"
local cursorHidden = false

-- Se llama cada frame: el juego/camara reponen el cursor original,
-- asi que hay que volver a ocultarlo constantemente.
local function setNativeCursorHidden(hide)
	if hide then
		cursorHidden = true
		if UIS.MouseIconEnabled then
			UIS.MouseIconEnabled = false
		end
		if UIS.MouseIcon ~= BLANK_CURSOR then
			UIS.MouseIcon = BLANK_CURSOR
		end
	elseif cursorHidden then
		cursorHidden = false
		UIS.MouseIconEnabled = true
		if UIS.MouseIcon == BLANK_CURSOR then
			UIS.MouseIcon = ""
		end
	end
end

--------------------------------------------------------------------
-- GUI ORIGINAL DEL JUEGO
-- Se busca UNA vez (en segundo plano, cediendo cada cierto tiempo) y se
-- guarda el resultado. Solo cuenta lo que esta realmente visible.
--------------------------------------------------------------------

local origGuis = {}      -- [instancia] = transparencia original
local hiddenNow = false
local scanning = false
local lastScanTime = 0

local function reallyVisible(obj)
	local cur = obj
	while cur and cur ~= game do
		if cur:IsA("GuiObject") then
			if not cur.Visible then
				return false
			end
		elseif cur:IsA("ScreenGui") then
			if not cur.Enabled then
				return false
			end
		end
		cur = cur.Parent
	end
	return true
end

local function scanRoot(root, center)
	local found = 0
	local ok, list = pcall(function()
		return root:GetDescendants()
	end)
	if not ok then
		return 0
	end

	for i, d in ipairs(list) do
		if i % 400 == 0 then
			task.wait()
		end

		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d ~= icon then
			local size = d.AbsoluteSize
			if size.X > 0 and size.X <= 120 and size.Y <= 120 then
				local c = d.AbsolutePosition + size / 2
				if (c - center).Magnitude <= 60
					and d.Image ~= ""
					and reallyVisible(d)
					and not d:IsDescendantOf(gui)
				then
					if origGuis[d] == nil then
						origGuis[d] = d.ImageTransparency
					end
					found = found + 1
				end
			end
		end
	end

	return found
end

-- Hay un original guardado que esta visible ahora mismo en el centro?
local function hasGoodOriginal()
	local camera = workspace.CurrentCamera
	if not camera then
		return true
	end

	local center = camera.ViewportSize / 2
	for d in pairs(origGuis) do
		if d.Parent ~= nil then
			local c = d.AbsolutePosition + d.AbsoluteSize / 2
			if (c - center).Magnitude <= 60 and reallyVisible(d) then
				return true
			end
		end
	end
	return false
end

local function scanOriginals()
	if scanning then
		return
	end
	scanning = true

	task.spawn(function()
		-- Espera a que el juego muestre su GUI original
		task.wait(0.4)

		if not hasGoodOriginal() and os.clock() - lastScanTime >= 3 then
			lastScanTime = os.clock()

			local camera = workspace.CurrentCamera
			if camera then
				local center = camera.ViewportSize / 2
				scanRoot(playerGui, center)
				pcall(function()
					scanRoot(game:GetService("CoreGui"), center)
				end)
			end
		end

		scanning = false
	end)
end

local function hideOriginalGuis()
	for d in pairs(origGuis) do
		if d.Parent == nil then
			origGuis[d] = nil
		elseif d.ImageTransparency ~= 1 then
			d.ImageTransparency = 1
		end
		hiddenNow = true
	end
end

local function restoreOriginalGuis()
	hiddenNow = false
	for d, t in pairs(origGuis) do
		if d.Parent ~= nil then
			pcall(function()
				d.ImageTransparency = t
			end)
		end
	end
end

-- Si el Crosshair del juego existe, se guarda directo y no hace falta escanear
local function seedCrosshair()
	local c = getCrosshair()
	if c and origGuis[c] == nil then
		origGuis[c] = c.ImageTransparency
	end
end

local function countOrig()
	local n = 0
	for _ in pairs(origGuis) do
		n = n + 1
	end
	return n
end

--------------------------------------------------------------------
-- BUCLE PRINCIPAL
--------------------------------------------------------------------

local lastActive = false

RunService.RenderStepped:Connect(function()
	local active = state.enabled and (state.force or isShiftlock())

	if active ~= lastActive then
		lastActive = active
		icon.Visible = active

		if active and not state.force then
			seedCrosshair()
			scanOriginals()
		end
	end

	local hide = active and not state.force and not state.showOriginal
	setNativeCursorHidden(hide)

	if hide then
		hideOriginalGuis()
	elseif hiddenNow then
		restoreOriginalGuis()
	end
end)

-- Precarga para evitar el pequeno bajon al activar por primera vez
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ BLANK_CURSOR })
	end)
end)

applyAppearance()

--------------------------------------------------------------------
-- UI DEL PLUGIN (ODH)
--------------------------------------------------------------------

local tab = shared.CreateTab(
	"Custom Shiftlock",
	"/1188studiooficial-hash/Custom-Shiftlock/refs/heads/main/CustomShiftlock"
)

-- Textura
local texSection = tab:AddSection("Textura", "SHIFTLOCK")

texSection:AddToggle("Activar textura personalizada", function(on)
	state.enabled = on
end)

texSection:AddDropdown("Textura de prueba", PRESET_ORDER, function(selected)
	local id = PRESETS[selected]
	if id then
		state.imageId = id
		applyAppearance()
		shared.Notify("Textura: " .. selected, 2)
	end
end)

texSection:AddSlider("Tamano", 16, 80, state.size, function(value)
	state.size = math.floor(value)
	applyAppearance()
end)

texSection:AddToggle("Ocultar en primera persona", function(on)
	state.hideInFirstPerson = on
end)

local FP_METHODS = {
	["Automatico"]             = "auto",
	["Crosshair del juego"]    = "crosshair",
	["Mouse lock nativo"]      = "mouselock",
	["Siempre en 1a persona"]  = "always",
}

texSection:AddDropdown("Deteccion en 1a persona", {
	"Automatico",
	"Crosshair del juego",
	"Mouse lock nativo",
	"Siempre en 1a persona",
}, function(selected)
	state.fpMethod = FP_METHODS[selected] or "auto"
	shared.Notify("1a persona: " .. selected, 2)
end)

texSection:AddToggle("Mostrar icono original (debajo)", function(on)
	state.showOriginal = on
end)

-- ID personalizado
local customSection = tab:AddSection("ID personalizado", "CUSTOM")

customSection:AddLabel("Escribe el ID del asset (solo numeros o rbxassetid://...)")

customSection:AddTextBox("ID de la imagen", function(text)
	local id = tostring(text or ""):match("%d+")
	if not id then
		shared.Notify("ID invalido, usa solo numeros", 3)
		return
	end

	state.imageId = id
	applyAppearance()
	shared.Notify("ID aplicado: " .. id, 2)
end)

-- Color
local colorSection = tab:AddSection("Color", "PERSONALIZADO")

colorSection:AddToggle("Permitir color personalizado", function(on)
	state.colorEnabled = on
	applyAppearance()
end)

colorSection:AddColorpicker("Color del shiftlock", WHITE, function(color)
	state.color = color
	applyAppearance()
end)

-- Diagnostico
local diagSection = tab:AddSection("Diagnostico", "PRUEBAS")

diagSection:AddToggle("Forzar mostrar icono (prueba)", function(on)
	state.force = on
end)

local diagText = diagSection:AddParagraph("Estado", "Pulsa el boton para ver el estado", true)

diagSection:AddButton("Revisar estado", function()
	local camera = workspace.CurrentCamera
	local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
	local dist = (camera and head) and string.format("%.1f", (camera.CFrame.Position - head.Position).Magnitude) or "?"

	diagText:SetValue(table.concat({
		"Textura activa: " .. tostring(state.enabled),
		"MouseBehavior: " .. tostring(UIS.MouseBehavior),
		"RotationType: " .. tostring(getRotationType()),
		"Distancia camara-cabeza: " .. dist,
		"Primera persona: " .. tostring(isFirstPerson()),
		"Shiftlock detectado: " .. tostring(isShiftlock()),
		"Icono visible: " .. tostring(icon.Visible),
		"Imagen: " .. tostring(icon.Image),
		"Cargada: " .. tostring(icon.IsLoaded),
		"GUIs originales guardados: " .. countOrig(),
		"Crosshair del juego visible: " .. (getCrosshair() and tostring(guiShown(getCrosshair())) or "no encontrado"),
		"Mouse lock nativo: " .. tostring(getNativeMouseLock()),
	}, "\n"))
end)

local origText = diagSection:AddParagraph("GUI original", "Activa el shiftlock, espera 1 s y pulsa el boton", true)

diagSection:AddButton("Ver GUI original guardado", function()
	local lines = {}
	for d in pairs(origGuis) do
		if d.Parent ~= nil then
			if #lines >= 10 then
				table.insert(lines, "...")
				break
			end
			table.insert(lines, d:GetFullName() .. " | " .. tostring(d.Image))
		end
	end

	if #lines == 0 then
		origText:SetValue("Ninguno guardado todavia")
	else
		origText:SetValue(table.concat(lines, "\n"))
	end
end)

diagSection:AddButton("Re-escanear GUI original", function()
	restoreOriginalGuis()
	for d in pairs(origGuis) do
		origGuis[d] = nil
	end
	lastScanTime = 0
	scanOriginals()
	shared.Notify("Escaneando, mantén el shiftlock activo", 3)
end)
