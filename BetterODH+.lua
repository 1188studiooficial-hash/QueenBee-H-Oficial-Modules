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

local function defaultJumpVelocity(humanoid)
    if humanoid.UseJumpPower then
        return humanoid.JumpPower
    end
    return math.sqrt(2 * workspace.Gravity * humanoid.JumpHeight)
end

-- skipWallCheck: el giro de cámara ya comprobó el muro por su cuenta
-- climbBoost: viene de escalar, así que se asegura el impulso hacia arriba
local function performWallhop(skipWallCheck, climbBoost)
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
        local climbState = Enum.HumanoidStateType.Climbing
        if climbBoost and humanoid:GetStateEnabled(climbState) then
            -- sin esto el humanoide puede volver a agarrarse y anular el impulso
            humanoid:SetStateEnabled(climbState, false)
            task.delay(0.25, function()
                if humanoid.Parent then humanoid:SetStateEnabled(climbState, true) end
            end)
        end

        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

        local power = wallhopJumpPower
        if climbBoost and power <= 0 then
            power = defaultJumpVelocity(humanoid)
        end

        if power > 0 then
            RunService.Heartbeat:Wait() -- deja que el humanoide aplique primero su propio salto
            if hrp.Parent then
                local velocity = hrp.AssemblyLinearVelocity
                hrp.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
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
-- WALLHOP AL GIRAR LA CÁMARA (MURO O ESCALADA)
--------------------------------------------------------------------
-- Con shiftlock o en primera persona, un giro de cámara dispara el wallhop si:
--   a) estás EN EL AIRE y hay un muro al frente o al lado, o
--   b) estás escalando o escalaste hace `climbMemory` segundos.
-- El muro se juzga respecto a hacia dónde mirabas ANTES de empezar el giro y
-- según la cara de su superficie: un muro a tu espalda no cuenta, aunque al
-- girar la cámara el personaje acabe mirándolo.
local wallDistance = 3            -- studs: a qué distancia cuenta como "pegado"
local turnAngle = 15              -- grados de giro de cámara dentro de TURN_WINDOW
local wallAngle = 110             -- grados máximos entre tu frente y el muro
local climbMemory = 2             -- segundos que se recuerda haber escalado
local onlyAfterClimb = false

local WALL_RAYS = 12              -- rayos horizontales alrededor del personaje
local TURN_COOLDOWN = 0.6         -- segundos entre disparos
local WALL_SCAN_INTERVAL = 0.05   -- segundos entre comprobaciones de muro
local TURN_WINDOW = 0.25          -- segundos en los que cuenta el giro acumulado
local STILL_SPEED = math.rad(60)  -- por debajo (rad/s) la cámara se considera quieta
local STILL_TIME = 0.15           -- segundos quieta para dar el giro por terminado
local CHECK_INTERVAL = 0.1        -- cada cuánto se revisan modo de cámara y animación

local turnConnection
local lastCameraYaw
local refForward                  -- hacia dónde mirabas antes de empezar el giro
local turnAccum = 0               -- giro acumulado en radianes
local stillTime = 0
local turnRejected = false        -- este giro empezó con el muro a la espalda
local lastTurnTrigger = 0
local lastWallScan = 0
local lastClimbTime = -math.huge
local lastAnimCheck = 0
local lastModeCheck = 0
local modeAllowed = false

local function horizontalUnit(vector)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    if flat.Magnitude < 1e-4 then return nil end
    return flat.Unit
end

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

local function isClimbing(humanoid, now)
    if humanoid:GetState() == Enum.HumanoidStateType.Climbing then return true end

    -- respaldo: juegos que escalan sin usar ese estado pero sí la animación
    if now - lastAnimCheck < CHECK_INTERVAL then return false end
    lastAnimCheck = now

    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then return false end

    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        if string.find(string.lower(track.Name), "climb", 1, true) then
            return true
        end
    end
    return false
end

local function resetTurn()
    turnAccum = 0
    stillTime = 0
    turnRejected = false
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
    if not look then return end

    local now = os.clock()
    local climbingNow = isClimbing(humanoid, now)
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

    local climbed = climbingNow or now - lastClimbTime <= climbMemory
    if not climbed then
        if onlyAfterClimb then return end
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

LocalPlayer.CharacterAdded:Connect(function()
    lastCameraYaw = nil
    refForward = nil
    lastClimbTime = -math.huge
    resetTurn()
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
        refForward = nil
        lastClimbTime = -math.huge
        resetTurn()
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

trickshot_section:AddSlider("Climb Memory (seconds)", 1, 5, climbMemory, function(value)
    climbMemory = value
end)

trickshot_section:AddToggle("Camera Turn: Only After Climbing", function(on)
    onlyAfterClimb = on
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

-- Un solo vigilante de objetos nuevos para todos los toggles del mundo, que
-- trabaja por tandas con un tope de tiempo por frame para no causar tirones
local makeWorldToggle

do
    local FRAME_BUDGET = 0.003 -- segundos de trabajo por frame

    local appliers = {} -- apply -> true mientras su toggle esté activo
    local queue = {}
    local draining = false
    local connection

    local function isRelevant(obj)
        return obj:IsA("BasePart")
            or obj:IsA("Decal")
            or obj:IsA("ParticleEmitter")
            or obj:IsA("Trail")
            or obj:IsA("DataModelMesh")
    end

    local function drain()
        local started = os.clock()
        local index = 1

        while index <= #queue do
            local obj = queue[index]
            index += 1

            if obj.Parent then
                for apply in pairs(appliers) do
                    pcall(apply, obj)
                end
            end

            if os.clock() - started > FRAME_BUDGET then
                task.wait()
                started = os.clock()
            end
        end

        table.clear(queue)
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

    -- Crea el callback de un toggle que aplica `apply(obj)` a todo el workspace
    -- y a lo que se vaya añadiendo
    makeWorldToggle = function(apply, restore)
        local token = 0

        return function(on)
            token += 1

            if on then
                appliers[apply] = true
                if not connection then
                    connection = workspace.DescendantAdded:Connect(onAdded)
                end

                local myToken = token
                task.spawn(function()
                    local started = os.clock()
                    for _, obj in ipairs(workspace:GetDescendants()) do
                        if token ~= myToken then return end
                        if isRelevant(obj) then pcall(apply, obj) end

                        if os.clock() - started > FRAME_BUDGET then
                            task.wait()
                            started = os.clock()
                        end
                    end
                end)
            else
                appliers[apply] = nil
                if connection and next(appliers) == nil then
                    connection:Disconnect()
                    connection = nil
                end
                restore()
            end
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

-- Accessories (solo de los demás jugadores; los míos no se tocan)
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
    if player == LocalPlayer or accessoryPlayerConns[player] then return end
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

-- Contorno de los meshes ocultos cercanos, para no chocar con sus hitboxes.
-- Solo consulta las piezas que están dentro del radio y no hace nada mientras
-- no te muevas.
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

    local function createFolder()
        local newFolder = Instance.new("Folder")
        newFolder.Name = "BetterODH_Outlines"

        local ok = pcall(function()
            newFolder.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
        end)
        if not ok then newFolder.Parent = workspace.Terrain end

        return newFolder
    end

    local function clearBoxes()
        table.clear(boxes)
        table.clear(freeBoxes)
        folder = destroy(folder)
        lastPosition = nil
    end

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
            if originalTransparency[part] == nil or not part:IsDescendantOf(workspace) then
                releaseBox(part)
            end
        end

        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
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
            local transparency = originalTransparency[part]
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

    perf_fps_section:AddToggle("Outline Hidden Meshes (nearby)", function(on)
        token += 1
        clearBoxes()
        if not on then return end

        folder = createFolder()
        local myToken = token

        task.spawn(function()
            while token == myToken do
                update()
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
perf_fps_section:AddToggle("Gray Skybox", setGraySky)

-- Weapon Displays de los demás. Se conservan los míos: los unidos a mi
-- personaje o, si no se sabe de quién son, los que estén pegados a mí.
do
    local SCAN_INTERVAL = 1
    local SETTLE_TIME = 0.5 -- margen para que un display nuevo se coloque
    local MINE_CACHE = 5    -- segundos sin volver a revisar uno unido a mí

    local keepRadius = 5
    local token = 0
    local removed = {} -- display -> carpeta original
    local firstSeen = setmetatable({}, {__mode = "k"})
    local mineUntil = setmetatable({}, {__mode = "k"})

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

        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return true end -- sin personaje no se puede saber: no tocar

        for _, part in ipairs(parts) do
            if (part.Position - root.Position).Magnitude <= keepRadius then
                return true
            end
        end
        return false
    end

    local function scan()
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

    local function restore()
        for display, container in pairs(removed) do
            if container.Parent then
                pcall(function() display.Parent = container end)
            end
        end
        table.clear(removed)
    end

    perf_fps_section:AddToggle("Remove Weapon Displays (others only)", function(on)
        token += 1
        if not on then
            restore()
            return
        end

        local myToken = token
        task.spawn(function()
            while token == myToken do
                scan()
                task.wait(SCAN_INTERVAL)
            end
        end)
    end)

    perf_fps_section:AddSlider("Keep My Weapons Radius (studs)", 2, 15, keepRadius, function(value)
        keepRadius = value
    end)
end

--------------------------------------------------------------------
-- JUKES: TRAYECTORIA DE CUCHILLOS LANZADOS Y ESQUIVE
--------------------------------------------------------------------
-- Detecta un cuchillo por su nombre (como en Knife Customizer) y lo trata como
-- lanzado solo si se mueve rápido. No hace nada mientras no haya lanzamientos.
do
    local jukes_section = tab:AddSection("Jukes", "KNIFE DODGE")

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
    local BIND_NAME = "BetterODH_Dodge"
    local SAFE_COLOR = Color3.fromRGB(255, 204, 0)
    local DANGER_COLOR = Color3.fromRGB(255, 50, 50)

    local showTrail = false
    local autoDodge = false
    local dodgeImpulse = false
    local dodgeStyle = "Smart"
    local trailLifetime = 3
    local hitMargin = 1
    local impulseStrength = 35
    local airDropForce = 60

    local knives = {} -- objeto del cuchillo -> datos
    local trails = {} -- dibujos activos o esperando a borrarse
    local folder
    local addedConn, stepConn

    local dodgeDirection
    local dodgeUntil = 0
    local dodgeBound = false
    local dashVelocity
    local dashUntil = 0

    local keepAway = false
    local sideLock = false
    local guarded          -- cuchillo del que se está huyendo o cubriendo
    local lockHumanoid     -- humanoide al que se le quitó AutoRotate
    local lockAutoRotate
    local lockFacing
    local lockUntil = 0
    local lockBound = false

    local PASS_MARGIN = 3  -- studs que debe dejarte atrás para darlo por pasado
    local LOCK_NAME = "BetterODH_SideLock"

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.RespectCanCollide = true

    ----------------------------------------------------------------
    -- Detección
    ----------------------------------------------------------------
    local function isKnifeName(name)
        local lowered = string.lower(name)
        for _, word in ipairs(KNIFE_WORDS) do
            if string.find(lowered, word, 1, true) then return true end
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

    local function hasKnife()
        for _, container in ipairs({LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack")}) do
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") and isKnifeName(child.Name) then return true end
            end
        end
        return false
    end

    ----------------------------------------------------------------
    -- Dibujo (visible a través de las paredes)
    ----------------------------------------------------------------
    local function createFolder()
        local newFolder = Instance.new("Folder")
        newFolder.Name = "BetterODH_Jukes"

        local ok = pcall(function()
            newFolder.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
        end)
        if not ok then newFolder.Parent = workspace.Terrain end

        return newFolder
    end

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
        if index then table.remove(trails, index) end
        trail.line:Destroy()
        trail.dot:Destroy()
    end

    local function clearTrails()
        while trails[1] do removeTrail(trails[1]) end
        for _, knife in pairs(knives) do knife.trail = nil end
    end

    local function drawTrail(knife, from, to, danger)
        local delta = to - from
        local length = delta.Magnitude
        if length < 0.1 then return end

        if not knife.trail then
            if #trails >= MAX_TRAILS then removeTrail(trails[1]) end
            local dot = createAdornment("SphereHandleAdornment")
            dot.Radius = 0.7
            knife.trail = {line = createAdornment("BoxHandleAdornment"), dot = dot}
            trails[#trails + 1] = knife.trail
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

        local trail = knife.trail
        if trail then
            task.delay(trailLifetime, removeTrail, trail)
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
            local character = LocalPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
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
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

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
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local alive = hrp and humanoid and humanoid.Health > 0

        local worstKnife, worstThreat

        for root, knife in pairs(knives) do
            if not knife.part:IsDescendantOf(workspace) then
                finish(root, knife)
                continue
            end

            local velocity = sample(knife, now)
            if not velocity then
                if now - knife.born > CANDIDATE_TIME then knives[root] = nil end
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
                if sideLock then releaseLock() end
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

        if next(knives) == nil and now >= dashUntil and stepConn then
            stepConn:Disconnect()
            stepConn = nil
        end
    end

    local function track(object)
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

        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")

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

    -- Enciende o apaga la detección según los toggles activos
    local function refresh()
        if showTrail or autoDodge or dodgeImpulse or keepAway or sideLock then
            if not folder then folder = createFolder() end
            if not addedConn then
                addedConn = workspace.DescendantAdded:Connect(function(object)
                    if object:IsA("BasePart") then task.defer(track, object) end
                end)
            end
        else
            if addedConn then addedConn:Disconnect() addedConn = nil end
            if stepConn then stepConn:Disconnect() stepConn = nil end
            table.clear(knives)
            guarded = nil
            clearTrails()
            folder = destroy(folder)
        end

        if not showTrail then clearTrails() end
        if not (autoDodge or keepAway) then stopDodge() end
        if not sideLock then releaseLock() end
        if not dodgeImpulse then dashUntil = 0 end
    end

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
end

warn("[BetterODH+] Loaded")
