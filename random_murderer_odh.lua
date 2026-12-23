--> Random Murderer + Random Sheriff + Random Map (ODH Plugin) + Blacklist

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
local SHERIFF_GAP = 0.15     -- segundos entre /murderer y su /sheriff en el automático

local GOLD = Color3.fromRGB(255, 215, 100)
local SILVER_BLUE = Color3.fromRGB(150, 205, 255)

-- Aspecto de cada botón flotante
local STYLES = {
    murderer = {
        title = "Murderer",
        guiName = "RandomMurdererGui",
        text = "?",
        accent = GOLD,
        defaultPosition = UDim2.new(0.5, -BUTTON_SIZE / 2, 0.75, 0),
        bg = ColorSequence.new(Color3.fromRGB(18, 18, 22), Color3.fromRGB(62, 58, 52)),
        dragBg = ColorSequence.new(Color3.fromRGB(20, 40, 80), Color3.fromRGB(60, 110, 190)),
        stroke = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(120, 85, 20)),
            ColorSequenceKeypoint.new(0.18, Color3.fromRGB(255, 215, 95)),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(255, 248, 205)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(175, 128, 36)),
            ColorSequenceKeypoint.new(0.68, Color3.fromRGB(88, 62, 14)),
            ColorSequenceKeypoint.new(0.84, Color3.fromRGB(255, 225, 120)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(120, 85, 20)),
        }),
    },
    sheriff = {
        title = "Sheriff",
        guiName = "RandomSheriffGui",
        text = "S",
        accent = SILVER_BLUE,
        defaultPosition = UDim2.new(0.5, BUTTON_SIZE / 2 + 12, 0.75, 0),
        bg = ColorSequence.new(Color3.fromRGB(14, 18, 28), Color3.fromRGB(44, 58, 82)),
        dragBg = ColorSequence.new(Color3.fromRGB(20, 70, 40), Color3.fromRGB(60, 160, 100)),
        stroke = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(70, 90, 120)),
            ColorSequenceKeypoint.new(0.18, Color3.fromRGB(170, 205, 255)),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(240, 248, 255)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(110, 140, 185)),
            ColorSequenceKeypoint.new(0.68, Color3.fromRGB(45, 60, 90)),
            ColorSequenceKeypoint.new(0.84, Color3.fromRGB(190, 220, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(70, 90, 120)),
        }),
    },
    map = {
        title = "Map",
        guiName = "RandomMapGui",
        text = "M",
        accent = Color3.fromRGB(130, 255, 175),
        defaultPosition = UDim2.new(0.5, -BUTTON_SIZE * 1.5 - 12, 0.75, 0),
        bg = ColorSequence.new(Color3.fromRGB(12, 24, 18), Color3.fromRGB(38, 72, 52)),
        dragBg = ColorSequence.new(Color3.fromRGB(55, 25, 80), Color3.fromRGB(130, 75, 180)),
        stroke = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(30, 100, 65)),
            ColorSequenceKeypoint.new(0.18, Color3.fromRGB(100, 235, 155)),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(225, 255, 238)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(55, 165, 105)),
            ColorSequenceKeypoint.new(0.68, Color3.fromRGB(20, 72, 45)),
            ColorSequenceKeypoint.new(0.84, Color3.fromRGB(135, 250, 180)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(30, 100, 65)),
        }),
    },
}

--------------------------------------------------------------------
-- Mapas para /map
--------------------------------------------------------------------
local MAP_CATEGORIES = { "Normales", "Navidad", "Halloween", "Verano", "Mezclado" }

local MAPS = {
    Normales = {
        "ResearchFacility", "Hospital", "Hotel", "Bank", "Factory", "PoliceStation",
        "Mansion", "House", "Office", "MilBase", "BioLab", "Workplace",
    },
    Halloween = {
        "Farmhouse", "Manor", "Mineshaft", "Barn", "VampireCastle", "Spaceship", "HauntedHouse",
    },
    Navidad = {
        "Workshop", "LogCabin", "TrainStation", "IceCastle", "SkiLodge", "ChristmasInItaly", "SkiVillage",
    },
    Verano = {
        "BeachResort", "Yacht", "Pier",
    },
}

-- "Mezclado" = normales + todos los de evento
MAPS.Mezclado = {}
for _, category in ipairs({ "Normales", "Navidad", "Halloween", "Verano" }) do
    for _, mapName in ipairs(MAPS[category]) do
        table.insert(MAPS.Mezclado, mapName)
    end
end

--------------------------------------------------------------------
-- UI de ODH
--------------------------------------------------------------------
local tab = shared.CreateTab("Random Tools", "/axioriasolver/testplugin/refs/heads/main/icon")

local mainSection = tab:AddSection("Random Murderer", "Mobile Floating Button")
local sheriffSection = tab:AddSection("Random Sheriff", "Distinto al Murderer")
local mapSection = tab:AddSection("Random Map", "Al aparecer las votaciones")
local autoSection = tab:AddSection("Modo automático", "Al terminar las votaciones")
local blSection = tab:AddSection("Blacklist", "Jugadores excluidos del random")

--------------------------------------------------------------------
-- Estado
--------------------------------------------------------------------
local Buttons = {}   -- [kind] = botón flotante activo ("murderer" / "sheriff")

local Blacklist = {}          -- [nombre_en_minusculas] = nombre_original
local PendingRemove = nil
local blDropdown
local blLabel

local EMPTY_ITEM = "(vacía)"

--------------------------------------------------------------------
-- Guardado de posición de los botones (una posición por botón)
--------------------------------------------------------------------
local SAVE_FILE = "RandomMurderer_Pos.json"

-- Formato: { murderer = {x=,y=}, sheriff = {x=,y=} } (fracciones de la pantalla)
-- También lee el formato antiguo { x=, y= } y lo toma como el del Murderer.
local function LoadSavedPositions()
    local result = {}
    if not (isfile and readfile) then return result end

    local ok, data = pcall(function()
        if not isfile(SAVE_FILE) then return nil end
        return HttpService:JSONDecode(readfile(SAVE_FILE))
    end)
    if not (ok and type(data) == "table") then return result end

    local function valid(p)
        return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number"
    end

    if valid(data) then
        result.murderer = { x = data.x, y = data.y }
    end
    for kind in pairs(STYLES) do
        if valid(data[kind]) then
            result[kind] = { x = data[kind].x, y = data[kind].y }
        end
    end
    return result
end

local SavedPositions = LoadSavedPositions()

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

local function PersistPositions()
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, SavedPositions)
    if not ok then return false end
    return WriteSaveFile(encoded)
end

-- Guarda la posición como fracción de la pantalla (funciona aunque cambie el tamaño)
local function SavePosition(obj)
    local btn = obj and obj.btn
    if not (btn and btn.Parent and obj.gui) then return end

    local area = obj.gui.AbsoluteSize
    if area.X <= 0 or area.Y <= 0 then return end

    local pos = btn.Position
    local x = pos.X.Scale * area.X + pos.X.Offset
    local y = pos.Y.Scale * area.Y + pos.Y.Offset

    SavedPositions[obj.kind] = { x = x / area.X, y = y / area.Y }

    if PersistPositions() then
        shared.Notify("Posición del botón " .. STYLES[obj.kind].title .. " guardada", 1)
    end
end

local function GetStartPosition(kind, gui)
    local saved = SavedPositions[kind]
    if saved and gui then
        local area = gui.AbsoluteSize
        if area.X > 0 and area.Y > 0 then
            local x = math.clamp(saved.x * area.X, 0, math.max(0, area.X - BUTTON_SIZE))
            local y = math.clamp(saved.y * area.Y, 0, math.max(0, area.Y - BUTTON_SIZE))
            return UDim2.fromOffset(x, y)
        end
    end
    return STYLES[kind].defaultPosition
end

local function ResetSavedPosition(kind)
    SavedPositions[kind] = nil
    PersistPositions()

    local obj = Buttons[kind]
    if obj and obj.btn and obj.btn.Parent then
        TweenService:Create(
            obj.btn,
            TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Position = STYLES[kind].defaultPosition }
        ):Play()
    end

    shared.Notify("Posición del botón " .. STYLES[kind].title .. " restablecida", 2)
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
local function ShowStatus(kind, text, color)
    local obj = Buttons[kind]
    if not (obj and obj.status) then return end

    obj.statusToken += 1
    local token = obj.statusToken

    obj.status.Text = text
    obj.status.TextColor3 = color or STYLES[kind].accent
    obj.status.Visible = true

    task.delay(1.6, function()
        if token == obj.statusToken and obj.status then
            obj.status.Visible = false
        end
    end)
end

local BorderFrozen = false -- true = borde detenido (modo rendimiento)

--------------------------------------------------------------------
-- Selectores (botones manuales + modo automático comparten la lógica)
--------------------------------------------------------------------
local LastMurderer = nil   -- último nombre que se mandó con /murderer
local LastSheriff = nil    -- último nombre que se mandó con /sheriff
local SelfChance = 15      -- % de probabilidad de que el Sheriff sea uno mismo
local SheriffAuto = false  -- incluir /sheriff en el modo automático

local function GetCandidates(excludeName)
    local list = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer
        and not IsBlacklisted(player.Name)
        and player.Name ~= excludeName then
            table.insert(list, player)
        end
    end
    return list
end

-- Quita al último elegido solo si queda al menos otra opción
local function AvoidRepeat(list, lastName)
    if not lastName or #list <= 1 then return list end

    local filtered = {}
    for _, player in ipairs(list) do
        if player.Name ~= lastName then
            table.insert(filtered, player)
        end
    end
    return #filtered > 0 and filtered or list
end

-- Force selection: una persona concreta solo para la próxima votación
local Forced = {}       -- [kind] = nombre
local forceLabels = {}  -- [kind] = label de ODH

local function UpdateForceLabel(kind)
    local label = forceLabels[kind]
    if label then
        label:SetValue(Forced[kind]
            and ("Force: " .. Forced[kind] .. " (próxima votación)")
            or "Force: ninguno")
    end
end

-- Devuelve el jugador forzado (o nil) y lo consume: solo vale una vez
local function TakeForced(kind)
    local name = Forced[kind]
    if not name then return nil end

    Forced[kind] = nil
    UpdateForceLabel(kind)

    local player = Players:FindFirstChild(name)
    if not player then
        shared.Notify(name .. " ya no está en el servidor; se elige al azar", 3)
    end
    return player
end

-- Murderer: al azar nunca eres tú y no repite a la misma persona dos veces seguidas.
local function PickMurderer(excludeName)
    local candidates = AvoidRepeat(GetCandidates(excludeName), LastMurderer)
    if #candidates == 0 then return nil end

    return candidates[math.random(1, #candidates)]
end

-- Sheriff: nunca será el último que eligió Murderer (así el 1v1 es entre
-- jugadores distintos), no repite al anterior Sheriff y puedes salir tú
-- con la probabilidad SelfChance.
local function PickSheriff()
    local others = AvoidRepeat(GetCandidates(LastMurderer), LastSheriff)

    local selfAllowed = SelfChance > 0 and LastMurderer ~= LocalPlayer.Name
    local wantSelf = selfAllowed
        and LastSheriff ~= LocalPlayer.Name -- tampoco te repites a ti mismo
        and math.random() * 100 < SelfChance

    if wantSelf or (#others == 0 and selfAllowed) then
        return LocalPlayer
    elseif #others > 0 then
        return others[math.random(1, #others)]
    end
    return nil
end

local COMMANDS = { murderer = "/murderer ", sheriff = "/sheriff " }

local function SendCommandText(kind, message)
    task.spawn(function()
        local ok, err = SendChat(message)
        if not ok then
            warn("[Random Murderer] Error al enviar:", err)
            ShowStatus(kind, "ERROR CHAT", Color3.fromRGB(255, 120, 120))
        end
    end)
end

-- Manda /murderer o /sheriff. Sin "forced" elige al azar. Devuelve el jugador (o nil).
local function SendRole(kind, forced, excludeName)
    local selected = forced
    if not selected then
        if kind == "sheriff" then
            selected = PickSheriff()
        else
            selected = PickMurderer(excludeName)
        end
    end

    if not selected then
        ShowStatus(kind, "SIN JUGADORES", Color3.fromRGB(255, 120, 120))
        return nil
    end

    if kind == "sheriff" then
        LastSheriff = selected.Name
    else
        LastMurderer = selected.Name
    end

    ShowStatus(kind, selected == LocalPlayer and (selected.Name .. " (tú)") or selected.Name)
    SendCommandText(kind, COMMANDS[kind] .. selected.Name)

    return selected
end

--------------------------------------------------------------------
-- Selector de mapas
--------------------------------------------------------------------
local MapCategory = "Normales"
local LastMap = nil -- último mapa enviado (no se repite dos veces seguidas)

local function SendRandomMap()
    local candidates = {}
    for _, mapName in ipairs(MAPS[MapCategory]) do
        if mapName ~= LastMap then
            table.insert(candidates, mapName)
        end
    end

    local selected = candidates[math.random(1, #candidates)]
    LastMap = selected

    ShowStatus("map", selected)
    SendCommandText("map", "/map " .. selected)

    return selected
end

local function Fire(kind)
    local obj = Buttons[kind]
    if not obj then return end

    local now = os.clock()
    if now - obj.lastFire < COOLDOWN then return end
    obj.lastFire = now

    if obj.PlayShine then obj.PlayShine() end

    if kind == "map" then
        SendRandomMap()
    else
        SendRole(kind)
    end
end

--------------------------------------------------------------------
-- Modo automático: al terminar las votaciones manda /murderer y,
-- opcionalmente, comandos extra con un intervalo entre cada uno.
-- Si "/sheriff en el automático" está activo, cada /murderer va seguido
-- de su /sheriff de inmediato.
--------------------------------------------------------------------
local AutoEnabled = false
local ExtraEnabled = true
local ExtraCount = 3          -- cuántos comandos extra tras el primero
local ExtraInterval = 0.5     -- segundos entre cada comando extra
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

-- Secuencia al terminar la votación.
-- Cada ronda = /murderer y, justo después (SHERIFF_GAP), /sheriff si está activo.
-- Así el /sheriff sale pegado al primer /murderer, sin esperar los extras.
local function RunAutoSequence()
    SeqToken += 1
    local token = SeqToken

    -- El Force se consume aquí: vale solo para esta ronda
    local forcedMurderer = TakeForced("murderer")
    local forcedSheriff = TakeForced("sheriff")
    local sendSheriff = SheriffAuto or forcedSheriff ~= nil

    task.spawn(function()
        local rounds = 1
        if ExtraEnabled and ExtraCount > 0 then
            rounds = 1 + ExtraCount
        end

        local function cancelled()
            if token ~= SeqToken or not AutoEnabled then
                SetAutoState("Secuencia cancelada")
                return true
            end
            return false
        end

        for round = 1, rounds do
            if round > 1 then
                task.wait(ExtraInterval)
                if cancelled() then return end
            end

            local murderer = SendRole("murderer", forcedMurderer,
                forcedSheriff and forcedSheriff.Name)
            if not murderer then
                SetAutoState("Sin jugadores disponibles")
                return
            end

            local text = "Murderer: " .. murderer.Name

            if sendSheriff then
                task.wait(SHERIFF_GAP)
                if cancelled() then return end

                local sheriff = SendRole("sheriff", forcedSheriff)
                if sheriff then
                    text ..= " · Sheriff: " .. sheriff.Name
                else
                    text ..= " · Sheriff: sin jugadores"
                end
            end

            if round > 1 then
                text = ("Extra %d/%d · %s"):format(round - 1, ExtraCount, text)
            end
            SetAutoState(text)
        end

        SetAutoState("Listo · esperando próxima votación")
    end)
end

local MapAutoEnabled = false
local mapStateLabel
local WatcherRunning = false
local WatcherToken = 0

local function SetMapState(text)
    if mapStateLabel then
        mapStateLabel:SetValue(text)
    end
end

-- Un solo bucle para ambos automáticos:
--   aparecen las votaciones -> /map
--   terminan las votaciones -> /murderer (y /sheriff)
-- Se detiene solo cuando los dos están apagados.
local function EnsureWatcher()
    if WatcherRunning then return end
    WatcherRunning = true
    WatcherToken += 1
    local token = WatcherToken

    task.spawn(function()
        -- Si ya había votación al activarlo, no cuenta como "aparecer"
        local wasOpen = VotingOpen()
        local openSince = os.clock()
        local closedSince = nil

        if wasOpen and AutoEnabled then
            SetAutoState("Votación abierta · esperando que termine")
        end

        while token == WatcherToken and (AutoEnabled or MapAutoEnabled) do
            local open = VotingOpen()
            local now = os.clock()

            if open then
                if not wasOpen then
                    wasOpen = true
                    openSince = now
                    SeqToken += 1 -- una votación nueva cancela cualquier secuencia pendiente

                    if AutoEnabled then
                        SetAutoState("Votación abierta · esperando que termine")
                    end
                    if MapAutoEnabled then
                        SetMapState("Enviado: " .. SendRandomMap())
                    end
                end
                closedSince = nil
            elseif wasOpen then
                closedSince = closedSince or now

                -- Debounce: cerrada 0.4s seguidos y abierta al menos 1s antes
                if now - closedSince >= 0.4 then
                    wasOpen = false
                    closedSince = nil

                    if AutoEnabled and now - openSince >= 1 then
                        RunAutoSequence()
                    end
                end
            end

            task.wait(0.2)
        end

        if token == WatcherToken then
            WatcherRunning = false
        end
    end)
end

local function StopAuto()
    AutoEnabled = false
    SeqToken += 1
    SetAutoState("Automático apagado")
end

local function StopMapAuto()
    MapAutoEnabled = false
    SetMapState("Mapa automático apagado")
end

--------------------------------------------------------------------
-- Botón flotante (fábrica: sirve para Murderer, Sheriff y Map)
--------------------------------------------------------------------
local function CreateFloatingButton(kind)
    if Buttons[kind] then return Buttons[kind] end

    local style = STYLES[kind]
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

    local obj = {
        kind = kind,
        alive = true,
        lastFire = 0,
        statusToken = 0,
        connections = {},
    }

    local gui = Instance.new("ScreenGui")
    gui.Name = style.guiName
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.Parent = PlayerGui
    obj.gui = gui

    -- Botón circular
    local btn = Instance.new("TextButton")
    btn.Name = "RandomButton"
    btn.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
    btn.Position = GetStartPosition(kind, gui)
    btn.BackgroundColor3 = Color3.new(1, 1, 1)
    btn.AutoButtonColor = false
    btn.Text = style.text
    btn.TextColor3 = style.accent
    btn.TextSize = 26
    btn.Font = Enum.Font.GothamBlack
    btn.BorderSizePixel = 0
    btn.Parent = gui
    obj.btn = btn
    Buttons[kind] = obj

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    local scale = Instance.new("UIScale")
    scale.Parent = btn

    -- Fondo oscuro con degradado sutil
    local bg = Instance.new("UIGradient")
    bg.Color = style.bg
    bg.Rotation = 90
    bg.Parent = btn

    -- Borde metálico animado
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 3
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Parent = btn

    local strokeGradient = Instance.new("UIGradient")
    strokeGradient.Color = style.stroke
    strokeGradient.Parent = stroke

    -- Activa/desactiva la rotación del borde (al detenerla se libera el Heartbeat)
    obj.SetBorderAnimated = function(animated)
        if obj.borderConn then
            obj.borderConn:Disconnect()
            obj.borderConn = nil
        end

        if animated then
            obj.borderConn = RunService.Heartbeat:Connect(function()
                if strokeGradient.Parent then
                    strokeGradient.Rotation = (os.clock() * 90) % 360
                end
            end)
        else
            strokeGradient.Rotation = 35 -- pose fija con el brillo bien visible
        end
    end

    obj.SetBorderAnimated(not BorderFrozen)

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

    obj.PlayShine = function()
        if not shineGradient.Parent then return end
        shineGradient.Offset = Vector2.new(-1, 0)
        TweenService:Create(
            shineGradient,
            TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            { Offset = Vector2.new(1, 0) }
        ):Play()
    end

    task.spawn(function()
        while obj.alive and Buttons[kind] == obj and btn.Parent do
            if not BorderFrozen then
                obj.PlayShine()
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
    status.TextColor3 = style.accent
    status.TextSize = 12
    status.Font = Enum.Font.GothamBold
    status.Text = ""
    status.Visible = false
    status.BorderSizePixel = 0
    status.ZIndex = 3
    status.Parent = btn
    obj.status = status

    local statusCorner = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 9)
    statusCorner.Parent = status

    ----------------------------------------------------------------
    -- Input: toque = random | mantener HOLD_TO_DRAG s = mover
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
        bg.Color = on and style.dragBg or style.bg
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
            SavePosition(obj)
        elseif obj.alive then
            task.spawn(Fire, kind)
        end
    end

    table.insert(obj.connections, btn.InputBegan:Connect(function(input)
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
            while holding and pressId == myPress and obj.alive do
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

    table.insert(obj.connections, UserInputService.InputChanged:Connect(function(input)
        if not (holding and dragging) then return end

        local isMove = input == activeInput
            or input.UserInputType == Enum.UserInputType.MouseMovement

        if isMove and btn.Parent then
            local delta = input.Position - startInputPosition
            local area = gui.AbsoluteSize

            local x = startPosition.X.Scale * area.X + startPosition.X.Offset + delta.X
            local y = startPosition.Y.Scale * area.Y + startPosition.Y.Offset + delta.Y

            -- Se mantiene dentro de la pantalla
            x = math.clamp(x, 0, math.max(0, area.X - BUTTON_SIZE))
            y = math.clamp(y, 0, math.max(0, area.Y - BUTTON_SIZE))

            btn.Position = UDim2.fromOffset(x, y)
        end
    end))

    obj.Destroy = function()
        obj.alive = false

        for _, connection in ipairs(obj.connections) do
            connection:Disconnect()
        end
        table.clear(obj.connections)

        if obj.borderConn then
            obj.borderConn:Disconnect()
            obj.borderConn = nil
        end

        gui:Destroy()

        if Buttons[kind] == obj then
            Buttons[kind] = nil
        end
    end

    return obj
end

local function DestroyButton(kind)
    local obj = Buttons[kind]
    if obj then
        obj.Destroy()
    end
end

local function DestroyAllButtons()
    for kind in pairs(STYLES) do
        DestroyButton(kind)
    end
end

-- Controles de Force selection (murderer y sheriff)
local function AddForceControls(section, kind)
    local title = STYLES[kind].title
    local otherKind = kind == "murderer" and "sheriff" or "murderer"

    forceLabels[kind] = section:AddLabel("Force: ninguno", true)

    section:AddPlayerDropdown("Force selection " .. title, function(player)
        if not player then return end

        if Forced[otherKind] == player.Name then
            shared.Notify(player.Name .. " ya está forzado como " .. STYLES[otherKind].title, 3)
            return
        end

        Forced[kind] = player.Name
        UpdateForceLabel(kind)

        if AutoEnabled then
            shared.Notify(player.Name .. " será " .. title .. " en la próxima votación", 3)
        else
            shared.Notify("Force guardado. Activa 'Modo automático' para que se use", 3)
        end
    end)

    section:AddButton("Cancelar Force " .. title, function()
        Forced[kind] = nil
        UpdateForceLabel(kind)
        shared.Notify("Force " .. title .. " cancelado", 2)
    end)
end

--------------------------------------------------------------------
-- Controles: Random Murderer
--------------------------------------------------------------------
mainSection:AddToggle("Random Murderer Button", function(state)
    if state then
        if Buttons.murderer then return end
        CreateFloatingButton("murderer")
        shared.Notify("Random Murderer activado", 2)
    else
        DestroyButton("murderer")
        shared.Notify("Random Murderer desactivado", 2)
    end
end)

mainSection:AddToggle("Detener animación del borde", function(state)
    BorderFrozen = state

    for _, obj in pairs(Buttons) do
        if obj.SetBorderAnimated then
            obj.SetBorderAnimated(not state)
        end
    end

    shared.Notify(state and "Borde detenido (modo rendimiento)" or "Borde animado activado", 2)
end)

mainSection:AddParagraph(
    "Cómo usar",
    "Toca el botón para elegir un jugador al azar. Mantenlo presionado 3 segundos (se pone azul y crece un poco) para moverlo; al soltar se queda fijo."
)

mainSection:AddButton("Resetear posición del botón", function()
    ResetSavedPosition("murderer")
end)

AddForceControls(mainSection, "murderer")

--------------------------------------------------------------------
-- Controles: Random Sheriff
--------------------------------------------------------------------
sheriffSection:AddParagraph(
    "Cómo funciona",
    "Manda /sheriff con alguien al azar. Nunca elige al último que eligió Murderer, así el 1v1 siempre es entre jugadores distintos, y tampoco repite al Sheriff anterior. Aquí sí puedes salir tú, según la probabilidad que ajustes."
)

sheriffSection:AddToggle("Random Sheriff Button", function(state)
    if state then
        if Buttons.sheriff then return end
        CreateFloatingButton("sheriff")
        shared.Notify("Random Sheriff activado", 2)
    else
        DestroyButton("sheriff")
        shared.Notify("Random Sheriff desactivado", 2)
    end
end)

sheriffSection:AddSlider("Probabilidad de elegirme (%)", 0, 100, SelfChance, function(value)
    SelfChance = math.clamp(math.floor(value + 0.5), 0, 100)
end)

sheriffSection:AddToggle("Enviar /sheriff en el automático", function(state)
    SheriffAuto = state
    shared.Notify(state and "El automático enviará cada /murderer seguido de su /sheriff" or "El automático solo enviará /murderer", 2)
end)

sheriffSection:AddButton("Resetear posición del botón Sheriff", function()
    ResetSavedPosition("sheriff")
end)

AddForceControls(sheriffSection, "sheriff")

--------------------------------------------------------------------
-- Controles: Random Map
--------------------------------------------------------------------
mapSection:AddParagraph(
    "Cómo funciona",
    "Manda /map con un mapa al azar del tipo que elijas. El automático lo envía al aparecer las votaciones. Nunca repite el mapa anterior."
)

local mapCategoryLabel = mapSection:AddLabel("Mapas: Normales", true)

mapSection:AddDropdown("Tipo de mapas", MAP_CATEGORIES, function(selected)
    if not MAPS[selected] then return end
    MapCategory = selected
    mapCategoryLabel:SetValue("Mapas: " .. selected)
end)

mapStateLabel = mapSection:AddLabel("Mapa automático apagado", true)

mapSection:AddToggle("Mapa automático", function(state)
    if state then
        if MapAutoEnabled then return end
        MapAutoEnabled = true
        SetMapState("Esperando votación...")
        EnsureWatcher()
        shared.Notify("Mapa automático activado", 2)
    else
        StopMapAuto()
        shared.Notify("Mapa automático desactivado", 2)
    end
end)

mapSection:AddToggle("Random Map Button", function(state)
    if state then
        if Buttons.map then return end
        CreateFloatingButton("map")
        shared.Notify("Random Map activado", 2)
    else
        DestroyButton("map")
        shared.Notify("Random Map desactivado", 2)
    end
end)

mapSection:AddButton("Resetear posición del botón Map", function()
    ResetSavedPosition("map")
end)

--------------------------------------------------------------------
-- Controles: Modo automático
--------------------------------------------------------------------
autoSection:AddParagraph(
    "Cómo funciona",
    "Cuando termina la votación de mapas manda /murderer con alguien al azar. Si activas los comandos extra, envía más después del primero. Si activas /sheriff en el automático, cada /murderer sale seguido de inmediato por su /sheriff. Nunca repite a la misma persona dos veces seguidas."
)

autoStateLabel = autoSection:AddLabel("Automático apagado", true)

autoSection:AddToggle("Modo automático", function(state)
    if state then
        if AutoEnabled then return end
        AutoEnabled = true
        SetAutoState("Esperando votación...")
        EnsureWatcher()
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
    StopMapAuto()
    WatcherToken += 1
    DestroyAllButtons()
end
