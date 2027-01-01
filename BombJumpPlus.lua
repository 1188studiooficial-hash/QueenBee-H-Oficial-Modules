--[[ @QBH
Name: Bomb Jump+
Author: @lzzzx
Description: Bomb jump with metallic buttons, bomb skins and custom explosion effects
Version: 2.0.0
ModuleId: lzzzx/bombjumpplus
]]

local API = QueenBeeH_API or odh_shared_plugins
if not API then return end

local hub = typeof(QueenBeeH) == "table" and QueenBeeH or nil
local modded = (hub ~= nil and hub.Mode == "MMV") or API.game_name == "Murder Mystery Modded"
if not modded and API.game_name ~= "Murder Mystery 2" then return end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer

local SAVE_FILE = "BJP_BP.json"
local CLICK_SOUND = "rbxassetid://6895079853"
local BUTTON_SOUND = "rbxassetid://3868133279"
local LAUNCH_POWER = 66 -- valor por defecto del impulso (ajustable con el slider)
local POWER_MIN, POWER_MAX = 45, 75
local BIND_SIZE = 0.25 -- tamaño de los botones (fracción del alto de la pantalla)
local TAP_MOVE, TAP_TIME = 10, 0.3

----------------------------------------------------------------------
-- Traducciones (el hub las aplica solo, según su idioma)
----------------------------------------------------------------------
if API.RegisterTranslations then
    local es = {
        ["About"] = "Acerca de",
        ["Information"] = "Información",
        ["Plugin Made by @lzzzx"] = "Plugin hecho por @lzzzx",
        ["Stop Button Animation"] = "Detener animación de los botones",
        ["Mute Button SFX"] = "Silenciar sonido de los botones",
        ["Lock Buttons"] = "Bloquear botones",
        ["Lite Effects (less lag)"] = "Efectos ligeros (menos lag)",
        ["Wait For Bomb Before Jumping"] = "Esperar la bomba antes de saltar",
        ["Ping Compensation % (0 = off)"] = "Compensación de ping % (0 = apagada)",
        ["Throw Calibration"] = "Calibración del tiro",
        ["Not measured yet"] = "Sin medir todavía",
        ["Delay"] = "Retraso",
        ["Reset Throw Calibration"] = "Reiniciar calibración del tiro",
        ["Throw calibration reset"] = "Calibración reiniciada",
        ["Enable Auto Bomb Jump"] = "Activar Bomb Jump automático",
        ["Enable Auto Gold Bomb Jump"] = "Activar Gold Bomb Jump automático",
        ["Auto-Get Fake Bomb"] = "Conseguir Fake Bomb automáticamente",
        ["Auto-Get Gold Bomb"] = "Conseguir Gold Bomb automáticamente",
        ["Skin Inspector"] = "Inspector de skins",
        ["Debug"] = "Depuración",
        ["How to use"] = "Cómo se usa",
        ["1) Press Start Inspector Log. 2) Throw each bomb. 3) Press Dump Bomb Tools. 4) Press Copy Inspector Log and send it."] =
            "1) Pulsa Iniciar registro. 2) Lanza cada bomba. 3) Pulsa Volcar herramientas. 4) Pulsa Copiar registro y envíalo.",
        ["Start Inspector Log"] = "Iniciar registro del inspector",
        ["Stop Inspector Log"] = "Detener registro del inspector",
        ["Inspector on"] = "Inspector encendido",
        ["Inspector off"] = "Inspector apagado",
        ["Dump Bomb Tools"] = "Volcar herramientas de bomba",
        ["Copy Inspector Log"] = "Copiar registro del inspector",
        ["Clear Inspector Log"] = "Borrar registro del inspector",
        ["No bomb tool found. Get the bomb first (Auto-Get or the shop)."] =
            "No se encontró ninguna bomba. Consíguela primero (Auto-Get o la tienda).",
        ["Dumped %d tool(s). Use Copy Inspector Log."] = "%d herramienta(s) volcada(s). Usa Copiar registro.",
        ["Inspector log is empty"] = "El registro está vacío",
        ["Inspector log copied (%d lines)"] = "Registro copiado (%d líneas)",
        ["No clipboard support: read the log in the console"] = "Sin portapapeles: lee el registro en la consola",
        ["Bomb Jump+ loaded"] = "Bomb Jump+ cargado",
        ["Bomb Jump+ could not save"] = "Bomb Jump+ no pudo guardar",
        ["Your executor cannot save files: button positions and throw calibration will not be kept."] =
            "Tu ejecutor no puede guardar archivos: no se conservarán la posición de los botones ni la calibración.",
    }
    local perBomb = { -- "#" = BJ o GBJ
        ["Enable # Button"] = "Activar botón #",
        ["# Launch Power"] = "Potencia de salto #",
        ["# Bomb Height Offset"] = "Altura de la bomba #",
        ["# Throw Force (low = drop, 36 = tested)"] = "Fuerza de tiro # (baja = cae, 36 = probada)",
        ["# Forward Throw % (0 = straight down)"] = "Tiro al frente # % (0 = recto abajo)",
        ["Reset # Button Position"] = "Reiniciar posición del botón #",
        ["# button position reset"] = "Posición del botón # reiniciada",
        ["# Skin"] = "Skin #",
        ["Enable # Skin"] = "Activar skin #",
        ["# Bomb Skin"] = "Skin de bomba #",
        ["# Use Texture (off = color only)"] = "Usar textura # (no = solo color)",
        ["# Skin Color"] = "Color de la skin #",
        ["# Custom Texture ID (Custom skin; none = no texture)"] = "ID de textura # (skin Custom; none = sin textura)",
        ["# Thrown Bomb Skin"] = "Skin en la bomba lanzada #",
        ["# Explosion"] = "Explosión #",
        ["# Custom Explosion"] = "Explosión personalizada #",
        ["# Explosion Style"] = "Estilo de explosión #",
        ["# Vanish Style"] = "Estilo de desaparición #",
        ["# Preview Animations"] = "Probar animaciones #",
    }
    for _, short in ipairs({"BJ", "GBJ"}) do
        for en, translated in pairs(perBomb) do
            es[(en:gsub("#", short))] = (translated:gsub("#", short))
        end
    end
    pcall(API.RegisterTranslations, {default = "en", languages = {es = es}})
end

-- Para textos que se arman por código (los fijos los traduce el hub solo)
local function tr(text)
    if not API.Translate then return text end
    local ok, result = pcall(API.Translate, text)
    return ok and result or text
end

----------------------------------------------------------------------
-- Utilidades
----------------------------------------------------------------------
local function make(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    inst.Parent = parent
    return inst
end

local function track(bag, item) bag[#bag + 1] = item return item end

local function clean(bag)
    for _, item in ipairs(bag) do
        if typeof(item) == "RBXScriptConnection" then item:Disconnect() else item:Destroy() end
    end
    table.clear(bag)
end

local function safe(fn)
    if not fn then return end
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then warn("[BJ+ ERROR] " .. tostring(err)) end
end

-- Limpieza al descargar (se registra al principio: actúa aunque algo falle más abajo)
local alive = true
local cleanups = {}
local function onUnload(fn) cleanups[#cleanups + 1] = fn end
if API.OnUnload then
    API.OnUnload(function()
        alive = false
        for _, fn in ipairs(cleanups) do safe(fn) end
    end)
end

-- Archivos propios del plugin (posiciones de los botones y calibración del tiro)
local canSave = writefile ~= nil and readfile ~= nil and isfile ~= nil

local function loadJSON(file)
    local ok, data = pcall(function()
        if canSave and isfile(file) then return HttpService:JSONDecode(readfile(file)) end
    end)
    return ok and type(data) == "table" and data or {}
end

local savedPositions = loadJSON(SAVE_FILE)

local function savePositions()
    if canSave then pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(savedPositions)) end) end
end

local function savedPosition(id)
    local p = savedPositions[id]
    if type(p) == "table" and type(p.xs) == "number" and type(p.xo) == "number"
        and type(p.ys) == "number" and type(p.yo) == "number" then
        return UDim2.new(p.xs, p.xo, p.ys, p.yo)
    end
end

----------------------------------------------------------------------
-- Ajustes: los guarda y restaura el hub. Solo la calibración del tiro usa un archivo propio.
----------------------------------------------------------------------
local CALIB_FILE = "BJP_Config.json" -- mismo nombre que antes: una calibración antigua se sigue leyendo
local calib = loadJSON(CALIB_FILE).throw
if type(calib) ~= "table" then calib = {} end

local loading = true -- true mientras el hub restaura los valores guardados

-- El hub no llama al callback si lo guardado es false o igual al default,
-- así que cada control se sincroniza con su valor al crearlo
local function sync(control, apply)
    if type(control) == "table" and control.Value ~= nil then
        safe(function() apply(control.Value) end)
    end
    return control
end

local function addToggle(section, name, default, apply)
    local control = section:AddToggle(name, apply, default)
    if default and type(control) == "function" then pcall(control) end -- ODH no admite default
    return sync(control, apply)
end

local function addSlider(section, name, min, max, default, apply)
    return sync(section:AddSlider(name, min, max, default, apply), apply)
end

local function addDropdown(section, name, items, apply)
    return sync(section:AddDropdown(name, items, apply), apply)
end

local function addFolder(section, name)
    return section.AddFolder and section:AddFolder(name, false) or section
end

----------------------------------------------------------------------
-- MetalButton: botón redondo negro con borde metálico animado (solo usa APIs de Roblox)
----------------------------------------------------------------------
local rgb = Color3.fromRGB
local white = Color3.new(1, 1, 1)

local HOLD_TO_DRAG = 3   -- segundos manteniendo para poder moverlo
local SHINE_EVERY = 3.5  -- cada cuántos segundos pasa el reflejo
local SHINE_SWEEP = 0.8  -- cuánto tarda en cruzar el botón
local BORDER_SPEED = 90  -- grados por segundo que gira el borde
local ANIM_STEP = 1 / 30 -- la animación se actualiza 30 veces por segundo (menos carga)

local function metalRing(edge, mid, light, shade, deep, glow)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, edge), ColorSequenceKeypoint.new(0.18, mid),
        ColorSequenceKeypoint.new(0.32, light), ColorSequenceKeypoint.new(0.48, shade),
        ColorSequenceKeypoint.new(0.68, deep), ColorSequenceKeypoint.new(0.84, glow),
        ColorSequenceKeypoint.new(1.00, edge),
    })
end

local THEMES = {
    silver = {
        stroke = metalRing(rgb(80, 86, 96), rgb(190, 198, 210), rgb(250, 252, 255),
            rgb(128, 136, 150), rgb(56, 60, 70), rgb(215, 222, 232)),
        text = rgb(225, 230, 240),
    },
    gold = {
        stroke = metalRing(rgb(120, 85, 20), rgb(255, 215, 95), rgb(255, 248, 205),
            rgb(175, 128, 36), rgb(88, 62, 14), rgb(255, 225, 120)),
        text = rgb(255, 215, 100),
    },
}

local BUTTON_BG = ColorSequence.new(rgb(4, 4, 6), rgb(32, 32, 36))
local DRAG_BG = ColorSequence.new(rgb(20, 40, 80), rgb(60, 110, 190))
local WAIT_TEXT = rgb(125, 125, 132)
local SHINE_TRANSPARENCY = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 1),
    NumberSequenceKeypoint.new(0.38, 1),
    NumberSequenceKeypoint.new(0.50, 0.55),
    NumberSequenceKeypoint.new(0.62, 1),
    NumberSequenceKeypoint.new(1.00, 1),
})

local settings = {mute = false, lock = false}
local buttons = {}      -- botones existentes
local shining = {}      -- botones animándose (listos y con la animación encendida)
local animEnabled = true
local animConn

-- Un solo loop para todos los botones; solo existe mientras haya algo que animar
local function updateAnimLoop()
    local need = animEnabled and next(shining) ~= nil
    if need and not animConn then
        local time, pending = 0, 0
        animConn = RunService.Heartbeat:Connect(function(dt)
            pending += dt
            if pending < ANIM_STEP then return end
            time += pending
            pending = 0
            local angle = (time * BORDER_SPEED) % 360
            for obj in pairs(shining) do
                obj.StrokeGrad.Rotation = angle
                local t = (time + obj.Phase) % SHINE_EVERY
                if t < SHINE_SWEEP then
                    obj.ShineGrad.Offset = Vector2.new(-1 + 2 * t / SHINE_SWEEP, 0)
                    obj.Shine.Visible = true
                elseif obj.Shine.Visible then
                    obj.Shine.Visible = false
                end
            end
        end)
    elseif not need and animConn then
        animConn:Disconnect()
        animConn = nil
    end
end

local function setShine(obj, active)
    if active and animEnabled then
        shining[obj] = true
    else
        shining[obj] = nil
        obj.Shine.Visible = false
        obj.StrokeGrad.Rotation = 35 -- pose fija con el brillo a la vista
    end
    updateAnimLoop()
end

local function applyAnimationSetting()
    for obj in pairs(buttons) do setShine(obj, not obj.Waiting) end
end

local storage
local function getStorage()
    if storage and storage.Parent then return storage end
    local ok, parent = pcall(function() return gethui and gethui() end)
    if not ok or typeof(parent) ~= "Instance" then
        parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    storage = make("ScreenGui", {Name = "@BJStorage", ResetOnSpawn = false, IgnoreGuiInset = true}, nil)
    pcall(function() storage.ScreenInsets = Enum.ScreenInsets.None end)
    storage.Parent = parent
    return storage
end

-- Toque = usar | mantener HOLD_TO_DRAG segundos = mover (se pone azul y crece)
local function makePressable(obj, bag, onClick)
    local gui = obj.Gui
    local press -- toque en curso

    local function look(dragging, size, time)
        obj.Stroke.Thickness = dragging and 5 or 4
        obj.Background.Color = dragging and DRAG_BG or BUTTON_BG
        TweenService:Create(obj.Scale, TweenInfo.new(time), {Scale = size}):Play()
    end

    local function release()
        local p = press
        press = nil
        if p then
            if p.changed then p.changed:Disconnect() end
            if p.moved then p.moved:Disconnect() end
        end
    end

    -- Guarda la posición en proporción y dentro de la pantalla (vale aunque cambie la resolución)
    local function keepPosition()
        local area, pos = gui.Parent.AbsoluteSize, gui.Position
        if area.X <= 0 or area.Y <= 0 then return end
        local x = math.clamp(pos.X.Scale + pos.X.Offset / area.X, 0, 1)
        local y = math.clamp(pos.Y.Scale + pos.Y.Offset / area.Y, 0, 1)
        gui.Position = UDim2.fromScale(x, y)
        savedPositions[gui.Name] = {xs = x, xo = 0, ys = y, yo = 0}
        savePositions()
    end

    -- El movimiento del dedo o del ratón solo se escucha mientras se arrastra
    local function startDrag(p)
        p.dragging = true
        local start, origin = p.input.Position, gui.Position
        look(true, 1.15, 0.12)
        p.moved = UserInputService.InputChanged:Connect(function(input)
            if input ~= p.input and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
            local d = input.Position - start
            gui.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end)
    end

    local function finish(p, cancelled)
        if press ~= p then return end
        release()
        look(false, 1, 0.12)
        if p.dragging then
            keepPosition()
        elseif not cancelled then
            safe(onClick)
        end
    end

    track(bag, gui.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        release() -- descarta un toque anterior que se hubiera quedado trabado
        local p = {input = input, dragging = false}
        press = p
        obj.Sound:Play()
        look(false, 0.9, 0.1)
        p.changed = input.Changed:Connect(function()
            local state = input.UserInputState
            if state == Enum.UserInputState.End then
                finish(p)
            elseif state == Enum.UserInputState.Cancel then
                finish(p, true)
            end
        end)
        task.delay(HOLD_TO_DRAG, function()
            if press == p and not settings.lock then startDrag(p) end
        end)
    end))

    return release
end

local function createMetalButton(id, text, theme, onClick, size, defaultPos, phase)
    local bag = {}

    local gui = make("TextButton", {
        Name = id, Text = "", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = savedPosition(id) or defaultPos,
        -- las dos medidas salen del alto de la pantalla: siempre redondo, también al girarla
        Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY,
        BackgroundColor3 = white, BorderSizePixel = 0, AutoButtonColor = false,
    }, getStorage())
    track(bag, gui)

    make("UICorner", {CornerRadius = UDim.new(1, 0)}, gui)
    local scale = make("UIScale", {}, gui)
    local background = make("UIGradient", {Color = BUTTON_BG, Rotation = 90}, gui)
    local stroke = make("UIStroke", {Color = white, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, gui)
    local strokeGrad = make("UIGradient", {Color = theme.stroke, Rotation = 35}, stroke)

    -- Reflejo que cruza el botón: solo se mueve el Offset del gradiente
    local shine = make("Frame", {
        Name = "@shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = white,
        BorderSizePixel = 0, ZIndex = 2, Visible = false,
    }, gui)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, shine)
    local shineGrad = make("UIGradient", {Rotation = 30, Transparency = SHINE_TRANSPARENCY}, shine)

    local label = make("TextLabel", {
        Name = "@Text", Size = UDim2.fromScale(0.64, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
        Text = text, TextColor3 = theme.text, TextScaled = true, ZIndex = 3,
    }, gui)
    make("UITextSizeConstraint", {MaxTextSize = 30}, label)

    local sound = make("Sound", {SoundId = BUTTON_SOUND, Volume = settings.mute and 0 or 0.5}, gui)

    local obj = {Gui = gui, Sound = sound, IdleText = text, Scale = scale, Background = background,
        Stroke = stroke, StrokeGrad = strokeGrad, Shine = shine, ShineGrad = shineGrad,
        Phase = phase, Waiting = false}

    -- En cooldown el borde se apaga y deja de moverse; al estar listo vuelve a brillar
    function obj.SetState(t, waiting)
        waiting = waiting or false
        label.Text = t or obj.IdleText
        if obj.Waiting ~= waiting then
            obj.Waiting = waiting
            stroke.Transparency = waiting and 0.6 or 0
            label.TextColor3 = waiting and WAIT_TEXT or theme.text
            setShine(obj, not waiting)
        end
    end

    local release = makePressable(obj, bag, onClick)

    function obj.Destroy()
        if not buttons[obj] then return end
        release()
        clean(bag)
        shining[obj] = nil
        buttons[obj] = nil
        updateAnimLoop()
    end

    buttons[obj] = true
    setShine(obj, true)
    return obj
end

onUnload(function()
    for obj in pairs(buttons) do obj.Destroy() end
    if storage then
        storage:Destroy()
        storage = nil
    end
end)

----------------------------------------------------------------------
-- Lógica de Bomb Jump (una sola implementación para BJ y GBJ)
----------------------------------------------------------------------
local clickSound = make("Sound", {SoundId = CLICK_SOUND, Volume = 1}, nil)

local function requestToy(name)
    pcall(function() ReplicatedStorage.Remotes.Extras.ReplicateToy:InvokeServer(name) end)
end

local function isInAir()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and root) or hum.Health <= 0 then return false end
    local s = hum:GetState()
    if s == Enum.HumanoidStateType.Jumping or s == Enum.HumanoidStateType.FallingDown or s == Enum.HumanoidStateType.Freefall then
        return true
    end
    return math.abs(root.AssemblyLinearVelocity.Y) > 0.5
end

local jumps = {}

----------------------------------------------------------------------
-- Skins: textura/color de la bomba, bomba lanzada y efectos de explosión
----------------------------------------------------------------------
local FX_NEAR = 45      -- studs alrededor del punto de lanzamiento para la bomba lanzada
local FX_MARGIN = 2     -- segundos extra sobre el cooldown de cada bomba
local FX_MIN_WINDOW = 15 -- ventana mínima tras lanzar: las bombas explotan a los ~8 s y desaparecen después
local FX_MAX_LIFE = 40  -- tope absoluto mientras la bomba lanzada siga en el mapa
local FX_AFTER_GONE = 3 -- segundos que se sigue atento después de que la bomba lanzada desaparece
local FX_HAND_TIME = 2  -- la bomba lanzada aparece en los primeros segundos tras lanzar
local BOOM_MIN_AGE = 1  -- una parte "Effect" antes de este tiempo no cuenta como explosión
local BOOM_NEAR = 20    -- studs alrededor de la explosión donde se ocultan los efectos originales
local BOOM_TIME = 2.5   -- segundos que dura esa ocultación tras detectar la explosión
local BOOM_REARM = 1.5  -- una oleada de efectos del juego posterior a la explosión, separada por más de esto, cuenta como la desaparición
local BOOM_TRIGGER_NEAR = 12 -- una parte "Effect" cuenta como explosión de tu bomba solo si está así de cerca
local FX_TAG = "BJP_FX" -- nombre de lo que crea este script (para ignorarse a sí mismo)
local black = Color3.new(0, 0, 0)

local Inspect = {on = false, lines = {}, last = nil, repeats = 1}

local function log(text)
    print("[BJ+ Inspector] " .. text)
    local l = Inspect.lines
    if #l > 0 and text == Inspect.last then
        Inspect.repeats += 1
        l[#l] = text .. " (x" .. Inspect.repeats .. ")"
        return
    end
    Inspect.last, Inspect.repeats = text, 1
    l[#l + 1] = text
    if #l > 400 then table.remove(l, 1) end
end

-- Propiedades que se muestran en el log según el tipo de objeto
local PROPS = {
    {"MeshPart", {"MeshId", "TextureID", "Color", "Material"}},
    {"BasePart", {"Color", "Material", "Transparency", "Size"}},
    {"SpecialMesh", {"MeshId", "TextureId", "VertexColor"}},
    {"Decal", {"Texture", "Color3"}},
    {"SurfaceAppearance", {"ColorMap", "Color"}},
    {"ParticleEmitter", {"Texture", "Rate", "Lifetime"}},
    {"Beam", {"Texture"}},
    {"Trail", {"Texture"}},
    {"Light", {"Color", "Brightness"}},
    {"Smoke", {"Color", "Opacity", "Size", "RiseVelocity"}},
    {"Fire", {"Color", "SecondaryColor", "Size", "Heat"}},
    {"Sparkles", {"SparkleColor"}},
    {"Highlight", {"FillColor", "OutlineColor"}},
    {"BillboardGui", {"Enabled"}},
    {"ImageLabel", {"Image", "ImageColor3"}},
    {"Sound", {"SoundId", "Volume"}},
    {"Explosion", {"BlastRadius", "Position"}},
}

local function describe(obj)
    local out = {obj.ClassName .. ' "' .. obj.Name .. '" <' .. (obj.Parent and obj.Parent.Name or "nil") .. ">"}
    for _, entry in ipairs(PROPS) do
        if obj:IsA(entry[1]) then
            for _, p in ipairs(entry[2]) do
                local ok, v = pcall(function() return obj[p] end)
                if ok then out[#out + 1] = p .. "=" .. tostring(v) end
            end
            break
        end
    end
    return table.concat(out, " ")
end

-- Cambia una propiedad (y guarda la original en `store` para poder restaurarla)
local function setProp(store, obj, prop, value)
    pcall(function()
        if store then
            local saved = store[obj]
            if not saved then saved = {} store[obj] = saved end
            if saved[prop] == nil then saved[prop] = obj[prop] end
        end
        obj[prop] = value
    end)
end

-- tex: nil = conservar textura original, "" = quitar textura, otro = nuevo ID
local function skinObject(store, obj, c, tex)
    if obj:IsA("MeshPart") then
        setProp(store, obj, "Color", c)
        if tex ~= nil then setProp(store, obj, "TextureID", tex) end
    elseif obj:IsA("BasePart") then
        setProp(store, obj, "Color", c)
    elseif obj:IsA("SpecialMesh") then
        setProp(store, obj, "VertexColor", Vector3.new(c.R, c.G, c.B))
        if tex ~= nil then setProp(store, obj, "TextureId", tex) end
    elseif obj:IsA("Decal") then -- incluye Texture
        setProp(store, obj, "Color3", c)
        if tex ~= nil then setProp(store, obj, "Texture", tex) end
    elseif obj:IsA("SurfaceAppearance") then
        setProp(store, obj, "Color", c)
        if tex ~= nil then setProp(store, obj, "ColorMap", tex) end
    end
end

local function skinTree(store, root, c, tex)
    skinObject(store, root, c, tex)
    for _, d in ipairs(root:GetDescendants()) do skinObject(store, d, c, tex) end
end

local function parseTexture(text)
    text = (text or ""):gsub("%s", "")
    if text == "" then return nil end
    if text:lower() == "none" then return "" end
    if text:match("^%d+$") then return "rbxassetid://" .. text end
    return text
end

local function mousePos()
    local ok, p = pcall(function() return LocalPlayer:GetMouse().Hit.Position end)
    return ok and p or nil
end

-- Un lanzamiento sigue "vivo" durante su ventana y mientras la bomba lanzada siga en el mapa
local function shotActive(J, shot, now)
    if shot.vanish and now - shot.vanish > FX_AFTER_GONE then return false end -- la bomba ya desapareció
    local age = now - shot.t
    if age <= J.window then return true end
    if age > FX_MAX_LIFE then return false end
    local h = shot.handle
    if h and h:IsDescendantOf(workspace) then return true end
    return shot.gone ~= nil and now - shot.gone <= FX_AFTER_GONE
end

local updateWatcher -- se define más abajo

-- Cada lanzamiento se guarda con su hora y posición
local function markShot(J, pos)
    local now = os.clock()
    local shots = J.shots
    for i = #shots, 1, -1 do
        if not shotActive(J, shots[i], now) then table.remove(shots, i) end
    end
    shots[#shots + 1] = {t = now, pos = pos}
    updateWatcher()
end

local function posOf(obj)
    if obj:IsA("BasePart") or obj:IsA("Explosion") then return obj.Position end
    if obj:IsA("Attachment") then return obj.WorldPosition end
    if obj:IsA("Beam") or obj:IsA("Trail") then
        local a = obj.Attachment0 or obj.Attachment1
        if a then return a.WorldPosition end
    end
    local p = obj.Parent
    while p and p ~= workspace do
        if p:IsA("BasePart") then return p.Position end
        if p:IsA("Attachment") then return p.WorldPosition end
        p = p.Parent
    end
end

-- Personajes (jugadores, NPCs, maniquíes) y sus accesorios: nunca se tocan ni se registran
local function inCharacter(obj)
    local a = obj.Parent
    while a and a ~= workspace do
        if a:IsA("Model") and (Players:GetPlayerFromCharacter(a) or a:FindFirstChildOfClass("Humanoid")) then
            return true
        end
        a = a.Parent
    end
    return false
end

local function relevantFx(obj)
    return obj:IsA("BasePart") or obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")
        or obj:IsA("Light") or obj:IsA("SpecialMesh") or obj:IsA("Decal") or obj:IsA("SurfaceAppearance")
        or obj:IsA("Explosion") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")
        or obj:IsA("Highlight") or obj:IsA("BillboardGui")
end

-- Bomba lanzada: Part "Handle" con SpecialMesh (los cuchillos usan MeshPart, así que no se tocan)
local function isThrownBomb(obj)
    local h = obj:IsA("BasePart") and obj or obj.Parent
    return h ~= nil and h.ClassName == "Part" and h.Name == "Handle"
end

local function skinThrown(obj, c, tex, base)
    if obj:IsA("Smoke") or obj:IsA("Fire") then
        setProp(nil, obj, "Color", base or c)
    else
        skinObject(nil, obj, c, tex)
    end
end

----------------------------------------------------------------------
-- Lanzamiento: el juego coloca la bomba en el punto enviado y, según los registros, la avienta
-- desde ti hacia ese punto. El segundo valor del Remote parece ser la fuerza del tiro (original: 50):
-- con poca fuerza la bomba cae casi recta (slider "Throw Force").
--   Por defecto:  salto inmediato; se calcula dónde estarás cuando la bomba aparezca.
--   Wait mode:    la bomba va bajo tus pies y saltas cuando ya apareció.
-- El retraso se mide en cada lanzamiento (ping + FPS reales).
----------------------------------------------------------------------
local THROW_DISTANCE = 5 -- alcance de la cámara con Forward Throw al 100%
local FEET_BELOW = 3     -- studs del centro del personaje a sus pies
local FEET_CLEAR = 3.6   -- igual, más media bomba, para que no toque al personaje
local MAX_WAIT = 0.4     -- si la bomba no aparece en este tiempo, se salta de todos modos
local HEAD_UP = 1.5      -- studs del centro a la cabeza (si no se encuentra la cabeza)
local MAX_SIDE = 22      -- velocidad lateral máxima que pueden meter los ajustes
local MAX_UP = 5         -- velocidad máxima hacia arriba del tiro
local instantJump = true -- false con el toggle "Wait For Bomb Before Jumping"
local THROW_FORCE = 36   -- fuerza del tiro por defecto y máxima (con más sale disparada)
local MAX_LEAD = 12      -- tope (studs) del adelanto horizontal
local MAX_DELAY = 0.6    -- tope (s) del retraso
local MAX_LIFT = 12      -- tope (studs) de la compensación vertical

local pingScale = 0.55 -- slider "Ping Compensation %" (55 = mejor ajuste probado en el juego)
local spawnDelay    -- retraso medido en lanzamientos normales (nil hasta el primero)
local firstDelay    -- retraso del primer lanzamiento tras reaparecer (suele tardar distinto)
local freshLife = true -- el siguiente lanzamiento es el primero desde que apareciste
local riseRatio = 1 -- cuánto subes en realidad vs. lo calculado (se mide igual que el retraso)
do -- calibración de lanzamientos anteriores
    local c = calib
    local function valid(v) return type(v) == "number" and v > 0 and v <= MAX_DELAY end
    if valid(c.delay) then spawnDelay = c.delay end
    if valid(c.first) then firstDelay = c.first end
    if type(c.rise) == "number" then riseRatio = math.clamp(c.rise, 0.5, 2) end
end

local showCalibration = function() end -- se define junto con la interfaz
local savePending, saveWarned = false, false

local function writeCalibration()
    savePending = false
    if not canSave then return end
    local data = {delay = spawnDelay, first = firstDelay, rise = riseRatio}
    local ok, err = pcall(function() writefile(CALIB_FILE, HttpService:JSONEncode({throw = data})) end)
    if ok then
        calib = data
    elseif not saveWarned then
        saveWarned = true
        warn("[BJ+] could not save the throw calibration: " .. tostring(err))
        API.Notify(tr("Bomb Jump+ could not save") .. ": " .. tostring(err), 5, nil, "x")
    end
end

-- Escribir en el momento del tiro causa tirones: se agrupa y se guarda unos segundos después
local function scheduleSave()
    if savePending or not canSave then return end
    savePending = true
    task.delay(4, function()
        if savePending then writeCalibration() end
    end)
end

onUnload(function()
    if savePending then writeCalibration() end -- el hub cancela la espera: se guarda ya
end)

local function throwDelay(fresh)
    if fresh and firstDelay then return firstDelay, "first" end
    if spawnDelay then return spawnDelay, "measured" end
    if firstDelay then return firstDelay, "first" end
    local ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() end)
    return math.min((ok and tonumber(ping) or 0.05) + 0.05, MAX_DELAY), "estimated"
end

-- El juego avienta la bomba desde tu cabeza hacia el punto enviado. Si tus ajustes dejan el punto
-- al lado o arriba, se baja la fuerza para que no salga disparada. Recibe el punto SIN el adelanto
-- por movimiento: así correr no cambia la fuerza que ya te funciona.
local function safeForce(force, root, pos)
    local head = root.Parent and root.Parent:FindFirstChild("Head")
    local headUp = head and (head.Position.Y - root.Position.Y) or HEAD_UP
    local d = pos - root.Position - Vector3.new(0, headUp, 0)
    local length = d.Magnitude
    if length < 0.5 then return math.min(force, MAX_UP) end
    local side, up = Vector3.new(d.X, 0, d.Z).Magnitude / length, d.Y / length
    if side > 0 then force = math.min(force, MAX_SIDE / side) end
    if up > 0 then force = math.min(force, MAX_UP / up) end
    return force
end

local function launchLift(power, t)
    return math.max(power * t - 0.5 * workspace.Gravity * t * t, 0)
end

local function throwTarget(J, root, fresh)
    local delay, source = throwDelay(fresh)
    local t = math.min(delay * pingScale, MAX_DELAY)
    local look = workspace.CurrentCamera.CFrame.LookVector
    local reach = THROW_DISTANCE * J.forward

    local v = root.AssemblyLinearVelocity
    local lead = Vector3.new(v.X, 0, v.Z) * t
    if lead.Magnitude > MAX_LEAD then lead = lead.Unit * MAX_LEAD end

    -- Forward Throw reduce todo lo que aporta la cámara; mirar arriba nunca sube la bomba
    local aim = Vector3.new(look.X * reach, math.min(look.Y, 0) * reach, look.Z * reach)
    local height
    if instantJump then
        height = math.min(launchLift(J.power, delay) * riseRatio * pingScale, MAX_LIFT) - FEET_BELOW
    else
        -- todavía no hay impulso: solo cuenta lo que caigas mientras aparece (nunca por encima de tus pies)
        local fall = math.min(v.Y * t - 0.5 * workspace.Gravity * t * t, 0)
        height = math.max(fall, -MAX_LIFT) - FEET_CLEAR
    end
    height += J.heightOffset

    local pos = root.Position + lead + aim + Vector3.new(0, height, 0)
    return pos, delay, source, height, safeForce(J.force, root, pos - lead)
end

local function differs(value, saved, margin)
    return value ~= nil and (type(saved) ~= "number" or math.abs(value - saved) > margin)
end

-- Observa cuándo aparece tu bomba: calibra el retraso y deja los datos en el Inspector
local function trackSpawn(J, root, sentPos, onAppear, fresh)
    local start, startY = os.clock(), root.Position.Y
    local learnRise = instantJump
    local conn, found
    conn = workspace.ChildAdded:Connect(function(obj)
        if found or obj.ClassName ~= "Part" or obj.Name ~= "Handle" then return end
        local elapsed = os.clock() - start
        local seen, rel = obj.Position, obj.Position - root.Position
        local rose = root.Position.Y - startY
        local creator = obj:FindFirstChild("creator") or obj:WaitForChild("creator", 0.5)
        if found then return end -- otra llamada la encontró mientras se esperaba a "creator"
        local owner = creator and creator.Value
        if typeof(owner) == "Instance" and owner:IsA("Player") then
            if owner ~= LocalPlayer then return end
        elseif (seen - sentPos).Magnitude > 15 then
            return
        end
        found = true
        conn:Disconnect()
        if onAppear then onAppear() end
        local expected = launchLift(J.power, elapsed)
        if elapsed <= MAX_DELAY then
            if fresh then -- no se mezcla con los normales
                firstDelay = firstDelay and (firstDelay + (elapsed - firstDelay) * 0.5) or elapsed
            else
                spawnDelay = spawnDelay and (spawnDelay + (elapsed - spawnDelay) * 0.5) or elapsed
            end
            if learnRise and not fresh and expected > 1 and rose > 1 then -- si chocaste con un techo no se aprende de ese lanzamiento
                riseRatio += (math.clamp(rose / expected, 0.5, 2) - riseRatio) * 0.5
            end
            showCalibration()
            -- escribir el archivo en cada tiro causa tirones: solo si la calibración cambió de verdad
            if differs(spawnDelay, calib.delay, 0.015) or differs(firstDelay, calib.first, 0.03)
                or differs(riseRatio, calib.rise, 0.05) then
                scheduleSave()
            end
        end
        if Inspect.on then
            log(string.format("[%s] BOMB appeared after %.2fs | vs you: up=%.1f flat=%.1f | from sent point=%.1f | you rose=%.1f",
                J.name, elapsed, rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude, (seen - sentPos).Magnitude, rose))
            task.delay(0.25, function() -- ¿salió disparada o solo cayó?
                if not obj.Parent then return end
                local d = obj.Position - seen
                log(string.format("[%s] BOMB 0.25s later: moved up=%.1f flat=%.1f", J.name, d.Y,
                    Vector3.new(d.X, 0, d.Z).Magnitude))
            end)
        end
    end)
    task.delay(2, function() conn:Disconnect() end)
end

-- Apaga un efecto original de la explosión (sea del tipo que sea)
local function silence(obj)
    if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
        setProp(nil, obj, "Enabled", false)
        setProp(nil, obj, "Transparency", NumberSequence.new(1))
    elseif obj:IsA("Smoke") then
        setProp(nil, obj, "Enabled", false)
        setProp(nil, obj, "Opacity", 0)
    elseif obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Light") or obj:IsA("Highlight") or obj:IsA("BillboardGui") then
        setProp(nil, obj, "Enabled", false)
    elseif obj:IsA("BasePart") or obj:IsA("Decal") then
        setProp(nil, obj, "Transparency", 1)
    elseif obj:IsA("Explosion") then
        setProp(nil, obj, "Visible", false)
    end
end

-- Solo se oculta lo que cuelga de una parte "Effect" (la explosión del juego) y los efectos puros
-- (partículas, humo, fuego...): nunca partes sueltas del mapa ni de otros jugadores
local function hideable(obj)
    if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") or obj:IsA("Smoke")
        or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Explosion") then
        return true
    end
    return obj.Name == "Effect" or obj:FindFirstAncestor("Effect") ~= nil
end

-- Skins de bomba: nombre, textura y color (ids de prueba tomados del script de referencia)
local BOMB_SKINS = {
    {"Red Bomb",     "rbxassetid://84961185975751",  rgb(170, 0, 0)},
    {"Blue Bomb",    "rbxassetid://82435090032680",  rgb(20, 45, 110)},
    {"Purple Bomb",  "rbxassetid://88934686234709",  rgb(115, 35, 170)},
    {"Void Bomb",    "rbxassetid://119603354495392", rgb(70, 70, 85)},
    {"Rose Bomb",    "rbxassetid://102809990017058", rgb(255, 105, 180)},
    {"White Bomb",   "rbxassetid://87412774611144",  rgb(255, 255, 255)},
    {"Yellow Bomb",  "rbxassetid://117053625298296", rgb(255, 255, 0)},
    {"Cute Bomb",    "rbxassetid://96208803311418",  rgb(255, 150, 210)},
    {"Pink Bomb",    "rbxassetid://84139402309105",  rgb(255, 20, 147)},
    {"Green Bomb",   "rbxassetid://6815173506",      rgb(0, 200, 90)},
    {"Galaxy Bomb",  "rbxassetid://13085806615",     rgb(125, 60, 230)},
    {"Bee Bomb",     "rbxassetid://8186976630",      rgb(255, 176, 0)},
    {"Water Bomb",   "rbxassetid://6817339599",      rgb(0, 170, 255)},
    {"Snow Bomb",    "rbxassetid://9973723834",      rgb(135, 206, 250)},
    {"Blood Bomb",   "rbxassetid://9714786271",      rgb(220, 20, 60)},
    {"Rainbow Bomb", "rbxassetid://18174521002",     rgb(255, 255, 255)},
}
local BOMB_SKIN, skinNames = {}, {"Custom"}
for _, e in ipairs(BOMB_SKINS) do
    BOMB_SKIN[e[1]] = {tex = e[2], color = e[3]}
    skinNames[#skinNames + 1] = e[1]
end

-- Devuelve: color con el que se tiñe la bomba, textura (nil = conservar, "" = quitar) y el color base de efectos.
-- Con textura activa se ve tal cual (sin teñir); sin ella solo cambia el color.
local function lookOf(J)
    local tex
    if J.useTexture then
        local skin = J.preset and BOMB_SKIN[J.preset]
        tex = skin and skin.tex or J.customTex
    end
    local tint = (tex and tex ~= "") and white or J.color
    return tint, tex, J.color
end

-- Elegir un preset fija también el color (que usan los efectos); "Custom" conserva el del colorpicker
local function selectSkin(J, name)
    local skin = BOMB_SKIN[name]
    J.preset = skin and name or nil
    if skin then J.color = skin.color end
    return skin and skin.color
end

-- "Lite Effects": la mitad de partículas, máximo 3 anillos y sin luces (menos lag al explotar)
local liteFx = true

local ANIMS = {} -- estilos de explosión y desaparición
do -- en su propio bloque: así no gastan variables locales del resto del script
    -- Piezas comunes de los efectos propios (todo lo creado lleva FX_TAG para ignorarse a sí mismo)
    local function fxKit(pos, life)
        local function new(class, props, parent)
            props.Name = FX_TAG
            return make(class, props, parent)
        end
        local function solid(props)
            props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery, props.CastShadow = true, false, false, false, false
            props.Size = props.Size or Vector3.new(1, 1, 1)
            props.CFrame = CFrame.new(pos)
            return new("Part", props, workspace)
        end
        local anchor = solid({Transparency = 1})
        Debris:AddItem(anchor, life) -- debe durar más que la vida de las partículas

        local K = {}
        local rings = 0
        function K.emit(props, count)
            if liteFx then count = math.ceil(count / 2) end
            props.Rate = 0
            props.SpreadAngle = props.SpreadAngle or Vector2.new(180, 180)
            new("ParticleEmitter", props, anchor):Emit(count)
        end
        -- esfera de neón que crece o se encoge mientras se desvanece
        function K.ring(c, from, to, time, direction, transparency)
            rings += 1
            if liteFx and rings > 3 then return end
            local r = solid({Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = c,
                Transparency = transparency, Size = Vector3.new(from, from, from)})
            Debris:AddItem(r, time + 0.1)
            TweenService:Create(r, TweenInfo.new(time, Enum.EasingStyle.Quad, direction),
                {Size = Vector3.new(to, to, to), Transparency = 1}):Play()
        end
        function K.light(c, brightness, radius, time)
            if liteFx then return end
            local l = new("PointLight", {Color = c, Brightness = brightness, Range = radius, Shadows = false}, anchor)
            TweenService:Create(l, TweenInfo.new(time), {Brightness = 0}):Play()
        end
        return K
    end

    local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
    local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
    local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In

    local function rng(a, b) return NumberRange.new(a, b) end
    local function kp(t, v) return NumberSequenceKeypoint.new(t, v) end
    local function ns(a, b) return NumberSequence.new({kp(0, a), kp(1, b)}) end
    local function mix(a, b)
        local t = {}
        for k, v in pairs(a) do t[k] = v end
        for k, v in pairs(b) do t[k] = v end
        return t
    end
    local TWINKLE = NumberSequence.new({kp(0, 0), kp(0.35, 0.5), kp(0.5, 0), kp(0.7, 0.55), kp(1, 1)}) -- titileo
    local STAR = {Texture = TEX_SPARK, LightEmission = 1, Rotation = rng(0, 360), RotSpeed = rng(-180, 180)}
    local PUFF = {Texture = TEX_SMOKE, Rotation = rng(0, 360), RotSpeed = rng(-40, 40)}

    -- Estilos de animación: cada uno trae su explosión y su desaparición (se eligen por separado en el menú)

    ANIMS.Classic = {
        explode = function(c, pos) -- chispas hacia afuera, humo, onda expansiva y destello
            local K = fxKit(pos, 3)
            K.emit({
                Texture = TEX_SPARK, LightEmission = 1, Drag = 2, Color = ColorSequence.new(c:Lerp(white, 0.5), c),
                Lifetime = rng(0.5, 1), Speed = rng(25, 45), Size = ns(1.2, 0), Transparency = ns(0, 1),
            }, 45)
            K.emit({
                Texture = TEX_SMOKE, Color = ColorSequence.new(c:Lerp(black, 0.5)),
                Lifetime = rng(1, 1.6), Speed = rng(6, 14), Size = ns(3, 9), Transparency = ns(0.35, 1),
            }, 14)
            K.ring(c, 1, 16, 0.5, OUT, 0.3)
            K.light(c, 4, 24, 0.7)
        end,
        vanish = function(c, pos) -- chispas suaves que suben y un anillo que se encoge
            local K = fxKit(pos, 2.5)
            K.emit({
                Texture = TEX_SPARK, LightEmission = 1, Drag = 3, Acceleration = Vector3.new(0, 8, 0),
                Color = ColorSequence.new(c:Lerp(white, 0.6), c),
                Lifetime = rng(0.8, 1.4), Speed = rng(3, 9), Size = ns(0.9, 0), Transparency = ns(0, 1),
            }, 24)
            K.emit({
                Texture = TEX_SMOKE, Color = ColorSequence.new(c:Lerp(white, 0.5)),
                Lifetime = rng(0.8, 1.2), Speed = rng(1, 4), Size = ns(2, 5), Transparency = ns(0.5, 1),
            }, 8)
            K.ring(c, 9, 0.5, 0.4, IN, 0.5)
        end,
    }

    ANIMS.Stars = {
        explode = function(c, pos) -- estrellas que titilan: muchas pequeñas rápidas y pocas grandes lentas
            local K = fxKit(pos, 3)
            K.emit(mix(STAR, {Color = ColorSequence.new(c:Lerp(white, 0.5), c), Lifetime = rng(0.8, 1.5),
                Speed = rng(28, 55), Drag = 3, Size = ns(1.8, 0), Transparency = TWINKLE}), 40)
            K.emit(mix(STAR, {Color = ColorSequence.new(white, c), Lifetime = rng(1.2, 1.9),
                Speed = rng(6, 16), Drag = 2, Size = ns(3.4, 0.6), Transparency = TWINKLE}), 12)
            K.light(c, 3, 20, 0.5)
        end,
        vanish = function(c, pos) -- lluvia de estrellas que sube y se apaga
            local K = fxKit(pos, 3)
            K.emit(mix(STAR, {Color = ColorSequence.new(c:Lerp(white, 0.6), c), Lifetime = rng(1.2, 2),
                Speed = rng(2, 7), Acceleration = Vector3.new(0, 9, 0), Drag = 2, Size = ns(1.4, 0),
                Transparency = TWINKLE}), 22)
            K.ring(c, 7, 0.5, 0.35, IN, 0.6)
        end,
    }

    ANIMS.Smoke = {
        explode = function(c, pos) -- nube espesa del color elegido, núcleo claro y volutas que suben
            local K = fxKit(pos, 4.5)
            K.emit(mix(PUFF, {Color = ColorSequence.new(c:Lerp(white, 0.25), c:Lerp(black, 0.45)), Lifetime = rng(1.5, 2.4),
                Speed = rng(10, 24), Drag = 2.5, Size = ns(4, 15), Transparency = ns(0.2, 1)}), 22)
            K.emit(mix(PUFF, {Color = ColorSequence.new(c:Lerp(white, 0.5), c), Lifetime = rng(0.8, 1.3),
                Speed = rng(4, 10), Size = ns(3, 8), Transparency = ns(0.1, 1)}), 8)
            K.emit(mix(PUFF, {Color = ColorSequence.new(c, c:Lerp(black, 0.3)), Lifetime = rng(2, 3),
                Speed = rng(2, 6), Acceleration = Vector3.new(0, 5, 0), Size = ns(2, 7), Transparency = ns(0.5, 1)}), 10)
            K.light(c, 2, 16, 0.6)
        end,
        vanish = function(c, pos) -- bocanada de humo que se eleva
            local K = fxKit(pos, 3)
            K.emit(mix(PUFF, {Color = ColorSequence.new(c:Lerp(white, 0.4), c), Lifetime = rng(1, 1.6),
                Speed = rng(1, 5), Acceleration = Vector3.new(0, 5, 0), Drag = 2, Size = ns(2, 7),
                Transparency = ns(0.35, 1)}), 14)
        end,
    }

    ANIMS.Flash = {
        explode = function(c, pos) -- destello grande, chispas muy rápidas y onda de luz
            local K = fxKit(pos, 2)
            local hot = c:Lerp(white, 0.6)
            K.emit({Texture = TEX_SPARK, LightEmission = 1, Color = ColorSequence.new(white, hot), Lifetime = rng(0.3, 0.4),
                Speed = rng(0, 0), Size = ns(26, 0), Transparency = ns(0, 1), Rotation = rng(0, 90)}, 1)
            K.emit({Texture = TEX_SPARK, LightEmission = 1, Drag = 4, Color = ColorSequence.new(white, c),
                Lifetime = rng(0.25, 0.5), Speed = rng(50, 90), Size = ns(0.8, 0), Transparency = ns(0, 1)}, 30)
            K.ring(hot, 2, 24, 0.3, OUT, 0.1)
            K.light(hot, 10, 40, 0.5)
        end,
        vanish = function(c, pos) -- parpadeo corto que se colapsa
            local K = fxKit(pos, 2)
            K.emit({Texture = TEX_SPARK, LightEmission = 1, Color = ColorSequence.new(white, c), Lifetime = rng(0.25, 0.3),
                Speed = rng(0, 0), Size = ns(8, 0), Transparency = ns(0, 1)}, 1)
            K.emit({Texture = TEX_SPARK, LightEmission = 1, Drag = 3, Color = ColorSequence.new(c:Lerp(white, 0.5), c),
                Lifetime = rng(0.3, 0.6), Speed = rng(10, 25), Size = ns(0.7, 0), Transparency = ns(0, 1)}, 10)
            K.ring(c, 9, 0.5, 0.25, IN, 0.4)
            K.light(c, 4, 20, 0.3)
        end,
    }

    -- Estilos temáticos: llevan su propia paleta (no usan el color elegido)
    local BEE_Y, BEE_D, BEE_H = rgb(255, 190, 0), rgb(25, 20, 10), rgb(255, 225, 90)
    ANIMS.Bees = {
        explode = function(_, pos) -- enjambre amarillo y negro, puntitos de abeja, onda de miel
            local K = fxKit(pos, 3.5)
            K.emit(mix(STAR, {Color = ColorSequence.new(BEE_H, BEE_Y), Lifetime = rng(1, 1.8), Speed = rng(18, 40),
                Drag = 3, Size = ns(1.5, 0.2), Transparency = ns(0, 1)}), 34)
            K.emit(mix(PUFF, {Color = ColorSequence.new(BEE_D), Lifetime = rng(1.2, 2), Speed = rng(14, 34),
                Drag = 3, Size = ns(0.9, 0.4), Transparency = ns(0, 0.8)}), 26)
            K.emit(mix(PUFF, {Color = ColorSequence.new(BEE_Y, BEE_D), Lifetime = rng(1.5, 2.4), Speed = rng(3, 9),
                Acceleration = Vector3.new(0, 3, 0), Size = ns(3, 8), Transparency = ns(0.45, 1)}), 8)
            K.ring(BEE_Y, 1, 15, 0.45, OUT, 0.25)
            K.ring(BEE_D, 1, 9, 0.35, OUT, 0.5)
            K.light(BEE_Y, 3, 20, 0.6)
        end,
        vanish = function(_, pos) -- abejas que se van volando y gotas de miel
            local K = fxKit(pos, 3.5)
            K.emit(mix(STAR, {Color = ColorSequence.new(BEE_H, BEE_Y), Lifetime = rng(1.4, 2.2), Speed = rng(3, 8),
                Acceleration = Vector3.new(0, 7, 0), Drag = 1.5, Size = ns(1.1, 0.2), Transparency = TWINKLE}), 16)
            K.emit(mix(PUFF, {Color = ColorSequence.new(BEE_D), Lifetime = rng(1.4, 2.2), Speed = rng(3, 8),
                Acceleration = Vector3.new(0, 7, 0), Drag = 1.5, Size = ns(0.7, 0.3), Transparency = ns(0, 0.7)}), 12)
            K.emit(mix(PUFF, {Color = ColorSequence.new(BEE_Y), Lifetime = rng(0.8, 1.3), Speed = rng(4, 10),
                Acceleration = Vector3.new(0, -35, 0), Size = ns(0.9, 0.4), Transparency = ns(0.1, 0.9)}), 14)
            K.ring(BEE_Y, 8, 0.5, 0.4, IN, 0.5)
        end,
    }

    local GAL_P, GAL_B, GAL_K, GAL_W = rgb(140, 70, 255), rgb(55, 110, 255), rgb(255, 120, 220), rgb(235, 225, 255)
    ANIMS.Galaxy = {
        explode = function(_, pos) -- nebulosa violeta-azul con estrellas de colores
            local K = fxKit(pos, 4)
            K.emit(mix(PUFF, {Color = ColorSequence.new(GAL_K, GAL_P), LightEmission = 0.7, Lifetime = rng(1.6, 2.6),
                Speed = rng(8, 20), Drag = 2.5, Size = ns(5, 16), Transparency = ns(0.35, 1)}), 16)
            K.emit(mix(PUFF, {Color = ColorSequence.new(GAL_B, GAL_P), LightEmission = 0.6, Lifetime = rng(1.8, 2.8),
                Speed = rng(4, 12), Drag = 2, Size = ns(4, 12), Transparency = ns(0.45, 1)}), 12)
            K.emit(mix(STAR, {Color = ColorSequence.new(GAL_W, GAL_B), Lifetime = rng(1, 2), Speed = rng(20, 50),
                Drag = 3, Size = ns(1.6, 0), Transparency = TWINKLE}), 36)
            K.emit(mix(STAR, {Color = ColorSequence.new(GAL_K, GAL_W), Lifetime = rng(1.4, 2.2), Speed = rng(5, 14),
                Drag = 2, Size = ns(3, 0.4), Transparency = TWINKLE}), 10)
            K.ring(GAL_P, 1, 18, 0.55, OUT, 0.4)
            K.light(GAL_P, 4, 26, 0.8)
        end,
        vanish = function(_, pos) -- agujero negro: anillos que se tragan la bomba y polvo estelar que sube
            local K = fxKit(pos, 3)
            K.emit(mix(STAR, {Color = ColorSequence.new(GAL_W, GAL_P), Lifetime = rng(1.2, 2), Speed = rng(2, 7),
                Acceleration = Vector3.new(0, 6, 0), Drag = 2, Size = ns(1.3, 0), Transparency = TWINKLE}), 20)
            K.emit(mix(PUFF, {Color = ColorSequence.new(GAL_B, GAL_P), LightEmission = 0.6, Lifetime = rng(1, 1.6),
                Speed = rng(1, 4), Size = ns(2, 6), Transparency = ns(0.5, 1)}), 8)
            K.ring(GAL_P, 12, 0.5, 0.5, IN, 0.45)
            K.ring(GAL_B, 7, 0.3, 0.4, IN, 0.55)
        end,
    }

    local RAINBOW = {rgb(255, 60, 60), rgb(255, 160, 30), rgb(255, 235, 50), rgb(70, 230, 90),
        rgb(60, 170, 255), rgb(130, 80, 255), rgb(255, 90, 220)}
    local function rainbowSeq(reverse)
        local pts, n = {}, #RAINBOW
        for i = 1, n do
            local c = RAINBOW[reverse and (n + 1 - i) or i]
            pts[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
        end
        return ColorSequence.new(pts)
    end
    ANIMS.Rainbow = {
        explode = function(_, pos) -- chispas que recorren todo el arcoíris y ondas concéntricas de colores
            local K = fxKit(pos, 3)
            K.emit(mix(STAR, {Color = rainbowSeq(), Lifetime = rng(0.9, 1.6), Speed = rng(25, 50), Drag = 3,
                Size = ns(1.6, 0), Transparency = ns(0, 1)}), 42)
            K.emit(mix(PUFF, {Color = rainbowSeq(true), LightEmission = 0.5, Lifetime = rng(1.2, 2), Speed = rng(6, 16),
                Size = ns(3, 10), Transparency = ns(0.4, 1)}), 12)
            for i, c in ipairs(RAINBOW) do
                K.ring(c, 1, 8 + i * 2.6, 0.35 + i * 0.05, OUT, 0.35)
            end
            K.light(RAINBOW[3], 4, 24, 0.7)
        end,
        vanish = function(_, pos) -- ondas de colores que se encogen en cascada y chispas multicolor que suben
            local K = fxKit(pos, 3)
            K.emit(mix(STAR, {Color = rainbowSeq(true), Lifetime = rng(1, 1.8), Speed = rng(2, 8),
                Acceleration = Vector3.new(0, 8, 0), Drag = 2, Size = ns(1.3, 0), Transparency = TWINKLE}), 22)
            for i, c in ipairs(RAINBOW) do
                K.ring(c, 4 + (#RAINBOW + 1 - i) * 1.8, 0.4, 0.3 + i * 0.04, IN, 0.45)
            end
        end,
    }

    ANIMS.None = {explode = function() end, vanish = function() end}
end
local ANIM_NAMES = {"Classic", "Stars", "Smoke", "Flash", "Bees", "Galaxy", "Rainbow", "None"}

-- Cada lanzamiento tiene dos eventos, cada uno con su animación y una sola vez:
--   "explode": primera oleada de efectos del juego   "vanish": la bomba lanzada desaparece
local function trigger(J, shot, kind, pos)
    if shot[kind] then return end
    local now = os.clock()
    shot[kind] = now
    shot.last = {t = now, pos = pos} -- para ocultar los efectos originales que lleguen justo después
    if J.boomOn then
        if kind == "explode" then
            ANIMS[J.explodeStyle].explode(J.color, pos)
        else
            ANIMS[J.vanishStyle].vanish(J.color, pos)
        end
    end
    if Inspect.on then log(string.format("[%s] %s +%.1fs", J.name, kind:upper(), now - shot.t)) end
end

local handleConns = {} -- vigilancia de las bombas lanzadas (el hub no la limpia)

local function handleSpawned(obj)
    local now = os.clock()
    local pos
    local tries = (obj:IsA("Beam") or obj:IsA("Trail")) and 10 or 1 -- sus attachments pueden llegar después
    for _ = 1, tries do
        if not obj.Parent then return end
        pos = posOf(obj)
        if pos then break end
        task.wait(0.05)
    end
    if not obj.Parent then return end

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local bestJ, bestShot, bestDist, bestAge

    -- Busca el lanzamiento (de cualquier bomba) más cercano a este objeto
    if pos then
        for _, J in ipairs(jumps) do
            for _, shot in ipairs(J.shots) do
                if shotActive(J, shot, now) then
                    local age = now - shot.t
                    local d = shot.pos and (pos - shot.pos).Magnitude
                    if shot.handle then -- la bomba lanzada es la referencia más fiable de dónde está
                        local dh = (pos - shot.handle.Position).Magnitude
                        d = d and math.min(d, dh) or dh
                    end
                    if root and (not shot.pos or age <= FX_HAND_TIME) then
                        local dr = (pos - root.Position).Magnitude
                        d = d and math.min(d, dr) or dr
                    end
                    if d and (not bestDist or d < bestDist) then bestJ, bestShot, bestDist, bestAge = J, shot, d, age end
                end
            end
        end
    end

    local match = bestJ ~= nil and bestDist <= FX_NEAR
    -- lo lejano se descarta antes de recorrer sus ancestros (inCharacter es lo más caro)
    if not (match or Inspect.on) or inCharacter(obj) then return end
    local relevant = relevantFx(obj)
    local action = ""

    if match and relevant then
        -- 1) bomba lanzada: skin + vigilar cuándo desaparece
        if bestAge <= FX_HAND_TIME and isThrownBomb(obj) then
            if bestJ.thrownOn then
                skinThrown(obj, lookOf(bestJ))
                action = "SKIN"
            end
            if (bestJ.boomOn or Inspect.on) and obj.ClassName == "Part" and obj.Name == "Handle" and not bestShot.handle then
                bestShot.handle = obj
                local J, shot = bestJ, bestShot
                local conn
                conn = obj.AncestryChanged:Connect(function()
                    if obj:IsDescendantOf(workspace) then return end
                    conn:Disconnect()
                    handleConns[conn] = nil
                    shot.gone = shot.gone or os.clock()
                    if Inspect.on then
                        log(string.format("[%s] thrown Handle removed at +%.1fs", J.name, os.clock() - shot.t))
                    end
                    trigger(J, shot, "vanish", obj.Position)
                end)
                handleConns[conn] = true
            end
        end
        -- 2) partes "Effect" = oleadas de efectos del juego: la primera es la explosión, una posterior la desaparición
        if obj.Name == "Effect" and bestAge >= BOOM_MIN_AGE and bestDist <= BOOM_TRIGGER_NEAR then
            if not bestShot.explode then
                trigger(bestJ, bestShot, "explode", pos)
            elseif now - bestShot.explode >= BOOM_REARM then
                trigger(bestJ, bestShot, "vanish", pos)
            end
        end
    end

    -- 3) lo que aparece junto a un evento ya detectado se oculta (se reemplaza por el propio)
    if relevant and pos then
        for _, J in ipairs(jumps) do
            if J.boomOn then
                for _, shot in ipairs(J.shots) do
                    local b = shot.last
                    if b and now - b.t <= BOOM_TIME and (pos - b.pos).Magnitude <= BOOM_NEAR and hideable(obj) then
                        silence(obj)
                        action = action .. " HIDE"
                        break
                    end
                end
            end
        end
    end

    if Inspect.on and ((bestDist and bestDist <= 100) or (not pos and relevant)) then
        log(string.format("[%s +%.1fs] %s%s %s %s", bestJ and bestJ.name or "?", bestAge or 0,
            match and "MATCH" or "skip", action ~= "" and (" <" .. action:gsub("^%s", "") .. ">") or "",
            describe(obj), bestDist and string.format("dist=%.0f", bestDist) or "dist=?"))
    end
end

local function anyShotActive(now, onlyWithEffects)
    for _, J in ipairs(jumps) do
        if not onlyWithEffects or J.thrownOn or J.boomOn then
            for _, shot in ipairs(J.shots) do
                if shotActive(J, shot, now) then return true end
            end
        end
    end
    return false
end

local watcher
local function onAdded(obj)
    if obj.Name == FX_TAG then return end
    -- con el inspector se registran todas las clases; sin él, solo las que se modifican
    if not (Inspect.on or relevantFx(obj)) then return end
    if not anyShotActive(os.clock()) then
        updateWatcher() -- ya no hay lanzamientos vivos: deja de escuchar
        return
    end
    handleSpawned(obj)
end

-- El listener de workspace solo existe mientras hay un lanzamiento que vigilar (o con el inspector)
updateWatcher = function()
    local need = Inspect.on or anyShotActive(os.clock(), true)
    if need and not watcher then
        watcher = workspace.DescendantAdded:Connect(onAdded)
    elseif not need and watcher then
        watcher:Disconnect()
        watcher = nil
    end
end

onUnload(function()
    Inspect.on = false
    for _, J in ipairs(jumps) do table.clear(J.shots) end
    updateWatcher()
    for conn in pairs(handleConns) do conn:Disconnect() end
    table.clear(handleConns)
end)

local function dumpTools()
    local found = 0
    for _, J in ipairs(jumps) do
        for _, tool in ipairs(J.tools()) do
            found += 1
            local base = tool:GetFullName()
            log("== " .. J.name .. ": " .. base)
            for _, d in ipairs(tool:GetDescendants()) do
                log("  " .. d:GetFullName():sub(#base + 2) .. " | " .. describe(d))
            end
        end
    end
    if found == 0 then
        API.Notify("No bomb tool found. Get the bomb first (Auto-Get or the shop).", 3, nil, "x")
    else
        API.Notify(string.format(tr("Dumped %d tool(s). Use Copy Inspector Log."), found), 3, nil, "check")
    end
end

local function copyLog()
    local text = table.concat(Inspect.lines, "\n")
    local copy = setclipboard or toclipboard
    if text == "" then
        API.Notify("Inspector log is empty", 2, nil, "info")
    elseif copy then
        pcall(copy, text)
        API.Notify(string.format(tr("Inspector log copied (%d lines)"), #Inspect.lines), 2, nil, "check")
    else
        API.Notify("No clipboard support: read the log in the console", 3, nil, "x")
    end
end

----------------------------------------------------------------------
-- Herramientas de bomba en el personaje y la mochila
----------------------------------------------------------------------
local containerConns = {} -- "character" / "backpack" (el hub no limpia estas conexiones)

-- Detecta FakeBomb/GoldBomb; al repetirse sustituye la vigilancia anterior (nil = soltar)
local function hookContainer(slot, container)
    if containerConns[slot] then
        containerConns[slot]:Disconnect()
        containerConns[slot] = nil
    end
    if not container then return end
    local function check(child)
        for _, J in ipairs(jumps) do
            if child.Name == J.tool then J.onTool(child) end
        end
    end
    containerConns[slot] = container.ChildAdded:Connect(check)
    for _, child in ipairs(container:GetChildren()) do check(child) end
end

----------------------------------------------------------------------
-- Modo automático: los toques solo se escuchan mientras alguna bomba lo tenga activado
----------------------------------------------------------------------
local tapConns, touches = nil, {}

local function updateTapListeners()
    local need = false
    for _, J in ipairs(jumps) do need = need or J.enabled end
    if need and not tapConns then
        tapConns = {
            UserInputService.InputBegan:Connect(function(input, processed)
                if processed then return end
                local t = input.UserInputType
                if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
                    touches[input] = {pos = input.Position, time = os.clock()}
                end
            end),
            UserInputService.InputEnded:Connect(function(input, processed)
                local d = touches[input]
                touches[input] = nil
                -- un toque es corto y casi sin moverse (si no, es la cámara o un arrastre)
                if processed or not d or os.clock() - d.time > TAP_TIME
                    or (input.Position - d.pos).Magnitude > TAP_MOVE then return end
                for _, J in ipairs(jumps) do
                    if J.enabled and J.holding() then J.fire() end
                end
            end),
        }
    elseif not need and tapConns then
        for _, conn in ipairs(tapConns) do conn:Disconnect() end
        tapConns = nil
        table.clear(touches)
    end
end

----------------------------------------------------------------------
-- Cada bomba: estado, salto e interfaz (una sola implementación para BJ y GBJ)
----------------------------------------------------------------------
local function newJump(cfg)
    local J = {
        id = cfg.id, tool = cfg.tool, name = cfg.short, enabled = false, cooling = false, busy = false, justRespawned = false,
        autoGet = false, cdId = 0,
        color = cfg.color, customTex = nil, preset = nil, useTexture = false, skinOn = false, thrownOn = false, boomOn = false,
        explodeStyle = "Classic", vanishStyle = "Classic", power = LAUNCH_POWER, heightOffset = 0, forward = 0.1, force = THROW_FORCE,
        window = math.max(cfg.cooldown + FX_MARGIN, FX_MIN_WINDOW), shots = {},
        hooked = {}, -- [tool] = {conns = conexiones, orig = propiedades originales}
    }
    jumps[#jumps + 1] = J

    function J.tools()
        local list = {}
        for _, parent in pairs({LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack")}) do
            local t = parent:FindFirstChild(cfg.tool)
            if t then list[#list + 1] = t end
        end
        return list
    end

    local function restore(hook)
        for obj, props in pairs(hook.orig) do
            for p, v in pairs(props) do pcall(function() obj[p] = v end) end
        end
        table.clear(hook.orig)
    end

    local function unhook(tool)
        local hook = J.hooked[tool]
        if not hook then return end
        J.hooked[tool] = nil
        for _, conn in ipairs(hook.conns) do conn:Disconnect() end
    end

    -- Devuelve las herramientas a su aspecto original y suelta sus conexiones
    function J.unhookAll()
        for tool, hook in pairs(J.hooked) do
            restore(hook)
            unhook(tool)
        end
    end

    -- Reaplica la skin (con un pequeño debounce para el colorpicker)
    function J.refreshSkin()
        if J.pending then return end
        J.pending = true
        task.delay(0.1, function()
            J.pending = false
            for tool, hook in pairs(J.hooked) do
                restore(hook)
                if J.skinOn then skinTree(hook.orig, tool, lookOf(J)) end
            end
        end)
    end

    function J.onTool(tool)
        if J.hooked[tool] or not tool:IsA("Tool") then return end
        local hook = {conns = {}, orig = {}}
        J.hooked[tool] = hook
        if J.skinOn then skinTree(hook.orig, tool, lookOf(J)) end
        local conns = hook.conns
        conns[1] = tool.DescendantAdded:Connect(function(d)
            if J.skinOn then skinObject(hook.orig, d, lookOf(J)) end
        end)
        conns[2] = tool.Activated:Connect(function() markShot(J, mousePos()) end)
        conns[3] = tool.AncestryChanged:Connect(function()
            if not tool:IsDescendantOf(game) then unhook(tool) end -- destruida (muerte o fin de ronda)
        end)
    end

    function J.holding()
        local char = LocalPlayer.Character
        return char ~= nil and char:FindFirstChild(cfg.tool) ~= nil
    end

    function J.resetCooldown()
        J.cooling = false
        J.cdId += 1
        if J.bind then J.bind.SetState(nil, false) end
    end

    function J.startCooldown()
        J.cooling, J.busy = true, false
        J.cdId += 1
        local id = J.cdId
        local finish = os.clock() + cfg.cooldown -- contra el reloj: no acumula retraso
        task.spawn(function()
            local left = cfg.cooldown
            while left > 0 and J.cdId == id do
                local shown = math.ceil(left)
                if J.bind then J.bind.SetState(tostring(shown), true) end
                task.wait(left - shown + 1)
                left = finish - os.clock()
            end
            if J.cdId == id then J.resetCooldown() end
        end)
    end

    local function getTool()
        local char = LocalPlayer.Character
        if not char then return end
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        local function find() return char:FindFirstChild(cfg.tool) or (backpack and backpack:FindFirstChild(cfg.tool)) end

        local tool = find()
        if not tool then
            -- el servidor puede tardar o no contestar: se pide aparte y se espera con un límite
            local answered
            task.spawn(function()
                requestToy(cfg.tool)
                answered = os.clock()
            end)
            local limit = os.clock() + 2
            repeat
                tool = find()
                if tool or (answered and os.clock() - answered > 0.25) then break end
                task.wait()
            until os.clock() > limit
        end
        if tool and tool.Parent ~= char and not pcall(function() tool.Parent = char end) then return end
        return tool
    end

    local function attempt()
        local tool = getTool()
        if not tool then return end
        local remote = tool:FindFirstChild("Remote") or tool:WaitForChild("Remote", 0.5)
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (alive and remote and root and hum) or hum.Health <= 0 then return end -- sin bomba no hay salto

        local fresh = freshLife
        local pos, delay, source, height, force = throwTarget(J, root, fresh) -- antes de aplicar el impulso
        if Inspect.on then
            log(string.format("[%s] THROW delay=%.2fs (%s) height=%.1f power=%.0f forward=%.0f%% offset=%.1f force=%.0f/%.0f",
                J.name, delay, source, height, J.power, J.forward * 100, J.heightOffset, force, J.force))
        end
        markShot(J, pos)

        local launched = false
        local function launch()
            if launched or not root.Parent then return end
            launched = true
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X, J.power, v.Z)
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        local waitForBomb = not instantJump
        SoundService:PlayLocalSound(clickSound)
        freshLife = false
        trackSpawn(J, root, pos, waitForBomb and launch or nil, fresh)
        pcall(remote.FireServer, remote, CFrame.new(pos), force)
        if waitForBomb then
            task.delay(MAX_WAIT, launch)
        else
            launch()
        end

        task.delay(0.5, function() -- guardar la herramienta
            local t = char:FindFirstChild(cfg.tool)
            if t then pcall(function() t.Parent = LocalPlayer:FindFirstChild("Backpack") or char end) end
        end)
        local id = J.cdId
        task.delay(0.1, function()
            if J.cdId == id then J.startCooldown() end -- si reapareciste entretanto, no arranca
        end)
    end

    function J.fire()
        if not alive or J.cooling or J.busy or J.justRespawned or not isInAir() then return end
        J.busy = true
        safe(attempt) -- aunque algo falle, el botón no se queda bloqueado
        task.delay(0.5, function() J.busy = false end)
    end

    ------------------------------------------------------------------
    -- Interfaz (el hub guarda cada control; el botón flotante es independiente)
    ------------------------------------------------------------------
    local short = cfg.short
    local bindId = cfg.id .. "_bind"
    local defaultPos = UDim2.fromScale(cfg.bindX, 0.9)
    local s = cfg.tab:AddSection(cfg.title, cfg.subtitle)

    addToggle(s, "Enable Auto " .. cfg.name, false, function(v)
        J.enabled = v
        updateTapListeners()
    end)
    addToggle(s, "Auto-Get " .. cfg.toyLabel, false, function(v)
        if v and not J.autoGet then task.spawn(requestToy, cfg.tool) end
        J.autoGet = v
    end)
    addToggle(s, "Enable " .. short .. " Button", false, function(v)
        if v and not J.bind and alive then
            J.bind = createMetalButton(bindId, short, THEMES[cfg.theme], J.fire, BIND_SIZE, defaultPos, cfg.phase)
            if J.cooling then J.bind.SetState("Wait", true) end
        elseif not v and J.bind then
            J.bind.Destroy()
            J.bind = nil
        end
    end)
    addSlider(s, short .. " Launch Power", POWER_MIN, POWER_MAX, LAUNCH_POWER, function(v) J.power = v end)
    addSlider(s, short .. " Bomb Height Offset", -8, 8, 0, function(v) J.heightOffset = v end)
    addSlider(s, short .. " Throw Force (low = drop, 36 = tested)", 0, THROW_FORCE, THROW_FORCE,
        function(v) J.force = v end)
    addSlider(s, short .. " Forward Throw % (0 = straight down)", 0, 100, 10, function(v) J.forward = v / 100 end)
    s:AddButton("Reset " .. short .. " Button Position", function()
        savedPositions[bindId] = nil
        savePositions()
        if J.bind then J.bind.Gui.Position = defaultPos end
        API.Notify(short .. " button position reset", 2, nil, "check")
    end)

    local skin = addFolder(s, short .. " Skin")
    addToggle(skin, "Enable " .. short .. " Skin", false, function(v)
        J.skinOn = v
        J.refreshSkin()
    end)
    addDropdown(skin, short .. " Bomb Skin", skinNames, function(name)
        -- al restaurar, el preset ya está puesto: no debe pisar el color guardado
        if loading and J.preset == name then return end
        local color = selectSkin(J, name)
        if color and J.picker then J.picker:SetRGBValue(color) end
        J.refreshSkin()
    end)
    addToggle(skin, short .. " Use Texture (off = color only)", false, function(v)
        J.useTexture = v
        J.refreshSkin()
    end)
    local function setColor(color)
        J.color = color
        J.refreshSkin()
    end
    J.picker = skin:AddColorpicker(short .. " Skin Color", J.color, setColor)
    sync(J.picker, setColor)
    local function setTexture(text)
        J.customTex = parseTexture(text)
        J.refreshSkin()
    end
    sync(skin:AddTextBox(short .. " Custom Texture ID (Custom skin; none = no texture)", setTexture), setTexture)
    addToggle(skin, short .. " Thrown Bomb Skin", false, function(v)
        J.thrownOn = v
        updateWatcher()
    end)

    local fx = addFolder(s, short .. " Explosion")
    addToggle(fx, short .. " Custom Explosion", false, function(v)
        J.boomOn = v
        updateWatcher()
    end)
    addDropdown(fx, short .. " Explosion Style", ANIM_NAMES, function(name)
        if ANIMS[name] then J.explodeStyle = name end
    end)
    addDropdown(fx, short .. " Vanish Style", ANIM_NAMES, function(name)
        if ANIMS[name] then J.vanishStyle = name end
    end)
    fx:AddButton(short .. " Preview Animations", function()
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local pos = root.Position + workspace.CurrentCamera.CFrame.LookVector * 14
        ANIMS[J.explodeStyle].explode(J.color, pos)
        task.delay(1.6, function() ANIMS[J.vanishStyle].vanish(J.color, pos) end)
    end)
    return J
end

----------------------------------------------------------------------
-- Pestaña y secciones
----------------------------------------------------------------------
local tab = API.CreateTab("Bomb Jump+", "/1188studiooficial-hash/AstroBombJump-Plus/refs/heads/main/Bomb%20Jump%20Icon")

local about = tab:AddSection("About", "Information")
about:AddParagraph("Bomb Jump+", "Plugin Made by @lzzzx")
addToggle(about, "Stop Button Animation", false, function(v)
    animEnabled = not v
    applyAnimationSetting()
end)
addToggle(about, "Mute Button SFX", false, function(v)
    settings.mute = v
    for b in pairs(buttons) do b.Sound.Volume = v and 0 or 0.5 end
end)
addToggle(about, "Lock Buttons", false, function(v) settings.lock = v end)
addToggle(about, "Lite Effects (less lag)", true, function(v) liteFx = v end)
addToggle(about, "Wait For Bomb Before Jumping", false, function(v) instantJump = not v end)
addSlider(about, "Ping Compensation % (0 = off)", 0, 150, 55, function(v) pingScale = v / 100 end)

local calibStatus = about.AddStatus and about:AddStatus("Throw Calibration", "Not measured yet", "warn")
showCalibration = function()
    if not calibStatus then return end
    local delay = spawnDelay or firstDelay
    if delay then
        calibStatus:SetValue(string.format("%s %.2fs", tr("Delay"), delay), "ok")
    else
        calibStatus:SetValue(tr("Not measured yet"), "warn")
    end
end
showCalibration()
about:AddButton("Reset Throw Calibration", function()
    spawnDelay, firstDelay, riseRatio = nil, nil, 1
    writeCalibration()
    showCalibration()
    API.Notify("Throw calibration reset", 2, nil, "check")
end)
if not canSave then
    API.Notify("Your executor cannot save files: button positions and throw calibration will not be kept.", 4, nil, "x")
end

newJump({
    tab = tab, id = "bombjump", title = "Bomb Jump+", subtitle = "MM2/MMV",
    name = "Bomb Jump", short = "BJ", tool = "FakeBomb", toyLabel = "Fake Bomb",
    cooldown = 21, theme = "silver", bindX = 0.1, phase = 0, color = rgb(205, 210, 220),
})

if modded then
    newJump({
        tab = tab, id = "goldbombjump", title = "Gold Bomb Jump+", subtitle = "MMV",
        name = "Gold Bomb Jump", short = "GBJ", tool = "GoldBomb", toyLabel = "Gold Bomb",
        cooldown = 3, theme = "gold", bindX = 0.2, phase = 1.4, color = rgb(255, 200, 40),
    })
end

-- Herramientas para descubrir cómo está armada cada bomba y sus efectos
local insp = tab:AddSection("Skin Inspector", "Debug")
insp:AddParagraph("How to use", "1) Press Start Inspector Log. 2) Throw each bomb. 3) Press Dump Bomb Tools. 4) Press Copy Inspector Log and send it.")
-- botón y no interruptor: así el hub no lo deja encendido (gastando) al volver a entrar
local inspButton
inspButton = insp:AddButton("Start Inspector Log", function()
    Inspect.on = not Inspect.on
    updateWatcher()
    if type(inspButton) == "table" and inspButton.SetValue then
        inspButton:SetValue(tr(Inspect.on and "Stop Inspector Log" or "Start Inspector Log"))
    end
    API.Notify(Inspect.on and "Inspector on" or "Inspector off", 2, nil, "info")
end)
insp:AddButton("Dump Bomb Tools", dumpTools)
insp:AddButton("Copy Inspector Log", copyLog)
insp:AddButton("Clear Inspector Log", function() table.clear(Inspect.lines) Inspect.last = nil end)

----------------------------------------------------------------------
-- Arranque: herramientas actuales, reaparición y limpieza
----------------------------------------------------------------------
hookContainer("character", LocalPlayer.Character)
hookContainer("backpack", LocalPlayer:FindFirstChild("Backpack"))

-- al reaparecer llega una mochila nueva
local backpackConn = LocalPlayer.ChildAdded:Connect(function(child)
    if child:IsA("Backpack") then hookContainer("backpack", child) end
end)

local life = 0
local characterConn = LocalPlayer.CharacterAdded:Connect(function(char)
    life += 1
    local mine = life
    table.clear(touches)
    freshLife = true
    hookContainer("character", char)
    for _, J in ipairs(jumps) do
        J.resetCooldown()
        J.busy, J.justRespawned = false, true
    end
    task.wait(1)
    if mine ~= life or not alive then return end -- volviste a reaparecer: manda la llamada nueva
    for _, J in ipairs(jumps) do J.justRespawned = false end
    task.wait(0.2)
    if mine ~= life or not alive then return end
    for _, J in ipairs(jumps) do
        if J.autoGet then task.spawn(requestToy, J.tool) end
    end
end)

onUnload(function()
    characterConn:Disconnect()
    backpackConn:Disconnect()
    hookContainer("character", nil)
    hookContainer("backpack", nil)
    for _, J in ipairs(jumps) do
        J.enabled, J.autoGet, J.skinOn, J.thrownOn, J.boomOn = false, false, false, false, false
        J.cdId += 1
        J.unhookAll()
        if J.bind then
            J.bind.Destroy()
            J.bind = nil
        end
    end
    updateTapListeners()
end)

task.delay(1, function() loading = false end)
API.Notify("Bomb Jump+ loaded", 3, nil, "check")
