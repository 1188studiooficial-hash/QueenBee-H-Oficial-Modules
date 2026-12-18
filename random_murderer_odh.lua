--> Random Murderer (ODH Plugin) + Blacklist

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local shared = odh_shared_plugins
local LocalPlayer = Players.LocalPlayer

-- Si se vuelve a ejecutar el script, apaga la copia anterior (evita comandos duplicados)
local env = getgenv and getgenv() or _G
if env.RandomMurdererCleanup then
    pcall(env.RandomMurdererCleanup)
end

--------------------------------------------------------------------
-- Configuración
--------------------------------------------------------------------
local BUTTON_SIZE = 54      -- diámetro del botón (px)
local HOLD_TO_DRAG = 3      -- segundos manteniendo para poder moverlo
local COOLDOWN = 0.35       -- segundos mínimos entre usos
local SHINE_EVERY = 3.5     -- cada cuántos segundos pasa el reflejo

local GOLD = Color3.fromRGB(255, 215, 100)

--------------------------------------------------------------------
-- UI de ODH
--------------------------------------------------------------------
local tab = shared.CreateTab("Random Tools", "/axioriasolver/testplugin/refs/heads/main/icon")

local mainSection = tab:AddSection("Random Murderer", "Mobile Floating Button")
local autoSection = tab:AddSection("Modo automático", "Al terminar las votaciones")
local blSection = tab:AddSection("Blacklist", "Jugadores excluidos del random")

--------------------------------------------------------------------
-- Estado
--------------------------------------------------------------------
local ScreenGui
local Button
local StatusLabel
local Connections = {}
local Enabled = false
local LastFire = 0
local StatusToken = 0

local Blacklist = {}          -- [nombre_en_minusculas] = nombre_original
local PendingRemove = nil
local blDropdown
local blLabel

local EMPTY_ITEM = "(vacía)"

--------------------------------------------------------------------
-- Guardado de posición del botón
--------------------------------------------------------------------
local SAVE_FILE = "RandomMurderer_Pos.json"
local DEFAULT_POSITION = UDim2.new(0.5, -BUTTON_SIZE / 2, 0.75, 0)

local function LoadSavedPosition()
    if not (isfile and readfile) then return nil end

    local ok, data = pcall(function()
        if not isfile(SAVE_FILE) then return nil end
        return HttpService:JSONDecode(readfile(SAVE_FILE))
    end)

    if ok and type(data) == "table" and type(data.x) == "number" and type(data.y) == "number" then
        return data
    end
    return nil
end

local SavedPosition = LoadSavedPosition() -- { x = fracción, y = fracción } de la pantalla

local function WriteSaveFile(content)
    if not writefile then
        shared.Notify("Tu executor no soporta writefile", 2)
        return false
    end

    local ok, err = pcall(writefile, SAVE_FILE, content)
    if not ok then
        warn("[Random Murderer] No se pudo guardar:", err)
    end
    return ok
end

-- Guarda la posición como fracción de la pantalla (funciona aunque cambie el tamaño)
local function SavePosition(btn)
    if not (btn and btn.Parent and ScreenGui) then return end

    local area = ScreenGui.AbsoluteSize
    if area.X <= 0 or area.Y <= 0 then return end

    local pos = btn.Position
    local x = pos.X.Scale * area.X + pos.X.Offset
    local y = pos.Y.Scale * area.Y + pos.Y.Offset

    SavedPosition = { x = x / area.X, y = y / area.Y }

    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, SavedPosition)
    if ok and WriteSaveFile(encoded) then
        shared.Notify("Posición del botón guardada", 1)
    end
end

local function GetStartPosition()
    if SavedPosition and ScreenGui then
        local area = ScreenGui.AbsoluteSize
        if area.X > 0 and area.Y > 0 then
            local x = math.clamp(SavedPosition.x * area.X, 0, math.max(0, area.X - BUTTON_SIZE))
            local y = math.clamp(SavedPosition.y * area.Y, 0, math.max(0, area.Y - BUTTON_SIZE))
            return UDim2.fromOffset(x, y)
        end
    end
    return DEFAULT_POSITION
end

local function ResetSavedPosition()
    SavedPosition = nil
    WriteSaveFile("{}")

    if Button and Button.Parent then
        TweenService:Create(
            Button,
            TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Position = DEFAULT_POSITION }
        ):Play()
    end

    shared.Notify("Posición del botón restablecida", 2)
end

--------------------------------------------------------------------
-- Blacklist
--------------------------------------------------------------------
local function IsBlacklisted(name)
    return Blacklist[string.lower(name)] ~= nil
end

local function GetBlacklistArray()
    local list = {}
    for _, name in pairs(Blacklist) do
        table.insert(list, name)
    end
    table.sort(list, function(a, b) return a:lower() < b:lower() end)
    return list
end

local function RefreshBlacklistUI()
    local list = GetBlacklistArray()

    if blLabel then
        blLabel:SetValue("En blacklist: " .. #list)
    end

    if blDropdown then
        blDropdown:ChangeItems(#list > 0 and list or { EMPTY_ITEM })
    end

    if PendingRemove and not IsBlacklisted(PendingRemove) then
        PendingRemove = nil
    end
end

local function AddToBlacklist(name)
    if not name or name == "" then return false end
    if name == LocalPlayer.Name then
        shared.Notify("No puedes ponerte a ti mismo en la blacklist", 2)
        return false
    end
    if IsBlacklisted(name) then
        shared.Notify(name .. " ya está en la blacklist", 2)
        return false
    end

    Blacklist[string.lower(name)] = name
    RefreshBlacklistUI()
    shared.Notify(name .. " añadido a la blacklist", 2)
    return true
end

local function RemoveFromBlacklist(name)
    if not name or not IsBlacklisted(name) then return false end

    local original = Blacklist[string.lower(name)]
    Blacklist[string.lower(name)] = nil
    RefreshBlacklistUI()
    shared.Notify(original .. " quitado de la blacklist", 2)
    return true
end

local function FindPlayer(text)
    text = string.lower(text)

    for _, player in ipairs(Players:GetPlayers()) do
        if string.lower(player.Name) == text or string.lower(player.DisplayName) == text then
            return player
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if string.sub(string.lower(player.Name), 1, #text) == text
        or string.sub(string.lower(player.DisplayName), 1, #text) == text then
            return player
        end
    end

    return nil
end

--------------------------------------------------------------------
-- Chat
--------------------------------------------------------------------
local function SendChat(message)
    return pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local channel = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            if not channel then
                error("RBXGeneral no encontrado")
            end
            channel:SendAsync(message)
        else
            local events = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local say = events and events:FindFirstChild("SayMessageRequest")
            if not say then
                error("Chat legacy no encontrado")
            end
            say:FireServer(message, "All")
        end
    end)
end

--------------------------------------------------------------------
-- Efectos visuales
--------------------------------------------------------------------
local function ShowStatus(text, color)
    if not StatusLabel then return end

    StatusToken += 1
    local token = StatusToken

    StatusLabel.Text = text
    StatusLabel.TextColor3 = color or GOLD
    StatusLabel.Visible = true

    task.delay(1.6, function()
        if token == StatusToken and StatusLabel then
            StatusLabel.Visible = false
        end
    end)
end

--------------------------------------------------------------------
-- Lógica principal (NO bloquea: el envío va en su propio hilo)
--------------------------------------------------------------------
local PlayShine -- se asigna al crear el botón
local SetBorderAnimated -- se asigna al crear el botón
local BorderConn
local BorderFrozen = false -- true = borde detenido (modo rendimiento)

--------------------------------------------------------------------
-- Selector compartido (botón manual + modo automático)
-- Nunca elige a la misma persona dos veces seguidas: el nombre anterior
-- queda bloqueado hasta que salga uno distinto.
--------------------------------------------------------------------
local LastPicked = nil -- nombre elegido en el último intento (manual o automático)

local function PickPlayer()
    local candidates = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not IsBlacklisted(player.Name) then
            table.insert(candidates, player)
        end
    end

    if #candidates == 0 then
        return nil
    end

    -- Quita al último elegido si hay al menos otra opción
    if #candidates > 1 and LastPicked then
        local filtered = {}
        for _, player in ipairs(candidates) do
            if player.Name ~= LastPicked then
                table.insert(filtered, player)
            end
        end
        if #filtered > 0 then
            candidates = filtered
        end
    end

    local selected = candidates[math.random(1, #candidates)]
    LastPicked = selected.Name
    return selected
end

-- Elige a alguien y manda "/murderer <nombre>". Devuelve el jugador (o nil).
local function SendRandomMurderer()
    local selected = PickPlayer()
    if not selected then
        ShowStatus("SIN JUGADORES", Color3.fromRGB(255, 120, 120))
        return nil
    end

    ShowStatus(selected.Name)

    task.spawn(function()
        local ok, err = SendChat("/murderer " .. selected.Name)
        if not ok then
            warn("[Random Murderer] Error al enviar:", err)
            ShowStatus("ERROR CHAT", Color3.fromRGB(255, 120, 120))
        end
    end)

    return selected
end

local function Fire()
    if not Enabled then return end

    local now = os.clock()
    if now - LastFire < COOLDOWN then return end
    LastFire = now

    if PlayShine then PlayShine() end

    SendRandomMurderer()
end

--------------------------------------------------------------------
-- Modo automático: al terminar las votaciones manda el comando y,
-- opcionalmente, varios comandos extra con un intervalo entre cada uno.
--------------------------------------------------------------------
local AutoEnabled = false
local ExtraEnabled = true
local ExtraCount = 3          -- cuántos comandos extra tras el primero
local ExtraInterval = 0.5     -- segundos entre cada comando extra
local AutoToken = 0           -- invalida el bucle de detección anterior
local SeqToken = 0            -- invalida la secuencia de envío en curso
local autoStateLabel          -- label de ODH con el estado

local function SetAutoState(text)
    if autoStateLabel then
        autoStateLabel:SetValue(text)
    end
end

local function path(root, ...)
    for _, name in ipairs({ ... }) do
        root = root and root:FindFirstChild(name)
    end
    return root
end

-- Misma detección que el addon de votación de MM2: hay votación abierta
-- mientras existan paneles de mapa visibles (VotePad1..3).
local function VotingOpen()
    local parent
    for _, model in ipairs(workspace:GetChildren()) do
        local pads = model:FindFirstChild("VotePads")
        if pads then
            if model:FindFirstChild("VotePad1") then
                parent = model
                break
            elseif pads:FindFirstChild("VotePad1") then
                parent = pads
                break
            end
        end
    end

    if not parent then return false end

    for index = 1, 3 do
        local model = parent:FindFirstChild("VotePad" .. index)
        local info = model and model:FindFirstChild("VoteInfoGui")
        local label = path(info, "Container", "MapName")
        if info and info.Enabled and label and label.Visible and label.Text ~= "" then
            return true
        end
    end

    return false
end

local function RunAutoSequence()
    SeqToken += 1
    local token = SeqToken

    task.spawn(function()
        -- 1) Primer comando al terminar las votaciones
        local first = SendRandomMurderer()
        if not first then
            SetAutoState("Sin jugadores disponibles")
            return
        end
        SetAutoState("Enviado: " .. first.Name)

        -- 2) Comandos extra
        if not ExtraEnabled or ExtraCount <= 0 then
            return
        end

        for i = 1, ExtraCount do
            task.wait(ExtraInterval)

            if token ~= SeqToken or not AutoEnabled then
                SetAutoState("Secuencia cancelada")
                return
            end

            local extra = SendRandomMurderer()
            if not extra then
                SetAutoState("Sin jugadores disponibles")
                return
            end
            SetAutoState(("Extra %d/%d: %s"):format(i, ExtraCount, extra.Name))
        end

        SetAutoState("Listo · esperando próxima votación")
    end)
end

local function StartAutoLoop()
    AutoToken += 1
    local token = AutoToken

    task.spawn(function()
        local wasOpen = false
        local openSince = 0
        local closedSince = nil

        while AutoEnabled and AutoToken == token do
            local open = VotingOpen()
            local now = os.clock()

            if open then
                if not wasOpen then
                    wasOpen = true
                    openSince = now
                    SeqToken += 1 -- una votación nueva cancela cualquier secuencia pendiente
                    SetAutoState("Votación abierta · esperando que termine")
                end
                closedSince = nil
            elseif wasOpen then
                closedSince = closedSince or now

                -- Debounce: cerrada 0.4s seguidos y abierta al menos 1s antes
                if now - closedSince >= 0.4 then
                    wasOpen = false
                    closedSince = nil

                    if now - openSince >= 1 then
                        RunAutoSequence()
                    end
                end
            end

            task.wait(0.2)
        end
    end)
end

local function StopAuto()
    AutoEnabled = false
    AutoToken += 1
    SeqToken += 1
    SetAutoState("Automático apagado")
end

local function CreateButton()
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

    ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "RandomMurdererGui"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.DisplayOrder = 999
    ScreenGui.Parent = PlayerGui

    -- Botón circular
    local btn = Instance.new("TextButton")
    btn.Name = "RandomButton"
    btn.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
    btn.Position = GetStartPosition()
    btn.BackgroundColor3 = Color3.new(1, 1, 1)
    btn.AutoButtonColor = false
    btn.Text = "?"
    btn.TextColor3 = GOLD
    btn.TextSize = 26
    btn.Font = Enum.Font.GothamBlack
    btn.BorderSizePixel = 0
    btn.Parent = ScreenGui
    Button = btn

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    local scale = Instance.new("UIScale")
    scale.Parent = btn

    -- Fondo oscuro con degradado sutil
    local bg = Instance.new("UIGradient")
    bg.Color = ColorSequence.new(Color3.fromRGB(18, 18, 22), Color3.fromRGB(62, 58, 52))
    bg.Rotation = 90
    bg.Parent = btn

    -- Borde metálico dorado animado
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 3
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Parent = btn

    local strokeGradient = Instance.new("UIGradient")
    strokeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(120, 85, 20)),
        ColorSequenceKeypoint.new(0.18, Color3.fromRGB(255, 215, 95)),
        ColorSequenceKeypoint.new(0.32, Color3.fromRGB(255, 248, 205)),
        ColorSequenceKeypoint.new(0.48, Color3.fromRGB(175, 128, 36)),
        ColorSequenceKeypoint.new(0.68, Color3.fromRGB(88, 62, 14)),
        ColorSequenceKeypoint.new(0.84, Color3.fromRGB(255, 225, 120)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(120, 85, 20)),
    })
    strokeGradient.Parent = stroke

    -- Activa/desactiva la rotación del borde (al detenerla se libera el Heartbeat)
    SetBorderAnimated = function(animated)
        if BorderConn then
            BorderConn:Disconnect()
            BorderConn = nil
        end

        if animated then
            BorderConn = RunService.Heartbeat:Connect(function()
                if strokeGradient.Parent then
                    strokeGradient.Rotation = (os.clock() * 90) % 360
                end
            end)
        else
            strokeGradient.Rotation = 35 -- pose fija con el brillo bien visible
        end
    end

    SetBorderAnimated(not BorderFrozen)

    -- Reflejo que cruza el botón
    local shine = Instance.new("Frame")
    shine.Name = "Shine"
    shine.Size = UDim2.fromScale(1, 1)
    shine.BackgroundColor3 = Color3.new(1, 1, 1)
    shine.BorderSizePixel = 0
    shine.ClipsDescendants = true
    shine.ZIndex = 2
    shine.Parent = btn

    local shineCorner = Instance.new("UICorner")
    shineCorner.CornerRadius = UDim.new(1, 0)
    shineCorner.Parent = shine

    local shineGradient = Instance.new("UIGradient")
    shineGradient.Rotation = 30
    shineGradient.Offset = Vector2.new(-1, 0)
    shineGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 1),
        NumberSequenceKeypoint.new(0.38, 1),
        NumberSequenceKeypoint.new(0.50, 0.55),
        NumberSequenceKeypoint.new(0.62, 1),
        NumberSequenceKeypoint.new(1.00, 1),
    })
    shineGradient.Parent = shine

    PlayShine = function()
        if not shineGradient.Parent then return end
        shineGradient.Offset = Vector2.new(-1, 0)
        TweenService:Create(
            shineGradient,
            TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            { Offset = Vector2.new(1, 0) }
        ):Play()
    end

    task.spawn(function()
        while Enabled and Button == btn and btn.Parent do
            if not BorderFrozen then
                PlayShine()
            end
            task.wait(SHINE_EVERY)
        end
    end)

    -- Etiqueta de estado (se mueve junto con el botón)
    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Size = UDim2.fromOffset(130, 18)
    status.Position = UDim2.new(0.5, -65, 0, -24)
    status.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    status.BackgroundTransparency = 0.25
    status.TextColor3 = GOLD
    status.TextSize = 12
    status.Font = Enum.Font.GothamBold
    status.Text = ""
    status.Visible = false
    status.BorderSizePixel = 0
    status.ZIndex = 3
    status.Parent = btn
    StatusLabel = status

    local statusCorner = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 9)
    statusCorner.Parent = status

    ----------------------------------------------------------------
    -- Input: toque = random | mantener 5s = mover
    ----------------------------------------------------------------
    local holding = false
    local dragging = false
    local pressId = 0
    local activeInput
    local endConn
    local holdStart = 0
    local startPosition
    local startInputPosition

    local function SetDragVisual(on)
        stroke.Thickness = on and 4 or 3
        bg.Color = on
            and ColorSequence.new(Color3.fromRGB(20, 40, 80), Color3.fromRGB(60, 110, 190))
            or ColorSequence.new(Color3.fromRGB(18, 18, 22), Color3.fromRGB(62, 58, 52))
    end

    local function FinishPress()
        if not holding then return end

        local wasDragging = dragging
        holding = false
        dragging = false
        activeInput = nil
        pressId += 1

        if endConn then
            endConn:Disconnect()
            endConn = nil
        end

        SetDragVisual(false)
        TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()

        if wasDragging then
            SavePosition(btn)
        elseif Enabled then
            task.spawn(Fire)
        end
    end

    table.insert(Connections, btn.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch
        and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end

        -- Reinicia cualquier estado viejo para que nunca se quede trabado
        if endConn then
            endConn:Disconnect()
            endConn = nil
        end

        holding = true
        dragging = false
        activeInput = input
        pressId += 1
        local myPress = pressId
        holdStart = os.clock()
        startPosition = btn.Position
        startInputPosition = input.Position

        TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 0.9 }):Play()

        -- Detecta el fin de ESTE toque específico
        endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                FinishPress()
            end
        end)

        task.spawn(function()
            while holding and pressId == myPress and Enabled do
                if os.clock() - holdStart >= HOLD_TO_DRAG then
                    -- Re-calibra desde la posición actual del dedo para que no "salte"
                    startPosition = btn.Position
                    startInputPosition = activeInput and activeInput.Position or startInputPosition
                    dragging = true
                    SetDragVisual(true)
                    TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.15 }):Play()
                    break
                end
                task.wait(0.05)
            end
        end)
    end))

    table.insert(Connections, UserInputService.InputChanged:Connect(function(input)
        if not (holding and dragging) then return end

        local isMove = input == activeInput
            or input.UserInputType == Enum.UserInputType.MouseMovement

        if isMove and btn.Parent then
            local delta = input.Position - startInputPosition
            local area = ScreenGui.AbsoluteSize

            local x = startPosition.X.Scale * area.X + startPosition.X.Offset + delta.X
            local y = startPosition.Y.Scale * area.Y + startPosition.Y.Offset + delta.Y

            -- Se mantiene dentro de la pantalla
            x = math.clamp(x, 0, math.max(0, area.X - BUTTON_SIZE))
            y = math.clamp(y, 0, math.max(0, area.Y - BUTTON_SIZE))

            btn.Position = UDim2.fromOffset(x, y)
        end
    end))
end

local function DestroyButton()
    Enabled = false

    for _, connection in ipairs(Connections) do
        connection:Disconnect()
    end
    table.clear(Connections)

    if ScreenGui then
        ScreenGui:Destroy()
    end

    ScreenGui = nil
    if BorderConn then
        BorderConn:Disconnect()
        BorderConn = nil
    end

    Button = nil
    StatusLabel = nil
    PlayShine = nil
    SetBorderAnimated = nil
end

--------------------------------------------------------------------
-- Controles: Random Murderer
--------------------------------------------------------------------
mainSection:AddToggle("Random Murderer Button", function(state)
    if state then
        if Enabled then return end
        Enabled = true
        CreateButton()
        shared.Notify("Random Murderer activado", 2)
    else
        DestroyButton()
        shared.Notify("Random Murderer desactivado", 2)
    end
end)

mainSection:AddToggle("Detener animación del borde", function(state)
    BorderFrozen = state

    if SetBorderAnimated then
        SetBorderAnimated(not state)
    end

    shared.Notify(state and "Borde detenido (modo rendimiento)" or "Borde animado activado", 2)
end)

mainSection:AddParagraph(
    "Cómo usar",
    "Toca el botón para elegir un jugador al azar. Mantenlo presionado 3 segundos (se pone azul y crece un poco) para moverlo; al soltar se queda fijo."
)

mainSection:AddButton("Resetear posición del botón", function()
    ResetSavedPosition()
end)

--------------------------------------------------------------------
-- Controles: Modo automático
--------------------------------------------------------------------
autoSection:AddParagraph(
    "Cómo funciona",
    "Cuando termina la votación de mapas manda /murderer con alguien al azar. Si activas los comandos extra, envía más después del primero. Nunca repite a la misma persona dos veces seguidas."
)

autoStateLabel = autoSection:AddLabel("Automático apagado", true)

autoSection:AddToggle("Modo automático", function(state)
    if state then
        if AutoEnabled then return end
        AutoEnabled = true
        SetAutoState("Esperando votación...")
        StartAutoLoop()
        shared.Notify("Modo automático activado", 2)
    else
        StopAuto()
        shared.Notify("Modo automático desactivado", 2)
    end
end)

autoSection:AddToggle("Enviar comandos extra", function(state)
    ExtraEnabled = state
end)

autoSection:AddSlider("Cantidad de comandos extra", 1, 30, ExtraCount, function(value)
    ExtraCount = math.clamp(math.floor(value + 0.5), 1, 30)
end)

autoSection:AddSlider("Intervalo entre comandos (seg)", 0.1, 5, ExtraInterval, function(value)
    ExtraInterval = math.clamp(math.floor(value * 20 + 0.5) / 20, 0.1, 5)
end)

--------------------------------------------------------------------
-- Controles: Blacklist
--------------------------------------------------------------------
blLabel = blSection:AddLabel("En blacklist: 0", true)

blSection:AddPlayerDropdown("Añadir jugador a blacklist", function(player)
    if player then
        AddToBlacklist(player.Name)
    end
end)

blSection:AddTextBox("Añadir por nombre", function(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end

    local player = FindPlayer(text)
    AddToBlacklist(player and player.Name or text)
end)

blDropdown = blSection:AddDropdown("Blacklist actual", { EMPTY_ITEM }, function(selected)
    if selected == EMPTY_ITEM then
        PendingRemove = nil
    else
        PendingRemove = selected
    end
end)

blSection:AddButton("Quitar seleccionado", function()
    if not PendingRemove then
        shared.Notify("Selecciona a alguien en 'Blacklist actual'", 2)
        return
    end
    RemoveFromBlacklist(PendingRemove)
    PendingRemove = nil
end)

blSection:AddButton("Vaciar blacklist", function()
    if next(Blacklist) == nil then
        shared.Notify("La blacklist ya está vacía", 2)
        return
    end
    table.clear(Blacklist)
    PendingRemove = nil
    RefreshBlacklistUI()
    shared.Notify("Blacklist vaciada", 2)
end)

--------------------------------------------------------------------
-- Limpieza al re-ejecutar
--------------------------------------------------------------------
env.RandomMurdererCleanup = function()
    StopAuto()
    DestroyButton()
end
