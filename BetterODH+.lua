--> BetterODH+ | Overdrive H plugin
local shared = odh_shared_plugins

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local tab = shared.CreateTab("BetterODH+", "/1188studiooficial-hash/Astro-Better-ODH/refs/heads/main/Better%20ODH%20Icon")
local graphics_section = tab:AddSection("Custom Graphics", "VISUALS")
local perf_fps_section = tab:AddSection("Performance & FPS", "BOOST")
local misc_section = tab:AddSection("Misc", "UTILITIES")
local trickshot_section = tab:AddSection("Trickshot", "MOVEMENT & TOYS")
local custom_section = tab:AddSection("Custom", "MOBILE UI")
local sounds_section = tab:AddSection("Sounds Arms", "GUN & KNIFE")

local function destroy(obj)
    if obj then obj:Destroy() end
    return nil
end

--------------------------------------------------------------------
-- CUSTOM GRAPHICS (RTX, TIME OF DAY Y EFECTOS)
--------------------------------------------------------------------
-- Capas, de abajo hacia arriba: valores originales -> Sky Changer -> Time of
-- Day -> RTX -> Custom Graphics. refresh() lo recalcula todo, así que activar o desactivar una
-- capa nunca pisa a las demás, y al apagarla solo se restaura lo que tocó.
-- Permite que otros módulos (Gray Skybox) pidan recalcular los gráficos
local refreshGraphics

do
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    local DEFAULT_MODE = "Default (Original Game Time)"

    local function rgb(r, g, b)
        return Color3.fromRGB(r, g, b)
    end

    local function setProp(object, prop, value)
        if object[prop] == value then return end
        pcall(function() object[prop] = value end)
    end

    ----------------------------------------------------------------
    -- Valores originales
    ----------------------------------------------------------------
    local TIME_PROPS = {
        "ClockTime", "Brightness", "GeographicLatitude", "ExposureCompensation",
        "Ambient", "OutdoorAmbient", "ColorShift_Bottom", "ColorShift_Top",
    }
    local OTHER_PROPS = {
        "Technology", "GlobalShadows", "ShadowSoftness", "ShadowColor",
        "EnvironmentDiffuseScale", "EnvironmentSpecularScale",
    }

    local defaults = {}
    for _, prop in ipairs(TIME_PROPS) do defaults[prop] = Lighting[prop] end
    for _, prop in ipairs(OTHER_PROPS) do defaults[prop] = Lighting[prop] end

    local WATER_PROPS = {"WaterTransparency", "WaterReflectance", "WaterWaveSize", "WaterWaveSpeed"}
    local RTX_WATER = {WaterTransparency = 0.01, WaterReflectance = 1.0, WaterWaveSize = 0.25, WaterWaveSpeed = 16}
    local defaultWater = {}
    if Terrain then
        for _, prop in ipairs(WATER_PROPS) do defaultWater[prop] = Terrain[prop] end
    end

    ----------------------------------------------------------------
    -- Presets de Time of Day
    ----------------------------------------------------------------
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

    ----------------------------------------------------------------
    -- Estado
    ----------------------------------------------------------------
    local rtxEnabled = false
    local rtxApplied = false
    local timeEnabled = false
    local timeMode = DEFAULT_MODE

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

    local applied = {}        -- propiedades de Lighting que este módulo ha modificado
    local atmosphere, sky
    local currentSkyDef         -- definición de cielo que representa `sky` ahora mismo
    local hiddenSkies = {}      -- cielos originales del juego que se ocultan mientras haya uno nuestro
    local skyChoice             -- nombre del preset de Sky Changer aplicado (nil = Default)
    local selectedSky = "Default"
    local rtxInstances = {}
    local customCC, customBloom, customRays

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
            applied[prop] = true
            setProp(Lighting, prop, value)
        end

        for prop in pairs(applied) do
            if target[prop] == nil then
                applied[prop] = nil
                setProp(Lighting, prop, defaults[prop])
            end
        end
    end

    local function syncAtmosphere(preset)
        if not (preset and preset.Atmosphere) then
            atmosphere = destroy(atmosphere)
            return
        end

        atmosphere = ensure(atmosphere, "Atmosphere")
        for key, value in pairs(preset.Atmosphere) do
            setProp(atmosphere, key, value)
        end
    end

    local function hideGameSkies()
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("Sky") and child ~= sky then
                hiddenSkies[child] = true
                child.Parent = nil
            end
        end
    end

    local function restoreGameSkies()
        for skyObject in pairs(hiddenSkies) do
            hiddenSkies[skyObject] = nil
            pcall(function() skyObject.Parent = Lighting end)
        end
    end

    -- Cielo: el del preset de Time of Day (Night/Midnight) manda sobre el del Sky Changer
    local function syncSky(timePreset, skyPreset)
        if Lighting:FindFirstChild("CustomGraySky") then return end -- el Gray Skybox manda

        local wanted
        if timePreset and timePreset.Sky then
            wanted = NIGHT_SKY
        elseif skyPreset then
            wanted = skyPreset.sky
        end

        if wanted ~= currentSkyDef then
            sky = destroy(sky)
            currentSkyDef = wanted
        end

        if not wanted then
            restoreGameSkies()
            return
        end

        hideGameSkies()
        sky = ensure(sky, "Sky")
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
            for _, prop in ipairs(WATER_PROPS) do
                local value = defaultWater[prop]
                if rtxEnabled then value = RTX_WATER[prop] end
                setProp(Terrain, prop, value)
            end
        end

        pcall(function()
            settings().Rendering.QualityLevel = rtxEnabled and Enum.QualityLevel.Level21 or Enum.QualityLevel.Automatic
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

        writeLighting(target)
        syncAtmosphere(preset)
        syncSky(preset, skyPreset)
        syncRtxEffects()
        syncRtxWorld()
        syncCustomEffects()
    end

    local function sliderUpdater(field, scale)
        return function(value)
            custom[field] = scale and value / scale or value
            refresh()
        end
    end

    ----------------------------------------------------------------
    -- UI
    ----------------------------------------------------------------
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

    ----------------------------------------------------------------
    -- Sky Changer (UI)
    ----------------------------------------------------------------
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

    graphics_section:AddDropdown("Predefined Skyboxes", skyNames, function(selected)
        selectedSky = selected
    end)

    graphics_section:AddButton("Apply Selected Skybox", function()
        skyChoice = SKY_PRESETS[selectedSky] and selectedSky or nil
        refresh()
        pcall(shared.Notify, "Applied " .. selectedSky, 1)
    end)

    refreshGraphics = refresh
end

--------------------------------------------------------------------
-- CENTER THROW ITEMS
--------------------------------------------------------------------
-- Cambios respecto a la versión anterior:
--  * "Tool en mano" se guarda en caché con eventos. Antes se llamaba
--    FindFirstChildOfClass dentro del hook de __namecall, lo que pisa el
--    método de namecall y podía romper GetMouseLocation del juego.
--  * Guard anti-recursión (inHook) y setnamecallmethod antes de reenviar.
--  * Hooks extra para Camera:ViewportPointToRay / ScreenPointToRay, por si el
--    juego calcula el lanzamiento con la posición del input y no con Mouse.Hit.
local centerThrowEnabled = false
local toolHeld = false
local currentCharacter
local inHook = false

local mouse = LocalPlayer:GetMouse()

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude

local function trackCharacter(char)
    currentCharacter = char
    toolHeld = char:FindFirstChildOfClass("Tool") ~= nil

    char.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then toolHeld = true end
    end)
    char.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then
            toolHeld = char:FindFirstChildOfClass("Tool") ~= nil
        end
    end)
end

if LocalPlayer.Character then trackCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(trackCharacter)

local function centerRay(camera)
    local viewport = camera.ViewportSize
    return camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
end

local function centerHit(camera)
    local ray = centerRay(camera)

    raycastParams.FilterDescendantsInstances = {currentCharacter}
    local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)

    local position = result and result.Position or (ray.Origin + ray.Direction * 1000)
    return position, result and result.Instance
end

local MOUSE_KEYS = {Hit = true, Target = true, UnitRay = true}

local function handleMouseKey(key)
    local camera = workspace.CurrentCamera
    if not camera then return false end

    if key == "Hit" then
        local position = centerHit(camera)
        return true, CFrame.new(position)
    elseif key == "Target" then
        local _, instance = centerHit(camera)
        return true, instance
    end
    return true, centerRay(camera) -- UnitRay
end

local NAMECALL_METHODS = {GetMouseLocation = true, ViewportPointToRay = true, ScreenPointToRay = true}

local hooksAvailable = type(hookmetamethod) == "function"
    and type(newcclosure) == "function"
    and type(checkcaller) == "function"
    and type(getnamecallmethod) == "function"
local canRewriteRays = type(setnamecallmethod) == "function"

if hooksAvailable then
    local ok, err = pcall(function()
        local oldIndex
        oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
            if centerThrowEnabled and toolHeld and not inHook
                and self == mouse and MOUSE_KEYS[key] and not checkcaller() then
                inHook = true
                local success, handled, value = pcall(handleMouseKey, key)
                inHook = false

                if success and handled then
                    return value
                end
            end
            return oldIndex(self, key)
        end))

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()

            if centerThrowEnabled and toolHeld and not inHook
                and NAMECALL_METHODS[method] and not checkcaller() then
                local camera = workspace.CurrentCamera

                if camera then
                    if method == "GetMouseLocation" then
                        if self == UserInputService then
                            return camera.ViewportSize / 2
                        end
                    elseif canRewriteRays and self == camera then
                        local viewport = camera.ViewportSize
                        local y = viewport.Y / 2

                        if method == "ScreenPointToRay" then
                            y -= GuiService:GetGuiInset().Y
                        end

                        setnamecallmethod(method) -- GetGuiInset pisó el método
                        return oldNamecall(self, viewport.X / 2, y, select(3, ...))
                    end
                end
            end

            return oldNamecall(self, ...)
        end))
    end)

    if not ok then
        warn("[BetterODH+] Center throw hook error: " .. tostring(err))
    end
else
    warn("[BetterODH+] Center throw hooks unsupported")
end

misc_section:AddToggle("Center Throw Items", function(on)
    centerThrowEnabled = on
end)

--------------------------------------------------------------------
-- GHOST INDICATOR
--------------------------------------------------------------------
local GHOST_INTERVAL = 0.15
local ghostConnection
local ghostTimer = 0
local billboards = {}

local function removeBillboard(player)
    billboards[player] = destroy(billboards[player])
end

local function hasKnife(player, character)
    local backpack = player:FindFirstChild("Backpack")
    local tool = backpack and backpack:FindFirstChild("Knife")
    if tool and tool:IsA("Tool") then return true end

    tool = character:FindFirstChild("Knife")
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

    if torso.Transparency > 0.05 and hasKnife(player, character) then
        local billboard = billboards[player]
        if not billboard or not billboard.Parent then
            billboards[player] = createBillboard(rootPart)
        end
    else
        removeBillboard(player)
    end
end

local function stopGhostIndicator()
    if ghostConnection then
        ghostConnection:Disconnect()
        ghostConnection = nil
    end
    for player in pairs(billboards) do
        removeBillboard(player)
    end
end

Players.PlayerRemoving:Connect(removeBillboard)

misc_section:AddToggle("Ghost Indicator", function(on)
    if not on then
        stopGhostIndicator()
        return
    end
    if ghostConnection then return end

    ghostConnection = RunService.Heartbeat:Connect(function(dt)
        ghostTimer += dt
        if ghostTimer < GHOST_INTERVAL then return end
        ghostTimer = 0

        for _, player in ipairs(Players:GetPlayers()) do
            pcall(checkGhost, player)
        end
    end)
end)

--------------------------------------------------------------------
-- MORE INVENTORY SLOTS
--------------------------------------------------------------------
local moreSlotsEnabled = false
local currentMaxItems = 10
local patched = {} -- { {fn = , index = , original = }, ... }
local pendingToken = 0

local getGC = getgc or (getgenv and getgenv().getgc)
local readUpvalues = (debug and debug.getupvalues) or getupvalues
local writeUpvalue = (debug and debug.setupvalue) or setupvalue
local readInfo = (debug and debug.getinfo) or getinfo
local readConstants = (debug and debug.getconstants) or getconstants

local function isTargetFunction(fn)
    if type(fn) ~= "function" then return false end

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

local function patchInventory()
    if not moreSlotsEnabled then return end
    if not (getGC and readUpvalues and writeUpvalue) then return end

    -- Ya localizadas: solo actualizar el valor
    if #patched > 0 then
        for _, entry in ipairs(patched) do
            pcall(writeUpvalue, entry.fn, entry.index, currentMaxItems)
        end
        return
    end

    local ok, gcObjects = pcall(getGC)
    if not ok or type(gcObjects) ~= "table" then return end

    for _, fn in pairs(gcObjects) do
        if isTargetFunction(fn) then
            local readable, upvalues = pcall(readUpvalues, fn)
            if readable and type(upvalues) == "table" then
                for index, val in pairs(upvalues) do
                    if type(val) == "number" and (val == 10 or val == 3) then
                        if pcall(writeUpvalue, fn, index, currentMaxItems) then
                            patched[#patched + 1] = {fn = fn, index = index, original = val}
                        end
                    end
                end
            end
        end
    end
end

local function restoreInventory()
    if writeUpvalue then
        for _, entry in ipairs(patched) do
            pcall(writeUpvalue, entry.fn, entry.index, entry.original)
        end
    end
    table.clear(patched)
end

-- Evita escanear el GC en cada tick del slider
local function schedulePatch()
    pendingToken += 1
    local token = pendingToken
    task.delay(0.25, function()
        if token == pendingToken then patchInventory() end
    end)
end

misc_section:AddToggle("More Inventory Slot", function(on)
    moreSlotsEnabled = on
    if on then
        patchInventory()
    else
        restoreInventory()
    end
end)

misc_section:AddSlider("Inventory Slots", 1, 20, currentMaxItems, function(v)
    currentMaxItems = v
    if moreSlotsEnabled then schedulePatch() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if moreSlotsEnabled then
        table.clear(patched) -- funciones nuevas tras reaparecer
        patchInventory()
    end
end)

--------------------------------------------------------------------
-- FAKE HASTE (WITH KNIFE)
--------------------------------------------------------------------
local KNIFE_SPEED = 19
local hasteConnection
local hasteHumanoid
local lastSpeed = 16
local holdingKnife = false

local function setupHasteCharacter(char)
    holdingKnife = false
    hasteHumanoid = char:WaitForChild("Humanoid", 5)
    if hasteHumanoid then
        lastSpeed = hasteHumanoid.WalkSpeed
    end
end

if LocalPlayer.Character then
    task.spawn(setupHasteCharacter, LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(setupHasteCharacter)

local function onHasteStep()
    local humanoid = hasteHumanoid
    if not humanoid or humanoid.Health <= 0 then return end

    local char = LocalPlayer.Character
    if not char then return end

    local knife = char:FindFirstChild("Knife")
    if knife and knife:IsA("Tool") then
        if not holdingKnife then
            lastSpeed = humanoid.WalkSpeed
            holdingKnife = true
        end
        if humanoid.WalkSpeed ~= KNIFE_SPEED then
            humanoid.WalkSpeed = KNIFE_SPEED
        end
    elseif holdingKnife then
        humanoid.WalkSpeed = lastSpeed
        holdingKnife = false
    end
end

misc_section:AddToggle("Fake Haste (When Holding Knife)", function(on)
    if on then
        if not hasteConnection then
            hasteConnection = RunService.Heartbeat:Connect(onHasteStep)
        end
        return
    end

    if hasteConnection then
        hasteConnection:Disconnect()
        hasteConnection = nil
    end
    if holdingKnife and hasteHumanoid and hasteHumanoid.Health > 0 then
        hasteHumanoid.WalkSpeed = lastSpeed
    end
    holdingKnife = false
end)

--------------------------------------------------------------------
-- WALLHOP
--------------------------------------------------------------------
local wallhopEnabled = false
local backToNormalEnabled = false
local selectedLookDirection = "Back"
local wallhopBusy = false
local wallhopJumpPower = 0 -- 0 = fuerza de salto original del juego

local LOOK_ANGLES = {Back = math.pi, Right = math.pi / 2, Left = -math.pi / 2}

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude

-- skipWallCheck: el modo de esquina ya comprobó el muro por su cuenta
local function performWallhop(skipWallCheck)
    if wallhopBusy then return end

    local character = LocalPlayer.Character
    if not character then return end

    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead then return end

    wallParams.FilterDescendantsInstances = {character}
    if skipWallCheck ~= true
        and not workspace:Raycast(hrp.Position, hrp.CFrame.LookVector * 3, wallParams) then
        return
    end

    wallhopBusy = true
    pcall(function()
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

        if wallhopJumpPower > 0 then
            RunService.Heartbeat:Wait() -- deja que el humanoide aplique primero su propio salto
            if hrp.Parent then
                local velocity = hrp.AssemblyLinearVelocity
                hrp.AssemblyLinearVelocity = Vector3.new(velocity.X, wallhopJumpPower, velocity.Z)
            end
        end

        if backToNormalEnabled then
            local angle = LOOK_ANGLES[selectedLookDirection] or math.pi
            hrp.CFrame *= CFrame.Angles(0, -angle, 0)
            task.wait(0.15)
            if hrp.Parent then hrp.CFrame *= CFrame.Angles(0, angle, 0) end
        else
            hrp.CFrame *= CFrame.Angles(0, -1, 0)
            task.wait(0.1)
            if hrp.Parent then hrp.CFrame *= CFrame.Angles(0, 1, 0) end
        end

        task.wait(0.1)
    end)
    wallhopBusy = false
end

--------------------------------------------------------------------
-- WALLHOP AL GIRAR LA CÁMARA PEGADO A UN MURO
--------------------------------------------------------------------
-- Si estás EN EL AIRE, pegado a un muro, y giras la cámara, hace el wallhop.
-- Solo funciona con el shiftlock activo o en primera persona; en tercera
-- persona normal, o en el suelo, el giro no cuenta.
-- El muro solo cuenta si está al frente o a los lados del personaje (hasta
-- `wallAngle` grados). Como al girar la cámara el personaje también gira, el
-- ángulo se mide respecto a hacia dónde miraba ANTES de empezar el giro (y
-- también respecto a hacia dónde mira ahora), así el muro no "desaparece".
local wallDistance = 3            -- studs: a qué distancia cuenta como "pegado"
local turnAngle = 15              -- grados de giro de cámara dentro de TURN_WINDOW

local WALL_RAYS = 12              -- rayos horizontales alrededor del personaje
local TURN_COOLDOWN = 0.6         -- segundos entre disparos
local WALL_SCAN_INTERVAL = 0.05   -- segundos entre comprobaciones de muro
local TURN_WINDOW = 0.25          -- segundos en los que cuenta el giro acumulado

local wallAngle = 110             -- grados máximos entre el frente del personaje y el muro
local turnConnection
local lastCameraYaw
local facingRef                   -- hacia dónde miraba el personaje antes del giro
local turnAccum = 0               -- giro acumulado en radianes
local lastTurnTrigger = 0
local lastWallScan = 0

local function horizontalUnit(vector)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    if flat.Magnitude < 1e-4 then return nil end
    return flat.Unit
end

local function angleDelta(a, b)
    return (a - b + math.pi) % (2 * math.pi) - math.pi
end

-- true si hay un muro vertical a `wallDistance` studs o menos, dentro de
-- `wallAngle` grados de `referenceForward` (hacia dónde miraba antes del giro)
-- o de `currentForward` (hacia dónde mira ahora)
local function isWallInSector(hrp, character, referenceForward, currentForward)
    wallParams.FilterDescendantsInstances = {character}
    local origin = hrp.Position

    -- medio paso entre rayos de margen para que no se cuele un hueco entre ellos
    local limit = math.min(wallAngle + 180 / WALL_RAYS, 180)
    local cosLimit = math.cos(math.rad(limit))

    for i = 0, WALL_RAYS - 1 do
        local angle = i * 2 * math.pi / WALL_RAYS
        local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))

        local inSector = direction:Dot(referenceForward) >= cosLimit
            or direction:Dot(currentForward) >= cosLimit

        if inSector then
            local result = workspace:Raycast(origin, direction * wallDistance, wallParams)
            if result and math.abs(result.Normal.Y) < 0.3 then
                return true
            end
        end
    end
    return false
end

-- Detección de primera persona y shiftlock (adaptada de Shiftlock Texture)
local ignoreCameraMode = false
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
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not camera or not root or not humanoid or humanoid.Health <= 0 then return end

    local look = horizontalUnit(camera.CFrame.LookVector)
    local facing = horizontalUnit(root.CFrame.LookVector)
    if not look or not facing then return end

    local yaw = math.atan2(-look.X, -look.Z)
    local previous = lastCameraYaw
    lastCameraYaw = yaw
    if not previous then
        facingRef = facing
        return
    end

    -- solo con shiftlock activo o en primera persona
    if not (isCameraModeAllowed() or ignoreCameraMode) then
        turnAccum = 0
        facingRef = facing
        return
    end

    -- solo en el aire: en el suelo el giro no se acumula
    if humanoid.FloorMaterial ~= Enum.Material.Air then
        turnAccum = 0
        facingRef = facing
        return
    end

    -- giro acumulado que se desvanece con el tiempo
    turnAccum = turnAccum * math.exp(-dt / TURN_WINDOW) + angleDelta(yaw, previous)
    local turned = math.abs(math.deg(turnAccum))

    -- hacia dónde miraba el personaje ANTES del giro: se congela en cuanto la
    -- cámara empieza a girar (el personaje la sigue con retraso)
    if turned < turnAngle * 0.25 then
        facingRef = facing
    end
    if turned < turnAngle then return end

    local now = os.clock()
    if wallhopBusy or now - lastTurnTrigger < TURN_COOLDOWN then return end
    if now - lastWallScan < WALL_SCAN_INTERVAL then return end
    lastWallScan = now

    if not isWallInSector(root, character, facingRef or facing, facing) then return end

    lastTurnTrigger = now
    turnAccum = 0
    task.spawn(performWallhop, true)
end

LocalPlayer.CharacterAdded:Connect(function()
    lastCameraYaw = nil
    turnAccum = 0
    facingRef = nil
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
    if on then
        if turnConnection then return end
        lastCameraYaw = nil
        turnAccum = 0
        facingRef = nil
        turnConnection = RunService.Stepped:Connect(onTurnStep)
    elseif turnConnection then
        turnConnection:Disconnect()
        turnConnection = nil
    end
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

trickshot_section:AddToggle("Ignore Shiftlock / First Person Check", function(on)
    ignoreCameraMode = on
end)

UserInputService.JumpRequest:Connect(function()
    if wallhopEnabled then
        task.spawn(performWallhop)
    end
end)

--------------------------------------------------------------------
-- TOYS
--------------------------------------------------------------------
-- Si no se detecta solo, asigna aquí el RemoteFunction de los juguetes, ej.:
-- local TOY_REMOTE = ReplicatedStorage.Remotes.ToyRemote
local TOY_REMOTE = nil

local autoSpawnToysEnabled = false
local selectedToy1 = "None"
local selectedToy2 = "None"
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
        pcall(shared.Notify, "Toys: no se encontró el RemoteFunction", 3)
        return
    end
    pcall(function() remote:InvokeServer(name) end)
end

local function spawnSelectedToys()
    if not autoSpawnToysEnabled then return end

    task.spawn(function()
        local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        char:WaitForChild("Humanoid", 5)
        getToysFolder()
        task.wait(0.5)

        invokeToy(selectedToy1)
        if selectedToy1 ~= "None" then task.wait(0.3) end
        invokeToy(selectedToy2)
    end)
end

LocalPlayer.CharacterAdded:Connect(spawnSelectedToys)

trickshot_section:AddToggle("Auto Spawn Toys On Respawn", function(on)
    autoSpawnToysEnabled = on
    if on then spawnSelectedToys() end
end)

local toyDropdown1 = trickshot_section:AddDropdown("Select Toy Slot 1", {"None"}, function(selected)
    selectedToy1 = selected
end)

local toyDropdown2 = trickshot_section:AddDropdown("Select Toy Slot 2", {"None"}, function(selected)
    selectedToy2 = selected
end)

-- La lista se llena en segundo plano para no bloquear la carga del plugin
task.spawn(function()
    local folder = getToysFolder()
    local list = {"None"}

    if folder then
        for _, toy in ipairs(folder:GetChildren()) do
            list[#list + 1] = toy.Name
        end
    end

    for _, dropdown in ipairs({toyDropdown1, toyDropdown2}) do
        if type(dropdown) == "table" and dropdown.ChangeItems then
            pcall(dropdown.ChangeItems, dropdown, list)
        end
    end
end)

--------------------------------------------------------------------
-- JUMP BUTTON SIZE CHANGER (Mobile & Tablet)
--------------------------------------------------------------------
local jb = {
    enabled = false,
    size = 100,
    button = nil,
    originalSize = nil,
    originalPosition = nil,
    connection = nil,
    timer = 0,
    searchCooldown = 0,
}

local function findJumpButton()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
    if not touchGui then return nil end

    local frame = touchGui:FindFirstChild("TouchControlFrame")
    if frame then
        local button = frame:FindFirstChild("JumpButton", true)
        if button and (button:IsA("ImageButton") or button:IsA("TextButton")) then
            return button
        end
    end

    for _, descendant in ipairs(touchGui:GetDescendants()) do
        if descendant.Name == "JumpButton" and (descendant:IsA("ImageButton") or descendant:IsA("TextButton")) then
            return descendant
        end
    end
    return nil
end

local function applyJumpButtonSize()
    local button = jb.button
    if not button or not button.Parent then
        if jb.searchCooldown > 0 then return end
        jb.searchCooldown = 1

        button = findJumpButton()
        jb.button = button
        if not button then return end

        jb.originalSize = button.Size
        jb.originalPosition = button.Position
    end

    local camera = workspace.CurrentCamera
    if not camera then return end

    local screen = camera.ViewportSize
    local maxSize = math.max(50, math.min(screen.X, screen.Y) * 0.25)
    local clamped = math.clamp(jb.size, 50, maxSize)

    if button.AbsoluteSize.X ~= clamped then
        button.Size = UDim2.new(0, clamped, 0, clamped)
        button.Position = UDim2.new(1, -clamped - 20, 1, -clamped - 20)
    end
end

local function restoreJumpButton()
    local button = jb.button
    if button and button.Parent and jb.originalSize then
        button.Size = jb.originalSize
        button.Position = jb.originalPosition
    end
    jb.button = nil
end

local function stopJumpButtonLoop()
    if jb.connection then
        jb.connection:Disconnect()
        jb.connection = nil
    end
end

custom_section:AddToggle("Jump Button Size Changer (Mobile & Tablet)", function(on)
    jb.enabled = on

    if not on then
        stopJumpButtonLoop()
        restoreJumpButton()
        return
    end

    if not UserInputService.TouchEnabled or jb.connection then return end

    jb.connection = RunService.Heartbeat:Connect(function(dt)
        jb.searchCooldown = math.max(0, jb.searchCooldown - dt)
        jb.timer += dt
        if jb.timer < 0.1 then return end
        jb.timer = 0

        applyJumpButtonSize()
    end)
end)

custom_section:AddSlider("Jump Button Size", 50, 125, jb.size, function(value)
    jb.size = value
    if jb.enabled and jb.connection then
        applyJumpButtonSize()
    end
end)

--------------------------------------------------------------------
-- PERFORMANCE & FPS
--------------------------------------------------------------------
local function newWeakTable()
    return setmetatable({}, {__mode = "k"})
end

local originalMaterials = newWeakTable()
local originalParticleStates = newWeakTable()
local originalTextures = newWeakTable()
local originalTransparency = newWeakTable()
local defaultShadows = Lighting.GlobalShadows

-- FPS cap
local fpsCapEnabled = false
local currentFpsCap = 60
local setCap = setfpscap or (getgenv and getgenv().setfpscap)

local function applyFpsCap()
    if type(setCap) ~= "function" then return end
    pcall(setCap, fpsCapEnabled and currentFpsCap or 9999) -- 9999 = sin límite
end

-- true si el objeto pertenece al personaje de cualquier jugador
local function isPlayerObject(obj)
    local model = obj:FindFirstAncestorOfClass("Model")
    while model do
        if Players:GetPlayerFromCharacter(model) then return true end
        model = model:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function restoreProperty(store, property)
    for obj, value in pairs(store) do
        if obj.Parent then
            pcall(function() obj[property] = value end)
        end
    end
    table.clear(store)
end

-- Crea el callback de un toggle que aplica `apply(obj)` a todo el workspace
-- (escaneo por tandas para no congelar el juego) y a lo que se vaya añadiendo.
local function makeWorldToggle(apply, restore)
    local connection
    local token = 0

    return function(on)
        token += 1

        if on then
            local myToken = token
            task.spawn(function()
                local count = 0
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if token ~= myToken then return end
                    apply(obj)
                    count += 1
                    if count % 1500 == 0 then task.wait() end
                end
            end)

            if not connection then
                connection = workspace.DescendantAdded:Connect(function(obj)
                    task.defer(apply, obj) -- diferido: así el personaje ya está asociado a su jugador
                end)
            end
        else
            if connection then
                connection:Disconnect()
                connection = nil
            end
            restore()
        end
    end
end

local setSmoothPlastic = makeWorldToggle(function(obj)
    if obj:IsA("BasePart") and obj.Material ~= Enum.Material.SmoothPlastic and not isPlayerObject(obj) then
        if originalMaterials[obj] == nil then originalMaterials[obj] = obj.Material end
        obj.Material = Enum.Material.SmoothPlastic
    end
end, function()
    restoreProperty(originalMaterials, "Material")
end)

local setParticles = makeWorldToggle(function(obj)
    if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
        if originalParticleStates[obj] == nil then originalParticleStates[obj] = obj.Enabled end
        obj.Enabled = false
    end
end, function()
    restoreProperty(originalParticleStates, "Enabled")
end)

local setTextures = makeWorldToggle(function(obj)
    if obj:IsA("Decal") or obj:IsA("Texture") then
        if originalTextures[obj] == nil then originalTextures[obj] = obj.Texture end
        obj.Texture = ""
    end
end, function()
    restoreProperty(originalTextures, "Texture")
end)

local function hidePart(part)
    if originalTransparency[part] == nil then originalTransparency[part] = part.Transparency end
    part.Transparency = 1
end

local setMeshes = makeWorldToggle(function(obj)
    if obj:IsA("MeshPart") then
        if not isPlayerObject(obj) then hidePart(obj) end
    elseif obj:IsA("SpecialMesh") or obj:IsA("BlockMesh") or obj:IsA("CylinderMesh") then
        local parent = obj.Parent
        if parent and parent:IsA("BasePart") and not isPlayerObject(parent) then
            hidePart(parent)
        end
    end
end, function()
    restoreProperty(originalTransparency, "Transparency")
end)

local function setShadows(on)
    Lighting.GlobalShadows = on and false or defaultShadows
end

-- Accessories (de todos los jugadores)
local accessoriesEnabled = false
local accessoryOwners = {} -- referencia fuerte: los accesorios quitados no deben recolectarse
local accessoryPlayerConns = {}
local accessoryAddedConn, accessoryRemovingConn

local function stripAccessory(accessory, player)
    if accessoriesEnabled and accessory.Parent then
        accessoryOwners[accessory] = player
        accessory.Parent = nil
    end
end

local function unwatchAccessories(player)
    local conns = accessoryPlayerConns[player]
    if not conns then return end
    for _, conn in pairs(conns) do conn:Disconnect() end
    accessoryPlayerConns[player] = nil
end

local function watchAccessories(player)
    if accessoryPlayerConns[player] then return end
    local conns = {}
    accessoryPlayerConns[player] = conns

    local function watchCharacter(char)
        if conns.char then conns.char:Disconnect() end

        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Accessory") then stripAccessory(child, player) end
        end
        conns.char = char.ChildAdded:Connect(function(child)
            if child:IsA("Accessory") then task.defer(stripAccessory, child, player) end
        end)
    end

    conns.added = player.CharacterAdded:Connect(watchCharacter)
    if player.Character then watchCharacter(player.Character) end
end

local function setAccessories(on)
    accessoriesEnabled = on

    if on then
        for _, player in ipairs(Players:GetPlayers()) do
            watchAccessories(player)
        end
        accessoryAddedConn = accessoryAddedConn or Players.PlayerAdded:Connect(watchAccessories)
        accessoryRemovingConn = accessoryRemovingConn or Players.PlayerRemoving:Connect(unwatchAccessories)
        return
    end

    if accessoryAddedConn then accessoryAddedConn:Disconnect() accessoryAddedConn = nil end
    if accessoryRemovingConn then accessoryRemovingConn:Disconnect() accessoryRemovingConn = nil end
    for player in pairs(accessoryPlayerConns) do
        unwatchAccessories(player)
    end

    for accessory, owner in pairs(accessoryOwners) do
        if owner.Character and not accessory.Parent then
            pcall(function() accessory.Parent = owner.Character end)
        end
    end
    table.clear(accessoryOwners)
end

-- Gray skybox
local originalSkies = {}
local GRAY_SKY_ID = "rbxassetid://99742693890881"

local function setGraySky(on)
    if on then
        if Lighting:FindFirstChild("CustomGraySky") then return end

        for _, obj in ipairs(Lighting:GetChildren()) do
            if obj:IsA("Sky") then
                originalSkies[obj] = obj.Parent
                obj.Parent = nil
            end
        end

        local sky = Instance.new("Sky")
        sky.Name = "CustomGraySky"
        sky.SkyboxBk = GRAY_SKY_ID
        sky.SkyboxDn = GRAY_SKY_ID
        sky.SkyboxFt = GRAY_SKY_ID
        sky.SkyboxLf = GRAY_SKY_ID
        sky.SkyboxRt = GRAY_SKY_ID
        sky.SkyboxUp = GRAY_SKY_ID
        sky.Parent = Lighting
    else
        destroy(Lighting:FindFirstChild("CustomGraySky"))
        for sky, parent in pairs(originalSkies) do
            pcall(function() sky.Parent = parent end)
        end
        table.clear(originalSkies)
    end

    if refreshGraphics then refreshGraphics() end
end

perf_fps_section:AddToggle("Set FPS Cap", function(on)
    fpsCapEnabled = on
    if on and type(setCap) ~= "function" then
        pcall(shared.Notify, "setfpscap no está soportado en tu executor", 3)
    end
    applyFpsCap()
end)

perf_fps_section:AddSlider("FPS Cap", 15, 500, currentFpsCap, function(value)
    currentFpsCap = value
    if fpsCapEnabled then applyFpsCap() end
end)

perf_fps_section:AddToggle("No Textures (SmoothPlastic)", setSmoothPlastic)
perf_fps_section:AddToggle("Disable Shadows", setShadows)
perf_fps_section:AddToggle("Disable Particles/Trails", setParticles)
perf_fps_section:AddToggle("Hide Meshes (world only)", setMeshes)
perf_fps_section:AddToggle("Remove Textures/Decals", setTextures)
perf_fps_section:AddToggle("Remove Accessories", setAccessories)
perf_fps_section:AddToggle("Gray Skybox", setGraySky)

perf_fps_section:AddButton("Remove Weapon Displays", function()
    destroy(workspace:FindFirstChild("WeaponDisplays"))
end)

--------------------------------------------------------------------
-- SOUNDS ARMS: GUN SOUND CHANGER Y KNIFE SOUND CHANGER
--------------------------------------------------------------------
-- Ambos comparten la misma lógica (selector, ID personalizado, volumen, "Play
-- For all" y prueba). Al apagarlos se restaura el volumen del sonido original.
do
    local env = (type(getgenv) == "function" and getgenv()) or _G

    local function getPlaySongRemote()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local inventory = remotes and remotes:FindFirstChild("Inventory")
        return inventory and inventory:FindFirstChild("PlaySong")
    end

    local function playTestSound(soundId, volume)
        if not soundId or soundId == "" then return end

        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = volume
        sound.Parent = workspace
        sound:Play()

        sound.Ended:Connect(function() sound:Destroy() end)
        task.delay(5, function()
            if sound.Parent then sound:Destroy() end
        end)
    end

    -- Reproduce el sonido personalizado donde sonó el original. Con "Play For
    -- all" lo manda por el remote PlaySong del juego y silencia el local para
    -- no oírlo doble.
    local function playReplacement(originalSound, soundId, volume, playForAll)
        local pureId = string.match(soundId, "%d+")
        if not pureId then return end

        local remote = playForAll and getPlaySongRemote() or nil
        if remote then
            pcall(function()
                remote:FireServer("https://www.roblox.com/asset/?id=" .. pureId)
            end)
        end

        local custom = Instance.new("Sound")
        custom.SoundId = soundId
        custom.Volume = remote and 0 or volume
        custom.Parent = originalSound.Parent
        custom:Play()

        local finished = false
        local function cleanup()
            if finished then return end
            finished = true

            if remote then
                pcall(function()
                    remote:FireServer("https://www.roblox.com/asset/?id=0")
                end)
            end
            pcall(function() custom:Destroy() end)
        end

        custom.Ended:Connect(cleanup)

        -- respaldo por si el sonido no llega a terminar
        task.spawn(function()
            local startedAt = os.clock()
            while custom.TimeLength == 0 and os.clock() - startedAt < 2 do
                task.wait(0.05)
            end

            local length = custom.TimeLength
            if length <= 0 then length = 0.5 end

            task.wait(length + 0.1)
            cleanup()
        end)
    end

    -- Un solo vigilante de sonidos en Backpack y Character para los dos cambiadores
    local soundListeners = {}

    local function watchPlayerSounds()
        local hooked = setmetatable({}, {__mode = "k"})
        local seen = setmetatable({}, {__mode = "k"})

        local function visit(object)
            if object:IsA("Sound") and not seen[object] then
                seen[object] = true
                for _, listener in ipairs(soundListeners) do
                    listener(object)
                end
            end
        end

        local function hook(container)
            if not container or hooked[container] then return end
            hooked[container] = true

            container.DescendantAdded:Connect(visit)
            for _, object in ipairs(container:GetDescendants()) do
                visit(object)
            end
        end

        hook(LocalPlayer:FindFirstChildOfClass("Backpack"))
        hook(LocalPlayer.Character)

        LocalPlayer.ChildAdded:Connect(function(child)
            if child:IsA("Backpack") then hook(child) end
        end)
        LocalPlayer.CharacterAdded:Connect(hook)
    end

    local function createSoundChanger(config)
        local keyPrefix = config.keyPrefix
        local section = config.section

        local state = {
            enabled = false,
            playForAll = false,
            volume = tonumber(env[keyPrefix .. "Volume"]) or 1,
            selectedName = env[keyPrefix .. "SavedName"] or "Default",
            selectedId = env[keyPrefix .. "SavedId"] or ("rbxassetid://" .. config.sounds[1][2]),
            customId = env[keyPrefix .. "CustomId"] or "",
        }

        local mutedVolumes = setmetatable({}, {__mode = "k"})

        local function muteOriginal(sound)
            if mutedVolumes[sound] == nil then mutedVolumes[sound] = sound.Volume end
            pcall(function() sound.Volume = 0 end)
        end

        local function restoreOriginals()
            for sound, volume in pairs(mutedVolumes) do
                mutedVolumes[sound] = nil
                pcall(function() sound.Volume = volume end)
            end
        end

        local function onTriggered(originalSound)
            if not state.enabled or state.selectedId == "" then return end
            if originalSound.SoundId == "" then return end
            if config.isValid and not config.isValid(originalSound) then return end

            muteOriginal(originalSound)
            playReplacement(originalSound, state.selectedId, state.volume, state.playForAll)
        end

        soundListeners[#soundListeners + 1] = function(sound)
            if config.triggerNames[sound.Name:lower()] then
                local connection = sound.Played:Connect(function()
                    onTriggered(sound)
                end)
                sound.Destroying:Connect(function() connection:Disconnect() end)
            end

            if config.onSound then config.onSound(sound) end
        end

        ----------------------------------------------------------------
        -- UI
        ----------------------------------------------------------------
        local label = config.label
        section:AddLabel(config.title)

        section:AddToggle(label .. ": Custom Sound [ Client Sided ]", function(on)
            state.enabled = on
            if not on then restoreOriginals() end
        end)

        section:AddToggle(label .. ": Play For all [ FE ]", function(on)
            state.playForAll = on
        end)

        if config.extraControls then config.extraControls(section) end

        section:AddTextBox(label .. ": Custom SoundId", function(text)
            local id = string.match(tostring(text or ""), "%d+")
            if not id then return end

            state.customId = "rbxassetid://" .. id
            env[keyPrefix .. "CustomId"] = state.customId

            if state.selectedName == "Custom" then
                state.selectedId = state.customId
                env[keyPrefix .. "SavedId"] = state.selectedId
            end
        end)

        local names = {}
        for _, entry in ipairs(config.sounds) do
            names[#names + 1] = entry[1]
        end

        local dropdown = section:AddDropdown(label .. ": Select Sound", names, function(selected)
            state.selectedName = selected

            if selected == "Custom" then
                state.selectedId = state.customId
            else
                for _, entry in ipairs(config.sounds) do
                    if entry[1] == selected then
                        state.selectedId = "rbxassetid://" .. entry[2]
                        break
                    end
                end
            end

            env[keyPrefix .. "SavedName"] = selected
            env[keyPrefix .. "SavedId"] = state.selectedId
        end)

        -- restaura la selección guardada de una ejecución anterior
        if state.selectedName ~= "Default" and type(dropdown) == "table" and dropdown.Select then
            pcall(dropdown.Select, dropdown, state.selectedName)
        end

        section:AddSlider(label .. ": Volume", 0, 10, math.floor(state.volume * 10 + 0.5), function(value)
            state.volume = value / 10
            env[keyPrefix .. "Volume"] = state.volume
        end)

        section:AddButton(label .. ": Test Sound Effect", function()
            playTestSound(state.selectedId, state.volume)
        end)
    end

    ----------------------------------------------------------------
    -- GUN SOUND CHANGER
    ----------------------------------------------------------------
    local function getEquippedTool()
        local character = LocalPlayer.Character
        return character and character:FindFirstChildOfClass("Tool")
    end

    -- El sonido de disparo debe estar dentro de la herramienta equipada
    local function isValidShootSound(sound)
        local tool = getEquippedTool()
        return tool ~= nil and sound:IsDescendantOf(tool)
    end

    -- Sonido de recarga: se silencia mientras "Mute Reload" esté activo y se
    -- restaura al apagarlo (aunque el sonido ya existiera antes de activarlo)
    local RELOAD_SOUND_ID = "4753414199"
    local muteReloadEnabled = false
    local reloadSounds = setmetatable({}, {__mode = "k"}) -- sonido -> volumen original
    local reloadLocks = {}

    local function lockReload(sound)
        if reloadLocks[sound] then return end

        pcall(function() sound.Volume = 0 end)
        reloadLocks[sound] = sound:GetPropertyChangedSignal("Volume"):Connect(function()
            if muteReloadEnabled and sound.Volume ~= 0 then
                sound.Volume = 0
            end
        end)
    end

    local function unlockReload(sound)
        local lock = reloadLocks[sound]
        if lock then
            lock:Disconnect()
            reloadLocks[sound] = nil
        end

        local volume = reloadSounds[sound]
        if volume ~= nil then
            pcall(function() sound.Volume = volume end)
        end
    end

    local function checkReloadSound(sound)
        if reloadSounds[sound] ~= nil then return end
        if not string.find(sound.SoundId, RELOAD_SOUND_ID, 1, true) then return end

        reloadSounds[sound] = sound.Volume
        sound.Destroying:Connect(function()
            unlockReload(sound)
            reloadSounds[sound] = nil
        end)

        if muteReloadEnabled then lockReload(sound) end
    end

    createSoundChanger({
        section = sounds_section,
        label = "Gun",
        title = "GUN SOUND CHANGER",
        keyPrefix = "GunSound_",
        sounds = {
            {"Default", "10209803"},
            {"Meow", "7148585764"},
            {"Laser", "8561500387"},
            {"Pew", "2216910282"},
            {"BoomHeadshot", "7551341361"},
            {"Bruh", "6349641063"},
            {"Fart", "8551016315"},
            {"تفل على لويز (3RQ)", "78710014998615"},
            {"خودلك دي", "76578568305727"},
            {"Zrigha", "97655350152777"},
            {"miskeen (B6O6S)", "71767902510649"},
            {"Custom", "0"},
        },
        triggerNames = {shoot = true, fire = true, gunshot = true},
        isValid = isValidShootSound,
        onSound = function(sound)
            checkReloadSound(sound)
            sound:GetPropertyChangedSignal("SoundId"):Connect(function()
                checkReloadSound(sound)
            end)
        end,
        extraControls = function(section)
            section:AddToggle("Gun: Mute Reload Sound", function(on)
                muteReloadEnabled = on
                for sound in pairs(reloadSounds) do
                    if on then lockReload(sound) else unlockReload(sound) end
                end
            end)
        end,
    })

    ----------------------------------------------------------------
    -- KNIFE SOUND CHANGER
    ----------------------------------------------------------------
    createSoundChanger({
        section = sounds_section,
        label = "Knife",
        title = "KNIFE SOUND CHANGER",
        keyPrefix = "KnifeSound_",
        sounds = {
            {"Default", "142247768"},
            {"Tom scream", "133946057163378"},
            {"Cat laugh", "136958794247658"},
            {"miskeen (B6O6S)", "71767902510649"},
            {"يلعن ابو لعبك (3RQ)", "89850487492275"},
            {"FAH", "137533276939300"},
            {"Arabic kid", "84433159756169"},
            {"Custom", "0"},
        },
        triggerNames = {kill = true},
    })

    -- se inicia al final: así los dos cambiadores ya registraron su escucha
    watchPlayerSounds()
end

warn("[BetterODH+] Loaded")
