--[[ @QBH
Name: BetterODH+
Author: BetterODH
Description: Gráficos, rendimiento, utilidades, wallhop, toys y jukes para MM2
Version: 2.0.0
ModuleId: betterodh/plus
]]

local API = QueenBeeH_API or odh_shared_plugins
if not API then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local genv = type(getgenv) == "function" and getgenv() or _G

--------------------------------------------------------------------
-- NÚCLEO: LIMPIEZA AL DESCARGAR
--------------------------------------------------------------------
local conns = {}    -- conexiones permanentes del plugin
local cleanups = {} -- cada módulo devuelve aquí lo que cambió en el juego

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    conns[#conns + 1] = connection
    return connection
end

local function onCleanup(callback)
    cleanups[#cleanups + 1] = callback
end

local function unload()
    for _, connection in ipairs(conns) do connection:Disconnect() end
    table.clear(conns)

    for _, callback in ipairs(cleanups) do
        local ok, err = pcall(callback)
        if not ok then warn("[BetterODH+] Cleanup: " .. tostring(err)) end
    end
    table.clear(cleanups)
end

-- Si se vuelve a ejecutar sin descargar (ODH), primero se limpia la copia anterior
if type(genv.BetterODH_Unload) == "function" then pcall(genv.BetterODH_Unload) end
genv.BetterODH_Unload = unload
if API.OnUnload then API.OnUnload(unload) end

--------------------------------------------------------------------
-- UTILIDADES
--------------------------------------------------------------------
local function notify(text)
    pcall(API.Notify, text, 3)
end

local function destroy(obj)
    if obj then obj:Destroy() end
    return nil
end

local function disconnect(connection)
    if connection then connection:Disconnect() end
    return nil
end

-- personaje, HumanoidRootPart y Humanoid locales (cada uno puede ser nil)
local function getBody()
    local character = LocalPlayer.Character
    if not character then return nil end
    return character, character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
end

local function horizontalUnit(vector)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    if flat.Magnitude < 1e-4 then return nil end
    return flat.Unit
end

-- Carpeta para adornos que se ven a través de las paredes
local function createOverlayFolder(name)
    local folder = Instance.new("Folder")
    folder.Name = name

    local ok = pcall(function()
        folder.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
    end)
    if not ok then folder.Parent = workspace.Terrain end

    return folder
end

--------------------------------------------------------------------
-- TRADUCCIONES
--------------------------------------------------------------------
if API.RegisterTranslations then
    pcall(API.RegisterTranslations, {
        default = "en",
        languages = {
            es = {
                -- Secciones
                ["Custom Graphics"] = "Gráficos personalizados",
                ["VISUALS"] = "VISUALES",
                ["Performance & FPS"] = "Rendimiento y FPS",
                ["BOOST"] = "MEJORA",
                ["Misc"] = "Varios",
                ["UTILITIES"] = "UTILIDADES",
                ["MOVEMENT & TOYS"] = "MOVIMIENTO Y JUGUETES",
                ["Custom"] = "Personalizar",
                ["MOBILE UI"] = "INTERFAZ MÓVIL",
                ["KNIFE DODGE"] = "ESQUIVE DE CUCHILLOS",
                -- Gráficos
                ["Enable RTX (Ultra Realistic)"] = "Activar RTX (ultra realista)",
                ["Enable Custom Time of Day"] = "Activar hora personalizada",
                ["Time of Day Preset"] = "Ajuste de hora",
                ["Enable Custom Graphics"] = "Activar gráficos personalizados",
                ["Custom Brightness"] = "Brillo",
                ["Custom Saturation"] = "Saturación",
                ["Custom Contrast"] = "Contraste",
                ["Bloom Intensity"] = "Intensidad de bloom",
                ["SunRays Intensity"] = "Intensidad de rayos de sol",
                ["Reflections Intensity"] = "Intensidad de reflejos",
                ["Predefined Skyboxes"] = "Cielos predefinidos",
                -- Rendimiento
                ["Set FPS Cap"] = "Limitar FPS",
                ["FPS Cap"] = "Límite de FPS",
                ["No Textures (SmoothPlastic)"] = "Sin texturas (SmoothPlastic)",
                ["Disable Shadows"] = "Desactivar sombras",
                ["Disable Particles/Trails"] = "Desactivar partículas y estelas",
                ["Hide Meshes (world only)"] = "Ocultar meshes (solo del mapa)",
                ["Outline Hidden Meshes (nearby)"] = "Contorno de meshes ocultos (cercanos)",
                ["Outline Radius (studs)"] = "Radio del contorno (studs)",
                ["Remove Textures/Decals"] = "Quitar texturas y calcomanías",
                ["Remove Accessories (others only)"] = "Quitar accesorios (solo de otros)",
                ["Gray Skybox"] = "Cielo gris",
                ["Remove Weapon Displays (others only)"] = "Quitar armas a la espalda (solo de otros)",
                ["Keep My Weapons Radius (studs)"] = "Radio para conservar mis armas (studs)",
                -- Varios
                ["Center Throw Items"] = "Lanzar al centro de la pantalla",
                ["Ghost Indicator"] = "Indicador de fantasma",
                ["More Inventory Slot"] = "Más espacios de inventario",
                ["Inventory Slots"] = "Espacios de inventario",
                ["Fake Haste (When Holding Knife)"] = "Fake Haste (con cuchillo en mano)",
                -- Trickshot
                ["Enable Wallhop"] = "Activar wallhop",
                ["Back To Normal position after jump"] = "Volver a la posición normal tras saltar",
                ["Wallhop Look Direction"] = "Dirección del giro de wallhop",
                ["Wallhop Jump Key"] = "Tecla de wallhop",
                ["Wallhop Jump Power (0 = game default)"] = "Fuerza de salto (0 = la del juego)",
                ["Wallhop On Camera Turn Near Wall"] = "Wallhop al girar la cámara junto a un muro",
                ["Wall Distance (studs)"] = "Distancia al muro (studs)",
                ["Wall Angle From Front (deg)"] = "Ángulo del muro desde el frente (°)",
                ["Camera Turn Angle (deg)"] = "Ángulo de giro de cámara (°)",
                ["Climb Memory (seconds)"] = "Memoria de escalada (segundos)",
                ["Wallhop On Camera Turn While Climbing"] = "Wallhop al girar la cámara mientras escalas",
                ["Ignore Shiftlock / First Person Check"] = "Ignorar shiftlock / primera persona",
                ["Auto Spawn Toys On Respawn"] = "Sacar juguetes al reaparecer",
                ["Select Toy Slot 1"] = "Juguete 1",
                ["Select Toy Slot 2"] = "Juguete 2",
                -- Móvil
                ["Jump Button Size Changer (Mobile & Tablet)"] = "Cambiar tamaño del botón de salto (móvil y tablet)",
                ["Jump Button Size"] = "Tamaño del botón de salto",
                -- Jukes
                ["Knife Throw Trajectory"] = "Trayectoria del cuchillo lanzado",
                ["Trail Lifetime (seconds)"] = "Duración de la línea (segundos)",
                ["Auto Dodge (Move / Jump)"] = "Esquive automático (moverse / saltar)",
                ["Dodge Style"] = "Estilo de esquive",
                ["Keep Away Until Knife Passes"] = "Alejarse hasta que pase el cuchillo",
                ["Side Stance Lock"] = "Bloqueo de perfil",
                ["Dodge Impulse"] = "Impulso de esquive",
                ["Impulse Strength"] = "Fuerza del impulso",
                ["Air Drop Force (0 = off)"] = "Fuerza de caída en el aire (0 = apagado)",
                ["Dodge Margin (studs)"] = "Margen de esquive (studs)",
                ["Auto Truss (Jump While Climbing)"] = "Auto Truss (saltar al escalar)",
                ["Truss Back Force"] = "Fuerza hacia atrás",
                ["Truss Up Boost"] = "Impulso hacia arriba",
                ["Truss Up Force"] = "Fuerza extra hacia arriba",
                -- Avisos
                ["Center Throw is not supported by your executor"] = "Tu executor no soporta Center Throw",
                ["FPS cap is not supported by your executor"] = "Tu executor no soporta limitar FPS",
                ["More Inventory Slot is not supported by your executor"] = "Tu executor no soporta más espacios",
                ["Toys: RemoteFunction not found"] = "Toys: no se encontró el RemoteFunction",
                ["Jump Button Size only works on touch devices"] = "El tamaño del botón solo funciona en pantallas táctiles",
            },
        },
    })
end

--------------------------------------------------------------------
-- INTERFAZ
--------------------------------------------------------------------
local tab = API.CreateTab("BetterODH+", "/1188studiooficial-hash/Astro-Better-ODH/refs/heads/main/Better%20ODH%20Icon")

-- Si en el hub está apagado restoreFiresCallbacks, los valores guardados se leen a mano
local restoreFires = true
pcall(function() restoreFires = QueenBeeH.Settings:get("restoreFiresCallbacks") ~= false end)

local function watchRestore(control, callback, default)
    if not restoreFires then
        task.defer(function()
            local ok, value = pcall(function() return control.Value end)
            if ok and value ~= nil and value ~= default then callback(value) end
        end)
    end
    return control
end

local function createSection(title, subtitle)
    local real = tab:AddSection(title, subtitle)
    local section = {}

    -- el callback solo corre cuando el estado cambia de verdad (idempotente)
    function section:AddToggle(name, callback)
        local state = false
        local function apply(on)
            on = on == true
            if on == state then return end
            state = on
            callback(on)
        end
        return watchRestore(real:AddToggle(name, apply), apply, false)
    end

    function section:AddSlider(name, min, max, default, callback)
        return watchRestore(real:AddSlider(name, min, max, default, callback), callback, default)
    end

    function section:AddDropdown(name, list, callback)
        return watchRestore(real:AddDropdown(name, list, callback), callback, nil)
    end

    function section:AddKeybind(name, key, callback)
        return real:AddKeybind(name, key, callback)
    end

    return section
end

local graphics_section = createSection("Custom Graphics", "VISUALS")
local perf_fps_section = createSection("Performance & FPS", "BOOST")
local misc_section = createSection("Misc", "UTILITIES")
local trickshot_section = createSection("Trickshot", "MOVEMENT & TOYS")
local custom_section = createSection("Custom", "MOBILE UI")
local jukes_section = createSection("Jukes", "KNIFE DODGE")

--------------------------------------------------------------------
-- CUSTOM GRAPHICS (RTX, TIME OF DAY, CIELOS Y EFECTOS)
--------------------------------------------------------------------
-- Capas, de abajo hacia arriba: juego -> Sky Changer -> Time of Day -> RTX ->
-- Custom Graphics -> Disable Shadows. refresh() lo recalcula todo: una capa
-- nunca pisa a las demás y al apagarla vuelve el valor que tenía el juego.
local Graphics = {} -- Performance lo usa para las sombras y el cielo gris

do
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    local DEFAULT_MODE = "Default (Original Game Time)"

    local function rgb(r, g, b)
        return Color3.fromRGB(r, g, b)
    end

    local function readProp(object, prop)
        local ok, value = pcall(function() return object[prop] end)
        if ok then return value end
        return nil
    end

    local function setProp(object, prop, value)
        pcall(function()
            if object[prop] ~= value then object[prop] = value end
        end)
    end

    local RTX_WATER = {WaterTransparency = 0.01, WaterReflectance = 1.0, WaterWaveSize = 0.25, WaterWaveSpeed = 16}
    local TIME_PROPS = {
        "ClockTime", "Brightness", "GeographicLatitude", "ExposureCompensation",
        "Ambient", "OutdoorAmbient", "ColorShift_Bottom", "ColorShift_Top",
    }

    local NIGHT_SKY = {
        SkyboxBk = "rbxassetid://826027103",
        SkyboxDn = "rbxassetid://826027117",
        SkyboxFt = "rbxassetid://826027137",
        SkyboxLf = "rbxassetid://826027161",
        SkyboxRt = "rbxassetid://826027189",
        SkyboxUp = "rbxassetid://826027228",
    }

    local TIME_PRESETS = {
        ["Morning (Clean Golden)"] = {
            ClockTime = 7.0, Brightness = 3.2, GeographicLatitude = -25, ExposureCompensation = 0.3,
            Ambient = rgb(55, 50, 45), OutdoorAmbient = rgb(190, 160, 130),
            ColorShift_Bottom = rgb(20, 15, 10), ColorShift_Top = rgb(255, 235, 205),
            Atmosphere = {Density = 0.3, Offset = 0.2, Glare = 0.4, Haze = 2,
                Color = rgb(255, 225, 185), Decay = rgb(110, 85, 65)},
        },
        ["Midday (Vibrant Sun)"] = {
            ClockTime = 13.0, Brightness = 4.0, GeographicLatitude = 10, ExposureCompensation = 0.35,
            Ambient = rgb(60, 65, 80), OutdoorAmbient = rgb(180, 200, 230),
            ColorShift_Bottom = rgb(20, 30, 50), ColorShift_Top = rgb(255, 255, 245),
            Atmosphere = {Density = 0.2, Offset = 0, Glare = 0.4, Haze = 1,
                Color = rgb(200, 220, 255), Decay = rgb(90, 120, 160)},
        },
        ["Afternoon (Golden Hour)"] = {
            ClockTime = 16.5, Brightness = 3.6, GeographicLatitude = -15, ExposureCompensation = 0.38,
            Ambient = rgb(70, 45, 35), OutdoorAmbient = rgb(220, 140, 70),
            ColorShift_Bottom = rgb(70, 30, 15), ColorShift_Top = rgb(255, 180, 90),
            Atmosphere = {Density = 0.35, Offset = 0.4, Glare = 0.7, Haze = 3,
                Color = rgb(255, 150, 60), Decay = rgb(110, 50, 25)},
        },
        ["Sunset (Natural Warmth)"] = {
            ClockTime = 18.2, Brightness = 3.4, GeographicLatitude = -50, ExposureCompensation = 0.35,
            Ambient = rgb(65, 45, 40), OutdoorAmbient = rgb(210, 130, 85),
            ColorShift_Bottom = rgb(50, 20, 20), ColorShift_Top = rgb(255, 170, 110),
            Atmosphere = {Density = 0.3, Offset = 0.4, Glare = 0.6, Haze = 3,
                Color = rgb(255, 160, 100), Decay = rgb(90, 50, 40)},
        },
        ["Night (Cool Moonlight)"] = {
            ClockTime = 0.0, Brightness = 2.0, GeographicLatitude = 45, ExposureCompensation = 0.5,
            Ambient = rgb(25, 35, 60), OutdoorAmbient = rgb(40, 70, 120),
            ColorShift_Bottom = rgb(10, 20, 45), ColorShift_Top = rgb(130, 190, 255),
            Atmosphere = {Density = 0.4, Offset = 0, Glare = 0.3, Haze = 2,
                Color = rgb(30, 50, 90), Decay = rgb(15, 25, 50)},
            Sky = true,
        },
        ["Midnight (Pitch Black & Stars)"] = {
            ClockTime = 1.5, Brightness = 1.2, GeographicLatitude = 90, ExposureCompensation = 0.2,
            Ambient = rgb(10, 12, 20), OutdoorAmbient = rgb(15, 25, 45),
            ColorShift_Bottom = rgb(5, 8, 15), ColorShift_Top = rgb(80, 120, 200),
            Atmosphere = {Density = 0.6, Offset = 0, Glare = 0.2, Haze = 6,
                Color = rgb(10, 20, 40), Decay = rgb(5, 10, 20)},
            Sky = true,
        },
    }

    local TIME_MODE_LIST = {
        DEFAULT_MODE, "Morning (Clean Golden)", "Midday (Vibrant Sun)", "Afternoon (Golden Hour)",
        "Sunset (Natural Warmth)", "Night (Cool Moonlight)", "Midnight (Pitch Black & Stars)",
    }

    ----------------------------------------------------------------
    -- Sky Changer: cielo + iluminación de cada preset
    ----------------------------------------------------------------
    local BLACK = rgb(0, 0, 0)

    local function skyDef(bk, dn, ft, lf, rt, up, extra)
        local definition = {
            SkyboxBk = "rbxassetid://" .. bk,
            SkyboxDn = "rbxassetid://" .. dn,
            SkyboxFt = "rbxassetid://" .. ft,
            SkyboxLf = "rbxassetid://" .. lf,
            SkyboxRt = "rbxassetid://" .. rt,
            SkyboxUp = "rbxassetid://" .. up,
        }
        if extra then
            for key, value in pairs(extra) do
                definition[key] = value
            end
        end
        return definition
    end

    local SKY_PRESETS = {
        ["Minecraft Sky"] = {
            sky = skyDef("8735166756", "8735166707", "8735231668", "8735166755", "8735166751", "8735166729", {
                SunTextureId = "rbxassetid://8735166708", MoonTextureId = "rbxassetid://8735166687"}),
            lighting = {Ambient = rgb(2, 125, 157), Brightness = 3.133, OutdoorAmbient = rgb(9, 111, 157)},
        },
        ["Realistic Sky"] = {
            sky = skyDef("144933338", "144931530", "144933262", "144933244", "144933299", "144931564"),
            lighting = {Ambient = rgb(110, 157, 152), Brightness = 3.133, OutdoorAmbient = rgb(117, 157, 151)},
        },
        ["Purple Nighty Sky #1"] = {
            sky = skyDef("159454299", "159454296", "159454293", "159454286", "159454300", "159454288", {
                SunTextureId = "", MoonTextureId = ""}),
            lighting = {Ambient = rgb(87, 6, 105), Brightness = -9, OutdoorAmbient = rgb(69, 0, 157)},
        },
        ["Purple Nighty Sky #2"] = {
            sky = skyDef("14543264135", "14543358958", "14543257810", "14543275895", "14543280890", "14543371676", {
                SunTextureId = "", MoonTextureId = ""}),
            lighting = {Ambient = rgb(124, 1, 205), Brightness = 0.23, OutdoorAmbient = rgb(95, 0, 182)},
        },
        ["Sunset"] = {
            sky = skyDef("15502525195", "15502522797", "15502524520", "15502522129", "15502523711", "15502526102"),
            lighting = {Ambient = rgb(233, 191, 12), Brightness = 1.7, OutdoorAmbient = rgb(210, 104, 0)},
        },
        ["Nighty Sky"] = {
            sky = skyDef("168387023", "168387089", "168387054", "168534432", "168387190", "168387135"),
            lighting = {
                Ambient = BLACK, Brightness = 0.3, ClockTime = 14.5,
                ColorShift_Bottom = BLACK, ColorShift_Top = BLACK, OutdoorAmbient = BLACK,
                ShadowColor = BLACK, ShadowSoftness = 0.2, Technology = Enum.Technology.Future,
            },
        },
        ["Sunset Sky"] = {
            sky = skyDef("458016711", "458016826", "458016532", "458016655", "458016782", "458016792"),
            lighting = {
                Ambient = rgb(255, 114, 0), Brightness = 2, ClockTime = 14.5,
                OutdoorAmbient = rgb(246, 105, 53), ShadowColor = rgb(160, 105, 45), ShadowSoftness = 0.2,
            },
        },
        ["Night Fog"] = {
            sky = skyDef("1370717244", "1370717336", "1370717438", "1370717567", "1370717698", "1370717782"),
            lighting = {
                Ambient = rgb(19, 47, 98), Brightness = 0.2, ClockTime = 14.5,
                OutdoorAmbient = rgb(17, 82, 115), ShadowColor = rgb(2, 16, 51), ShadowSoftness = 0.2,
            },
        },
        ["Blood Moon"] = {
            sky = skyDef("401664839", "401664862", "401664960", "401664881", "401664901", "401664936"),
            lighting = {
                Ambient = rgb(207, 71, 6), Brightness = 1, OutdoorAmbient = rgb(187, 2, 2),
                ShadowColor = rgb(82, 0, 0), ShadowSoftness = 0.2,
            },
        },
        ["Spongebob Sky"] = {
            sky = skyDef("15962101128", "15970246218", "15962101128", "15962101128", "15962101128", "15962901054"),
            lighting = {
                Ambient = rgb(19, 171, 207), Brightness = 2, OutdoorAmbient = rgb(11, 188, 178),
                ShadowColor = rgb(5, 82, 72),
            },
        },
        ["Pink Blossom"] = {
            sky = skyDef("271042516", "271077243", "271042556", "271042310", "271042467", "271077958"),
            lighting = {
                Ambient = rgb(222, 186, 255), Brightness = 3.135, OutdoorAmbient = rgb(231, 216, 255),
                ShadowColor = rgb(163, 137, 184),
            },
        },
        ["Purple Sunset"] = {
            sky = skyDef("264908339", "264907909", "264909420", "264909758", "264908886", "264907379"),
            lighting = {
                Ambient = rgb(63, 21, 176), Brightness = 1, ClockTime = 14.5,
                OutdoorAmbient = rgb(57, 29, 125), ShadowColor = rgb(14, 4, 39), ShadowSoftness = 0.2,
            },
        },
        ["Half-Life 2 Sky"] = {
            sky = skyDef("9000922368", "9000922033", "9000921543", "9000920853", "9000920563", "9000920353"),
            lighting = {
                Ambient = rgb(169, 177, 133), Brightness = 1.299, OutdoorAmbient = rgb(116, 126, 98),
                ShadowColor = rgb(37, 40, 29),
            },
        },
        ["Void Sky"] = {
            sky = skyDef("16262356578", "16262358026", "16262360469", "16262362003", "16262363873", "16262366016"),
            lighting = {
                Ambient = rgb(99, 12, 177), Brightness = 1.7, ClockTime = 14.5,
                OutdoorAmbient = rgb(83, 49, 139), ShadowColor = rgb(48, 18, 73),
            },
        },
        ["Purple Night"] = {
            sky = skyDef("5084575798", "5084575916", "5103949679", "5103948542", "5103948784", "5084576400"),
            lighting = {
                Ambient = rgb(99, 12, 177), Brightness = 1.7, ClockTime = 14.5,
                OutdoorAmbient = rgb(83, 49, 139), ShadowColor = rgb(48, 18, 73),
            },
        },
        ["Pink Sky"] = {
            sky = skyDef("271042516", "271077243", "271042556", "271042310", "271042467", "271077958"),
            lighting = {
                Ambient = rgb(177, 112, 170), Brightness = 1.7, OutdoorAmbient = rgb(135, 102, 140),
                ShadowColor = rgb(73, 1, 68),
            },
        },
        ["Realistic Moon"] = {
            sky = skyDef("2670643994", "2670643365", "2670643214", "2670643070", "2670644173", "2670644331"),
            lighting = {
                Ambient = rgb(34, 39, 61), Brightness = 0.5, OutdoorAmbient = rgb(73, 76, 100),
                ShadowColor = rgb(32, 33, 43), ShadowSoftness = 0.2,
            },
        },
    }

    ----------------------------------------------------------------
    -- Efectos del preset RTX
    ----------------------------------------------------------------
    local RTX_EFFECTS = {
        {class = "BloomEffect", props = {Intensity = 0.40, Size = 3500, Threshold = 0.65}},
        {class = "ColorCorrectionEffect", props = {
            Brightness = 0.15, Contrast = 0.45, Saturation = 0.35, TintColor = rgb(255, 245, 230)}},
        {class = "DepthOfFieldEffect", props = {
            FarIntensity = 0.08, FocusDistance = 28, InFocusRadius = 20, NearIntensity = 0.15}},
        {class = "SunRaysEffect", props = {Intensity = 0.35, Spread = 0.85}},
    }
    local GRAY_ID = "99742693890881"
    local GRAY_SKY = skyDef(GRAY_ID, GRAY_ID, GRAY_ID, GRAY_ID, GRAY_ID, GRAY_ID)

    ----------------------------------------------------------------
    -- Estado
    ----------------------------------------------------------------
    local rtxEnabled = false
    local rtxApplied = false
    local timeEnabled = false
    local timeMode = DEFAULT_MODE
    local skyChoice           -- preset de Sky Changer elegido (nil = Default)
    local graySky = false
    local noShadows = false

    local custom = {
        enabled = false,
        brightness = 20,   -- /10
        saturation = 35,   -- /100
        contrast = 30,     -- /100
        bloom = 0.45,
        bloomSize = 3500,
        sunrays = 0.35,
        reflections = 2.5,
    }

    local saved = {}      -- propiedad de Lighting -> valor que tenía antes de pisarla
    local atmosphere, sky
    local currentSkyDef   -- definición que representa `sky` ahora mismo
    local hidden = {Sky = {}, Atmosphere = {}} -- objetos del juego ocultos
    local watcher
    local rtxInstances = {}
    local customCC, customBloom, customRays
    local savedWater, savedQuality

    local function ensure(instance, className)
        if instance and instance.Parent then return instance end
        local new = Instance.new(className)
        new.Parent = Lighting
        return new
    end

    ----------------------------------------------------------------
    -- Sincronización de cada capa
    ----------------------------------------------------------------
    local function writeLighting(target)
        for prop, value in pairs(target) do
            if saved[prop] == nil then saved[prop] = readProp(Lighting, prop) end
            setProp(Lighting, prop, value)
        end

        for prop, original in pairs(saved) do
            if target[prop] == nil then
                setProp(Lighting, prop, original)
                saved[prop] = nil
            end
        end
    end

    local function hideForeign(className, keep)
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA(className) and child ~= keep then
                hidden[className][child] = true
                child.Parent = nil
            end
        end
    end

    local function restoreForeign(className)
        for object in pairs(hidden[className]) do
            pcall(function() object.Parent = Lighting end)
        end
        table.clear(hidden[className])
    end

    -- Si el juego añade otro cielo o atmósfera (cambio de mapa) mientras hay
    -- uno nuestro puesto, se oculta también
    local function updateWatcher()
        if not (sky or atmosphere) then
            watcher = disconnect(watcher)
            return
        end
        if watcher then return end

        watcher = Lighting.ChildAdded:Connect(function()
            task.defer(function()
                if sky then hideForeign("Sky", sky) end
                if atmosphere then hideForeign("Atmosphere", atmosphere) end
            end)
        end)
    end

    local function syncAtmosphere(preset)
        if not (preset and preset.Atmosphere) then
            atmosphere = destroy(atmosphere)
            restoreForeign("Atmosphere")
            return
        end

        atmosphere = ensure(atmosphere, "Atmosphere")
        hideForeign("Atmosphere", atmosphere) -- Roblox solo muestra una
        for key, value in pairs(preset.Atmosphere) do
            setProp(atmosphere, key, value)
        end
    end

    -- Prioridad: cielo gris > cielo nocturno de Time of Day > Sky Changer
    local function syncSky(timePreset, skyPreset)
        local wanted
        if graySky then
            wanted = GRAY_SKY
        elseif timePreset and timePreset.Sky then
            wanted = NIGHT_SKY
        elseif skyPreset then
            wanted = skyPreset.sky
        end

        if wanted ~= currentSkyDef then
            sky = destroy(sky)
            currentSkyDef = wanted
        end

        if not wanted then
            restoreForeign("Sky")
            return
        end

        sky = ensure(sky, "Sky")
        hideForeign("Sky", sky)
        for key, value in pairs(wanted) do
            setProp(sky, key, value)
        end
    end

    local function syncRtxEffects()
        if not rtxEnabled then
            for index, instance in pairs(rtxInstances) do
                instance:Destroy()
                rtxInstances[index] = nil
            end
            return
        end

        for index, definition in ipairs(RTX_EFFECTS) do
            local instance = rtxInstances[index]
            if not instance or not instance.Parent then
                instance = Instance.new(definition.class)
                for key, value in pairs(definition.props) do
                    instance[key] = value
                end
                instance.Parent = Lighting
                rtxInstances[index] = instance
            end
        end
    end

    -- Agua y calidad gráfica: solo al encender/apagar RTX
    local function syncRtxWorld()
        if rtxEnabled == rtxApplied then return end
        rtxApplied = rtxEnabled

        if Terrain then
            if rtxEnabled then
                savedWater = {}
                for prop, value in pairs(RTX_WATER) do
                    savedWater[prop] = readProp(Terrain, prop)
                    setProp(Terrain, prop, value)
                end
            elseif savedWater then
                for prop, value in pairs(savedWater) do
                    setProp(Terrain, prop, value)
                end
            end
        end

        pcall(function()
            local rendering = settings().Rendering
            if rtxEnabled then
                savedQuality = rendering.QualityLevel
                rendering.QualityLevel = Enum.QualityLevel.Level21
            elseif savedQuality then
                rendering.QualityLevel = savedQuality
            end
        end)
    end

    local function syncCustomEffects()
        if not custom.enabled then
            customCC, customBloom, customRays = destroy(customCC), destroy(customBloom), destroy(customRays)
            return
        end

        customCC = ensure(customCC, "ColorCorrectionEffect")
        customCC.Saturation = custom.saturation / 100
        customCC.Contrast = custom.contrast / 100

        customBloom = ensure(customBloom, "BloomEffect")
        customBloom.Intensity = custom.bloom
        customBloom.Size = custom.bloomSize

        customRays = ensure(customRays, "SunRaysEffect")
        customRays.Intensity = custom.sunrays
        customRays.Spread = 0.85
    end

    local function refresh()
        local preset = timeEnabled and TIME_PRESETS[timeMode] or nil
        local skyPreset = skyChoice and SKY_PRESETS[skyChoice] or nil
        local target = {}

        if skyPreset then
            for prop, value in pairs(skyPreset.lighting) do
                target[prop] = value
            end
        end

        if preset then
            for _, prop in ipairs(TIME_PROPS) do
                target[prop] = preset[prop]
            end
        end

        if rtxEnabled then
            target.Technology = Enum.Technology.Future
            target.GlobalShadows = true
            target.ShadowSoftness = 0.02
            target.EnvironmentDiffuseScale = 1.0
            target.EnvironmentSpecularScale = custom.reflections
        end

        if custom.enabled then
            target.Brightness = custom.brightness / 10
            target.EnvironmentSpecularScale = custom.reflections
        end

        if noShadows then
            target.GlobalShadows = false
        end

        writeLighting(target)
        syncAtmosphere(preset)
        syncSky(preset, skyPreset)
        updateWatcher()
        syncRtxEffects()
        syncRtxWorld()
        syncCustomEffects()
    end

    function Graphics.setNoShadows(on)
        noShadows = on
        refresh()
    end

    function Graphics.setGraySky(on)
        graySky = on
        refresh()
    end

    onCleanup(function()
        rtxEnabled, timeEnabled, custom.enabled = false, false, false
        graySky, noShadows, skyChoice = false, false, nil
        refresh()
    end)

    ----------------------------------------------------------------
    -- UI
    ----------------------------------------------------------------
    local function sliderUpdater(field, scale)
        return function(value)
            custom[field] = scale and value / scale or value
            if custom.enabled or rtxEnabled then refresh() end
        end
    end

    graphics_section:AddToggle("Enable RTX (Ultra Realistic)", function(on)
        rtxEnabled = on
        refresh()
    end)

    graphics_section:AddToggle("Enable Custom Time of Day", function(on)
        timeEnabled = on
        refresh()
    end)

    graphics_section:AddDropdown("Time of Day Preset", TIME_MODE_LIST, function(selected)
        timeMode = selected
        if timeEnabled then refresh() end
    end)

    graphics_section:AddToggle("Enable Custom Graphics", function(on)
        custom.enabled = on
        refresh()
    end)

    graphics_section:AddSlider("Custom Brightness", 5, 40, custom.brightness, sliderUpdater("brightness"))
    graphics_section:AddSlider("Custom Saturation", 0, 100, custom.saturation, sliderUpdater("saturation"))
    graphics_section:AddSlider("Custom Contrast", 0, 100, custom.contrast, sliderUpdater("contrast"))
    graphics_section:AddSlider("Bloom Intensity", 0, 100, math.floor(custom.bloom * 100), sliderUpdater("bloom", 100))
    graphics_section:AddSlider("SunRays Intensity", 0, 100, math.floor(custom.sunrays * 100), sliderUpdater("sunrays", 100))
    graphics_section:AddSlider("Reflections Intensity", 0, 50, math.floor(custom.reflections * 10), sliderUpdater("reflections", 10))

    local skyNames = {"Default"}
    do
        local rest = {}
        for name in pairs(SKY_PRESETS) do
            rest[#rest + 1] = name
        end
        table.sort(rest)
        for _, name in ipairs(rest) do
            skyNames[#skyNames + 1] = name
        end
    end

    -- se aplica al elegirlo, y así también vuelve solo al cargar el plugin
    graphics_section:AddDropdown("Predefined Skyboxes", skyNames, function(selected)
        skyChoice = SKY_PRESETS[selected] and selected or nil
        refresh()
    end)
end

--------------------------------------------------------------------
-- CENTER THROW ITEMS
--------------------------------------------------------------------
-- Los hooks se instalan solo la primera vez que se activa y quedan en getgenv:
-- al recargar el plugin se reutilizan (no se apilan) y apagados no cuestan
-- casi nada porque no tienen a quién llamar.
do
    local HOOK_KEY = "BetterODH_CenterThrow"
    local MOUSE_KEYS = {Hit = true, Target = true, UnitRay = true}
    local NAMECALL_METHODS = {GetMouseLocation = true, ViewportPointToRay = true, ScreenPointToRay = true}

    local mouse = LocalPlayer:GetMouse()
    local toolHeld = false
    local currentCharacter
    local inHook = false
    local characterConn, childAddedConn, childRemovedConn

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function untrack()
        childAddedConn = disconnect(childAddedConn)
        childRemovedConn = disconnect(childRemovedConn)
        currentCharacter = nil
        toolHeld = false
    end

    local function trackCharacter(char)
        untrack()
        currentCharacter = char
        toolHeld = char:FindFirstChildOfClass("Tool") ~= nil

        childAddedConn = char.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then toolHeld = true end
        end)
        childRemovedConn = char.ChildRemoved:Connect(function(child)
            if child:IsA("Tool") then
                toolHeld = char:FindFirstChildOfClass("Tool") ~= nil
            end
        end)
    end

    local function centerRay(camera)
        local viewport = camera.ViewportSize
        return camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
    end

    local function mouseValue(key)
        local ray = centerRay(workspace.CurrentCamera)
        if key == "UnitRay" then return ray end

        rayParams.FilterDescendantsInstances = {currentCharacter}
        local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)

        if key == "Target" then return result and result.Instance end
        return CFrame.new(result and result.Position or ray.Origin + ray.Direction * 1000)
    end

    local function onIndex(self, key)
        if self ~= mouse or not toolHeld or inHook or not MOUSE_KEYS[key] or checkcaller() then
            return false
        end
        inHook = true
        local ok, value = pcall(mouseValue, key)
        inHook = false
        return ok, value
    end

    local function onNamecall(oldNamecall, self, ...)
        if not toolHeld or inHook then return false end

        local method = getnamecallmethod()
        if not NAMECALL_METHODS[method] or checkcaller() then return false end

        local camera = workspace.CurrentCamera
        if not camera then return false end

        if method == "GetMouseLocation" then
            if self ~= UserInputService then return false end
            return true, camera.ViewportSize / 2
        end

        if self ~= camera or type(setnamecallmethod) ~= "function" then return false end

        local viewport = camera.ViewportSize
        local y = viewport.Y / 2
        if method == "ScreenPointToRay" then
            y -= GuiService:GetGuiInset().Y
        end

        setnamecallmethod(method) -- GetGuiInset pisó el método
        return true, oldNamecall(self, viewport.X / 2, y, select(3, ...))
    end

    local function installHooks()
        local bridge = genv[HOOK_KEY]
        if bridge then return bridge end

        bridge = {}
        genv[HOOK_KEY] = bridge
        local ok, err = pcall(function()
            local oldIndex
            oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                local handler = bridge.index
                if handler then
                    local handled, value = handler(self, key)
                    if handled then return value end
                end
                return oldIndex(self, key)
            end))

            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local handler = bridge.namecall
                if handler then
                    local handled, value = handler(oldNamecall, self, ...)
                    if handled then return value end
                end
                return oldNamecall(self, ...)
            end))
        end)

        if not ok then warn("[BetterODH+] Center throw hook error: " .. tostring(err)) end
        return bridge
    end

    local function disable()
        local bridge = genv[HOOK_KEY]
        if bridge then bridge.index, bridge.namecall = nil, nil end
        characterConn = disconnect(characterConn)
        untrack()
    end

    local function enable()
        if type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function"
            or type(checkcaller) ~= "function" or type(getnamecallmethod) ~= "function" then
            notify("Center Throw is not supported by your executor")
            return
        end

        local bridge = installHooks()
        characterConn = characterConn or LocalPlayer.CharacterAdded:Connect(trackCharacter)
        if LocalPlayer.Character then trackCharacter(LocalPlayer.Character) end
        bridge.index, bridge.namecall = onIndex, onNamecall
    end

    onCleanup(disable)

    misc_section:AddToggle("Center Throw Items", function(on)
        if on then enable() else disable() end
    end)
end

--------------------------------------------------------------------
-- GHOST INDICATOR
--------------------------------------------------------------------
do
    local GHOST_INTERVAL = 0.15
    local heartbeat, removingConn
    local timer = 0
    local billboards = {}

    local function removeBillboard(player)
        billboards[player] = destroy(billboards[player])
    end

    local function holdsKnife(player, character)
        local backpack = player:FindFirstChildOfClass("Backpack")
        local tool = backpack and backpack:FindFirstChild("Knife") or character:FindFirstChild("Knife")
        return tool ~= nil and tool:IsA("Tool")
    end

    local function createBillboard(rootPart)
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "GhostIndicator"
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true

        local label = Instance.new("TextLabel")
        label.Name = "GhostText"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = "Ghost"
        label.TextColor3 = Color3.fromRGB(255, 0, 0)
        label.TextScaled = true
        label.Font = Enum.Font.SourceSansBold
        label.Parent = billboard

        billboard.Parent = rootPart
        return billboard
    end

    local function checkGhost(player)
        if player == LocalPlayer then return end

        local character = player.Character
        if not character then
            removeBillboard(player)
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        local torso = character:FindFirstChild("LowerTorso")
            or character:FindFirstChild("Torso")
            or character:FindFirstChild("Head")
        if not rootPart or not torso then return end

        if torso.Transparency > 0.05 and holdsKnife(player, character) then
            local billboard = billboards[player]
            if not billboard or billboard.Parent ~= rootPart then
                removeBillboard(player)
                billboards[player] = createBillboard(rootPart)
            end
        else
            removeBillboard(player)
        end
    end

    local function onStep(dt)
        timer += dt
        if timer < GHOST_INTERVAL then return end
        timer = 0

        for _, player in ipairs(Players:GetPlayers()) do
            pcall(checkGhost, player)
        end
    end

    local function setGhost(on)
        if on then
            removingConn = removingConn or Players.PlayerRemoving:Connect(removeBillboard)
            heartbeat = heartbeat or RunService.Heartbeat:Connect(onStep)
            return
        end

        heartbeat = disconnect(heartbeat)
        removingConn = disconnect(removingConn)
        for player in pairs(billboards) do
            removeBillboard(player)
        end
    end

    onCleanup(function() setGhost(false) end)
    misc_section:AddToggle("Ghost Indicator", setGhost)
end

--------------------------------------------------------------------
-- MORE INVENTORY SLOTS
--------------------------------------------------------------------
do
    local getGC = getgc or (getgenv and getgenv().getgc)
    local readUpvalues = (debug and debug.getupvalues) or getupvalues
    local writeUpvalue = (debug and debug.setupvalue) or setupvalue
    local readInfo = (debug and debug.getinfo) or getinfo
    local readConstants = (debug and debug.getconstants) or getconstants

    local SCAN_BUDGET = 0.004 -- segundos de trabajo por frame al buscar

    local enabled = false
    local maxItems = 10
    local patched = {} -- { {fn = , index = , original = }, ... }
    local scanToken = 0
    local scanning = false
    local sliderToken = 0

    local function isTargetFunction(fn)
        if type(fn) ~= "function" or (iscclosure and iscclosure(fn)) then return false end

        if readInfo then
            local ok, info = pcall(readInfo, fn)
            if ok and type(info) == "table" and (info.name == "updateItemFrame" or info.name == "onItemEquipped") then
                return true
            end
        end

        if readConstants then
            local ok, constants = pcall(readConstants, fn)
            if ok and type(constants) == "table" then
                local touch, equip = false, false
                for _, val in pairs(constants) do
                    if val == "TouchBinding" then touch = true end
                    if val == "EquipButton" then equip = true end
                end
                if touch and equip then return true end
            end
        end

        return false
    end

    local function writeAll()
        for _, entry in ipairs(patched) do
            pcall(writeUpvalue, entry.fn, entry.index, maxItems)
        end
    end

    local function patchFunction(fn)
        local readable, upvalues = pcall(readUpvalues, fn)
        if not readable or type(upvalues) ~= "table" then return end

        for index, val in pairs(upvalues) do
            if type(val) == "number" and (val == 10 or val == 3) then
                if pcall(writeUpvalue, fn, index, maxItems) then
                    patched[#patched + 1] = {fn = fn, index = index, original = val}
                end
            end
        end
    end

    local function patchInventory()
        if not enabled or scanning then return end
        if #patched > 0 then
            writeAll() -- ya localizadas: solo actualizar el valor
            return
        end

        local ok, gcObjects = pcall(getGC)
        if not ok or type(gcObjects) ~= "table" then return end

        -- se recorre por tandas para no congelar el juego
        scanning = true
        local token = scanToken
        local started = os.clock()
        for _, fn in pairs(gcObjects) do
            if isTargetFunction(fn) then patchFunction(fn) end

            if os.clock() - started > SCAN_BUDGET then
                task.wait()
                if token ~= scanToken then return end -- apagado o reaparecido
                started = os.clock()
            end
        end
        scanning = false
        writeAll() -- por si el slider cambió durante la búsqueda
    end

    local function restore()
        scanToken += 1
        scanning = false
        for _, entry in ipairs(patched) do
            pcall(writeUpvalue, entry.fn, entry.index, entry.original)
        end
        table.clear(patched)
    end

    connect(LocalPlayer.CharacterAdded, function()
        task.wait(1)
        if not enabled then return end
        restore() -- tras reaparecer las funciones pueden ser nuevas
        patchInventory()
    end)

    onCleanup(function()
        enabled = false
        restore()
    end)

    misc_section:AddToggle("More Inventory Slot", function(on)
        enabled = on
        if not on then
            restore()
        elseif getGC and readUpvalues and writeUpvalue then
            task.spawn(patchInventory)
        else
            notify("More Inventory Slot is not supported by your executor")
        end
    end)

    misc_section:AddSlider("Inventory Slots", 1, 20, maxItems, function(value)
        maxItems = value
        if not enabled then return end

        sliderToken += 1
        local token = sliderToken
        task.delay(0.25, function() -- no buscar en cada paso del slider
            if token == sliderToken then patchInventory() end
        end)
    end)
end

--------------------------------------------------------------------
-- FAKE HASTE (WITH KNIFE)
--------------------------------------------------------------------
do
    local KNIFE_SPEED = 19
    local heartbeat
    local tracked          -- humanoide al que pertenece normalSpeed
    local normalSpeed = 16
    local holdingKnife = false

    local function onStep()
        local character, _, humanoid = getBody()
        if not humanoid or humanoid.Health <= 0 then return end
        if humanoid ~= tracked then
            tracked, holdingKnife = humanoid, false
        end

        local knife = character:FindFirstChild("Knife")
        if knife and knife:IsA("Tool") then
            if not holdingKnife then
                normalSpeed = humanoid.WalkSpeed
                holdingKnife = true
            end
            if humanoid.WalkSpeed ~= KNIFE_SPEED then
                humanoid.WalkSpeed = KNIFE_SPEED
            end
        elseif holdingKnife then
            humanoid.WalkSpeed = normalSpeed
            holdingKnife = false
        end
    end

    local function setHaste(on)
        if on then
            heartbeat = heartbeat or RunService.Heartbeat:Connect(onStep)
            return
        end

        heartbeat = disconnect(heartbeat)
        if holdingKnife and tracked and tracked.Parent and tracked.Health > 0 then
            tracked.WalkSpeed = normalSpeed
        end
        holdingKnife = false
    end

    onCleanup(function() setHaste(false) end)
    misc_section:AddToggle("Fake Haste (When Holding Knife)", setHaste)
end

--------------------------------------------------------------------
-- WALLHOP (manual y al girar la cámara)
--------------------------------------------------------------------
local Movement = {} -- lo que Jukes (Auto Truss) usa de aquí

-- Al girar la cámara con shiftlock o en primera persona se dispara el wallhop.
-- Son dos funciones independientes, cada una con su toggle:
--   Near Wall: estás EN EL AIRE y hay un muro al frente o al lado.
--   While Climbing: estás escalando o escalaste hace `climbMemory` segundos.
-- El muro se juzga respecto a hacia dónde mirabas ANTES de empezar el giro y
-- según la cara de su superficie: un muro a tu espalda no cuenta, aunque al
-- girar la cámara el personaje acabe mirándolo.
do
    local CLIMBING = Enum.HumanoidStateType.Climbing
    local LOOK_ANGLES = {Back = math.pi, Right = math.pi / 2, Left = -math.pi / 2}

    local WALL_RAYS = 12              -- rayos horizontales alrededor del personaje
    local TURN_COOLDOWN = 0.6         -- segundos entre disparos
    local WALL_SCAN_INTERVAL = 0.05   -- segundos entre comprobaciones de muro
    local TURN_WINDOW = 0.25          -- segundos en los que cuenta el giro acumulado
    local STILL_SPEED = math.rad(60)  -- por debajo (rad/s) la cámara se considera quieta
    local STILL_TIME = 0.15           -- segundos quieta para dar el giro por terminado
    local CHECK_INTERVAL = 0.1        -- cada cuánto se revisan modo de cámara y animación

    local wallhopEnabled = false
    local backToNormalEnabled = false
    local selectedLookDirection = "Back"
    local wallhopBusy = false
    local wallhopJumpPower = 0        -- 0 = fuerza de salto original del juego

    local wallDistance = 3            -- studs: a qué distancia cuenta como "pegado"
    local turnAngle = 15              -- grados de giro de cámara dentro de TURN_WINDOW
    local wallAngle = 110             -- grados máximos entre tu frente y el muro
    local climbMemory = 2             -- segundos que se recuerda haber escalado
    local nearWallTurn = false
    local climbTurn = false
    local ignoreCameraMode = false

    local turnConnection
    local lastCameraYaw
    local refForward                  -- hacia dónde mirabas antes de empezar el giro
    local turnAccum = 0               -- giro acumulado en radianes
    local stillTime = 0
    local turnRejected = false        -- este giro empezó con el muro a la espalda
    local lastTurnTrigger = 0
    local lastWallScan = 0
    local lastClimbTime = -math.huge
    local climbIgnoreUntil = 0        -- Auto Truss acaba de soltarte
    local lastAnimCheck = 0
    local animClimbing = false
    local lastModeCheck = 0
    local modeAllowed = false

    local climbLocks = {}             -- humanoide -> agarre desactivado por nosotros

    local wallParams = RaycastParams.new()
    wallParams.FilterType = Enum.RaycastFilterType.Exclude

    ----------------------------------------------------------------
    -- Utilidades de salto y escalada
    ----------------------------------------------------------------
    local function defaultJumpVelocity(humanoid)
        if humanoid.UseJumpPower then
            return humanoid.JumpPower
        end
        return math.sqrt(2 * workspace.Gravity * humanoid.JumpHeight)
    end

    local function allowClimbing(humanoid)
        climbLocks[humanoid] = nil
        if humanoid.Parent then humanoid:SetStateEnabled(CLIMBING, true) end
    end

    -- Desactiva el agarre un momento: sin esto el humanoide puede volver a
    -- engancharse y anular el impulso
    local function blockClimbing(humanoid, duration)
        local lock = climbLocks[humanoid]
        if not lock then
            if not humanoid:GetStateEnabled(CLIMBING) then return end -- ya lo apagó el juego
            humanoid:SetStateEnabled(CLIMBING, false)
        end
        lock = (lock or 0) + 1
        climbLocks[humanoid] = lock

        task.delay(duration, function()
            if climbLocks[humanoid] == lock then allowClimbing(humanoid) end
        end)
    end

    local function isClimbing(humanoid, now)
        if humanoid:GetState() == CLIMBING then return true end

        -- respaldo: juegos que escalan sin usar ese estado pero sí la animación
        if now - lastAnimCheck < CHECK_INTERVAL then return animClimbing end
        lastAnimCheck = now
        animClimbing = false

        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                if string.find(string.lower(track.Name), "climb", 1, true) then
                    animClimbing = true
                    break
                end
            end
        end
        return animClimbing
    end

    ----------------------------------------------------------------
    -- Wallhop
    ----------------------------------------------------------------
    -- skipWallCheck: el giro de cámara ya comprobó el muro por su cuenta
    -- climbBoost: viene de escalar, así que se asegura el impulso hacia arriba
    local function performWallhop(skipWallCheck, climbBoost)
        if wallhopBusy then return end

        local character, hrp, humanoid = getBody()
        if not hrp or not humanoid or humanoid.Health <= 0 then return end

        wallParams.FilterDescendantsInstances = {character}
        if skipWallCheck ~= true
            and not workspace:Raycast(hrp.Position, hrp.CFrame.LookVector * 3, wallParams) then
            return
        end

        wallhopBusy = true
        pcall(function()
            if climbBoost then blockClimbing(humanoid, 0.25) end
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

            local power = wallhopJumpPower
            if climbBoost and power <= 0 then
                power = defaultJumpVelocity(humanoid)
            end

            if power > 0 then
                RunService.Heartbeat:Wait() -- deja que el humanoide aplique primero su salto
                if hrp.Parent then
                    local velocity = hrp.AssemblyLinearVelocity
                    hrp.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
                end
            end

            -- giro rápido y vuelta, que es lo que "engancha" el muro
            local angle, pause = 1, 0.1
            if backToNormalEnabled then
                angle, pause = LOOK_ANGLES[selectedLookDirection] or math.pi, 0.15
            end
            hrp.CFrame *= CFrame.Angles(0, -angle, 0)
            task.wait(pause)
            if hrp.Parent then hrp.CFrame *= CFrame.Angles(0, angle, 0) end

            task.wait(0.1)
        end)
        wallhopBusy = false
    end

    ----------------------------------------------------------------
    -- Giro de cámara
    ----------------------------------------------------------------
    local function angleDelta(a, b)
        return (a - b + math.pi) % (2 * math.pi) - math.pi
    end

    -- Devuelve: hayMuroValido, hayMuroDetras
    local function checkWalls(hrp, character, reference)
        wallParams.FilterDescendantsInstances = {character}
        local origin = hrp.Position
        local cosLimit = math.cos(math.rad(wallAngle)) - 0.01
        local behind = false

        for i = 0, WALL_RAYS - 1 do
            local angle = i * 2 * math.pi / WALL_RAYS
            local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
            local result = workspace:Raycast(origin, direction * wallDistance, wallParams)

            if result and math.abs(result.Normal.Y) < 0.3 then
                -- dónde está el muro según su cara, no según el rayo que lo tocó
                local towardWall = horizontalUnit(-result.Normal)
                if towardWall then
                    if towardWall:Dot(reference) >= cosLimit then return true, false end
                    behind = true
                end
            end
        end

        return false, behind
    end

    local function resetTurn()
        turnAccum = 0
        stillTime = 0
        turnRejected = false
    end

    local function resetCamera()
        lastCameraYaw = nil
        refForward = nil
        lastClimbTime = -math.huge
        resetTurn()
    end

    -- Detección de primera persona y shiftlock (adaptada de Shiftlock Texture)
    local isCameraModeAllowed -- true en primera persona o con el shiftlock activo

    do
        local gameSettings
        pcall(function()
            gameSettings = UserSettings():GetService("UserGameSettings")
        end)

        local function getRotationType()
            if not gameSettings then return nil end

            local ok, rotationType = pcall(function()
                return gameSettings.RotationType
            end)
            return ok and rotationType or nil
        end

        -- Con margen: al saltar la cámara se aleja un instante de la cabeza y no
        -- debe contarse como salir de primera persona.
        local fpLatched = false
        local fpExitSince

        local function isFirstPerson()
            local camera = workspace.CurrentCamera
            local character = LocalPlayer.Character
            local head = character and character:FindFirstChild("Head")
            if not camera or not head then return fpLatched end

            local distance = (camera.CFrame.Position - head.Position).Magnitude

            if distance <= 1 then
                fpLatched = true
                fpExitSince = nil
            elseif fpLatched then
                if distance > 3 then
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

        -- El Crosshair del juego solo está visible con el shiftlock activo
        local crosshair
        local lastCrosshairLookup = 0

        local function getCrosshair()
            if crosshair and crosshair.Parent ~= nil then return crosshair end
            crosshair = nil

            if os.clock() - lastCrosshairLookup < 1 then return nil end
            lastCrosshairLookup = os.clock()

            local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            local topbar = playerGui and playerGui:FindFirstChild("GameTopbar")
            local found = topbar and topbar:FindFirstChild("Crosshair", true)
            if found and (found:IsA("ImageLabel") or found:IsA("ImageButton")) then
                crosshair = found
            end
            return crosshair
        end

        local function guiShown(object)
            local current = object
            while current and current ~= game do
                if current:IsA("GuiObject") then
                    if not current.Visible then return false end
                elseif current:IsA("ScreenGui") then
                    if not current.Enabled then return false end
                end
                current = current.Parent
            end
            return true
        end

        local function isShiftlockOn()
            if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
                and getRotationType() ~= Enum.RotationType.CameraRelative then
                return false
            end

            local gameCrosshair = getCrosshair()
            if gameCrosshair then return guiShown(gameCrosshair) end
            return true
        end

        isCameraModeAllowed = function()
            local firstPerson = isFirstPerson() -- siempre se evalúa para mantener el margen
            return firstPerson or isShiftlockOn()
        end
    end

    local function onTurnStep(_, dt)
        local camera = workspace.CurrentCamera
        local character, root, humanoid = getBody()
        if not camera or not root or not humanoid or humanoid.Health <= 0 then return end

        local look = horizontalUnit(camera.CFrame.LookVector)
        if not look then return end

        local now = os.clock()
        local climbingNow = now >= climbIgnoreUntil and isClimbing(humanoid, now)
        if climbingNow then lastClimbTime = now end

        local yaw = math.atan2(-look.X, -look.Z)
        local previous = lastCameraYaw
        lastCameraYaw = yaw

        if now - lastModeCheck >= CHECK_INTERVAL then
            lastModeCheck = now
            modeAllowed = isCameraModeAllowed()
        end

        -- hacia dónde miras: la cámara (shiftlock / 1ª persona) o el personaje
        local facing = modeAllowed and look or horizontalUnit(root.CFrame.LookVector) or look

        -- sin modo de cámara válido, o en el suelo, el giro no se acumula
        if not previous
            or not (modeAllowed or ignoreCameraMode)
            or (not climbingNow and humanoid.FloorMaterial ~= Enum.Material.Air) then
            resetTurn()
            refForward = facing
            return
        end

        local delta = angleDelta(yaw, previous)
        if math.abs(delta) < STILL_SPEED * dt then
            stillTime += dt
        else
            stillTime = 0
        end

        -- la referencia solo cambia con la cámara quieta un momento: así un giro
        -- con micro-pausas sigue contando como un solo giro
        if stillTime >= STILL_TIME or not refForward then
            refForward = facing
            turnAccum = 0
            turnRejected = false
        end

        turnAccum = turnAccum * math.exp(-dt / TURN_WINDOW) + delta
        if math.abs(math.deg(turnAccum)) < turnAngle then return end
        if wallhopBusy or turnRejected or now - lastTurnTrigger < TURN_COOLDOWN then return end

        local climbed = climbTurn and (climbingNow or now - lastClimbTime <= climbMemory)
        if not climbed then
            -- mientras escalas solo actúa la función de escalada
            if not nearWallTurn or climbingNow then return end
            if now - lastWallScan < WALL_SCAN_INTERVAL then return end
            lastWallScan = now

            local valid, behind = checkWalls(root, character, refForward)
            if not valid then
                turnRejected = behind
                return
            end
        end

        lastTurnTrigger = now
        turnAccum = 0
        if climbed then lastClimbTime = -math.huge end -- un impulso por cada escalada
        task.spawn(performWallhop, true, climbed)
    end

    -- las dos funciones comparten una sola conexión
    local function refreshTurn()
        if not (nearWallTurn or climbTurn) then
            turnConnection = disconnect(turnConnection)
        elseif not turnConnection then
            resetCamera()
            turnConnection = RunService.Stepped:Connect(onTurnStep)
        end
    end

    ----------------------------------------------------------------
    -- Lo que usa Auto Truss
    ----------------------------------------------------------------
    Movement.isClimbing = isClimbing
    Movement.blockClimbing = blockClimbing
    Movement.defaultJumpVelocity = defaultJumpVelocity

    -- tras lanzarte del truss, un giro de cámara no debe sumar el impulso de escalada
    function Movement.forgetClimb()
        lastClimbTime = -math.huge
        lastTurnTrigger = os.clock()
        climbIgnoreUntil = lastTurnTrigger + 0.5 -- la animación de escalar tarda en irse
    end

    ----------------------------------------------------------------
    -- Conexiones y UI
    ----------------------------------------------------------------
    connect(LocalPlayer.CharacterAdded, resetCamera)

    -- una sola conexión de salto: Auto Truss tiene prioridad sobre el wallhop
    connect(UserInputService.JumpRequest, function()
        if Movement.tryTruss and Movement.tryTruss() then return end
        if wallhopEnabled then task.spawn(performWallhop) end
    end)

    onCleanup(function()
        wallhopEnabled = false
        nearWallTurn, climbTurn = false, false
        refreshTurn()
        for humanoid in pairs(climbLocks) do
            allowClimbing(humanoid)
        end
    end)

    trickshot_section:AddToggle("Enable Wallhop", function(on)
        wallhopEnabled = on
    end)

    trickshot_section:AddToggle("Back To Normal position after jump", function(on)
        backToNormalEnabled = on
    end)

    trickshot_section:AddDropdown("Wallhop Look Direction", {"Back", "Right", "Left"}, function(selected)
        selectedLookDirection = selected
    end)

    trickshot_section:AddKeybind("Wallhop Jump Key", "J", function()
        task.spawn(performWallhop)
    end)

    trickshot_section:AddSlider("Wallhop Jump Power (0 = game default)", 0, 150, wallhopJumpPower, function(value)
        wallhopJumpPower = value
    end)

    trickshot_section:AddToggle("Wallhop On Camera Turn Near Wall", function(on)
        nearWallTurn = on
        refreshTurn()
    end)

    trickshot_section:AddSlider("Wall Distance (studs)", 1, 6, wallDistance, function(value)
        wallDistance = value
    end)

    trickshot_section:AddSlider("Wall Angle From Front (deg)", 30, 180, wallAngle, function(value)
        wallAngle = value
    end)

    trickshot_section:AddSlider("Camera Turn Angle (deg)", 5, 90, turnAngle, function(value)
        turnAngle = value
    end)

    trickshot_section:AddToggle("Wallhop On Camera Turn While Climbing", function(on)
        climbTurn = on
        refreshTurn()
    end)

    trickshot_section:AddSlider("Climb Memory (seconds)", 1, 5, climbMemory, function(value)
        climbMemory = value
    end)

    trickshot_section:AddToggle("Ignore Shiftlock / First Person Check", function(on)
        ignoreCameraMode = on
    end)
end

--------------------------------------------------------------------
-- TOYS
--------------------------------------------------------------------
do
    -- Si no se detecta solo, asigna aquí el RemoteFunction de los juguetes, ej.:
    -- local TOY_REMOTE = ReplicatedStorage.Remotes.ToyRemote
    local TOY_REMOTE = nil

    local enabled = false
    local selected = {"None", "None"}
    local toyRemote

    local function getToyRemote()
        toyRemote = TOY_REMOTE or toyRemote
        if toyRemote and toyRemote.Parent then return toyRemote end

        for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
            if obj:IsA("RemoteFunction") and obj.Name:lower():find("toy", 1, true) then
                toyRemote = obj
                return obj
            end
        end
        return nil
    end

    local function getToysFolder()
        local backpack = LocalPlayer:WaitForChild("Backpack", 5)
        return backpack and backpack:WaitForChild("Toys", 5) or nil
    end

    local function invokeToy(name)
        if not name or name == "None" then return end

        local remote = getToyRemote()
        if not remote then
            notify("Toys: RemoteFunction not found")
            return
        end
        pcall(function() remote:InvokeServer(name) end)
    end

    local function spawnSelectedToys()
        if not enabled then return end

        task.spawn(function()
            local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
            char:WaitForChild("Humanoid", 5)
            getToysFolder()
            task.wait(0.5)
            if not enabled then return end

            invokeToy(selected[1])
            if selected[1] ~= "None" then task.wait(0.3) end
            invokeToy(selected[2])
        end)
    end

    connect(LocalPlayer.CharacterAdded, spawnSelectedToys)
    onCleanup(function() enabled = false end)

    trickshot_section:AddToggle("Auto Spawn Toys On Respawn", function(on)
        enabled = on
        spawnSelectedToys()
    end)

    -- Los desplegables se crean cuando ya se conoce la lista: así el hub puede
    -- restaurar el juguete guardado
    task.spawn(function()
        local list = {"None"}
        local folder = getToysFolder()
        if folder then
            for _, toy in ipairs(folder:GetChildren()) do
                list[#list + 1] = toy.Name
            end
        end

        for slot = 1, 2 do
            trickshot_section:AddDropdown("Select Toy Slot " .. slot, list, function(name)
                selected[slot] = name
            end)
        end
    end)
end

--------------------------------------------------------------------
-- JUMP BUTTON SIZE CHANGER (Mobile & Tablet)
--------------------------------------------------------------------
do
    local size = 100
    local button, originalSize, originalPosition
    local heartbeat
    local timer, searchCooldown = 0, 0

    local function findJumpButton()
        local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
        local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
        if not touchGui then return nil end

        local frame = touchGui:FindFirstChild("TouchControlFrame")
        if frame then
            local found = frame:FindFirstChild("JumpButton", true)
            if found and (found:IsA("ImageButton") or found:IsA("TextButton")) then
                return found
            end
        end

        for _, descendant in ipairs(touchGui:GetDescendants()) do
            if descendant.Name == "JumpButton" and (descendant:IsA("ImageButton") or descendant:IsA("TextButton")) then
                return descendant
            end
        end
        return nil
    end

    local function apply()
        if not button or not button.Parent then
            if searchCooldown > 0 then return end
            searchCooldown = 1

            button = findJumpButton()
            if not button then return end
            originalSize, originalPosition = button.Size, button.Position
        end

        local camera = workspace.CurrentCamera
        if not camera then return end

        local screen = camera.ViewportSize
        local maxSize = math.max(50, math.min(screen.X, screen.Y) * 0.25)
        local pixels = math.floor(math.clamp(size, 50, maxSize))

        if button.Size.X.Offset ~= pixels or button.Size.X.Scale ~= 0 then
            button.Size = UDim2.new(0, pixels, 0, pixels)
            button.Position = UDim2.new(1, -pixels - 20, 1, -pixels - 20)
        end
    end

    local function onStep(dt)
        searchCooldown = math.max(0, searchCooldown - dt)
        timer += dt
        if timer < 0.1 then return end
        timer = 0
        apply()
    end

    local function setResize(on)
        if on then
            if not UserInputService.TouchEnabled then
                notify("Jump Button Size only works on touch devices")
                return
            end
            heartbeat = heartbeat or RunService.Heartbeat:Connect(onStep)
            return
        end

        heartbeat = disconnect(heartbeat)
        if button and button.Parent and originalSize then
            button.Size, button.Position = originalSize, originalPosition
        end
        button = nil
        searchCooldown = 0
    end

    onCleanup(function() setResize(false) end)

    custom_section:AddToggle("Jump Button Size Changer (Mobile & Tablet)", setResize)

    custom_section:AddSlider("Jump Button Size", 50, 125, size, function(value)
        size = value
        if heartbeat then apply() end
    end)
end

--------------------------------------------------------------------
-- PERFORMANCE & FPS
--------------------------------------------------------------------
do
    -- FPS cap
    local setCap = setfpscap or (getgenv and getgenv().setfpscap)
    local getCap = getfpscap or (getgenv and getgenv().getfpscap)
    local capEnabled = false
    local cap = 60
    local originalCap

    local function applyCap()
        if type(setCap) ~= "function" then return end

        if not capEnabled then
            pcall(setCap, originalCap or 9999) -- 9999 = sin límite
            return
        end

        if originalCap == nil and type(getCap) == "function" then
            local ok, value = pcall(getCap)
            if ok then originalCap = value end
        end
        pcall(setCap, cap)
    end

    onCleanup(function()
        if not capEnabled then return end
        capEnabled = false
        applyCap()
    end)

    -- true si el objeto pertenece al personaje de cualquier jugador
    local function isPlayerObject(obj)
        local model = obj:FindFirstAncestorOfClass("Model")
        while model do
            if Players:GetPlayerFromCharacter(model) then return true end
            model = model:FindFirstAncestorOfClass("Model")
        end
        return false
    end

    -- Un solo vigilante de objetos nuevos para todos los toggles del mundo, que
    -- trabaja por tandas con un tope de tiempo por frame para no causar tirones
    local makeWorldToggle

    do
        local FRAME_BUDGET = 0.003 -- segundos de trabajo por frame
        local PRUNE_INTERVAL = 20

        local active = {} -- toggle -> true mientras esté encendido
        local queue = {}
        local draining = false
        local connection
        local lastPrune = 0

        local function isRelevant(obj)
            return obj:IsA("BasePart")
                or obj:IsA("Decal")
                or obj:IsA("ParticleEmitter")
                or obj:IsA("Trail")
                or obj:IsA("DataModelMesh")
        end

        local function apply(toggle, obj)
            local target = toggle.pick(obj)
            if not target then return end

            local current = target[toggle.property]
            if current == toggle.value then return end
            if toggle.store[target] == nil then toggle.store[target] = current end
            target[toggle.property] = toggle.value
        end

        -- suelta las referencias a objetos que el juego ya destruyó (mapas viejos)
        local function prune()
            if os.clock() - lastPrune < PRUNE_INTERVAL then return end
            lastPrune = os.clock()

            for toggle in pairs(active) do
                for object in pairs(toggle.store) do
                    if not object:IsDescendantOf(game) then toggle.store[object] = nil end
                end
            end
        end

        local function drain()
            local started = os.clock()
            local index = 1

            while index <= #queue do
                local obj = queue[index]
                index += 1

                if obj.Parent then
                    for toggle in pairs(active) do
                        pcall(apply, toggle, obj)
                    end
                end

                if os.clock() - started > FRAME_BUDGET then
                    task.wait()
                    started = os.clock()
                end
            end

            table.clear(queue)
            prune()
            draining = false
        end

        local function onAdded(obj)
            if not isRelevant(obj) then return end

            queue[#queue + 1] = obj
            if not draining then
                draining = true
                task.defer(drain) -- diferido: así el personaje ya está asociado a su jugador
            end
        end

        -- Crea el callback de un toggle que pone `property = value` en lo que
        -- devuelva `pick(obj)`, y al apagarse devuelve los valores originales
        makeWorldToggle = function(property, value, pick, store)
            local toggle = {property = property, value = value, pick = pick, store = store or {}}
            local token = 0

            local function set(on)
                token += 1

                if on then
                    active[toggle] = true
                    connection = connection or workspace.DescendantAdded:Connect(onAdded)

                    local myToken = token
                    task.spawn(function()
                        local started = os.clock()
                        for _, obj in ipairs(workspace:GetDescendants()) do
                            if token ~= myToken then return end
                            if isRelevant(obj) then pcall(apply, toggle, obj) end

                            if os.clock() - started > FRAME_BUDGET then
                                task.wait()
                                started = os.clock()
                            end
                        end
                    end)
                    return
                end

                active[toggle] = nil
                if next(active) == nil then connection = disconnect(connection) end

                for object, original in pairs(toggle.store) do
                    pcall(function() object[property] = original end)
                end
                table.clear(toggle.store)
            end

            onCleanup(function()
                if active[toggle] then set(false) end
            end)
            return set
        end
    end

    local hiddenMeshes = {} -- parte -> transparencia original (lo usa el contorno)

    local setSmoothPlastic = makeWorldToggle("Material", Enum.Material.SmoothPlastic, function(obj)
        if obj:IsA("BasePart") and not obj:IsA("Terrain")
            and obj.Material ~= Enum.Material.SmoothPlastic and not isPlayerObject(obj) then
            return obj
        end
        return nil
    end)

    local setParticles = makeWorldToggle("Enabled", false, function(obj)
        return (obj:IsA("ParticleEmitter") or obj:IsA("Trail")) and obj or nil
    end)

    local setTextures = makeWorldToggle("Texture", "", function(obj)
        return obj:IsA("Decal") and obj or nil -- Texture también es un Decal
    end)

    local setMeshes = makeWorldToggle("Transparency", 1, function(obj)
        local part
        if obj:IsA("MeshPart") then
            part = obj
        elseif obj:IsA("DataModelMesh") then
            part = obj.Parent
        end
        if part and part:IsA("BasePart") and not isPlayerObject(part) then return part end
        return nil
    end, hiddenMeshes)

    -- Accesorios (solo de los demás jugadores; los míos no se tocan)
    local watched = {} -- jugador -> {character, items, addedConn, childConn}
    local joinConn, leaveConn

    local function discard(data)
        for _, accessory in ipairs(data.items) do accessory:Destroy() end
        table.clear(data.items)
    end

    local function unwatch(player, restore)
        local data = watched[player]
        if not data then return end
        watched[player] = nil
        disconnect(data.addedConn)
        disconnect(data.childConn)

        local character = data.character
        if restore and character and character.Parent then
            for _, accessory in ipairs(data.items) do
                pcall(function() accessory.Parent = character end)
            end
        else
            discard(data)
        end
    end

    local function watch(player)
        if player == LocalPlayer or watched[player] then return end
        local data = {items = {}}
        watched[player] = data

        local function onCharacter(char)
            if data.character ~= char then
                discard(data) -- los accesorios del personaje anterior ya no sirven
                data.character = char
            end
            disconnect(data.childConn)

            local function strip(child)
                if watched[player] == data and data.character == char
                    and child:IsA("Accessory") and child.Parent == char then
                    data.items[#data.items + 1] = child
                    child.Parent = nil
                end
            end

            for _, child in ipairs(char:GetChildren()) do strip(child) end
            data.childConn = char.ChildAdded:Connect(function(child)
                task.defer(strip, child)
            end)
        end

        data.addedConn = player.CharacterAdded:Connect(onCharacter)
        if player.Character then onCharacter(player.Character) end
    end

    local function setAccessories(on)
        if on then
            for _, player in ipairs(Players:GetPlayers()) do
                watch(player)
            end
            joinConn = joinConn or Players.PlayerAdded:Connect(watch)
            leaveConn = leaveConn or Players.PlayerRemoving:Connect(function(player)
                unwatch(player, false)
            end)
            return
        end

        joinConn = disconnect(joinConn)
        leaveConn = disconnect(leaveConn)
        for player in pairs(watched) do
            unwatch(player, true)
        end
    end
    onCleanup(function() setAccessories(false) end)

    perf_fps_section:AddToggle("Set FPS Cap", function(on)
        capEnabled = on
        if on and type(setCap) ~= "function" then
            notify("FPS cap is not supported by your executor")
        end
        applyCap()
    end)

    perf_fps_section:AddSlider("FPS Cap", 15, 500, cap, function(value)
        cap = value
        if capEnabled then applyCap() end
    end)

    perf_fps_section:AddToggle("No Textures (SmoothPlastic)", setSmoothPlastic)
    perf_fps_section:AddToggle("Disable Shadows", Graphics.setNoShadows)
    perf_fps_section:AddToggle("Disable Particles/Trails", setParticles)
    perf_fps_section:AddToggle("Hide Meshes (world only)", setMeshes)

    -- Contorno de los meshes ocultos cercanos, para no chocar con sus hitboxes.
    -- Solo consulta las piezas que están dentro del radio y no hace nada
    -- mientras no te muevas.
    do
        local OUTLINE_COLOR = Color3.fromRGB(0, 255, 170)
        local MAX_BOXES = 60
        local UPDATE_INTERVAL = 0.5
        local MOVE_THRESHOLD = 3 -- studs que hay que moverse para recalcular
        local MAX_IDLE = 2       -- aun quieto, se recalcula cada tantos segundos

        local outlineRadius = 30
        local token = 0
        local boxes = {}     -- parte -> SelectionBox en uso
        local freeBoxes = {} -- cajas libres para reutilizar
        local folder
        local lastPosition
        local lastUpdate = 0

        local overlap = OverlapParams.new()
        overlap.FilterType = Enum.RaycastFilterType.Exclude

        local function releaseBox(part)
            local box = boxes[part]
            box.Adornee = nil
            boxes[part] = nil
            freeBoxes[#freeBoxes + 1] = box
        end

        local function takeBox()
            local box = table.remove(freeBoxes)
            if box then return box end

            box = Instance.new("SelectionBox")
            box.Color3 = OUTLINE_COLOR
            box.LineThickness = 0.04
            box.SurfaceTransparency = 1
            box.Parent = folder
            return box
        end

        -- distancia hasta la superficie (solo para ordenar cuando hay demasiadas)
        local function distanceToPart(part, position)
            local localPos = part.CFrame:PointToObjectSpace(position)
            local half = part.Size / 2
            local dx = math.max(math.abs(localPos.X) - half.X, 0)
            local dy = math.max(math.abs(localPos.Y) - half.Y, 0)
            local dz = math.max(math.abs(localPos.Z) - half.Z, 0)
            return math.sqrt(dx * dx + dy * dy + dz * dz)
        end

        local function update()
            -- si se apagó Hide Meshes o la pieza desapareció, se quita su contorno
            for part in pairs(boxes) do
                if hiddenMeshes[part] == nil or not part:IsDescendantOf(workspace) then
                    releaseBox(part)
                end
            end

            local character, root = getBody()
            if not root then return end

            local position = root.Position
            local now = os.clock()
            if lastPosition
                and (position - lastPosition).Magnitude < MOVE_THRESHOLD
                and now - lastUpdate < MAX_IDLE then
                return
            end
            lastPosition, lastUpdate = position, now

            overlap.FilterDescendantsInstances = {character}

            local found = {}
            for _, part in ipairs(workspace:GetPartBoundsInRadius(position, outlineRadius, overlap)) do
                -- solo lo que antes se veía y con lo que se puede chocar
                local transparency = hiddenMeshes[part]
                if transparency and transparency < 1 and part.CanCollide then
                    found[#found + 1] = part
                end
            end

            if #found > MAX_BOXES then
                local distances = {}
                for _, part in ipairs(found) do
                    distances[part] = distanceToPart(part, position)
                end
                table.sort(found, function(a, b) return distances[a] < distances[b] end)
            end

            local wanted = {}
            for i = 1, math.min(#found, MAX_BOXES) do
                wanted[found[i]] = true
            end

            for part in pairs(boxes) do
                if not wanted[part] then releaseBox(part) end
            end

            for part in pairs(wanted) do
                if not boxes[part] then
                    local box = takeBox()
                    box.Adornee = part
                    boxes[part] = box
                end
            end
        end

        local function stop()
            token += 1
            table.clear(boxes)
            table.clear(freeBoxes)
            folder = destroy(folder)
            lastPosition = nil
        end
        onCleanup(stop)

        perf_fps_section:AddToggle("Outline Hidden Meshes (nearby)", function(on)
            stop()
            if not on then return end

            folder = createOverlayFolder("BetterODH_Outlines")
            local myToken = token
            task.spawn(function()
                while token == myToken do
                    pcall(update)
                    task.wait(UPDATE_INTERVAL)
                end
            end)
        end)

        perf_fps_section:AddSlider("Outline Radius (studs)", 10, 100, outlineRadius, function(value)
            outlineRadius = value
            lastPosition = nil
        end)
    end

    perf_fps_section:AddToggle("Remove Textures/Decals", setTextures)
    perf_fps_section:AddToggle("Remove Accessories (others only)", setAccessories)
    perf_fps_section:AddToggle("Gray Skybox", Graphics.setGraySky)

    -- Weapon Displays de los demás. Se conservan los míos: los unidos a mi
    -- personaje o, si no se sabe de quién son, los que estén pegados a mí.
    do
        local SCAN_INTERVAL = 1
        local SETTLE_TIME = 0.5 -- margen para que un display nuevo se coloque
        local MINE_CACHE = 5    -- segundos sin volver a revisar uno unido a mí

        local keepRadius = 5
        local token = 0
        local removed = {}   -- display -> carpeta original
        local firstSeen = {} -- display -> cuándo apareció
        local mineUntil = {} -- display -> hasta cuándo se da por mío

        local function getParts(display)
            local parts = {}
            if display:IsA("BasePart") then parts[1] = display end
            for _, obj in ipairs(display:GetDescendants()) do
                if obj:IsA("BasePart") then parts[#parts + 1] = obj end
            end
            return parts
        end

        local function ownerOf(instance)
            local model = instance and instance:FindFirstAncestorOfClass("Model")
            while model do
                local player = Players:GetPlayerFromCharacter(model)
                if player then return player end
                model = model:FindFirstAncestorOfClass("Model")
            end
            return nil
        end

        -- jugador al que está unido por welds/constraints (o nil si no se sabe)
        local function jointOwner(parts)
            local other

            for _, part in ipairs(parts) do
                local ok, joints = pcall(part.GetJoints, part)
                if ok then
                    for _, joint in ipairs(joints) do
                        local first, second
                        if joint:IsA("Constraint") then
                            first = joint.Attachment0 and joint.Attachment0.Parent
                            second = joint.Attachment1 and joint.Attachment1.Parent
                        else
                            first, second = joint.Part0, joint.Part1
                        end

                        local player = ownerOf(first) or ownerOf(second)
                        if player == LocalPlayer then return player end
                        other = other or player
                    end
                end
            end

            return other
        end

        local function isMine(display, now)
            if (mineUntil[display] or 0) > now then return true end

            local parts = getParts(display)
            if #parts == 0 then return true end -- todavía vacío: no tocar

            local owner = jointOwner(parts)
            if owner then
                if owner ~= LocalPlayer then return false end
                mineUntil[display] = now + MINE_CACHE
                return true
            end

            local _, root = getBody()
            if not root then return true end -- sin personaje no se puede saber: no tocar

            for _, part in ipairs(parts) do
                if (part.Position - root.Position).Magnitude <= keepRadius then
                    return true
                end
            end
            return false
        end

        local function scan()
            -- olvida los que el juego ya quitó
            for display in pairs(firstSeen) do
                if not display.Parent and not removed[display] then
                    firstSeen[display], mineUntil[display] = nil, nil
                end
            end
            for display, origin in pairs(removed) do
                if not origin:IsDescendantOf(game) then removed[display] = nil end
            end

            local container = workspace:FindFirstChild("WeaponDisplays")
            if not container then return end

            local now = os.clock()
            for _, display in ipairs(container:GetChildren()) do
                firstSeen[display] = firstSeen[display] or now

                if now - firstSeen[display] >= SETTLE_TIME and not isMine(display, now) then
                    removed[display] = container
                    display.Parent = nil
                end
            end
        end

        local function stop()
            token += 1
            for display, container in pairs(removed) do
                if container.Parent then
                    pcall(function() display.Parent = container end)
                end
            end
            table.clear(removed)
            table.clear(firstSeen)
            table.clear(mineUntil)
        end
        onCleanup(stop)

        perf_fps_section:AddToggle("Remove Weapon Displays (others only)", function(on)
            if not on then
                stop()
                return
            end

            token += 1
            local myToken = token
            task.spawn(function()
                while token == myToken do
                    pcall(scan)
                    task.wait(SCAN_INTERVAL)
                end
            end)
        end)

        perf_fps_section:AddSlider("Keep My Weapons Radius (studs)", 2, 15, keepRadius, function(value)
            keepRadius = value
        end)
    end
end

--------------------------------------------------------------------
-- JUKES: TRAYECTORIA DE CUCHILLOS, ESQUIVE Y AUTO TRUSS
--------------------------------------------------------------------
-- Detecta un cuchillo por su nombre (como en Knife Customizer) y lo trata como
-- lanzado solo si se mueve rápido. No hace nada mientras no haya lanzamientos.
do
    local KNIFE_WORDS = {"knife", "dagger", "blade", "kunai", "shank",
        "machete", "karambit", "sword", "katana", "scythe"}

    local MIN_SPEED = 35       -- studs/s: más lento no es un lanzamiento
    local MAX_SPEED = 600      -- más rápido es un teletransporte, no vuelo
    local TELEPORT_JUMP = 30   -- studs de golpe = se recolocó, no voló
    local MAX_PATH = 400       -- largo máximo de la trayectoria
    local MAX_TRAILS = 12
    local CANDIDATE_TIME = 1.5 -- segundos que se espera a que empiece a volar
    local STOP_TIME = 0.15     -- quieto este tiempo = ya chocó
    local MAX_FLIGHT = 6
    local REACT_TIME = 1.2     -- solo reacciona si llega antes de esto
    local JUMP_TIME = 0.35     -- salta cuando falta esto o menos
    local DASH_TIME = 0.15     -- duración del impulso lateral
    local PASS_MARGIN = 3      -- studs que debe dejarte atrás para darlo por pasado
    local BIND_NAME = "BetterODH_Dodge"
    local LOCK_NAME = "BetterODH_SideLock"
    local SAFE_COLOR = Color3.fromRGB(255, 204, 0)
    local DANGER_COLOR = Color3.fromRGB(255, 50, 50)

    local showTrail = false
    local autoDodge = false
    local dodgeImpulse = false
    local keepAway = false
    local sideLock = false
    local dodgeStyle = "Smart"
    local trailLifetime = 3
    local hitMargin = 1
    local impulseStrength = 35
    local airDropForce = 60

    local knives = {}    -- objeto del cuchillo -> datos
    local trails = {}    -- dibujos activos o esperando a borrarse
    local pool = {}      -- líneas y puntos libres para reutilizar
    local nameCache = {} -- nombre -> ¿suena a cuchillo?
    local folder
    local addedConn, stepConn

    local dodgeDirection
    local dodgeUntil = 0
    local dodgeBound = false
    local dashVelocity
    local dashUntil = 0

    local guarded          -- cuchillo del que se está huyendo o cubriendo
    local lockHumanoid     -- humanoide al que se le quitó AutoRotate
    local lockAutoRotate
    local lockFacing
    local lockUntil = 0
    local lockBound = false

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.RespectCanCollide = true

    ----------------------------------------------------------------
    -- Detección
    ----------------------------------------------------------------
    local function isKnifeName(name)
        local known = nameCache[name]
        if known ~= nil then return known end

        local lowered = string.lower(name)
        local result = false
        for _, word in ipairs(KNIFE_WORDS) do
            if string.find(lowered, word, 1, true) then
                result = true
                break
            end
        end
        nameCache[name] = result
        return result
    end

    -- filtro barato para no crear un hilo por cada pieza al cargar un mapa
    local function looksLikeKnife(object)
        while object and object ~= workspace do
            if isKnifeName(object.Name) then return true end
            object = object.Parent
        end
        return false
    end

    -- Objeto "cuchillo" más alto que contiene la pieza; nil si está en un
    -- personaje o en un display
    local function findKnifeRoot(object)
        local found
        local current = object

        while current and current ~= workspace do
            if string.find(string.lower(current.Name), "display", 1, true) then return nil end
            if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then return nil end

            if (current:IsA("Model") or current:IsA("BasePart")) and isKnifeName(current.Name) then
                found = current
            end
            current = current.Parent
        end

        return found
    end

    local function getTrackPart(root)
        if root:IsA("BasePart") then return root end
        if root.PrimaryPart then return root.PrimaryPart end

        local best, bestSize = nil, -1
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Size.Magnitude > bestSize then
                best, bestSize = obj, obj.Size.Magnitude
            end
        end
        return best
    end

    local function hasKnifeIn(container)
        if not container then return false end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and isKnifeName(child.Name) then return true end
        end
        return false
    end

    local function hasKnife()
        return hasKnifeIn(LocalPlayer.Character)
            or hasKnifeIn(LocalPlayer:FindFirstChildOfClass("Backpack"))
    end

    ----------------------------------------------------------------
    -- Dibujo (visible a través de las paredes)
    ----------------------------------------------------------------
    local function createAdornment(className)
        local adornment = Instance.new(className)
        adornment.Adornee = workspace.Terrain
        adornment.AlwaysOnTop = true
        adornment.ZIndex = 5
        adornment.Transparency = 0.3
        adornment.Parent = folder
        return adornment
    end

    local function removeTrail(trail)
        local index = table.find(trails, trail)
        if not index then return end -- ya se quitó

        table.remove(trails, index)
        trail.removed = true
        trail.line.Visible = false
        trail.dot.Visible = false
        pool[#pool + 1] = {line = trail.line, dot = trail.dot}
    end

    local function clearTrails()
        while trails[1] do removeTrail(trails[1]) end
        for _, knife in pairs(knives) do knife.trail = nil end
    end

    local function newTrail()
        if #trails >= MAX_TRAILS then removeTrail(trails[1]) end

        local trail = table.remove(pool)
        if not trail then
            trail = {
                line = createAdornment("BoxHandleAdornment"),
                dot = createAdornment("SphereHandleAdornment"),
            }
            trail.dot.Radius = 0.7
        end
        trail.line.Visible = true
        trail.dot.Visible = true
        trails[#trails + 1] = trail
        return trail
    end

    local function drawTrail(knife, from, to, danger)
        local delta = to - from
        local length = delta.Magnitude
        if length < 0.1 then return end

        if not knife.trail or knife.trail.removed then
            knife.trail = newTrail()
        end

        local color = danger and DANGER_COLOR or SAFE_COLOR
        local line, dot = knife.trail.line, knife.trail.dot
        line.Size = Vector3.new(0.2, 0.2, length)
        line.CFrame = CFrame.lookAt(from + delta / 2, to)
        line.Color3 = color
        dot.CFrame = CFrame.new(to)
        dot.Color3 = color
    end

    -- El cuchillo chocó o desapareció: su dibujo se borra después
    local function finish(root, knife)
        knives[root] = nil
        knife.done = true

        if knife.trail then
            task.delay(trailLifetime, removeTrail, knife.trail)
        end
    end

    ----------------------------------------------------------------
    -- Esquive
    ----------------------------------------------------------------
    local function stopDodge()
        if dodgeBound then
            RunService:UnbindFromRenderStep(BIND_NAME)
            dodgeBound = false
        end
        dodgeDirection = nil
    end

    -- Se aplica justo después de los controles del juego, que si no lo pisan
    local function walkTo(direction)
        dodgeDirection = direction
        dodgeUntil = os.clock() + 0.12
        if dodgeBound then return end

        dodgeBound = true
        RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Input.Value + 1, function()
            local _, _, humanoid = getBody()
            if not humanoid or os.clock() > dodgeUntil then
                stopDodge()
                return
            end
            humanoid:Move(dodgeDirection, false)
        end)
    end

    ----------------------------------------------------------------
    -- Bloqueo de lado: el cuerpo queda de perfil al cuchillo
    ----------------------------------------------------------------
    local function releaseLock()
        if lockBound then
            RunService:UnbindFromRenderStep(LOCK_NAME)
            lockBound = false
        end
        if lockHumanoid then
            lockHumanoid.AutoRotate = lockAutoRotate
            lockHumanoid = nil
        end
    end

    local function applyLock()
        local _, hrp, humanoid = getBody()
        if not hrp or humanoid ~= lockHumanoid or os.clock() > lockUntil then
            releaseLock()
            return
        end
        hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + lockFacing)
    end

    local function lockSideways(direction, hrp, humanoid)
        local facing = Vector3.new(-direction.Z, 0, direction.X)
        if facing.Magnitude < 1e-3 then return end
        facing = facing.Unit

        if lockHumanoid ~= humanoid then
            releaseLock()
            lockHumanoid = humanoid
            lockAutoRotate = humanoid.AutoRotate
            lockFacing = hrp.CFrame.LookVector
            humanoid.AutoRotate = false
        end

        -- de los dos perfiles, el más cercano a como ya estabas (sin vueltas)
        if lockFacing:Dot(facing) < 0 then facing = -facing end
        lockFacing = facing
        lockUntil = os.clock() + 0.2

        if not lockBound then
            lockBound = true
            -- después de la cámara, para que el shiftlock no lo gire de vuelta
            RunService:BindToRenderStep(LOCK_NAME, Enum.RenderPriority.Last.Value, applyLock)
        end
        applyLock()
    end

    -- ¿La trayectoria pasa por mi personaje?
    local function getThreat(position, direction, length, speed, rootPosition)
        local along = (rootPosition - position):Dot(direction)
        if along <= 0 or along > length + 1.5 then return nil end

        local closest = position + direction * along
        local offset = rootPosition - closest
        local sideDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
        local radius = 1.5 + hitMargin

        if sideDistance > radius or math.abs(offset.Y) > 3 + hitMargin then return nil end

        return {
            time = along / speed,
            closest = closest,
            direction = direction,
            sideDistance = sideDistance,
            radius = radius,
        }
    end

    -- Lado hacia el que conviene salir; nil si hay pared a los dos lados
    local function chooseSide(hrp, threat, filter)
        local direction = threat.direction
        local side = Vector3.new(-direction.Z, 0, direction.X)
        if side.Magnitude < 1e-3 then side = hrp.CFrame.RightVector end
        side = side.Unit

        if (hrp.Position - threat.closest):Dot(side) < 0 then side = -side end

        rayParams.FilterDescendantsInstances = filter
        if not workspace:Raycast(hrp.Position, side * 5, rayParams) then return side end
        if not workspace:Raycast(hrp.Position, -side * 5, rayParams) then return -side end
        return nil
    end

    local function react(knife, threat, hrp, humanoid, now)
        if knife.side == nil then
            knife.side = chooseSide(hrp, threat, knife.filter) or false
        end
        local side = knife.side
        local grounded = humanoid.FloorMaterial ~= Enum.Material.Air

        if autoDodge then
            local wantSide, wantJump

            if dodgeStyle == "Side Only" then
                wantSide = true
            elseif dodgeStyle == "Jump Only" then
                wantJump = true
            elseif dodgeStyle == "Jump + Side" then
                wantSide, wantJump = true, true
            else -- Smart: salta si va a las piernas o si caminar no alcanza
                local height = threat.closest.Y - (hrp.Position.Y - 3) -- sobre los pies
                local sideTime = (threat.radius - threat.sideDistance) / math.max(humanoid.WalkSpeed, 1)
                wantSide = true
                wantJump = height <= 2
                    or (height <= 4.5 and (not side or sideTime >= threat.time - 0.05))
            end

            if wantSide and side then walkTo(side) end

            -- nunca salta en el aire
            if wantJump and grounded and not knife.jumped and threat.time <= JUMP_TIME then
                knife.jumped = true
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end

        if dodgeImpulse and not knife.pushed then
            knife.pushed = true

            if side then
                dashVelocity = side * impulseStrength
                dashUntil = now + DASH_TIME
            end

            -- en el aire: cae más rápido, salvo que el cuchillo pase por debajo
            if not grounded and airDropForce > 0 and threat.closest.Y >= hrp.Position.Y - 0.5 then
                local velocity = hrp.AssemblyLinearVelocity
                hrp.AssemblyLinearVelocity =
                    Vector3.new(velocity.X, math.min(velocity.Y, -airDropForce), velocity.Z)
            end
        end
    end

    ----------------------------------------------------------------
    -- Seguimiento (solo corre mientras hay cuchillos)
    ----------------------------------------------------------------
    -- Actualiza posiciones y devuelve la velocidad si está volando
    local function sample(knife, now)
        local position = knife.part.Position
        local history = knife.history
        local last = history[#history]
        local moved = (position - last.position).Magnitude

        if moved > 0.05 then
            if moved > TELEPORT_JUMP then
                table.clear(history) -- teletransporte: se empieza de nuevo
                knife.origin = position
                knife.flying = false
            end
            history[#history + 1] = {position = position, time = now}
            if #history > 6 then table.remove(history, 1) end
            knife.lastMove = now
        elseif not knife.flying then
            last.time = now -- mientras está quieto no cuenta para la velocidad
        end

        local velocity
        local first, newest = history[1], history[#history]
        if newest.time > first.time then
            velocity = (newest.position - first.position) / (newest.time - first.time)
        elseif not knife.part.Anchored then
            velocity = knife.part.AssemblyLinearVelocity
        end

        if velocity then
            local speed = velocity.Magnitude
            if speed >= MIN_SPEED and speed <= MAX_SPEED then
                knife.flying = true
                knife.velocity = velocity
            end
        end

        return knife.flying and knife.velocity or nil
    end

    local function onStep()
        local now = os.clock()
        local _, hrp, humanoid = getBody()
        local alive = hrp and humanoid and humanoid.Health > 0

        local worstKnife, worstThreat

        for root, knife in pairs(knives) do
            if not knife.part:IsDescendantOf(workspace) then
                finish(root, knife)
                continue
            end

            local velocity = sample(knife, now)
            if not velocity then
                if now - knife.born > CANDIDATE_TIME then finish(root, knife) end
                continue
            end

            local position = knife.part.Position
            if now - knife.lastMove > STOP_TIME or now - knife.born > MAX_FLIGHT then
                if showTrail then drawTrail(knife, knife.origin, position, false) end
                finish(root, knife)
                continue
            end

            local direction = velocity.Unit
            rayParams.FilterDescendantsInstances = knife.filter
            local hit = workspace:Raycast(position, direction * MAX_PATH, rayParams)
            local endPoint = hit and hit.Position or position + direction * MAX_PATH

            local threat
            if alive and not knife.mine then
                threat = getThreat(position, direction, (endPoint - position).Magnitude,
                    velocity.Magnitude, hrp.Position)
            end

            if showTrail then
                drawTrail(knife, knife.origin, endPoint, threat ~= nil)
            end

            if threat and threat.time <= REACT_TIME
                and (not worstThreat or threat.time < worstThreat.time) then
                worstKnife, worstThreat = knife, threat
            end
        end

        if worstThreat and (autoDodge or dodgeImpulse or keepAway or sideLock) then
            react(worstKnife, worstThreat, hrp, humanoid, now)
            guarded = worstKnife
        end

        -- el cuchillo que te amenazó sigue vigilado hasta que choque o te pase
        if guarded then
            local passed = guarded.done or not alive
                or (hrp.Position - guarded.part.Position):Dot(guarded.velocity.Unit) < -PASS_MARGIN

            if passed then
                guarded = nil
                releaseLock()
            else
                if keepAway and guarded.side then walkTo(guarded.side) end
                -- sin "alejarse", el perfil dura solo mientras estés en la trayectoria
                if sideLock and (keepAway or worstThreat) then
                    lockSideways(guarded.velocity.Unit, hrp, humanoid)
                end
            end
        end

        if alive and now < dashUntil then
            local velocity = hrp.AssemblyLinearVelocity
            hrp.AssemblyLinearVelocity = Vector3.new(dashVelocity.X, velocity.Y, dashVelocity.Z)
        end

        if next(knives) == nil and now >= dashUntil then
            stepConn = disconnect(stepConn)
        end
    end

    local function track(object)
        if not addedConn then return end -- se apagó mientras esperaba

        local root = findKnifeRoot(object)
        if not root or knives[root] then return end

        local part = getTrackPart(root)
        if not part then return end

        local now = os.clock()
        local filter = {root}
        for _, player in ipairs(Players:GetPlayers()) do
            if player.Character then filter[#filter + 1] = player.Character end
        end
        local displays = workspace:FindFirstChild("WeaponDisplays")
        if displays then filter[#filter + 1] = displays end

        local _, hrp = getBody()

        knives[root] = {
            part = part,
            origin = part.Position,
            born = now,
            lastMove = now,
            history = {{position = part.Position, time = now}},
            filter = filter,
            -- mi propio lanzamiento: se dibuja pero no se esquiva
            mine = hrp ~= nil and (part.Position - hrp.Position).Magnitude < 10 and hasKnife(),
        }

        if not stepConn then
            stepConn = RunService.Heartbeat:Connect(onStep)
        end
    end

    local function onAdded(object)
        if object:IsA("BasePart") and looksLikeKnife(object) then
            task.defer(track, object)
        end
    end

    -- Enciende o apaga la detección según los toggles activos
    local function refresh()
        if showTrail or autoDodge or dodgeImpulse or keepAway or sideLock then
            folder = folder or createOverlayFolder("BetterODH_Jukes")
            addedConn = addedConn or workspace.DescendantAdded:Connect(onAdded)
        else
            addedConn = disconnect(addedConn)
            stepConn = disconnect(stepConn)
            clearTrails()
            table.clear(knives)
            table.clear(pool)
            guarded = nil
            folder = destroy(folder)
        end

        if not showTrail then clearTrails() end
        if not (autoDodge or keepAway) then stopDodge() end
        if not sideLock then releaseLock() end
        if not dodgeImpulse then dashUntil = 0 end
    end

    onCleanup(function()
        showTrail, autoDodge, dodgeImpulse, keepAway, sideLock = false, false, false, false, false
        refresh()
    end)

    ----------------------------------------------------------------
    -- Auto Truss: saltar mientras escalas te lanza hacia atrás
    ----------------------------------------------------------------
    local TRUSS_MEMORY = 0.2  -- el salto puede llegar justo al soltar el truss
    local TRUSS_PUSH = 0.25   -- se sostiene el empuje: el control en el aire lo frenaría
    local TRUSS_LIFT = 0.08   -- ventana en la que se aplica el impulso hacia arriba
    local TRUSS_REGRAB = 0.35 -- tiempo sin poder volver a agarrarte

    local trussEnabled = false
    local trussUp = false
    local trussBackForce = 45
    local trussUpForce = 30

    local climbConn, pushConn
    local lastClimbing = -math.huge
    local busyUntil = 0

    -- devuelve true si el salto lo gestiona el Auto Truss (el wallhop no actúa)
    local function trussLaunch()
        if not trussEnabled then return false end

        local now = os.clock()
        if now < busyUntil then return true end -- el lanzamiento sigue en curso

        local _, hrp, humanoid = getBody()
        if not hrp or not humanoid or humanoid.Health <= 0 then return false end

        -- recién soltado y en el aire cuenta; de pie arriba del truss, no
        if not Movement.isClimbing(humanoid, now)
            and (now - lastClimbing > TRUSS_MEMORY or humanoid.FloorMaterial ~= Enum.Material.Air) then
            return false
        end

        local look = horizontalUnit(hrp.CFrame.LookVector)
        if not look then return false end

        local back = -look * trussBackForce
        local lift = trussUp and Movement.defaultJumpVelocity(humanoid) + trussUpForce or nil
        local pushUntil = now + TRUSS_PUSH
        local liftUntil = now + TRUSS_LIFT

        busyUntil = now + TRUSS_REGRAB
        lastClimbing = -math.huge
        Movement.forgetClimb()
        Movement.blockClimbing(humanoid, TRUSS_REGRAB)
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

        pushConn = disconnect(pushConn)
        pushConn = RunService.Heartbeat:Connect(function()
            local clock = os.clock()
            if clock > pushUntil or not hrp.Parent then
                pushConn = disconnect(pushConn)
                return
            end

            local velocity = hrp.AssemblyLinearVelocity
            local height = velocity.Y
            if lift and clock <= liftUntil then height = math.max(height, lift) end
            hrp.AssemblyLinearVelocity = Vector3.new(back.X, height, back.Z)
        end)
        return true
    end

    -- recuerda cuándo fue la última vez que estabas escalando
    local function onClimbStep()
        local now = os.clock()
        if now < busyUntil then return end

        local _, _, humanoid = getBody()
        if humanoid and Movement.isClimbing(humanoid, now) then
            lastClimbing = now
        end
    end

    local function setTruss(on)
        trussEnabled = on
        climbConn = disconnect(climbConn)
        pushConn = disconnect(pushConn)
        lastClimbing = -math.huge
        busyUntil = 0
        if on then
            climbConn = RunService.Stepped:Connect(onClimbStep)
        end
    end

    Movement.tryTruss = trussLaunch
    onCleanup(function() setTruss(false) end)

    ----------------------------------------------------------------
    -- Controles
    ----------------------------------------------------------------
    jukes_section:AddToggle("Knife Throw Trajectory", function(on)
        showTrail = on
        refresh()
    end)

    jukes_section:AddSlider("Trail Lifetime (seconds)", 1, 10, trailLifetime, function(value)
        trailLifetime = value
    end)

    jukes_section:AddToggle("Auto Dodge (Move / Jump)", function(on)
        autoDodge = on
        refresh()
    end)

    jukes_section:AddDropdown("Dodge Style", {"Smart", "Side Only", "Jump Only", "Jump + Side"}, function(selected)
        dodgeStyle = selected
    end)

    jukes_section:AddToggle("Keep Away Until Knife Passes", function(on)
        keepAway = on
        refresh()
    end)

    jukes_section:AddToggle("Side Stance Lock", function(on)
        sideLock = on
        refresh()
    end)

    jukes_section:AddToggle("Dodge Impulse", function(on)
        dodgeImpulse = on
        refresh()
    end)

    jukes_section:AddSlider("Impulse Strength", 10, 80, impulseStrength, function(value)
        impulseStrength = value
    end)

    jukes_section:AddSlider("Air Drop Force (0 = off)", 0, 150, airDropForce, function(value)
        airDropForce = value
    end)

    jukes_section:AddSlider("Dodge Margin (studs)", 0, 5, hitMargin, function(value)
        hitMargin = value
    end)

    jukes_section:AddToggle("Auto Truss (Jump While Climbing)", setTruss)

    jukes_section:AddSlider("Truss Back Force", 10, 120, trussBackForce, function(value)
        trussBackForce = value
    end)

    jukes_section:AddToggle("Truss Up Boost", function(on)
        trussUp = on
    end)

    jukes_section:AddSlider("Truss Up Force", 10, 150, trussUpForce, function(value)
        trussUpForce = value
    end)
end
