--==================================================*
-- ASTROXD KNIFE CUSTOMIZER
-- LocalScript
-- StarterPlayer > StarterPlayerScripts
--
-- LOCAL ONLY
--
-- UNIVERSAL KNIFE DETECTION:
-- Any Tool whose name contains one of KNIFE_KEYWORDS
-- (knife, dagger, blade, sword, katana...) is treated as a knife,
-- so it works with any knife name ("Knife", "Chroma Knife",
-- "Dragon Dagger", ...). Textures are applied to
-- MeshPart.TextureID, SpecialMesh.TextureId, Decal / Texture
-- and SurfaceAppearance.ColorMap. Thrown knives, slash trails
-- and the particle / glow effects are styled too.
--
-- SAVE SYSTEM:
-- Saves the selected style, the hide key and the
-- position of the UI to ASTROXD_KnifeCustomizer.json
-- (needs an executor with writefile / readfile)
--
-- STYLES:
-- Normal
-- RedScope
-- BlueScope
-- Purple
-- VoidScope
-- Rosescope
-- WhiteScope
-- GhostScope
-- YellowScope
-- CuteScope
-- PinkScope
-- GreenScope
-- GalaxyScope
-- BeeScope
-- WaterScope
-- SnowScope
-- BloodScope
-- RainbowScope
-- QueenBee Scope
-- QueenBee Scope V2
-- QueenBee Scope V3
-- GriefScope
-- SeaScope
-- GlitchScope
-- CinnaScope
-- GothicScope
-- VictorianScope
--
-- BEAM EFFECTS (drawn on the client):
-- Styles can have a gradient beam and an FX profile
-- (glow light + particles). The effects are drawn by
-- the Fx module with our own objects, so they do not
-- depend on the beam the game creates.
--
-- GhostScope now applies to the knife in hand
-- exactly like the KnifeDisplay:
-- WHITE + 50% TRANSPARENT + NO TEXTURE
--==================================================*

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

--==================================================*
-- SETTINGS
--==================================================*

local hideKey = Enum.KeyCode.RightShift

-- A Tool is a knife when its name contains ANY of these words
-- (not case sensitive). Add your game's knife names here if needed.
local KNIFE_KEYWORDS = {
    "knife",
    "dagger",
    "blade",
    "kunai",
    "shank",
    "machete",
    "karambit",
    "sword",
    "katana",
    "scythe"
}

-- Tools whose name contains any of these words are never a knife.
local KNIFE_EXCLUDE = {
    "gun",
    "pistol",
    "revolver",
    "rifle"
}

-- A display (the stand / showcase that shows the knife) is any object
-- whose name contains one of KNIFE_KEYWORDS AND one of these words.
-- Example matches: "KnifeDisplay", "Knife_Display", "DaggerDisplay".
local DISPLAY_KEYWORDS = {
    "display"
}

-- Names of the rays / effects this game creates when you use a knife
-- (exact name, not case sensitive). They are accepted right after
-- you click even if you are not holding a knife.
local KNOWN_RAY_NAMES = {
    "custombeam",
    "slash",
    "swing",
    "stab"
}

-- Rays spawned by the game must start this close to your knife
-- (in studs) to be recoloured.
local RAY_NEAR_DISTANCE = 20

-- A thrown knife must appear this close to you (in studs)
-- to get your style.
local THROWN_NEAR_DISTANCE = 12

-- true = the texture of a recoloured ray is removed. A coloured texture is
-- multiplied by the ray colour, which can leave the ray unchanged or make
-- it look black. Set it to false to keep the original texture.
local STRIP_RAY_TEXTURE = true

-- true = shows (and prints in the console, F9) what the game creates around
-- you when you shoot: Beams, Trails, ParticleEmitters and Parts, plus whether
-- each ray was recoloured or ignored. A small log panel appears at the top left.
-- Turn it off (false) when you are done: it adds some load.
local DEBUG_EFFECTS = false

-- true = every click with the knife in hand and an FX style also fires a
-- short burst of particles + light at the muzzle of the knife. It is drawn
-- by this script, so it shows even if the game's ray is not detected.
-- Set it to false to see only the effects that follow the ray.
local MUZZLE_FX = true

--==================================================*
-- NAME HELPERS (UNIVERSAL KNIFE DETECTION)
--==================================================*

local function nameHasWord(name, words)

    local lowered = string.lower(name)

    for _, word in ipairs(words) do

        if string.find(lowered, word, 1, true) then
            return true
        end

    end

    return false

end

local function nameIsKnownRay(name)

    local lowered = string.lower(name)

    for _, known in ipairs(KNOWN_RAY_NAMES) do

        if lowered == known then
            return true
        end

    end

    return false

end

local function isKnifeTool(tool)

    if not tool or not tool:IsA("Tool") then
        return false
    end

    if nameHasWord(tool.Name, KNIFE_EXCLUDE) then
        return false
    end

    return nameHasWord(tool.Name, KNIFE_KEYWORDS)

end

local function isKnifeDisplayName(name)

    return nameHasWord(name, KNIFE_KEYWORDS)
        and nameHasWord(name, DISPLAY_KEYWORDS)

end

-- True when a parent is also a display, so only the top-level
-- display model is used and never a piece inside it.
local function hasDisplayAncestor(object)

    local ancestor = object.Parent

    while ancestor and ancestor ~= workspace do

        if isKnifeDisplayName(ancestor.Name) then
            return true
        end

        ancestor = ancestor.Parent

    end

    return false

end

--==================================================*
-- TEXTURES
--==================================================*

local RED_TEXTURE_ID = "rbxassetid://84961185975751"
local BLUE_TEXTURE_ID = "rbxassetid://82435090032680"
local PURPLE_TEXTURE_ID = "rbxassetid://88934686234709"
local VOIDSCOPE_TEXTURE_ID = "rbxassetid://119603354495392"
local ROSESCOPE_TEXTURE_ID = "rbxassetid://102809990017058"
local WHITESCOPE_TEXTURE_ID = "rbxassetid://87412774611144"
local YELLOWSCOPE_TEXTURE_ID = "rbxassetid://117053625298296"
local CUTESCOPE_TEXTURE_ID = "rbxassetid://96208803311418"
local PINKSCOPE_TEXTURE_ID = "rbxassetid://84139402309105"
local GREENSCOPE_TEXTURE_ID = "rbxassetid://6815173506"
local GALAXYSCOPE_TEXTURE_ID = "rbxassetid://13085806615"
local BEESCOPE_TEXTURE_ID = "rbxassetid://8186976630"
local WATERSCOPE_TEXTURE_ID = "rbxassetid://6817339599"
local SNOWSCOPE_TEXTURE_ID = "rbxassetid://9973723834"
local BLOODSCOPE_TEXTURE_ID = "rbxassetid://9714786271"
local RAINBOWSCOPE_TEXTURE_ID = "rbxassetid://18174521002"

-- New styles. They are grouped in a table (not one local each) because
-- Luau allows at most 200 local variables per function and the top
-- level of this script already uses about 175.
local NEW_TEXTURES = {
    QueenBee = "rbxassetid://106895199195701",
    QueenBeeV2 = "rbxassetid://116740582394210",
    QueenBeeV3 = "rbxassetid://119855624834918",
    Grief = "rbxassetid://125998675890449",
    Sea = "rbxassetid://136129334721127",
    Glitch = "rbxassetid://125142840572076",
    Cinna = "rbxassetid://100424594977986",
    Gothic = "rbxassetid://133249211079735",
    -- Image asset (the "sticker" asset 77492822093400 is not used)
    Victorian = "rbxassetid://107833748156331"
}

--==================================================*
-- COLORS
--==================================================*

local RED_BEAM_COLOR = Color3.fromRGB(170, 0, 0)
local BLUE_BEAM_COLOR = Color3.fromRGB(20, 45, 110)
local PURPLE_BEAM_COLOR = Color3.fromRGB(115, 35, 170)
local ROSESCOPE_BEAM_COLOR = Color3.fromRGB(255, 105, 180)
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)

local YELLOWSCOPE_BEAM_COLOR = Color3.fromRGB(255, 255, 0)

local CUTESCOPE_BEAM_COLOR = Color3.fromRGB(255, 150, 210)

local PINKSCOPE_BEAM_COLOR = Color3.fromRGB(255, 20, 147)

local GREENSCOPE_BEAM_COLOR = Color3.fromRGB(0, 200, 90)

local GALAXYSCOPE_BEAM_COLOR = Color3.fromRGB(125, 60, 230)

local BEESCOPE_BEAM_COLOR = Color3.fromRGB(255, 176, 0)

local WATERSCOPE_BEAM_COLOR = Color3.fromRGB(0, 170, 255)

local SNOWSCOPE_BEAM_COLOR = Color3.fromRGB(135, 206, 250)

local BLOODSCOPE_BEAM_COLOR = Color3.fromRGB(220, 20, 60)

-- Colours of the new styles.
local NEW_COLORS = {
    BeeYellow = Color3.fromRGB(255, 200, 0),
    BeeBlack = Color3.fromRGB(12, 12, 12),
    GriefDark = Color3.fromRGB(70, 0, 0),
    SeaBlue = Color3.fromRGB(0, 70, 210),
    SeaLight = Color3.fromRGB(130, 225, 255),
    Glitch = Color3.fromRGB(160, 50, 255),
    CinnaSky = Color3.fromRGB(135, 206, 250),
    GothicBlack = Color3.fromRGB(0, 0, 0),
    GothicGray = Color3.fromRGB(62, 62, 64)
}

-- Beam gradients (ColorSequence from the start of the ray to its end).
local BeamGradients = (function()

    -- Smooth gradient: first colour -> ... -> last colour.
    local function blend(...)

        local colors = { ... }
        local keypoints = {}

        for index, color in ipairs(colors) do

            table.insert(
                keypoints,
                ColorSequenceKeypoint.new(
                    (index - 1) / (#colors - 1),
                    color
                )
            )

        end

        return ColorSequence.new(keypoints)

    end

    -- Hard-edged bands (bee stripes): A, B, A, B ...
    -- A ColorSequence can hold 20 keypoints: bands * 2 must be <= 20.
    local function stripes(colorA, colorB, bands)

        local keypoints = {
            ColorSequenceKeypoint.new(0, colorA)
        }

        for band = 1, bands - 1 do

            local edge = band / bands
            local before = (band % 2 == 1) and colorA or colorB
            local after = (band % 2 == 1) and colorB or colorA

            table.insert(
                keypoints,
                ColorSequenceKeypoint.new(edge - 0.0005, before)
            )

            table.insert(
                keypoints,
                ColorSequenceKeypoint.new(edge, after)
            )

        end

        table.insert(
            keypoints,
            ColorSequenceKeypoint.new(
                1,
                (bands % 2 == 1) and colorA or colorB
            )
        )

        return ColorSequence.new(keypoints)

    end

    return {
        QueenBee = stripes(
            NEW_COLORS.BeeYellow,
            NEW_COLORS.BeeBlack,
            8
        ),
        Grief = blend(NEW_COLORS.GriefDark, RED_BEAM_COLOR),
        Sea = blend(NEW_COLORS.SeaBlue, NEW_COLORS.SeaLight),
        Cinna = blend(NEW_COLORS.CinnaSky, WHITE),
        Gothic = blend(NEW_COLORS.GothicBlack, NEW_COLORS.GothicGray),

        -- The Fx module builds its own gradients with these.
        blend = blend,
        stripes = stripes
    }

end)()
--==================================================*
-- UI THEME (BLACK / YELLOW / GRAY)
--==================================================*

local UI_BLACK = Color3.fromRGB(12, 12, 12)
local UI_BLACK_SOFT = Color3.fromRGB(28, 28, 28)
local UI_INK = Color3.fromRGB(10, 10, 10)
local UI_YELLOW = Color3.fromRGB(255, 204, 0)
local UI_YELLOW_SOFT = Color3.fromRGB(255, 224, 102)
local UI_YELLOW_PALE = Color3.fromRGB(255, 221, 77)
local UI_YELLOW_DEEP = Color3.fromRGB(226, 172, 0)
local UI_GOLD_TEXT = Color3.fromRGB(255, 214, 64)
local UI_DARK_GOLD = Color3.fromRGB(70, 52, 0)
local UI_GRAY = Color3.fromRGB(168, 162, 165)
--==================================================*
-- CURRENT STYLE
--==================================================*

local CURRENT_STYLE = "Normal"
local TEXTURE_ID = nil
local BEAM_COLOR = nil
local BEAM_GRADIENT = nil
local waitingForKey = false
local dragging = false

--==================================================*
-- STORAGE
--==================================================*

local selectedKnifeDisplay = nil
local equippedKnife = nil
local originalDisplayTextures = {}
local originalKnifeProperties = {}
local connectedTools = {}
local knifeDescendantConnections = {}
local toolEffectConnections = {}

--==================================================*
-- STYLE DATA
--==================================================*

local Styles = {

    {
        Name = "Normal",
        Texture = nil,
        Beam = nil
    },

    {
        Name = "RedScope",
        Texture = RED_TEXTURE_ID,
        Beam = RED_BEAM_COLOR
    },

    {
        Name = "BlueScope",
        Texture = BLUE_TEXTURE_ID,
        Beam = BLUE_BEAM_COLOR
    },

    {
        Name = "Purple",
        Texture = PURPLE_TEXTURE_ID,
        Beam = PURPLE_BEAM_COLOR
    },

    {
        Name = "VoidScope",
        Texture = VOIDSCOPE_TEXTURE_ID,
        Beam = WHITE,
        VoidFade = true
    },

    {
        Name = "Rosescope",
        Texture = ROSESCOPE_TEXTURE_ID,
        Beam = ROSESCOPE_BEAM_COLOR
    },

    {
        Name = "WhiteScope",
        Texture = WHITESCOPE_TEXTURE_ID,
        Beam = WHITE
    },

    {
        Name = "GhostScope",
        Texture = nil,
        Beam = WHITE,
        Ghost = true
    },

    {
        Name = "YellowScope",
        Texture = YELLOWSCOPE_TEXTURE_ID,
        Beam = YELLOWSCOPE_BEAM_COLOR
    },

    {
        Name = "CuteScope",
        Texture = CUTESCOPE_TEXTURE_ID,
        Beam = CUTESCOPE_BEAM_COLOR
    },

    {
        Name = "PinkScope",
        Texture = PINKSCOPE_TEXTURE_ID,
        Beam = PINKSCOPE_BEAM_COLOR
    },

    {
        Name = "GreenScope",
        Texture = GREENSCOPE_TEXTURE_ID,
        Beam = GREENSCOPE_BEAM_COLOR
    },

    {
        Name = "GalaxyScope",
        Texture = GALAXYSCOPE_TEXTURE_ID,
        Beam = GALAXYSCOPE_BEAM_COLOR
    },

    {
        Name = "BeeScope",
        Texture = BEESCOPE_TEXTURE_ID,
        Beam = BEESCOPE_BEAM_COLOR
    },

    {
        Name = "WaterScope",
        Texture = WATERSCOPE_TEXTURE_ID,
        Beam = WATERSCOPE_BEAM_COLOR
    },

    {
        Name = "SnowScope",
        Texture = SNOWSCOPE_TEXTURE_ID,
        Beam = SNOWSCOPE_BEAM_COLOR
    },

    {
        Name = "BloodScope",
        Texture = BLOODSCOPE_TEXTURE_ID,
        Beam = BLOODSCOPE_BEAM_COLOR
    },

    {
        Name = "RainbowScope",
        Texture = RAINBOWSCOPE_TEXTURE_ID,
        Beam = WHITE,
        Rainbow = true
    },

    -- Optional fields of a style:
    --   Gradient  = ColorSequence used for the beam (Beam is the
    --               single colour used for plain parts)
    --   Segments  = beam segments (more = sharper stripes)
    --   FxProfile = name of the FX profile in the Fx module
    --               (default: the style name)

    {
        Name = "QueenBee Scope",
        Texture = NEW_TEXTURES.QueenBee,
        Beam = NEW_COLORS.BeeYellow,
        Gradient = BeamGradients.QueenBee,
        Segments = 60,
        FxProfile = "QueenBee"
    },

    {
        Name = "QueenBee Scope V2",
        Texture = NEW_TEXTURES.QueenBeeV2,
        Beam = NEW_COLORS.BeeYellow,
        Gradient = BeamGradients.QueenBee,
        Segments = 60,
        FxProfile = "QueenBee"
    },

    {
        Name = "QueenBee Scope V3",
        Texture = NEW_TEXTURES.QueenBeeV3,
        Beam = NEW_COLORS.BeeYellow,
        Gradient = BeamGradients.QueenBee,
        Segments = 60,
        FxProfile = "QueenBee"
    },

    {
        Name = "GriefScope",
        Texture = NEW_TEXTURES.Grief,
        Beam = RED_BEAM_COLOR,
        Gradient = BeamGradients.Grief,
        FxProfile = "Grief"
    },

    {
        Name = "SeaScope",
        Texture = NEW_TEXTURES.Sea,
        Beam = NEW_COLORS.SeaBlue,
        Gradient = BeamGradients.Sea
    },

    {
        Name = "GlitchScope",
        Texture = NEW_TEXTURES.Glitch,
        Beam = NEW_COLORS.Glitch
    },

    {
        Name = "CinnaScope",
        Texture = NEW_TEXTURES.Cinna,
        Beam = NEW_COLORS.CinnaSky,
        Gradient = BeamGradients.Cinna,
        FxProfile = "Cinna"
    },

    {
        Name = "GothicScope",
        Texture = NEW_TEXTURES.Gothic,
        Beam = NEW_COLORS.GothicGray,
        Gradient = BeamGradients.Gothic,
        FxProfile = "Shadow"
    },

    {
        Name = "VictorianScope",
        Texture = NEW_TEXTURES.Victorian,
        Beam = NEW_COLORS.GothicGray,
        Gradient = BeamGradients.Gothic,
        FxProfile = "Shadow"
    }
}

-- Quick lookup: StyleByName["SnowScope"] -> its entry in Styles.
local StyleByName = {}

for _, style in ipairs(Styles) do
    StyleByName[style.Name] = style
end

--==================================================*
-- SAVE SYSTEM
--==================================================*

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local SAVE_FILE = "ASTROXD_KnifeCustomizer.json"
local SAVE_VERSION = 1

local MAIN_W, MAIN_H = 360, 470
local MOBILE_W, MOBILE_H = 125, 48

local saveSupported = type(writefile) == "function"

local function readSaveFile()

    if type(readfile) ~= "function"
        or type(isfile) ~= "function" then

        return {}

    end

    local okExists, exists = pcall(isfile, SAVE_FILE)

    if not (okExists and exists) then
        return {}
    end

    local okRead, raw = pcall(readfile, SAVE_FILE)

    if not (okRead and type(raw) == "string") then
        return {}
    end

    local okDecode, decoded = pcall(
        HttpService.JSONDecode,
        HttpService,
        raw
    )

    if okDecode and type(decoded) == "table" then
        return decoded
    end

    return {}

end

local savedData = readSaveFile()

local function unpackUDim2(data)

    if type(data) ~= "table" then
        return nil
    end

    if type(data.xs) ~= "number"
        or type(data.xo) ~= "number"
        or type(data.ys) ~= "number"
        or type(data.yo) ~= "number" then

        return nil

    end

    return UDim2.new(data.xs, data.xo, data.ys, data.yo)

end

local function packUDim2(value)

    return {
        xs = value.X.Scale,
        xo = value.X.Offset,
        ys = value.Y.Scale,
        yo = value.Y.Offset
    }

end

-- Ignore saved positions that would leave the UI off-screen
-- (for example when the screen size changed).
local function loadPosition(data, width, height)

    local position = unpackUDim2(data)

    if not position then
        return nil
    end

    local camera = workspace.CurrentCamera

    local viewport =
        camera and camera.ViewportSize
        or Vector2.new(1280, 720)

    local x = position.X.Scale * viewport.X + position.X.Offset
    local y = position.Y.Scale * viewport.Y + position.Y.Offset

    if x > -width + 60
        and x < viewport.X - 60
        and y > -height + 60
        and y < viewport.Y - 60 then

        return position

    end

    return nil

end

local savedMainPosition =
    loadPosition(savedData.main, MAIN_W, MAIN_H)

local savedMobilePosition =
    loadPosition(savedData.mobile, MOBILE_W, MOBILE_H)

local autoSaveEnabled = savedData.autoSave ~= false

-- Optional extras (can be switched off in the UI to save performance)
local effectsEnabled = savedData.effects ~= false
local uiAnimEnabled = savedData.uiAnim ~= false

-- Performance options (PERFORMANCE panel, saved in the JSON).
--   particles / glow  0 to 1 (1 = full amount / brightness of the profile)
--   lights            point lights of the glow (the heaviest part)
--   muzzle            burst at the knife when you click
--   strict            only the ray called "CustomBeam" is recoloured and
--                     gets effects (off by default)
--   mode              when the effects appear: "shoot" (when you shoot),
--                     "hold" (while you hold the knife) or "both"
--   trail             ribbon behind the knife while you hold it
--   trailLength       0 to 1 -> how long the ribbon lasts
-- Effects of other scripts (the Visuals plugin, ...) are never touched:
-- see Perf.isForeign.
local Perf = {
    particles = math.clamp(tonumber(savedData.particles) or 0.35, 0, 1),
    glow = math.clamp(tonumber(savedData.glow) or 0.5, 0, 1),
    lights = savedData.lights ~= false,
    muzzle = savedData.muzzle == nil and MUZZLE_FX or savedData.muzzle == true,
    strict = savedData.strict == true,
    mode = (savedData.mode == "hold" or savedData.mode == "both")
        and savedData.mode
        or "shoot",
    trail = savedData.trail ~= false,
    trailLength = math.clamp(tonumber(savedData.trailLength) or 0.4, 0, 1)
}

-- True for effects that belong to other scripts: anything inside a folder
-- or model named "QBH_..." (the Visuals plugin) and anything inside your
-- own character that is not inside a tool (accessories, auras, ribbons).
-- The game's ray ("CustomBeam") is never foreign for the character rule.
function Perf.isForeign(object)

    local isGameRay = nameIsKnownRay(object.Name)
    local node = object.Parent

    while node do

        if string.sub(node.Name, 1, 4) == "QBH_" then
            return true
        end

        if node:IsA("Tool") then
            return false
        end

        if node == player.Character then
            return not isGameRay
        end

        node = node.Parent

    end

    return false

end

-- Rays this script may recolour and draw effects for.
function Perf.allowRay(object)

    if Perf.isForeign(object) then
        return false
    end

    return not Perf.strict
        or nameIsKnownRay(object.Name)

end

if type(savedData.hideKey) == "string" then

    local okKey, keyCode = pcall(function()
        return Enum.KeyCode[savedData.hideKey]
    end)

    if okKey and keyCode and keyCode ~= Enum.KeyCode.Unknown then
        hideKey = keyCode
    end

end

-- Replaced once the GUI exists.
local getUIPositions = function()
    return nil, nil
end

local function captureState()

    local mainPosition, mobilePosition = getUIPositions()

    return {
        version = SAVE_VERSION,
        autoSave = autoSaveEnabled,
        effects = effectsEnabled,
        uiAnim = uiAnimEnabled,
        particles = Perf.particles,
        glow = Perf.glow,
        lights = Perf.lights,
        muzzle = Perf.muzzle,
        strict = Perf.strict,
        mode = Perf.mode,
        trail = Perf.trail,
        trailLength = Perf.trailLength,
        style = CURRENT_STYLE,
        hideKey = hideKey.Name,
        main = mainPosition and packUDim2(mainPosition) or nil,
        mobile = mobilePosition and packUDim2(mobilePosition) or nil
    }

end

local saveQueued = false

local function flushSave()

    if not saveSupported then
        return
    end

    local okEncode, encoded = pcall(
        HttpService.JSONEncode,
        HttpService,
        savedData
    )

    if not okEncode then
        warn("[ASTROXD] JSONEncode failed: " .. tostring(encoded))
        return
    end

    local okWrite, writeError = pcall(
        writefile,
        SAVE_FILE,
        encoded
    )

    if not okWrite then
        warn("[ASTROXD] writefile failed: " .. tostring(writeError))
    end

end

-- Writes are debounced; the newest data is always the one written.
local function queueSave()

    if saveQueued then
        return
    end

    saveQueued = true

    task.delay(0.15, function()

        saveQueued = false
        flushSave()

    end)

end

local function persist(force)

    if not (autoSaveEnabled or force) then
        return false
    end

    savedData = captureState()
    queueSave()

    return saveSupported

end

local function clearSavedData()

    savedData = {
        version = SAVE_VERSION,
        autoSave = autoSaveEnabled
    }

    queueSave()

end

local function setAutoSave(enabled)

    autoSaveEnabled = enabled

    if enabled then

        persist(true)

    else

        savedData.autoSave = false
        queueSave()

    end

end

--==================================================*
-- GOLD METAL BORDER (ANIMATED)
--==================================================*

local GOLD_SEQUENCE = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(104, 68, 0)),
    ColorSequenceKeypoint.new(0.16, Color3.fromRGB(196, 140, 10)),
    ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 212, 60)),
    ColorSequenceKeypoint.new(0.46, Color3.fromRGB(255, 228, 120)),
    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 243, 190)),
    ColorSequenceKeypoint.new(0.54, Color3.fromRGB(255, 228, 120)),
    ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 212, 60)),
    ColorSequenceKeypoint.new(0.84, Color3.fromRGB(176, 124, 6)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(104, 68, 0))
})

local SHINE_TRANSPARENCY = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 1),
    NumberSequenceKeypoint.new(0.38, 1),
    NumberSequenceKeypoint.new(0.50, 0.78),
    NumberSequenceKeypoint.new(0.62, 1),
    NumberSequenceKeypoint.new(1.00, 1)
})

local REFLECTION_TRANSPARENCY = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 0.84),
    NumberSequenceKeypoint.new(0.30, 1),
    NumberSequenceKeypoint.new(0.70, 1),
    NumberSequenceKeypoint.new(1.00, 0.88)
})

local goldAnimated = {}

local function newOverlay(target, name, zIndex, radius, color)

    local overlay = Instance.new("Frame")
    overlay.Name = name
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = color
    overlay.BorderSizePixel = 0
    overlay.Active = false
    overlay.ZIndex = zIndex
    overlay.Parent = target

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = overlay

    return overlay

end

local function applyGoldTheme(
    target,
    radius,
    thickness,
    withReflection
)

    -- Metallic border: the UIGradient on the stroke gives the colour.
    local stroke = Instance.new("UIStroke")
    stroke.Name = "GoldBorder"
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = thickness
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Parent = target

    local strokeGradient = Instance.new("UIGradient")
    strokeGradient.Color = GOLD_SEQUENCE
    strokeGradient.Parent = stroke

    -- Soft golden reflection on the surface.
    local reflectionGradient = nil

    if withReflection then

        local reflection = newOverlay(
            target,
            "GoldReflection",
            49,
            radius,
            Color3.fromRGB(255, 200, 40)
        )

        reflectionGradient = Instance.new("UIGradient")
        reflectionGradient.Transparency = REFLECTION_TRANSPARENCY
        reflectionGradient.Rotation = 35
        reflectionGradient.Parent = reflection

    end

    -- Shine that sweeps across the surface.
    local shine = newOverlay(
        target,
        "GoldShine",
        50,
        radius,
        Color3.fromRGB(255, 232, 140)
    )

    local shineGradient = Instance.new("UIGradient")
    shineGradient.Transparency = SHINE_TRANSPARENCY
    shineGradient.Rotation = 25
    shineGradient.Offset = Vector2.new(-1, 0)
    shineGradient.Parent = shine

    table.insert(goldAnimated, {
        stroke = stroke,
        strokeGradient = strokeGradient,
        shineGradient = shineGradient,
        reflectionGradient = reflectionGradient,
        target = target,
        phase = #goldAnimated * 1.3
    })

end

RunService.RenderStepped:Connect(function()

    if not uiAnimEnabled then
        return
    end

    local t = os.clock()

    for index = #goldAnimated, 1, -1 do

        local item = goldAnimated[index]

        if not item.stroke.Parent then

            table.remove(goldAnimated, index)

        elseif item.target.Visible then

            item.strokeGradient.Rotation =
                (t * 85 + item.phase * 60) % 360

            local cycle = ((t + item.phase) % 4.2) / 4.2
            local sweep = math.min(cycle / 0.55, 1)
            sweep = sweep * sweep * (3 - 2 * sweep)

            item.shineGradient.Offset =
                Vector2.new(-1 + 2 * sweep, 0)

            if item.reflectionGradient then

                item.reflectionGradient.Offset =
                    Vector2.new(
                        math.sin(t * 0.7 + item.phase) * 0.35,
                        0
                    )

            end

        end

    end

end)

local function setUiAnimation(enabled)

    uiAnimEnabled = enabled

    if not enabled then

        -- Park the shine / reflection so nothing stays half-way.
        for _, item in ipairs(goldAnimated) do

            item.shineGradient.Offset = Vector2.new(-1, 0)

            if item.reflectionGradient then
                item.reflectionGradient.Offset = Vector2.new(0, 0)
            end

        end

    end

    persist()

end

--==================================================*
-- LOADING SCREEN
--==================================================*

local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "ASTROXDKnifeLoading"
loadingGui.ResetOnSpawn = false
loadingGui.IgnoreGuiInset = true
loadingGui.DisplayOrder = 999
loadingGui.Parent = player:WaitForChild("PlayerGui")

local loadingBackground = Instance.new("Frame")
loadingBackground.Size = UDim2.fromScale(1, 1)
loadingBackground.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
loadingBackground.BorderSizePixel = 0
loadingBackground.Parent = loadingGui

local loadingGradient = Instance.new("UIGradient")
loadingGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 204, 0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(226, 172, 0)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 204, 0))
})
loadingGradient.Rotation = 45
loadingGradient.Parent = loadingBackground

local loadingTitle = Instance.new("TextLabel")
loadingTitle.Size = UDim2.new(1, 0, 0, 80)
loadingTitle.Position = UDim2.new(0, 0, 0.5, -70)
loadingTitle.BackgroundTransparency = 1
loadingTitle.Text = "ASTROXD"
loadingTitle.TextColor3 = UI_INK
loadingTitle.Font = Enum.Font.GothamBlack
loadingTitle.TextSize = 52
loadingTitle.TextTransparency = 1
loadingTitle.Parent = loadingBackground

local loadingSub = Instance.new("TextLabel")
loadingSub.Size = UDim2.new(1, 0, 0, 30)
loadingSub.Position = UDim2.new(0, 0, 0.5, 5)
loadingSub.BackgroundTransparency = 1
loadingSub.Text = "KNIFE CUSTOMIZER"
loadingSub.TextColor3 = UI_DARK_GOLD
loadingSub.Font = Enum.Font.GothamBold
loadingSub.TextSize = 14
loadingSub.TextTransparency = 1
loadingSub.Parent = loadingBackground

local loadingBarBack = Instance.new("Frame")
loadingBarBack.Size = UDim2.fromOffset(240, 6)
loadingBarBack.Position = UDim2.new(0.5, -120, 0.5, 50)
loadingBarBack.BackgroundColor3 = Color3.fromRGB(58, 58, 58)
loadingBarBack.BorderSizePixel = 0
loadingBarBack.Parent = loadingBackground

local loadingBarCorner = Instance.new("UICorner")
loadingBarCorner.CornerRadius = UDim.new(1, 0)
loadingBarCorner.Parent = loadingBarBack

local loadingBar = Instance.new("Frame")
loadingBar.Size = UDim2.new(0, 0, 1, 0)
loadingBar.BackgroundColor3 = UI_BLACK
loadingBar.BorderSizePixel = 0
loadingBar.Parent = loadingBarBack

local loadingBarCorner2 = Instance.new("UICorner")
loadingBarCorner2.CornerRadius = UDim.new(1, 0)
loadingBarCorner2.Parent = loadingBar

TweenService:Create(
    loadingTitle,
    TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    {TextTransparency = 0}
):Play()

task.wait(0.35)

TweenService:Create(
    loadingSub,
    TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    {TextTransparency = 0}
):Play()

TweenService:Create(
    loadingBar,
    TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    {Size = UDim2.fromScale(1, 1)}
):Play()

task.wait(1.7)

--==================================================*
-- MAIN GUI
--==================================================*

local gui = Instance.new("ScreenGui")
gui.Name = "ASTROXDKnifeCustomizer"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(MAIN_W, MAIN_H)
main.Position = savedMainPosition
    or UDim2.new(0.5, -MAIN_W // 2, 0.5, -MAIN_H // 2)
main.BackgroundColor3 = UI_YELLOW
main.BorderSizePixel = 0
main.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 18)
mainCorner.Parent = main

applyGoldTheme(main, 18, 3, true)

--==================================================*
-- HEADER
--==================================================*

local header = Instance.new("Frame")
header.Size = UDim2.new(1, -20, 0, 58)
header.Position = UDim2.fromOffset(10, 10)
header.BackgroundColor3 = UI_BLACK
header.BorderSizePixel = 0
header.Parent = main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 14)
headerCorner.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -65, 1, 0)
title.Position = UDim2.fromOffset(17, 0)
title.BackgroundTransparency = 1
title.Text = "ASTROXD"
title.TextColor3 = UI_YELLOW
title.Font = Enum.Font.GothamBlack
title.TextSize = 22
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -80, 0, 18)
subtitle.Position = UDim2.fromOffset(18, 33)
subtitle.BackgroundTransparency = 1
subtitle.Text = "KNIFE CUSTOMIZER"
subtitle.TextColor3 = UI_YELLOW_DEEP
subtitle.Font = Enum.Font.GothamBold
subtitle.TextSize = 9
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(36, 36)
closeButton.Position = UDim2.new(1, -44, 0.5, -18)
closeButton.BackgroundColor3 = UI_BLACK_SOFT
closeButton.Text = "×"
closeButton.TextColor3 = UI_YELLOW
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 24
closeButton.BorderSizePixel = 0
closeButton.Parent = header

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = closeButton

--==================================================*
-- DRAGGING
--==================================================*

local dragStart
local startPosition

header.InputBegan:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = main.Position

    end

end)

UserInputService.InputChanged:Connect(function(input)

    if not dragging then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then

        return

    end

    local delta =
        input.Position - dragStart

    main.Position = UDim2.new(
        startPosition.X.Scale,
        startPosition.X.Offset + delta.X,
        startPosition.Y.Scale,
        startPosition.Y.Offset + delta.Y
    )

end)

UserInputService.InputEnded:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if dragging then
            dragging = false
            persist()
        end

    end

end)

--==================================================*
-- CURRENT STYLE BOX
--==================================================*

local currentBox = Instance.new("Frame")
currentBox.Size = UDim2.new(1, -20, 0, 72)
currentBox.Position = UDim2.fromOffset(10, 78)
currentBox.BackgroundColor3 = UI_BLACK
currentBox.BorderSizePixel = 0
currentBox.Parent = main

local currentCorner = Instance.new("UICorner")
currentCorner.CornerRadius = UDim.new(0, 13)
currentCorner.Parent = currentBox

local currentTitle = Instance.new("TextLabel")
currentTitle.Size = UDim2.new(1, -20, 0, 22)
currentTitle.Position = UDim2.fromOffset(10, 7)
currentTitle.BackgroundTransparency = 1
currentTitle.Text = "CURRENT STYLE"
currentTitle.TextColor3 = UI_YELLOW_DEEP
currentTitle.Font = Enum.Font.GothamBold
currentTitle.TextSize = 10
currentTitle.TextXAlignment = Enum.TextXAlignment.Left
currentTitle.Parent = currentBox

local currentStyle = Instance.new("TextLabel")
currentStyle.Size = UDim2.new(1, -20, 0, 32)
currentStyle.Position = UDim2.fromOffset(10, 29)
currentStyle.BackgroundTransparency = 1
currentStyle.Text = "NORMAL"
currentStyle.TextColor3 = UI_GRAY
currentStyle.Font = Enum.Font.GothamBlack
currentStyle.TextSize = 19
currentStyle.TextXAlignment = Enum.TextXAlignment.Left
currentStyle.Parent = currentBox

--==================================================*
-- BUTTON CREATOR
--==================================================*

local function makeButton(name, text, position, color, textColor)

    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, -20, 0, 40)
    button.Position = position
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = textColor or UI_INK
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.Parent = main

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 11)
    corner.Parent = button

    return button

end

--==================================================*
-- BUTTONS
--==================================================*

local styleButton = makeButton(
    "StyleButton",
    "SELECT STYLE: NORMAL",
    UDim2.fromOffset(10, 160),
    UI_GRAY
)

local applyButton = makeButton(
    "ApplyButton",
    "APPLY TO NEAREST KNIFEDISPLAY",
    UDim2.fromOffset(10, 206),
    UI_BLACK,
    UI_YELLOW
)

local resetButton = makeButton(
    "ResetButton",
    "RESET TO NORMAL",
    UDim2.fromOffset(10, 252),
    UI_GRAY
)

local keybindButton = makeButton(
    "KeybindButton",
    "HIDE UI: " .. string.upper(hideKey.Name),
    UDim2.fromOffset(10, 298),
    UI_BLACK_SOFT,
    UI_YELLOW
)

--==================================================*
-- SAVE BUTTONS
--==================================================*

local function makeSmallButton(name, text, x, color, y, width, textColor)

    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(width or 108, 36)
    button.Position = UDim2.fromOffset(x, y or 346)
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = textColor or UI_INK
    button.Font = Enum.Font.GothamBold
    button.TextSize = 10
    button.Parent = main

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = button

    return button

end

local autoSaveButton = makeSmallButton(
    "AutoSaveButton",
    "",
    10,
    UI_BLACK,
    nil,
    nil,
    UI_YELLOW
)

local saveNowButton = makeSmallButton(
    "SaveNowButton",
    "SAVE NOW",
    126,
    UI_BLACK_SOFT,
    nil,
    nil,
    UI_YELLOW
)

local clearSaveButton = makeSmallButton(
    "ClearSaveButton",
    "CLEAR SAVE",
    242,
    UI_GRAY
)

local function updateAutoSaveUI()

    if autoSaveEnabled then

        autoSaveButton.Text = "AUTOSAVE: ON"
        autoSaveButton.BackgroundColor3 = UI_BLACK
        autoSaveButton.TextColor3 = UI_YELLOW

    else

        autoSaveButton.Text = "AUTOSAVE: OFF"
        autoSaveButton.BackgroundColor3 = UI_GRAY
        autoSaveButton.TextColor3 = UI_INK

    end

end

updateAutoSaveUI()

local effectsButton = makeSmallButton(
    "EffectsButton",
    "",
    10,
    UI_BLACK,
    390,
    166,
    UI_YELLOW
)

local uiAnimButton = makeSmallButton(
    "UiAnimButton",
    "",
    184,
    UI_BLACK,
    390,
    166,
    UI_YELLOW
)

local function updateToggleUI()

    if effectsEnabled then

        effectsButton.Text = "BEAM EFFECTS: ON"
        effectsButton.BackgroundColor3 = UI_BLACK
        effectsButton.TextColor3 = UI_YELLOW

    else

        effectsButton.Text = "BEAM EFFECTS: OFF"
        effectsButton.BackgroundColor3 = UI_GRAY
        effectsButton.TextColor3 = UI_INK

    end

    if uiAnimEnabled then

        uiAnimButton.Text = "UI ANIMATION: ON"
        uiAnimButton.BackgroundColor3 = UI_BLACK
        uiAnimButton.TextColor3 = UI_YELLOW

    else

        uiAnimButton.Text = "UI ANIMATION: OFF"
        uiAnimButton.BackgroundColor3 = UI_GRAY
        uiAnimButton.TextColor3 = UI_INK

    end

end

updateToggleUI()

--==================================================*
-- STATUS
--==================================================*

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 28)
status.Position = UDim2.fromOffset(10, 434)
status.BackgroundTransparency = 1
status.Text = "Ready."
status.TextColor3 = UI_INK
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextXAlignment = Enum.TextXAlignment.Center
status.Parent = main

--==================================================*
-- STYLE PICKER
--==================================================*

local picker = Instance.new("Frame")
picker.Name = "StylePicker"
picker.Size = UDim2.fromOffset(260, 245)
picker.Position = UDim2.new(0.5, -130, 0.5, -122)
picker.BackgroundColor3 = UI_YELLOW
picker.BorderSizePixel = 0
picker.Visible = false
picker.ZIndex = 20
picker.Parent = gui

local pickerCorner = Instance.new("UICorner")
pickerCorner.CornerRadius = UDim.new(0, 14)
pickerCorner.Parent = picker

applyGoldTheme(picker, 14, 3, true)

local pickerTitle = Instance.new("TextLabel")
pickerTitle.Size = UDim2.new(1, -20, 0, 35)
pickerTitle.Position = UDim2.fromOffset(10, 5)
pickerTitle.BackgroundTransparency = 1
pickerTitle.Text = "SELECT STYLE"
pickerTitle.TextColor3 = UI_INK
pickerTitle.Font = Enum.Font.GothamBlack
pickerTitle.TextSize = 15
pickerTitle.TextXAlignment = Enum.TextXAlignment.Left
pickerTitle.ZIndex = 21
pickerTitle.Parent = picker

local pickerClose = Instance.new("TextButton")
pickerClose.Size = UDim2.fromOffset(30, 30)
pickerClose.Position = UDim2.new(1, -38, 0, 7)
pickerClose.BackgroundColor3 = UI_BLACK
pickerClose.Text = "×"
pickerClose.TextColor3 = UI_YELLOW
pickerClose.Font = Enum.Font.GothamBold
pickerClose.TextSize = 19
pickerClose.BorderSizePixel = 0
pickerClose.ZIndex = 21
pickerClose.Parent = picker

local pickerCloseCorner = Instance.new("UICorner")
pickerCloseCorner.CornerRadius = UDim.new(1, 0)
pickerCloseCorner.Parent = pickerClose

local pickerScroll = Instance.new("ScrollingFrame")
pickerScroll.Name = "StyleScroll"
pickerScroll.Size = UDim2.new(1, -20, 1, -50)
pickerScroll.Position = UDim2.fromOffset(10, 45)
pickerScroll.BackgroundColor3 = UI_YELLOW_SOFT
pickerScroll.BorderSizePixel = 0
pickerScroll.ScrollBarThickness = 5
pickerScroll.ScrollBarImageColor3 = UI_BLACK
pickerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
pickerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
pickerScroll.ZIndex = 21
pickerScroll.Parent = picker

local pickerScrollCorner = Instance.new("UICorner")
pickerScrollCorner.CornerRadius = UDim.new(0, 10)
pickerScrollCorner.Parent = pickerScroll

local pickerLayout = Instance.new("UIListLayout")
pickerLayout.Padding = UDim.new(0, 6)
pickerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
pickerLayout.Parent = pickerScroll

local pickerPadding = Instance.new("UIPadding")
pickerPadding.PaddingTop = UDim.new(0, 7)
pickerPadding.PaddingBottom = UDim.new(0, 7)
pickerPadding.PaddingLeft = UDim.new(0, 7)
pickerPadding.PaddingRight = UDim.new(0, 7)
pickerPadding.Parent = pickerScroll

--==================================================*
-- PERFORMANCE PANEL
-- (opens / closes with the PERFORMANCE button)
--==================================================*

do

    local PANEL_W = 300
    local CONTENT_H = 440

    -- The panel is as tall as its content, or as the screen allows (then
    -- the content scrolls).
    local camera = workspace.CurrentCamera
    local screenHeight = camera and camera.ViewportSize.Y or 600
    local PANEL_H = math.clamp(screenHeight - 40, 240, CONTENT_H + 48)

    local panel = Instance.new("Frame")
    panel.Name = "PerformancePanel"
    panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
    panel.Position = UDim2.new(0.5, -PANEL_W // 2, 0.5, -PANEL_H // 2)
    panel.BackgroundColor3 = UI_YELLOW
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.ZIndex = 20
    panel.Parent = gui

    local panelCorner = Instance.new("UICorner")
    panelCorner.CornerRadius = UDim.new(0, 14)
    panelCorner.Parent = panel

    applyGoldTheme(panel, 14, 3, true)

    local panelTitle = Instance.new("TextLabel")
    panelTitle.Size = UDim2.new(1, -60, 0, 35)
    panelTitle.Position = UDim2.fromOffset(12, 5)
    panelTitle.BackgroundTransparency = 1
    panelTitle.Text = "PERFORMANCE"
    panelTitle.TextColor3 = UI_INK
    panelTitle.Font = Enum.Font.GothamBlack
    panelTitle.TextSize = 15
    panelTitle.TextXAlignment = Enum.TextXAlignment.Left
    panelTitle.Parent = panel

    local panelClose = Instance.new("TextButton")
    panelClose.Size = UDim2.fromOffset(30, 30)
    panelClose.Position = UDim2.new(1, -38, 0, 7)
    panelClose.BackgroundColor3 = UI_BLACK
    panelClose.Text = "×"
    panelClose.TextColor3 = UI_YELLOW
    panelClose.Font = Enum.Font.GothamBold
    panelClose.TextSize = 19
    panelClose.BorderSizePixel = 0
    panelClose.Parent = panel

    local panelCloseCorner = Instance.new("UICorner")
    panelCloseCorner.CornerRadius = UDim.new(1, 0)
    panelCloseCorner.Parent = panelClose

    -- Everything else lives in this scrolling area under the title.
    local content = Instance.new("ScrollingFrame")
    content.Name = "Content"
    content.Position = UDim2.fromOffset(0, 40)
    content.Size = UDim2.new(1, 0, 1, -46)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.CanvasSize = UDim2.fromOffset(0, CONTENT_H)
    content.ScrollBarThickness = 4
    content.ScrollBarImageColor3 = UI_BLACK
    content.ScrollingDirection = Enum.ScrollingDirection.Y
    content.Parent = panel

    -- Button that opens / closes the panel (inside the main window).
    local perfButton = makeSmallButton(
        "PerformanceButton",
        "PERFORMANCE",
        10,
        UI_BLACK_SOFT,
        390,
        340,
        UI_YELLOW
    )

    perfButton.TextSize = 11

    perfButton.MouseButton1Click:Connect(function()

        panel.Visible = not panel.Visible

    end)

    panelClose.MouseButton1Click:Connect(function()

        panel.Visible = false

    end)

    -- When do the particles and glows appear?
    --   shoot = when you shoot (ray + muzzle), as before
    --   hold  = while you hold the knife (on the knife, no ray effects)
    --   both  = both of the above
    local modeLabel = Instance.new("TextLabel")
    modeLabel.Size = UDim2.new(1, -20, 0, 14)
    modeLabel.Position = UDim2.fromOffset(10, 0)
    modeLabel.BackgroundTransparency = 1
    modeLabel.Text = "EFFECTS APPEAR WHEN:"
    modeLabel.TextColor3 = UI_INK
    modeLabel.Font = Enum.Font.GothamBold
    modeLabel.TextSize = 11
    modeLabel.TextXAlignment = Enum.TextXAlignment.Left
    modeLabel.Parent = content

    local MODE_OPTIONS = {
        { key = "shoot", text = "SHOOT" },
        { key = "hold", text = "HOLD KNIFE" },
        { key = "both", text = "BOTH" }
    }

    local MODE_STATUS = {
        shoot = "Effects: when you shoot.",
        hold = "Effects: while you hold the knife (no ray effects).",
        both = "Effects: while you hold the knife and when you shoot."
    }

    local modeButtons = {}

    local function updateModeUI()

        for key, button in pairs(modeButtons) do

            local selected = Perf.mode == key

            button.BackgroundColor3 =
                selected and UI_BLACK or UI_GRAY

            button.TextColor3 =
                selected and UI_YELLOW or UI_INK

        end

    end

    for index, option in ipairs(MODE_OPTIONS) do

        local button = Instance.new("TextButton")
        button.Name = "Mode_" .. option.key
        button.Size = UDim2.fromOffset(90, 28)
        button.Position = UDim2.fromOffset(10 + (index - 1) * 95, 16)
        button.BorderSizePixel = 0
        button.Text = option.text
        button.TextColor3 = UI_INK
        button.Font = Enum.Font.GothamBold
        button.TextSize = 10
        button.Parent = content

        local modeCorner = Instance.new("UICorner")
        modeCorner.CornerRadius = UDim.new(0, 10)
        modeCorner.Parent = button

        modeButtons[option.key] = button

        button.MouseButton1Click:Connect(function()

            Perf.mode = option.key
            updateModeUI()
            persist()

            status.Text = MODE_STATUS[option.key]

        end)

    end

    updateModeUI()

    -- The two switches that were in the main window now live here.
    for row, button in ipairs({ effectsButton, uiAnimButton }) do

        button.Size = UDim2.fromOffset(PANEL_W - 20, 30)
        button.Position = UDim2.fromOffset(10, 50 + (row - 1) * 34)
        button.TextSize = 11
        button.Parent = content

    end

    local lightsButton = makeSmallButton(
        "LightsButton", "", 10, UI_BLACK, 118, PANEL_W - 20, UI_YELLOW
    )

    local muzzleButton = makeSmallButton(
        "MuzzleButton", "", 10, UI_BLACK, 152, PANEL_W - 20, UI_YELLOW
    )

    local strictButton = makeSmallButton(
        "StrictButton", "", 10, UI_BLACK, 186, PANEL_W - 20, UI_YELLOW
    )

    local trailButton = makeSmallButton(
        "TrailButton", "", 10, UI_BLACK, 220, PANEL_W - 20, UI_YELLOW
    )

    for _, button in ipairs({
        lightsButton, muzzleButton, strictButton, trailButton
    }) do

        button.Size = UDim2.fromOffset(PANEL_W - 20, 30)
        button.TextSize = 11
        button.Parent = content

    end

    local function setToggle(button, label, enabled)

        button.Text = label .. (enabled and ": ON" or ": OFF")
        button.BackgroundColor3 = enabled and UI_BLACK or UI_GRAY
        button.TextColor3 = enabled and UI_YELLOW or UI_INK

    end

    local function updatePerfUI()

        setToggle(lightsButton, "GLOW LIGHTS", Perf.lights)
        setToggle(muzzleButton, "MUZZLE BURST", Perf.muzzle)
        setToggle(strictButton, "ONLY GAME RAY", Perf.strict)
        setToggle(trailButton, "KNIFE TRAIL", Perf.trail)

    end

    updatePerfUI()

    lightsButton.MouseButton1Click:Connect(function()

        Perf.lights = not Perf.lights
        updatePerfUI()
        persist()

        status.Text = Perf.lights
            and "Glow lights enabled."
            or "Glow lights disabled (less lag)."

    end)

    muzzleButton.MouseButton1Click:Connect(function()

        Perf.muzzle = not Perf.muzzle
        updatePerfUI()
        persist()

        status.Text = Perf.muzzle
            and "Muzzle burst enabled."
            or "Muzzle burst disabled."

    end)

    strictButton.MouseButton1Click:Connect(function()

        Perf.strict = not Perf.strict
        updatePerfUI()
        persist()

        status.Text = Perf.strict
            and "Only the game's ray (CustomBeam) is recoloured."
            or "Any ray near your knife is recoloured (not other scripts' effects)."

    end)

    trailButton.MouseButton1Click:Connect(function()

        Perf.trail = not Perf.trail
        updatePerfUI()
        persist()

        status.Text = Perf.trail
            and "Knife trail enabled (while you hold the knife)."
            or "Knife trail disabled."

    end)

    -- Slider: drag the bar (mouse or touch). The value is saved when you
    -- let go. The panel does not scroll while you drag a slider.
    local function makeSlider(y, label, key)

        local text = Instance.new("TextLabel")
        text.Size = UDim2.new(1, -20, 0, 18)
        text.Position = UDim2.fromOffset(10, y)
        text.BackgroundTransparency = 1
        text.TextColor3 = UI_INK
        text.Font = Enum.Font.GothamBold
        text.TextSize = 11
        text.TextXAlignment = Enum.TextXAlignment.Left
        text.Parent = content

        local track = Instance.new("TextButton")
        track.Size = UDim2.new(1, -20, 0, 26)
        track.Position = UDim2.fromOffset(10, y + 20)
        track.BackgroundTransparency = 1
        track.Text = ""
        track.AutoButtonColor = false
        track.Parent = content

        local barBack = Instance.new("Frame")
        barBack.Size = UDim2.new(1, 0, 0, 6)
        barBack.Position = UDim2.new(0, 0, 0.5, -3)
        barBack.BackgroundColor3 = Color3.fromRGB(58, 58, 58)
        barBack.BorderSizePixel = 0
        barBack.Parent = track

        local barCorner = Instance.new("UICorner")
        barCorner.CornerRadius = UDim.new(1, 0)
        barCorner.Parent = barBack

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = UI_BLACK
        fill.BorderSizePixel = 0
        fill.Parent = barBack

        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = fill

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(16, 16)
        knob.BackgroundColor3 = UI_BLACK_SOFT
        knob.BorderSizePixel = 0
        knob.Parent = barBack

        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(1, 0)
        knobCorner.Parent = knob

        local function render()

            local value = Perf[key]

            text.Text = label .. ": " .. math.floor(value * 100 + 0.5) .. "%"
            fill.Size = UDim2.new(value, 0, 1, 0)
            knob.Position = UDim2.new(value, -8, 0.5, -8)

        end

        local sliding = false

        local function update(x)

            local width = track.AbsoluteSize.X

            if width <= 0 then
                return
            end

            local value = math.clamp(
                (x - track.AbsolutePosition.X) / width,
                0,
                1
            )

            Perf[key] = math.floor(value * 20 + 0.5) / 20

            render()

        end

        track.InputBegan:Connect(function(input)

            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then

                sliding = true
                content.ScrollingEnabled = false
                update(input.Position.X)

            end

        end)

        UserInputService.InputChanged:Connect(function(input)

            if sliding
                and (
                    input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch
                ) then

                update(input.Position.X)

            end

        end)

        UserInputService.InputEnded:Connect(function(input)

            if sliding
                and (
                    input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch
                ) then

                sliding = false
                content.ScrollingEnabled = true
                persist()

            end

        end)

        render()

    end

    makeSlider(258, "PARTICLES", "particles")
    makeSlider(308, "GLOW BRIGHTNESS", "glow")
    makeSlider(358, "TRAIL LENGTH", "trailLength")

    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.new(1, -20, 0, 28)
    hint.Position = UDim2.fromOffset(10, 408)
    hint.BackgroundTransparency = 1
    hint.Text = "Lower values = less lag. PARTICLES or GLOW at 0% turn that part off."
    hint.TextColor3 = UI_DARK_GOLD
    hint.Font = Enum.Font.Gotham
    hint.TextSize = 10
    hint.TextWrapped = true
    hint.Parent = content

end

--==================================================*
-- STYLE EFFECTS (RAINBOW / PARTICLES / GLOW)
--==================================================*

local Fx = (function()

    local Debris = game:GetService("Debris")

    local module = {}

    -- Replaced by the ray watcher (debug panel) when DEBUG_EFFECTS is on.
    module.log = function() end

    ----------------------------------------------------
    -- RAINBOW (animated colour for beams / trails / parts)
    ----------------------------------------------------

    local rainbowEffects = setmetatable({}, { __mode = "k" })
    module.rainbowEffects = rainbowEffects

    local function makeRainbowSequence(offset)

        local keypoints = {}
        local steps = 8

        for index = 0, steps do

            local position = index / steps

            table.insert(
                keypoints,
                ColorSequenceKeypoint.new(
                    position,
                    Color3.fromHSV((offset + position) % 1, 1, 1)
                )
            )

        end

        return ColorSequence.new(keypoints)

    end

    module.makeRainbowSequence = makeRainbowSequence

    RunService.Heartbeat:Connect(function()

        if CURRENT_STYLE ~= "RainbowScope"
            or not effectsEnabled
            or next(rainbowEffects) == nil then

            return

        end

        local offset = (os.clock() * 0.6) % 1
        local sequence = makeRainbowSequence(offset)
        local solid = Color3.fromHSV(offset, 1, 1)

        for object in pairs(rainbowEffects) do

            if object.Parent then

                if object:IsA("BasePart") then
                    object.Color = solid
                else
                    object.Color = sequence
                end

            else

                rainbowEffects[object] = nil

            end

        end

    end)

    ----------------------------------------------------
    -- RAINBOW (animated gradient for the UI buttons)
    ----------------------------------------------------

    local RAINBOW_UI_SEQUENCE = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 70, 70)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 160, 50)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 235, 60)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(80, 230, 110)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(70, 170, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(170, 100, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 70, 70))
    })

    local uiGradients = {}

    function module.attachRainbowUI(guiObject)

        local gradient = Instance.new("UIGradient")
        gradient.Color = RAINBOW_UI_SEQUENCE
        gradient.Parent = guiObject

        table.insert(uiGradients, gradient)

        return gradient

    end

    RunService.RenderStepped:Connect(function()

        if not uiAnimEnabled then
            return
        end

        local rotation = (os.clock() * 70) % 360

        for _, gradient in ipairs(uiGradients) do

            if gradient.Enabled and gradient.Parent then
                gradient.Rotation = rotation
            end

        end

    end)

    ----------------------------------------------------
    -- PARTICLES / GLOW PER STYLE
    --
    -- Everything here is drawn by this script with its own
    -- objects: a transparent anchored part that holds the
    -- particle emitters, the lights and a glow beam. Nothing
    -- depends on the ray of the game except where the line
    -- starts and ends.
    ----------------------------------------------------

    local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
    local SOFT = "rbxasset://textures/particles/smoke_main.dds"

    local rgb = Color3.fromRGB

    local V3 = Vector3.new
    local NR = NumberRange.new

    -- One profile per effect. A style uses the profile named like its
    -- FxProfile field (or like the style itself).
    --   Palette            one entry per particle layer:
    --                      { colour or ColorSequence, texture, light
    --                        emission, overrides }
    --                      overrides (optional): Size0, Size1, Life,
    --                      Speed, Accel, Drag, Twinkle (grows and shrinks
    --                      like a star)
    --   Size0 / Size1      particle size at birth / death (studs)
    --   Life / Speed       NumberRange
    --   Accel / Drag       movement of the particles
    --   Density / Max      particles per stud of ray / maximum per shot
    --   Glow...            colour, width, transparency, light brightness
    --                      and light range of the glow (no Glow = no glow)
    --   GlowGradient       ColorSequence for the glow beam (optional)
    --   Core               bright thin line inside the glow (optional)
    --   Trail              ColorSequence of the knife trail (optional)
    --   BeamLightEmission  makes the ray of the game glow too
    -- Everything that is not written takes the value of QueenBee Scope V2
    -- (see PROFILE_DEFAULTS below).
    local RAINBOW = BeamGradients.blend(
        rgb(255, 60, 60), rgb(255, 170, 0), rgb(255, 240, 0),
        rgb(60, 230, 90), rgb(0, 200, 255), rgb(90, 110, 255),
        rgb(200, 80, 255)
    )

    local GALAXY = BeamGradients.blend(
        rgb(150, 70, 255), rgb(60, 110, 255), rgb(255, 110, 220)
    )

    local PROFILES = {

        SnowScope = {
            Palette = {
                { rgb(255, 255, 255), SPARK, 0.8 },
                { rgb(150, 220, 255), SPARK, 0.8 },
                { rgb(235, 248, 255), SOFT, 0.3, {
                    Size0 = 0.45, Size1 = 0.15,
                    Life = NR(1.4, 2.2), Speed = NR(0.5, 1.5),
                    Accel = V3(0, -2, 0), Drag = 1
                } }
            },
            Size0 = 0.7, Size1 = 0,
            Life = NR(0.9, 1.6), Speed = NR(1, 3),
            Accel = V3(0, -3, 0), Drag = 1,
            Density = 0.9, Max = 90,
            Glow = rgb(150, 220, 255),
            GlowWidth = 2.6, GlowTransparency = 0.55,
            Core = rgb(235, 250, 255),
            Trail = BeamGradients.blend(rgb(255, 255, 255), rgb(150, 220, 255)),
            BeamLightEmission = 1
        },

        BloodScope = {
            Palette = {
                { rgb(235, 0, 0), SOFT, 0 },
                { rgb(90, 0, 0), SOFT, 0 },
                { rgb(255, 60, 60), SPARK, 0.5, {
                    Size0 = 0.35, Size1 = 0.05,
                    Life = NR(0.5, 0.9), Speed = NR(3, 8)
                } },
                { rgb(120, 0, 0), SOFT, 0, {
                    Size0 = 0.9, Size1 = 0.5,
                    Life = NR(1.0, 1.6), Speed = NR(0.5, 2),
                    Accel = V3(0, 1, 0), Drag = 2
                } }
            },
            Size0 = 0.6, Size1 = 0.15,
            Life = NR(0.6, 1.1), Speed = NR(2, 6),
            Accel = V3(0, -18, 0), Drag = 0,
            Density = 0.8, Max = 80,
            Glow = rgb(220, 20, 60),
            GlowTransparency = 0.75, GlowBrightness = 2,
            Core = rgb(255, 150, 150),
            Trail = BeamGradients.blend(rgb(235, 0, 0), rgb(70, 0, 0))
        },

        BeeScope = {
            Palette = {
                { rgb(255, 210, 0), SPARK, 0.3 },
                { rgb(255, 160, 0), SOFT, 0.1 },
                { rgb(25, 25, 25), SOFT, 0 },
                { rgb(255, 235, 130), SPARK, 0.6, {
                    Size0 = 0.3, Size1 = 0.05,
                    Life = NR(1.2, 1.9), Speed = NR(0.5, 2), Twinkle = true
                } }
            },
            Size0 = 0.55, Size1 = 0.15,
            Density = 0.8, Max = 80,
            Glow = rgb(255, 176, 0),
            Core = rgb(255, 240, 170),
            Trail = BeamGradients.stripes(
                rgb(255, 200, 0), rgb(15, 15, 15), 6
            )
        },

        -- QueenBee Scope, V2 and V3
        QueenBee = {
            Palette = {
                { rgb(255, 210, 0), SPARK, 0.5 },
                { rgb(20, 20, 20), SOFT, 0 },
                { rgb(255, 235, 120), SOFT, 0.4, {
                    Size0 = 0.35, Size1 = 0.1,
                    Life = NR(1.4, 2.2), Speed = NR(0.5, 1.5),
                    Accel = V3(0, 1, 0), Drag = 1
                } }
            },
            Glow = rgb(255, 200, 0),
            Core = rgb(255, 245, 180),
            Trail = BeamGradients.stripes(
                rgb(255, 200, 0), rgb(15, 15, 15), 6
            )
        },

        Grief = {
            Palette = {
                { rgb(255, 25, 25), SPARK, 0.4 },
                { rgb(120, 0, 0), SOFT, 0 },
                { rgb(35, 0, 0), SOFT, 0, {
                    Size0 = 0.8, Size1 = 0.3,
                    Life = NR(1.2, 1.8), Speed = NR(0.5, 2),
                    Accel = V3(0, -2, 0), Drag = 1
                } },
                { rgb(255, 130, 130), SPARK, 0.5, {
                    Size0 = 0.3, Size1 = 0,
                    Life = NR(0.5, 1.0), Speed = NR(3, 7)
                } }
            },
            Size0 = 0.65, Size1 = 0.1,
            Life = NR(0.7, 1.3), Speed = NR(2, 6),
            Accel = V3(0, 1, 0), Drag = 1.5,
            Max = 100,
            Glow = rgb(255, 30, 30),
            GlowWidth = 2.2, GlowTransparency = 0.6,
            Core = rgb(255, 170, 170),
            Trail = BeamGradients.blend(rgb(255, 30, 30), rgb(60, 0, 0))
        },

        Cinna = {
            Palette = {
                { rgb(255, 255, 255), SPARK, 0.7 },
                { rgb(135, 206, 250), SPARK, 0.6 },
                { rgb(255, 255, 255), SOFT, 0.35, {
                    Size0 = 0.7, Size1 = 0.3,
                    Life = NR(1.2, 1.9), Speed = NR(0.5, 1.5),
                    Accel = V3(0, 1, 0), Drag = 1
                } }
            },
            Size0 = 0.65, Size1 = 0,
            Life = NR(0.9, 1.5), Speed = NR(1, 3),
            Accel = V3(0, -2, 0), Drag = 1,
            Max = 90,
            Glow = rgb(135, 206, 250),
            GlowWidth = 2.4, GlowTransparency = 0.55,
            Core = rgb(255, 255, 255),
            Trail = BeamGradients.blend(rgb(255, 255, 255), rgb(135, 206, 250)),
            BeamLightEmission = 1
        },

        RedScope = {
            Palette = {
                { rgb(255, 40, 40), SPARK, 0.6 },
                { rgb(255, 120, 30), SPARK, 0.5, {
                    Size0 = 0.45, Size1 = 0,
                    Life = NR(0.9, 1.6), Speed = NR(3, 7),
                    Accel = V3(0, 6, 0)
                } },
                { rgb(60, 0, 0), SOFT, 0 }
            },
            Glow = rgb(255, 40, 40),
            Core = rgb(255, 200, 170),
            Trail = BeamGradients.blend(rgb(255, 60, 40), rgb(80, 0, 0))
        },

        BlueScope = {
            Palette = {
                { rgb(60, 110, 255), SPARK, 0.6 },
                { rgb(130, 205, 255), SPARK, 0.9, {
                    Size0 = 0.4, Size1 = 0,
                    Life = NR(0.4, 0.8), Speed = NR(4, 9), Drag = 3
                } },
                { rgb(10, 25, 80), SOFT, 0 }
            },
            Glow = rgb(50, 100, 255),
            Core = rgb(190, 225, 255),
            Trail = BeamGradients.blend(rgb(110, 170, 255), rgb(15, 40, 130))
        },

        Purple = {
            Palette = {
                { rgb(170, 70, 255), SPARK, 0.6 },
                { rgb(255, 130, 255), SPARK, 0.7, {
                    Size0 = 0.4, Size1 = 0,
                    Life = NR(1.0, 1.7), Speed = NR(1, 3), Twinkle = true
                } },
                { rgb(50, 0, 90), SOFT, 0 }
            },
            Accel = V3(0, 3, 0),
            Glow = rgb(150, 60, 240),
            Core = rgb(235, 200, 255),
            Trail = BeamGradients.blend(rgb(200, 110, 255), rgb(60, 0, 110))
        },

        VoidScope = {
            Palette = {
                { rgb(255, 255, 255), SPARK, 0.5, {
                    Size0 = 0.35, Size1 = 0, Speed = NR(1, 3)
                } },
                { rgb(25, 0, 45), SOFT, 0, {
                    Size0 = 0.9, Size1 = 0.4,
                    Life = NR(1.0, 1.8), Speed = NR(0.5, 2),
                    Accel = V3(0, 0, 0), Drag = 3
                } },
                { rgb(120, 60, 200), SOFT, 0.2 }
            },
            Glow = rgb(110, 40, 190),
            GlowTransparency = 0.78,
            Core = rgb(255, 255, 255),
            Trail = BeamGradients.blend(rgb(170, 110, 255), rgb(5, 0, 12))
        },

        Rosescope = {
            Palette = {
                { rgb(255, 120, 175), SOFT, 0.2, {
                    Size0 = 0.6, Size1 = 0.3,
                    Life = NR(1.2, 2.0), Speed = NR(1, 3),
                    Accel = V3(0, -2, 0), Drag = 1
                } },
                { rgb(255, 190, 215), SPARK, 0.6 },
                { rgb(255, 60, 130), SPARK, 0.5 }
            },
            Glow = rgb(255, 105, 180),
            Core = rgb(255, 225, 240),
            Trail = BeamGradients.blend(rgb(255, 150, 200), rgb(200, 30, 110))
        },

        WhiteScope = {
            Palette = {
                { rgb(255, 255, 255), SPARK, 0.9 },
                { rgb(215, 225, 235), SOFT, 0.3 },
                { rgb(255, 255, 255), SPARK, 0.8, {
                    Size0 = 0.4, Size1 = 0,
                    Life = NR(1.0, 1.7), Speed = NR(1, 3), Twinkle = true
                } }
            },
            Glow = rgb(235, 240, 255),
            Core = rgb(255, 255, 255),
            Trail = BeamGradients.blend(rgb(255, 255, 255), rgb(170, 180, 200))
        },

        GhostScope = {
            Palette = {
                { rgb(200, 240, 255), SOFT, 0.6, {
                    Size0 = 0.9, Size1 = 0.2,
                    Life = NR(1.2, 2.0), Speed = NR(0.5, 2),
                    Accel = V3(0, 2.5, 0), Drag = 2
                } },
                { rgb(255, 255, 255), SPARK, 0.6, {
                    Size0 = 0.45, Size1 = 0, Twinkle = true
                } },
                { rgb(140, 200, 230), SOFT, 0.2 }
            },
            Glow = rgb(170, 225, 255),
            GlowTransparency = 0.78,
            Core = rgb(255, 255, 255),
            Trail = BeamGradients.blend(rgb(230, 250, 255), rgb(120, 190, 230))
        },

        YellowScope = {
            Palette = {
                { rgb(255, 240, 40), SPARK, 0.7 },
                { rgb(255, 170, 0), SPARK, 0.5, {
                    Size0 = 0.4, Size1 = 0,
                    Life = NR(0.5, 0.9), Speed = NR(3, 7)
                } },
                { rgb(255, 255, 200), SOFT, 0.6, {
                    Size0 = 0.4, Size1 = 0.1
                } }
            },
            Glow = rgb(255, 230, 0),
            Core = rgb(255, 255, 210),
            Trail = BeamGradients.blend(rgb(255, 245, 90), rgb(255, 150, 0))
        },

        CuteScope = {
            Palette = {
                { rgb(255, 150, 210), SPARK, 0.6, { Twinkle = true } },
                { rgb(170, 225, 255), SPARK, 0.6, { Twinkle = true } },
                { rgb(255, 255, 255), SOFT, 0.5, {
                    Size0 = 0.5, Size1 = 0.15
                } }
            },
            Glow = rgb(255, 160, 220),
            GlowTransparency = 0.65,
            Core = rgb(255, 255, 255),
            Trail = BeamGradients.blend(
                rgb(255, 160, 215), rgb(190, 230, 255)
            )
        },

        PinkScope = {
            Palette = {
                { rgb(255, 30, 150), SPARK, 0.7 },
                { rgb(255, 120, 200), SPARK, 0.6 },
                { rgb(120, 0, 70), SOFT, 0 }
            },
            Glow = rgb(255, 20, 147),
            Core = rgb(255, 210, 235),
            Trail = BeamGradients.blend(rgb(255, 90, 185), rgb(130, 0, 75))
        },

        GreenScope = {
            Palette = {
                { rgb(60, 255, 120), SPARK, 0.6 },
                { rgb(0, 150, 60), SOFT, 0.1 },
                { rgb(190, 255, 140), SPARK, 0.7, {
                    Size0 = 0.3, Size1 = 0,
                    Life = NR(0.4, 0.8), Speed = NR(4, 8)
                } }
            },
            Glow = rgb(0, 230, 100),
            Core = rgb(210, 255, 225),
            Trail = BeamGradients.blend(rgb(110, 255, 150), rgb(0, 90, 40))
        },

        GalaxyScope = {
            Palette = {
                { GALAXY, SPARK, 0.8, { Size0 = 0.7, Twinkle = true } },
                { rgb(255, 255, 255), SPARK, 1, {
                    Size0 = 0.3,
                    Life = NR(1.0, 1.8), Speed = NR(0.5, 2), Twinkle = true
                } },
                { rgb(60, 20, 130), SOFT, 0.1, {
                    Size0 = 1, Size1 = 0.5
                } }
            },
            Glow = rgb(125, 60, 230),
            GlowGradient = GALAXY,
            Core = rgb(210, 170, 255),
            Trail = GALAXY
        },

        WaterScope = {
            Palette = {
                { rgb(190, 235, 255), SOFT, 0.5, {
                    Size0 = 0.45, Size1 = 0.6,
                    Life = NR(1.0, 1.8), Speed = NR(1, 3),
                    Accel = V3(0, 5, 0), Drag = 2
                } },
                { rgb(0, 170, 255), SPARK, 0.6 },
                { rgb(255, 255, 255), SPARK, 0.8, {
                    Size0 = 0.3, Size1 = 0
                } }
            },
            Glow = rgb(0, 170, 255),
            Core = rgb(200, 240, 255),
            Trail = BeamGradients.blend(rgb(170, 230, 255), rgb(0, 110, 210))
        },

        RainbowScope = {
            Palette = {
                { RAINBOW, SPARK, 0.8 },
                { RAINBOW, SOFT, 0.3, { Size0 = 0.5 } },
                { rgb(255, 255, 255), SPARK, 0.9, {
                    Size0 = 0.3, Size1 = 0, Twinkle = true
                } }
            },
            Glow = rgb(255, 255, 255),
            GlowGradient = RAINBOW,
            Core = rgb(255, 255, 255),
            Trail = RAINBOW
        },

        SeaScope = {
            Palette = {
                { rgb(0, 90, 230), SPARK, 0.6 },
                { rgb(130, 225, 255), SPARK, 0.7 },
                { rgb(255, 255, 255), SOFT, 0.4, {
                    Size0 = 0.4, Size1 = 0.55,
                    Life = NR(1.2, 2.0), Accel = V3(0, 4, 0)
                } }
            },
            Glow = rgb(30, 140, 255),
            Core = rgb(210, 245, 255),
            Trail = BeamGradients.blend(rgb(130, 225, 255), rgb(0, 70, 210))
        },

        GlitchScope = {
            Palette = {
                { BeamGradients.stripes(
                    rgb(160, 50, 255), rgb(0, 255, 230), 5
                ), SPARK, 0.9, {
                    Size0 = 0.5, Size1 = 0.5,
                    Life = NR(0.3, 0.6), Speed = NR(4, 10),
                    Accel = V3(0, 0, 0), Drag = 0
                } },
                { rgb(160, 50, 255), SPARK, 0.8 },
                { rgb(0, 255, 230), SPARK, 0.9, {
                    Size0 = 0.35, Size1 = 0,
                    Life = NR(0.25, 0.5), Speed = NR(6, 12), Drag = 0
                } },
                { rgb(20, 0, 40), SOFT, 0 }
            },
            Glow = rgb(160, 50, 255),
            Core = rgb(0, 255, 230),
            Trail = BeamGradients.stripes(
                rgb(160, 50, 255), rgb(0, 255, 230), 6
            )
        },

        -- GothicScope and VictorianScope: black and dark gray only.
        -- Every LightEmission is 0: with light emission dark colours are
        -- added on top of the screen and become invisible.
        Shadow = {
            Palette = {
                { rgb(0, 0, 0), SOFT, 0, {
                    Size0 = 0.9, Size1 = 0.4,
                    Life = NR(1.0, 1.8), Speed = NR(1, 3),
                    Accel = V3(0, 2, 0)
                } },
                { rgb(26, 26, 28), SOFT, 0 },
                { rgb(52, 52, 55), SPARK, 0, {
                    Size0 = 0.45, Size1 = 0
                } },
                { rgb(82, 82, 86), SPARK, 0, {
                    Size0 = 0.35, Size1 = 0,
                    Life = NR(1.0, 1.7), Speed = NR(1, 3), Twinkle = true
                } }
            },
            Glow = rgb(10, 10, 11),
            GlowEmission = 0,
            GlowWidth = 2.4, GlowTransparency = 0.45,
            Core = rgb(38, 38, 41),
            CoreTransparency = 0.2,
            NoLight = true,
            Trail = BeamGradients.blend(
                rgb(55, 55, 58), rgb(20, 20, 22), rgb(0, 0, 0)
            ),
            TrailEmission = 0,
            BeamLightEmission = 0
        }

    }

    -- Values used when a profile does not write them (the look of
    -- QueenBee Scope V2).
    local PROFILE_DEFAULTS = {
        Size0 = 0.65, Size1 = 0.15,
        Life = NR(0.8, 1.4), Speed = NR(2, 5),
        Accel = V3(0, 2, 0), Drag = 2,
        Density = 1.0, Max = 110,
        GlowWidth = 2, GlowTransparency = 0.7,
        GlowBrightness = 2.5, GlowRange = 16,
        CoreTransparency = 0.35,
        GlowEmission = 1
    }

    for _, profile in pairs(PROFILES) do

        for key, value in pairs(PROFILE_DEFAULTS) do

            if profile[key] == nil then
                profile[key] = value
            end

        end

        -- Longest life of any layer: how long an effect must stay alive.
        local lifeMax = profile.Life.Max

        for _, layer in ipairs(profile.Palette) do

            local overrides = layer[4]

            if overrides and overrides.Life then
                lifeMax = math.max(lifeMax, overrides.Life.Max)
            end

        end

        profile.LifeMax = lifeMax

    end

    -- Used by layers that have no overrides.
    local NO_OVERRIDES = {}

    local MAX_ACTIVE = 8        -- effects alive at the same time
    local MAX_HOSTS = 3         -- trail / bullet effects alive at once
    local LINE_THICKNESS = 0.5  -- emission volume around the ray (studs)
    local STREAM_TIME = 0.35    -- seconds the ray keeps emitting after a shot
    local FOLLOW_TIME = 0.6     -- seconds the effect follows a moving ray
    local HOLD_TIME = 0.4       -- the glow stays at full strength this long
                                -- after the last shot ...
    local GLOW_FADE = 0.5       -- ... and then fades out in this many seconds
    local BURST_GAP = 0.2       -- minimum seconds between two bursts
    local TIP_BURST = 0.4       -- sparks at the end of the ray in every
                                -- burst (share of the particles of the line)

    local function getProfile()

        local style = StyleByName[CURRENT_STYLE]

        local key = style and style.FxProfile or CURRENT_STYLE

        return PROFILES[key]

    end

    module.getProfile = getProfile

    -- Objects parented to the camera are drawn like any other object but
    -- only exist on this client.
    local function effectParent()

        return workspace.CurrentCamera or workspace

    end

    local function newAnchor(position, size)

        local part = Instance.new("Part")
        part.Name = "ASTROXD_FX"
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Transparency = 1
        part.Size = size
        part.CFrame = CFrame.new(position)

        return part

    end

    local function newEmitter(profile, palette, parent)

        -- Optional values of this layer (palette[4]) win over the profile.
        local layer = palette[4] or NO_OVERRIDES
        local size0 = layer.Size0 or profile.Size0
        local size1 = layer.Size1 or profile.Size1

        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "ASTROXD_Particles"
        emitter.Texture = palette[2]

        if typeof(palette[1]) == "ColorSequence" then
            emitter.Color = palette[1]
        else
            emitter.Color = ColorSequence.new(palette[1])
        end

        if layer.Twinkle then

            -- Grows and shrinks like a star.
            emitter.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.3, size0),
                NumberSequenceKeypoint.new(0.6, size0 * 0.4),
                NumberSequenceKeypoint.new(0.8, size0),
                NumberSequenceKeypoint.new(1, 0)
            })

        else

            emitter.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, size0),
                NumberSequenceKeypoint.new(1, size1)
            })

        end

        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.7, 0.3),
            NumberSequenceKeypoint.new(1, 1)
        })

        emitter.Lifetime = layer.Life or profile.Life
        emitter.Speed = layer.Speed or profile.Speed
        emitter.Acceleration = layer.Accel or profile.Accel
        emitter.Drag = layer.Drag or profile.Drag
        emitter.LightEmission = palette[3]
        emitter.LightInfluence = 0
        emitter.SpreadAngle = Vector2.new(180, 180)
        emitter.Rotation = NumberRange.new(0, 360)
        emitter.RotSpeed = NumberRange.new(-120, 120)
        emitter.Rate = 0

        if parent:IsA("BasePart") then

            emitter.Shape = Enum.ParticleEmitterShape.Box
            emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume

        end

        emitter.Parent = parent

        return emitter

    end

    ----------------------------------------------------
    -- PERFORMANCE SCALING (PERFORMANCE panel)
    ----------------------------------------------------

    -- Particle amount: 0 = none, otherwise at least 1.
    local function scaledCount(amount)

        local factor = Perf.particles

        if factor <= 0 or amount <= 0 then
            return 0
        end

        return math.max(1, math.floor(amount * factor + 0.5))

    end

    -- Transparency of the glow beam for the brightness of the panel.
    local function glowTransparency(profile, base)

        base = base or profile.GlowTransparency or 1

        return math.clamp(1 - (1 - base) * Perf.glow, 0, 1)

    end

    -- Particles per emitter for a ray of this length.
    local function lineShare(profile, length)

        local total = scaledCount(
            math.clamp(
                math.floor(length * profile.Density),
                8,
                profile.Max
            )
        )

        if total <= 0 then
            return 0
        end

        return math.max(1, math.floor(total / #profile.Palette))

    end

    local function burst(entry)

        entry.lastBurst = os.clock()

        if entry.share <= 0 then
            return
        end

        for _, emitter in ipairs(entry.emitters) do
            emitter:Emit(entry.share)
        end

        -- Sparks where the ray ends.
        if entry.tipEmitters then

            local count = math.max(1, math.ceil(entry.share * TIP_BURST))

            for _, emitter in ipairs(entry.tipEmitters) do
                emitter:Emit(count)
            end

        end

    end

    ----------------------------------------------------
    -- ACTIVE EFFECTS (follow the ray, hold, fade, clean up)
    --
    -- A series of shots (held fire, or another script that shoots a
    -- lot) keeps ONE line effect and ONE muzzle effect alive and
    -- updates them, so the glow stays steady instead of blinking and
    -- the particles do not pile up.
    ----------------------------------------------------

    local active = {}
    local lineEntry = nil
    local muzzleEntry = nil

    local function finish(entry)

        if lineEntry == entry then
            lineEntry = nil
        end

        if muzzleEntry == entry then
            muzzleEntry = nil
        end

        for _, object in ipairs(entry.cleanup) do
            pcall(object.Destroy, object)
        end

    end

    local function track(entry)

        table.insert(active, entry)

        while #active > MAX_ACTIVE do
            finish(table.remove(active, 1))
        end

    end

    RunService.Heartbeat:Connect(function()

        if #active == 0 then
            return
        end

        -- BEAM EFFECTS switched off: remove everything right away.
        if not effectsEnabled then

            for index = #active, 1, -1 do
                finish(table.remove(active, index))
            end

            return

        end

        local now = os.clock()

        for index = #active, 1, -1 do

            local entry = active[index]
            local idle = now - entry.lastTouch

            if idle >= entry.tail
                or (entry.part and not entry.part.Parent) then

                finish(entry)
                table.remove(active, index)

            else

                -- Follow the ray of the game while it is still moving.
                local source = entry.source

                if source
                    and now - entry.sourceTime < FOLLOW_TIME
                    and source.Parent
                    and source.Enabled then

                    local attachment0 = source.Attachment0
                    local attachment1 = source.Attachment1

                    if attachment0 and attachment1 then

                        entry.setLine(
                            attachment0.WorldPosition,
                            attachment1.WorldPosition
                        )

                    end

                end

                -- Glow and lights: full strength while the shots keep
                -- coming, fade out afterwards. The particles keep going.
                local alpha = math.clamp(
                    (idle - entry.hold) / entry.fade,
                    0,
                    1
                )

                if entry.beams then

                    for _, item in ipairs(entry.beams) do

                        local beam = item.beam

                        if alpha >= 1 then

                            if beam.Enabled then
                                beam.Enabled = false
                            end

                        else

                            if not beam.Enabled then
                                beam.Enabled = true
                            end

                            local base = glowTransparency(
                                entry.profile,
                                item.base
                            )

                            local value = base + (1 - base) * alpha

                            if math.abs(value - item.last) > 0.01 then

                                item.last = value

                                beam.Transparency =
                                    NumberSequence.new(value)

                            end

                        end

                    end

                end

                for _, item in ipairs(entry.lights) do

                    item.light.Brightness =
                        item.base * Perf.glow * (1 - alpha)

                end

                if entry.streamUntil and now >= entry.streamUntil then

                    entry.streamUntil = nil

                    for _, emitter in ipairs(entry.emitters) do
                        emitter.Rate = 0
                    end

                end

            end

        end

    end)

    ----------------------------------------------------
    -- DRAW: A LINE (the ray) / A HOST (trail, bullet) / MUZZLE
    ----------------------------------------------------

    -- Particles along the whole ray, a glow beam around it and a few
    -- lights spread along it.
    local function drawLine(profile, p0, p1, source)

        local now = os.clock()
        local length = (p1 - p0).Magnitude
        local entry = lineEntry

        -- Another shot of the same series: move the effect to the new ray.
        if entry then

            if entry.profile == profile
                and entry.part.Parent
                and now - entry.lastTouch < entry.hold + entry.fade then

                entry.lastTouch = now
                entry.source = source
                entry.sourceTime = now
                entry.setLine(p0, p1)
                entry.share = lineShare(profile, length)
                entry.streamUntil = now + STREAM_TIME

                for _, emitter in ipairs(entry.emitters) do
                    emitter.Rate = entry.share
                end

                if now - entry.lastBurst >= BURST_GAP then
                    burst(entry)
                end

                return

            end

            -- Other style, or it already faded: remove it.
            entry.tail = 0

        end

        local part = newAnchor(
            (p0 + p1) / 2,
            Vector3.new(LINE_THICKNESS, LINE_THICKNESS, length)
        )

        entry = {
            kind = "line",
            profile = profile,
            born = now,
            lastTouch = now,
            lastBurst = now,
            hold = HOLD_TIME,
            fade = GLOW_FADE,
            tail = math.max(profile.LifeMax + 0.3, HOLD_TIME + GLOW_FADE),
            part = part,
            source = source,
            sourceTime = now,
            streamUntil = now + STREAM_TIME,
            beams = {},
            share = lineShare(profile, length),
            points = {},
            lights = {},
            emitters = {},
            cleanup = { part }
        }

        -- Attachments inside the part. t = 0 is the start of the ray,
        -- t = 1 its end; setLine keeps them in place.
        local function addPoint(t)

            local attachment = Instance.new("Attachment")
            attachment.Name = "ASTROXD_Point"
            attachment.Parent = part

            table.insert(entry.points, {
                attachment = attachment,
                t = t
            })

            return attachment

        end

        function entry.setLine(newP0, newP1)

            local newLength = (newP1 - newP0).Magnitude

            if newLength < 0.5 then
                return
            end

            part.Size = Vector3.new(
                LINE_THICKNESS,
                LINE_THICKNESS,
                newLength
            )

            part.CFrame = CFrame.lookAt(
                (newP0 + newP1) / 2,
                newP1
            )

            for _, point in ipairs(entry.points) do

                point.attachment.Position = Vector3.new(
                    0,
                    0,
                    (0.5 - point.t) * newLength
                )

            end

        end

        if profile.Glow and Perf.glow > 0 then

            -- The wide soft glow and (if the profile has one) a thin bright
            -- core inside it. Both fade out together.
            local function addGlowBeam(name, color, width, base)

                local beam = Instance.new("Beam")
                beam.Name = name
                beam.Attachment0 = addPoint(0)
                beam.Attachment1 = addPoint(1)
                beam.Color = color
                beam.Width0 = width
                beam.Width1 = width
                beam.LightEmission = profile.GlowEmission
                beam.LightInfluence = 0
                beam.FaceCamera = true
                beam.Segments = 1

                local item = {
                    beam = beam,
                    base = base,
                    last = glowTransparency(profile, base)
                }

                beam.Transparency = NumberSequence.new(item.last)
                beam.Parent = part

                table.insert(entry.beams, item)

            end

            addGlowBeam(
                "ASTROXD_Glow",
                profile.GlowGradient or ColorSequence.new(profile.Glow),
                profile.GlowWidth,
                profile.GlowTransparency
            )

            if profile.Core then

                addGlowBeam(
                    "ASTROXD_Core",
                    ColorSequence.new(profile.Core),
                    math.max(0.3, profile.GlowWidth * 0.3),
                    profile.CoreTransparency
                )

            end

            -- Point lights are the heaviest part of the glow: few of them.
            if Perf.lights and not profile.NoLight then

                local lightCount = math.clamp(
                    math.ceil(length / 20),
                    1,
                    4
                )

                for index = 1, lightCount do

                    local light = Instance.new("PointLight")
                    light.Name = "ASTROXD_Light"
                    light.Color = profile.Glow
                    light.Brightness = profile.GlowBrightness * Perf.glow
                    light.Range = profile.GlowRange
                    light.Shadows = false
                    light.Parent = addPoint((index - 0.5) / lightCount)

                    table.insert(entry.lights, {
                        light = light,
                        base = profile.GlowBrightness
                    })

                end

            end

        end

        -- Where the ray ends (sparks fly from here when it hits).
        local tip = addPoint(1)

        entry.setLine(p0, p1)

        part.Parent = effectParent()

        for _, palette in ipairs(profile.Palette) do

            local emitter = newEmitter(profile, palette, part)
            emitter.Rate = entry.share

            table.insert(entry.emitters, emitter)

        end

        entry.tipEmitters = {}

        for _, palette in ipairs(profile.Palette) do

            table.insert(
                entry.tipEmitters,
                newEmitter(profile, palette, tip)
            )

        end

        burst(entry)

        lineEntry = entry

        Debris:AddItem(part, 120)
        track(entry)

        module.log(string.format(
            "FX line: %.0f studs, %d particles, %d lights",
            length,
            entry.share * #profile.Palette,
            #entry.lights
        ))

    end

    -- Last time a trail / bullet part got its effect.
    local hostDrawn = setmetatable({}, { __mode = "k" })

    -- Trails and bullet parts: particles that follow the object.
    local function drawHost(profile, host)

        local now = os.clock()

        if hostDrawn[host] and now - hostDrawn[host] < 0.5 then
            return
        end

        local hosts = 0

        for _, other in ipairs(active) do

            if other.kind == "host" then
                hosts += 1
            end

        end

        if hosts >= MAX_HOSTS then
            return
        end

        hostDrawn[host] = now

        local entry = {
            kind = "host",
            profile = profile,
            born = now,
            lastTouch = now,
            lastBurst = now,
            hold = 0,
            fade = GLOW_FADE,
            tail = profile.LifeMax + 0.8,
            streamUntil = now + 0.7,
            share = scaledCount(4),
            points = {},
            lights = {},
            emitters = {},
            cleanup = {}
        }

        for _, palette in ipairs(profile.Palette) do

            local emitter = newEmitter(profile, palette, host)
            emitter.Rate = scaledCount(14)

            table.insert(entry.emitters, emitter)
            table.insert(entry.cleanup, emitter)

        end

        burst(entry)

        if profile.Glow and Perf.glow > 0 and Perf.lights
            and not profile.NoLight then

            local light = Instance.new("PointLight")
            light.Name = "ASTROXD_Light"
            light.Color = profile.Glow
            light.Brightness = profile.GlowBrightness * Perf.glow
            light.Range = profile.GlowRange
            light.Shadows = false
            light.Parent = host

            table.insert(entry.lights, {
                light = light,
                base = profile.GlowBrightness
            })

            table.insert(entry.cleanup, light)

        end

        track(entry)

        module.log("FX host: " .. host.Name)

    end

    -- Last drawing of every ray: the same ray is not drawn twice for the
    -- same shot (the scan after a click can find it several times).
    local lastDraw = setmetatable({}, { __mode = "k" })

    -- Called for every ray of the game that was recoloured.
    --   immediate = true: the ray already exists, do not wait for it.
    function module.spawn(object, immediate)

        if not effectsEnabled then

            module.log("FX skipped: BEAM EFFECTS is OFF")
            return

        end

        -- Mode "hold": the effects belong to the knife, not to the shots.
        if Perf.mode == "hold" then
            return
        end

        local profile = getProfile()

        if not profile then
            return
        end

        if object:IsA("Beam") then

            local p0 = nil
            local p1 = nil
            local tries = immediate and 1 or 10

            -- Attachments (and their final position) can arrive a moment
            -- after the ray itself.
            for attempt = 1, tries do

                if not object.Parent then
                    return
                end

                local attachment0 = object.Attachment0
                local attachment1 = object.Attachment1

                if attachment0 and attachment1 then

                    p0 = attachment0.WorldPosition
                    p1 = attachment1.WorldPosition

                    if (p1 - p0).Magnitude >= 2 then
                        break
                    end

                end

                if attempt < tries then
                    task.wait(0.05)
                end

            end

            if not p0 or (p1 - p0).Magnitude < 0.5 then

                module.log("FX skipped: the ray has no length yet")
                return

            end

            if not effectsEnabled
                or getProfile() ~= profile
                or not object.Enabled then

                return

            end

            local last = lastDraw[object]

            if last
                and os.clock() - last.time < 0.6
                and (p0 - last.p0).Magnitude < 0.5
                and (p1 - last.p1).Magnitude < 0.5 then

                return

            end

            if profile.BeamLightEmission then

                pcall(function()
                    object.LightEmission = profile.BeamLightEmission
                end)

            end

            drawLine(profile, p0, p1, object)

            lastDraw[object] = {
                time = os.clock(),
                p0 = p0,
                p1 = p1
            }

        elseif object:IsA("Trail") then

            local host = object.Attachment0

            if not host
                and object.Parent
                and object.Parent:IsA("BasePart") then

                host = object.Parent

            end

            if host then

                if profile.BeamLightEmission then

                    pcall(function()
                        object.LightEmission = profile.BeamLightEmission
                    end)

                end

                drawHost(profile, host)

            end

        elseif object:IsA("BasePart") then

            drawHost(profile, object)

        end

    end

    local watched = setmetatable({}, { __mode = "k" })

    -- Rays that the game re-uses: draw again every time the ray is
    -- switched on or its attachments are replaced.
    function module.watch(object)

        if watched[object] or not object:IsA("Beam") then
            return
        end

        watched[object] = true

        local function redraw()

            if CURRENT_STYLE ~= "Normal" and getProfile() then
                task.spawn(module.spawn, object, false)
            end

        end

        object:GetPropertyChangedSignal("Enabled"):Connect(function()

            if object.Enabled then
                redraw()
            end

        end)

        object:GetPropertyChangedSignal("Attachment1"):Connect(redraw)

    end

    -- Short burst at the knife every time you shoot. It does not depend
    -- on detecting the ray. While you keep shooting, the same burst
    -- effect is kept and moved with the knife.
    function module.muzzle(position)

        if not Perf.muzzle
            or not effectsEnabled
            or Perf.mode == "hold"
            or not position then

            return

        end

        local profile = getProfile()

        if not profile then
            return
        end

        local now = os.clock()
        local entry = muzzleEntry

        if entry then

            if entry.profile == profile
                and entry.part.Parent
                and now - entry.lastTouch < entry.hold + entry.fade then

                entry.lastTouch = now
                entry.part.CFrame = CFrame.new(position)

                if now - entry.lastBurst >= BURST_GAP then
                    burst(entry)
                end

                return

            end

            entry.tail = 0

        end

        local part = newAnchor(position, Vector3.new(0.8, 0.8, 0.8))
        part.Parent = effectParent()

        entry = {
            kind = "muzzle",
            profile = profile,
            born = now,
            lastTouch = now,
            lastBurst = now,
            hold = 0.2,
            fade = 0.3,
            tail = profile.LifeMax + 0.2,
            part = part,
            share = scaledCount(
                math.floor(profile.Max / 6 / #profile.Palette)
            ),
            points = {},
            lights = {},
            emitters = {},
            cleanup = { part }
        }

        for _, palette in ipairs(profile.Palette) do
            table.insert(entry.emitters, newEmitter(profile, palette, part))
        end

        burst(entry)

        if profile.Glow and Perf.glow > 0 and Perf.lights
            and not profile.NoLight then

            local light = Instance.new("PointLight")
            light.Name = "ASTROXD_Light"
            light.Color = profile.Glow
            light.Brightness = profile.GlowBrightness * 1.2 * Perf.glow
            light.Range = profile.GlowRange
            light.Shadows = false
            light.Parent = part

            table.insert(entry.lights, {
                light = light,
                base = profile.GlowBrightness * 1.2
            })

        end

        muzzleEntry = entry

        Debris:AddItem(part, 120)
        track(entry)

        module.log("FX muzzle")

    end

    ----------------------------------------------------
    -- HELD EFFECT (modes "hold" and "both")
    --
    -- Particles, a soft glow and a light on the knife while you hold it.
    -- It follows the knife, not the ray. A check every HELD_CHECK seconds
    -- creates / updates / removes it, so equipping, unequipping,
    -- changing style, mode or sliders are all picked up by itself.
    ----------------------------------------------------

    local HELD_RATE = 0.35   -- particles per second per emitter = Max * this
                             -- / palette size (before the PARTICLES slider)
    local HELD_CHECK = 0.2   -- seconds between two checks

    local heldEntry = nil

    local function clearHeld()

        local entry = heldEntry
        heldEntry = nil

        if entry then

            for _, object in ipairs(entry.cleanup) do
                pcall(object.Destroy, object)
            end

        end

    end

    local function findHeldHost(tool)

        local handle = tool:FindFirstChild("Handle")

        if handle and handle:IsA("BasePart") then
            return handle
        end

        return tool:FindFirstChildWhichIsA("BasePart", true)

    end

    local function heldRate(profile)

        return scaledCount(
            math.floor(profile.Max * HELD_RATE / #profile.Palette)
        )

    end

    -- Glow and light only exist when the style has them and the sliders
    -- / switches of the panel allow them.
    local function heldFlags(profile)

        local glowOn = profile.Glow ~= nil and Perf.glow > 0

        return glowOn, glowOn and Perf.lights and not profile.NoLight

    end

    local function auraTransparency()

        return NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.35, 1 - 0.22 * Perf.glow),
            NumberSequenceKeypoint.new(1, 1)
        })

    end

    local function createHeld(tool, host, profile)

        local glowOn, lightsOn = heldFlags(profile)

        local entry = {
            profile = profile,
            tool = tool,
            host = host,
            glowOn = glowOn,
            lightsOn = lightsOn,
            lastGlow = Perf.glow,
            lastParticles = Perf.particles,
            emitters = {},
            cleanup = {}
        }

        local rate = heldRate(profile)

        for _, palette in ipairs(profile.Palette) do

            local emitter = newEmitter(profile, palette, host)
            emitter.Rate = rate

            table.insert(entry.emitters, emitter)
            table.insert(entry.cleanup, emitter)

        end

        if glowOn then

            local aura = Instance.new("ParticleEmitter")
            aura.Name = "ASTROXD_Aura"
            aura.Texture = SOFT
            aura.Color = ColorSequence.new(profile.Glow)
            aura.LightEmission = profile.GlowEmission
            aura.LightInfluence = 0
            aura.Size = NumberSequence.new(math.max(2.4, profile.GlowWidth * 1.6))
            aura.Transparency = auraTransparency()
            aura.Lifetime = NumberRange.new(0.9, 1.1)
            aura.Speed = NumberRange.new(0, 0)
            aura.Rate = 4
            aura.Parent = host

            entry.aura = aura
            table.insert(entry.cleanup, aura)

        end

        if lightsOn then

            local light = Instance.new("PointLight")
            light.Name = "ASTROXD_Light"
            light.Color = profile.Glow
            light.Brightness = profile.GlowBrightness * 0.8 * Perf.glow
            light.Range = profile.GlowRange
            light.Shadows = false
            light.Parent = host

            entry.light = light
            table.insert(entry.cleanup, light)

        end

        heldEntry = entry

        module.log("FX held: " .. host.Name)

    end

    -- The sliders can move while the effect is alive.
    local function updateHeld(entry)

        local profile = entry.profile

        if entry.lastParticles ~= Perf.particles then

            entry.lastParticles = Perf.particles

            local rate = heldRate(profile)

            for _, emitter in ipairs(entry.emitters) do
                emitter.Rate = rate
            end

        end

        if entry.lastGlow ~= Perf.glow then

            entry.lastGlow = Perf.glow

            if entry.aura then
                entry.aura.Transparency = auraTransparency()
            end

            if entry.light then

                entry.light.Brightness =
                    profile.GlowBrightness * 0.8 * Perf.glow

            end

        end

    end

    local function syncHeld()

        local tool = equippedKnife
        local profile = getProfile()

        local wanted = effectsEnabled
            and Perf.mode ~= "shoot"
            and profile ~= nil
            and tool ~= nil
            and tool.Parent == player.Character

        local host = wanted and findHeldHost(tool) or nil

        if not host then

            clearHeld()
            return

        end

        local entry = heldEntry

        if entry then

            local glowOn, lightsOn = heldFlags(profile)

            if entry.tool ~= tool
                or entry.host ~= host
                or entry.profile ~= profile
                or not host.Parent
                or entry.glowOn ~= glowOn
                or entry.lightsOn ~= lightsOn then

                clearHeld()

            end

        end

        if heldEntry then
            updateHeld(heldEntry)
        else
            createHeld(tool, host, profile)
        end

    end

    ----------------------------------------------------
    -- KNIFE TRAIL
    --
    -- A ribbon that follows the knife while you hold it: it is drawn
    -- behind the knife as you walk or turn. It uses the colours of the
    -- style (Trail field of the profile, or the glow colour). Switch
    -- and length are in the PERFORMANCE panel.
    ----------------------------------------------------

    local trailEntry = nil

    local function clearTrail()

        local entry = trailEntry
        trailEntry = nil

        if entry then

            for _, object in ipairs(entry.cleanup) do
                pcall(object.Destroy, object)
            end

        end

    end

    -- TRAIL LENGTH slider (0 to 1) -> seconds the ribbon lasts.
    local function trailLifetime()

        return 0.15 + Perf.trailLength * 1.05

    end

    local function firstColor(profile)

        local color = profile.Palette[1][1]

        if typeof(color) == "ColorSequence" then
            return color.Keypoints[1].Value
        end

        return color

    end

    local function trailColors(profile)

        return profile.Trail
            or profile.GlowGradient
            or ColorSequence.new(profile.Glow or firstColor(profile))

    end

    local function createTrail(tool, host, profile)

        -- The two ends of the ribbon: the ends of the longest side of
        -- the handle (at least 1.2 studs apart so it is always visible).
        local size = host.Size
        local axis = Vector3.zAxis

        if size.X >= size.Y and size.X >= size.Z then
            axis = Vector3.xAxis
        elseif size.Y >= size.Z then
            axis = Vector3.yAxis
        end

        local half = math.max(math.max(size.X, size.Y, size.Z) / 2, 0.6)

        local attachment0 = Instance.new("Attachment")
        attachment0.Name = "ASTROXD_TrailFront"
        attachment0.Position = axis * half
        attachment0.Parent = host

        local attachment1 = Instance.new("Attachment")
        attachment1.Name = "ASTROXD_TrailBack"
        attachment1.Position = -axis * half
        attachment1.Parent = host

        local lifetime = trailLifetime()

        local trail = Instance.new("Trail")
        trail.Name = "ASTROXD_Trail"
        trail.Attachment0 = attachment0
        trail.Attachment1 = attachment1
        trail.Color = trailColors(profile)
        trail.Lifetime = lifetime
        trail.MinLength = 0.05
        trail.FaceCamera = true
        trail.LightEmission = profile.TrailEmission or 0.7
        trail.LightInfluence = 0

        trail.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.2),
            NumberSequenceKeypoint.new(0.5, 0.5),
            NumberSequenceKeypoint.new(1, 1)
        })

        trail.WidthScale = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.1)
        })

        trail.Parent = host

        trailEntry = {
            tool = tool,
            host = host,
            profile = profile,
            trail = trail,
            lifetime = lifetime,
            cleanup = { trail, attachment0, attachment1 }
        }

        module.log("FX trail: " .. host.Name)

    end

    local function syncTrail()

        local tool = equippedKnife
        local profile = getProfile()

        local wanted = effectsEnabled
            and Perf.trail
            and profile ~= nil
            and tool ~= nil
            and tool.Parent == player.Character

        local host = wanted and findHeldHost(tool) or nil

        if not host then

            clearTrail()
            return

        end

        local entry = trailEntry

        if entry
            and (
                entry.tool ~= tool
                or entry.host ~= host
                or entry.profile ~= profile
                or not host.Parent
                or not entry.trail.Parent
            ) then

            clearTrail()

        end

        if trailEntry then

            -- The length slider can move while the trail is alive.
            local lifetime = trailLifetime()

            if trailEntry.lifetime ~= lifetime then

                trailEntry.lifetime = lifetime
                trailEntry.trail.Lifetime = lifetime

            end

        else

            createTrail(tool, host, profile)

        end

    end

    local heldTimer = 0

    RunService.Heartbeat:Connect(function(deltaTime)

        heldTimer += deltaTime

        if heldTimer < HELD_CHECK then
            return
        end

        heldTimer = 0

        syncHeld()
        syncTrail()

    end)

    -- Load the textures in the background so applying a style
    -- (or the first shot) doesn't freeze the game for a moment.
    task.spawn(function()

        task.wait(3)

        local assets = { SPARK, SOFT }

        for _, style in ipairs(Styles) do

            if style.Texture then
                table.insert(assets, style.Texture)
            end

        end

        pcall(function()

            game:GetService("ContentProvider"):PreloadAsync(assets)

        end)

    end)

    return module

end)()

Fx.styleButtonGradient = Fx.attachRainbowUI(styleButton)
Fx.styleButtonGradient.Enabled = false

-- Last time the knife was equipped or unequipped (see the ray watcher)
Fx.lastKnifeTime = 0

--==================================================*
-- STYLE UI COLORS
--==================================================*

local function getStyleColor(styleName)

    if styleName == "Normal" then
        return UI_GRAY

    elseif styleName == "RedScope" then
        return Color3.fromRGB(200, 55, 70)

    elseif styleName == "BlueScope" then
        return Color3.fromRGB(45, 75, 160)

    elseif styleName == "Purple" then
        return Color3.fromRGB(135, 55, 190)

    elseif styleName == "VoidScope" then
        return Color3.fromRGB(80, 80, 85)

    elseif styleName == "Rosescope" then
        return Color3.fromRGB(225, 95, 155)

    elseif styleName == "WhiteScope" then
        return Color3.fromRGB(120, 120, 125)

    elseif styleName == "GhostScope" then
        return Color3.fromRGB(135, 135, 140)

    elseif styleName == "YellowScope" then
        return Color3.fromRGB(235, 200, 20)

    elseif styleName == "CuteScope" then
        return Color3.fromRGB(255, 150, 210)

    elseif styleName == "PinkScope" then
        return Color3.fromRGB(235, 40, 140)

    elseif styleName == "GreenScope" then
        return Color3.fromRGB(40, 185, 100)

    elseif styleName == "GalaxyScope" then
        return Color3.fromRGB(100, 55, 200)

    elseif styleName == "BeeScope" then
        return Color3.fromRGB(245, 160, 10)

    elseif styleName == "WaterScope" then
        return Color3.fromRGB(0, 150, 230)

    elseif styleName == "SnowScope" then
        return Color3.fromRGB(150, 205, 240)

    elseif styleName == "BloodScope" then
        return Color3.fromRGB(170, 20, 50)

    elseif styleName == "RainbowScope" then
        return Color3.fromRGB(255, 255, 255)

    elseif styleName == "QueenBee Scope" then
        return Color3.fromRGB(250, 195, 0)

    elseif styleName == "QueenBee Scope V2" then
        return Color3.fromRGB(255, 170, 0)

    elseif styleName == "QueenBee Scope V3" then
        return Color3.fromRGB(255, 215, 70)

    elseif styleName == "GriefScope" then
        return Color3.fromRGB(160, 15, 30)

    elseif styleName == "SeaScope" then
        return Color3.fromRGB(20, 110, 220)

    elseif styleName == "GlitchScope" then
        return Color3.fromRGB(150, 50, 240)

    elseif styleName == "CinnaScope" then
        return Color3.fromRGB(150, 215, 250)

    elseif styleName == "GothicScope" then
        return Color3.fromRGB(45, 45, 50)

    elseif styleName == "VictorianScope" then
        return Color3.fromRGB(45, 45, 50)
    end

    return UI_GRAY

end

local function getTextColor(styleName)

    if styleName == "Normal" then
        return UI_INK

    elseif styleName == "RedScope" then
        return Color3.fromRGB(190, 30, 45)

    elseif styleName == "BlueScope" then
        return Color3.fromRGB(35, 65, 150)

    elseif styleName == "Purple" then
        return Color3.fromRGB(125, 40, 185)

    elseif styleName == "VoidScope" then
        return Color3.fromRGB(75, 75, 80)

    elseif styleName == "Rosescope" then
        return Color3.fromRGB(225, 75, 145)

    elseif styleName == "WhiteScope" then
        return Color3.fromRGB(75, 75, 75)

    elseif styleName == "GhostScope" then
        return Color3.fromRGB(80, 80, 85)

    elseif styleName == "YellowScope" then
        return Color3.fromRGB(120, 90, 0)

    elseif styleName == "CuteScope" then
        return Color3.fromRGB(200, 40, 130)

    elseif styleName == "PinkScope" then
        return Color3.fromRGB(210, 0, 105)

    elseif styleName == "GreenScope" then
        return Color3.fromRGB(0, 125, 55)

    elseif styleName == "GalaxyScope" then
        return Color3.fromRGB(90, 40, 190)

    elseif styleName == "BeeScope" then
        return Color3.fromRGB(130, 70, 0)

    elseif styleName == "WaterScope" then
        return Color3.fromRGB(0, 95, 180)

    elseif styleName == "SnowScope" then
        return Color3.fromRGB(50, 110, 165)

    elseif styleName == "BloodScope" then
        return Color3.fromRGB(160, 0, 35)

    elseif styleName == "RainbowScope" then
        return Color3.fromRGB(140, 40, 200)

    elseif styleName == "QueenBee Scope" then
        return Color3.fromRGB(95, 62, 0)

    elseif styleName == "QueenBee Scope V2" then
        return Color3.fromRGB(115, 60, 0)

    elseif styleName == "QueenBee Scope V3" then
        return Color3.fromRGB(100, 75, 0)

    elseif styleName == "GriefScope" then
        return Color3.fromRGB(150, 0, 25)

    elseif styleName == "SeaScope" then
        return Color3.fromRGB(10, 80, 190)

    elseif styleName == "GlitchScope" then
        return Color3.fromRGB(120, 30, 210)

    elseif styleName == "CinnaScope" then
        return Color3.fromRGB(30, 100, 170)

    elseif styleName == "GothicScope" then
        return Color3.fromRGB(40, 40, 45)

    elseif styleName == "VictorianScope" then
        return Color3.fromRGB(40, 40, 45)
    end

    return UI_INK

end

--==================================================*
-- READABLE TEXT
--==================================================*

local function getReadableText(background)

    local luminance =
        0.299 * background.R
        + 0.587 * background.G
        + 0.114 * background.B

    if luminance > 0.55 then
        return UI_INK
    end

    return UI_GOLD_TEXT

end

--==================================================*
-- UPDATE STYLE UI
--==================================================*

local function updateStyleUI()

    currentStyle.Text = string.upper(CURRENT_STYLE)

    -- Lightened so the style name stays readable on the dark box.
    currentStyle.TextColor3 =
        getStyleColor(CURRENT_STYLE):Lerp(WHITE, 0.3)

    styleButton.Text =
        "SELECT STYLE: "
        .. string.upper(CURRENT_STYLE)

    styleButton.BackgroundColor3 =
        getStyleColor(CURRENT_STYLE)

    Fx.styleButtonGradient.Enabled =
        CURRENT_STYLE == "RainbowScope"

end

--==================================================*
-- OBJECT POSITION
--==================================================*

local function getObjectPosition(object)

    if object:IsA("BasePart") then
        return object.Position
    end

    if object:IsA("Model") then

        local part =
            object.PrimaryPart
            or object:FindFirstChildWhichIsA(
                "BasePart",
                true
            )

        if part then
            return part.Position
        end

    end

    if object:IsA("Tool") then

        local handle =
            object:FindFirstChild(
                "Handle",
                true
            )

        if handle and handle:IsA("BasePart") then
            return handle.Position
        end

    end

    return nil

end

--==================================================*
-- FIND NEAREST KNIFEDISPLAY
--==================================================*

local function findNearestKnifeDisplay()

    local character = player.Character

    local root =
        character
        and character:FindFirstChild(
            "HumanoidRootPart"
        )

    if not root then
        return nil, nil, "Character isn't loaded."
    end

    local nearest = nil
    local nearestDistance = math.huge

    for _, object in ipairs(
        workspace:GetDescendants()
    ) do

        if isKnifeDisplayName(object.Name)
            and not hasDisplayAncestor(object) then

            local position =
                getObjectPosition(object)

            if position then

                local distance =
                    (position - root.Position).Magnitude

                if distance < nearestDistance then

                    nearestDistance = distance
                    nearest = object

                end

            end

        end

    end

    if not nearest then
        return nil, nil, "No KnifeDisplay found."
    end

    return nearest, nearestDistance

end

--==================================================*
-- DISPLAY ORIGINALS
--==================================================*

local function saveDisplayOriginal(
    object,
    property
)

    if not originalDisplayTextures[object] then

        originalDisplayTextures[object] = {}

    end

    if originalDisplayTextures[object][property]
        == nil then

        originalDisplayTextures[object][property] =
            object[property]

    end

end

--==================================================*
-- CHANGE KNIFEDISPLAY
--==================================================*

-- noSave = true is used for thrown knives (they are destroyed
-- soon, so there is nothing to restore).
local function changeDisplayTextures(root, noSave)

    if not root or not root.Parent then
        return 0
    end

    local changed = 0

    local function change(
        object,
        property,
        value
    )

        local success = pcall(
            function()

                if not noSave then

                    saveDisplayOriginal(
                        object,
                        property
                    )

                end

                object[property] = value

            end
        )

        if success then
            changed += 1
        end

    end

    --==================================================*
    -- GHOSTSCOPE
    --==================================================*

    if CURRENT_STYLE == "GhostScope" then

        local function ghostObject(object)

            if object:IsA("BasePart") then

                change(
                    object,
                    "Color",
                    WHITE
                )

                change(
                    object,
                    "Transparency",
                    0.5
                )

                if object:IsA("MeshPart") then

                    change(
                        object,
                        "TextureID",
                        ""
                    )

                end

            elseif object:IsA("SpecialMesh") then

                change(
                    object,
                    "TextureId",
                    ""
                )

                local parent = object.Parent

                if parent
                    and parent:IsA("BasePart") then

                    change(
                        parent,
                        "Color",
                        WHITE
                    )

                    change(
                        parent,
                        "Transparency",
                        0.5
                    )

                end

            elseif object:IsA("SurfaceAppearance") then

                -- Knives often use PBR: ColorMap overrides TextureID.
                change(
                    object,
                    "ColorMap",
                    ""
                )

            elseif object:IsA("Decal")
                or object:IsA("Texture") then

                change(
                    object,
                    "Transparency",
                    1
                )

            elseif object:IsA("Beam")
                or object:IsA("Trail") then

                change(
                    object,
                    "Color",
                    ColorSequence.new(WHITE)
                )

                change(
                    object,
                    "Transparency",
                    NumberSequence.new(0.5)
                )

            end

        end

        ghostObject(root)

        for _, object in ipairs(
            root:GetDescendants()
        ) do

            ghostObject(object)

        end

        return changed

    end

    --==================================================*
    -- NORMAL TEXTURE SCOPES
    --==================================================*

    if not TEXTURE_ID then
        return 0
    end

    local function changeTexture(object)

        if object:IsA("MeshPart") then

            change(
                object,
                "TextureID",
                TEXTURE_ID
            )

        elseif object:IsA("SpecialMesh") then

            change(
                object,
                "TextureId",
                TEXTURE_ID
            )

        elseif object:IsA("SurfaceAppearance") then

            change(
                object,
                "ColorMap",
                TEXTURE_ID
            )

        elseif object:IsA("Decal")
            or object:IsA("Texture") then

            change(
                object,
                "Texture",
                TEXTURE_ID
            )

        end

    end

    changeTexture(root)

    for _, object in ipairs(
        root:GetDescendants()
    ) do

        changeTexture(object)

    end

    return changed

end

--==================================================*
-- KNIFE ORIGINAL STORAGE
--==================================================*

local function saveKnifeOriginal(
    object,
    property
)

    if not originalKnifeProperties[object] then
        originalKnifeProperties[object] = {}
    end

    if originalKnifeProperties[object][property]
        == nil then

        originalKnifeProperties[object][property] =
            object[property]

    end

end

--==================================================*
-- EFFECT COLOR
--==================================================*

local function applyEffectColor(object, skipSave)

    if not object then
        return
    end

    -- Our own effects (knife trail, particles ...) keep their colours.
    if string.sub(object.Name, 1, 8) == "ASTROXD_" then
        return
    end

    if not (
        object:IsA("Beam")
        or object:IsA("Trail")
    ) then

        return

    end

    -- Show exactly the style colour: no texture tint, no lighting tint.
    if STRIP_RAY_TEXTURE then

        if not skipSave then

            pcall(saveKnifeOriginal, object, "Texture")
            pcall(saveKnifeOriginal, object, "LightInfluence")

        end

        pcall(function()
            object.Texture = ""
        end)

        pcall(function()
            object.LightInfluence = 0
        end)

    end

    -- Striped styles need more segments to keep the stripes sharp
    -- (Trails have no Segments, hence the pcall).
    local styleData = StyleByName[CURRENT_STYLE]

    if styleData and styleData.Segments then

        if not skipSave then
            pcall(saveKnifeOriginal, object, "Segments")
        end

        pcall(function()
            object.Segments = styleData.Segments
        end)

    end

    if not skipSave then

        saveKnifeOriginal(
            object,
            "Color"
        )

    end

    if CURRENT_STYLE == "GhostScope" then

        if not skipSave then

            saveKnifeOriginal(
                object,
                "Transparency"
            )

        end

        object.Color =
            ColorSequence.new(WHITE)

        object.Transparency =
            NumberSequence.new(0.5)

    elseif CURRENT_STYLE == "VoidScope" then

        object.Color =
            ColorSequence.new({

                ColorSequenceKeypoint.new(
                    0,
                    Color3.fromRGB(
                        255,
                        255,
                        255
                    )
                ),

                ColorSequenceKeypoint.new(
                    0.5,
                    Color3.fromRGB(
                        170,
                        170,
                        170
                    )
                ),

                ColorSequenceKeypoint.new(
                    1,
                    Color3.fromRGB(
                        0,
                        0,
                        0
                    )
                )

            })

    elseif CURRENT_STYLE == "RainbowScope" then

        Fx.rainbowEffects[object] = true

        object.Color =
            Fx.makeRainbowSequence(os.clock() * 0.6 % 1)

    elseif BEAM_GRADIENT then

        object.Color = BEAM_GRADIENT

    elseif BEAM_COLOR then

        object.Color =
            ColorSequence.new(
                BEAM_COLOR
            )

    end

end

--==================================================*
-- CHANGE KNIFE OBJECT
--==================================================*

local function changeKnifeObject(object)

    if not equippedKnife then
        return
    end

    -- Our own effects (knife trail, particles ...) keep their colours.
    if string.sub(object.Name, 1, 8) == "ASTROXD_" then
        return
    end

    if not isKnifeTool(equippedKnife) then
        return
    end

    --==================================================*
    -- GHOSTSCOPE
    --==================================================*

    if CURRENT_STYLE == "GhostScope" then

        if object:IsA("BasePart") then

            saveKnifeOriginal(
                object,
                "Color"
            )

            saveKnifeOriginal(
                object,
                "Transparency"
            )

            object.Color = WHITE
            object.Transparency = 0.5

            if object:IsA("MeshPart") then

                saveKnifeOriginal(
                    object,
                    "TextureID"
                )

                object.TextureID = ""

            end

        elseif object:IsA("SpecialMesh") then

            saveKnifeOriginal(
                object,
                "TextureId"
            )

            object.TextureId = ""

            local parent =
                object.Parent

            if parent
                and parent:IsA("BasePart") then

                saveKnifeOriginal(
                    parent,
                    "Color"
                )

                saveKnifeOriginal(
                    parent,
                    "Transparency"
                )

                parent.Color = WHITE
                parent.Transparency = 0.5

            end

        elseif object:IsA("SurfaceAppearance") then

            pcall(function()

                saveKnifeOriginal(
                    object,
                    "ColorMap"
                )

                object.ColorMap = ""

            end)

        elseif object:IsA("Decal")
            or object:IsA("Texture") then

            saveKnifeOriginal(
                object,
                "Transparency"
            )

            object.Transparency = 1

        elseif object:IsA("Beam")
            or object:IsA("Trail") then

            saveKnifeOriginal(
                object,
                "Color"
            )

            saveKnifeOriginal(
                object,
                "Transparency"
            )

            object.Color =
                ColorSequence.new(
                    WHITE
                )

            object.Transparency =
                NumberSequence.new(
                    0.5
                )

        end

        return

    end

    --==================================================*
    -- OTHER STYLES
    --==================================================*

    if object:IsA("MeshPart") then

        saveKnifeOriginal(
            object,
            "TextureID"
        )

        object.TextureID =
            TEXTURE_ID

    elseif object:IsA("SpecialMesh") then

        saveKnifeOriginal(
            object,
            "TextureId"
        )

        object.TextureId =
            TEXTURE_ID

    elseif object:IsA("SurfaceAppearance") then

        pcall(function()

            saveKnifeOriginal(
                object,
                "ColorMap"
            )

            object.ColorMap =
                TEXTURE_ID

        end)

    elseif object:IsA("Decal")
        or object:IsA("Texture") then

        saveKnifeOriginal(
            object,
            "Texture"
        )

        object.Texture =
            TEXTURE_ID

    elseif object:IsA("Beam")
        or object:IsA("Trail") then

        applyEffectColor(object)

    end

end

--==================================================*
-- APPLY STYLE TO KNIFE
--==================================================*

local function applyStyleToKnife(tool)

    if not tool then
        return
    end

    if not tool:IsA("Tool") then
        return
    end

    if not isKnifeTool(tool) then
        return
    end

    equippedKnife = tool

    local textures = 0
    local effects = 0

    for _, object in ipairs(
        tool:GetDescendants()
    ) do

        if CURRENT_STYLE == "GhostScope" then

            if object:IsA("BasePart")
                or object:IsA("SpecialMesh")
                or object:IsA("SurfaceAppearance")
                or object:IsA("Decal")
                or object:IsA("Texture") then

                changeKnifeObject(object)
                textures += 1

            elseif object:IsA("Beam")
                or object:IsA("Trail") then

                changeKnifeObject(object)
                effects += 1

            end

        elseif object:IsA("MeshPart")
            or object:IsA("SpecialMesh")
            or object:IsA("SurfaceAppearance")
            or object:IsA("Decal")
            or object:IsA("Texture") then

            changeKnifeObject(object)
            textures += 1

        elseif object:IsA("Beam")
            or object:IsA("Trail") then

            applyEffectColor(object)
            effects += 1

        end

    end

    status.Text =
        CURRENT_STYLE
        .. " applied • "
        .. textures
        .. " textures • "
        .. effects
        .. " effects"

end

--==================================================*
-- HELD KNIFE
--==================================================*

local function getHeldKnife()

    local character = player.Character

    if not character then
        return nil
    end

    for _, child in ipairs(character:GetChildren()) do

        if isKnifeTool(child) then
            return child
        end

    end

    return nil

end

--==================================================*
-- RESTORE KNIFE
--==================================================*

local function restoreKnife(tool)

    if not tool then
        return
    end

    for object, properties in pairs(
        originalKnifeProperties
    ) do

        Fx.rainbowEffects[object] = nil

        if object and object.Parent then

            for property, originalValue
                in pairs(properties) do

                pcall(
                    function()

                        object[property] =
                            originalValue

                    end
                )

            end

        end

    end

    originalKnifeProperties = {}

    if equippedKnife == tool then
        equippedKnife = nil
    end

end

--==================================================*
-- RESTORE DISPLAY
--==================================================*

local function restoreDisplay()

    for object, properties in pairs(
        originalDisplayTextures
    ) do

        if object and object.Parent then

            for property, originalValue
                in pairs(properties) do

                pcall(
                    function()

                        object[property] =
                            originalValue

                    end
                )

            end

        end

    end

    originalDisplayTextures = {}
    selectedKnifeDisplay = nil

end

--==================================================*
-- RESET
--==================================================*

local function resetToNormal()

    restoreDisplay()

    if equippedKnife then
        restoreKnife(equippedKnife)
    end

    local character =
        player.Character

    if character then

        for _, object in ipairs(
            character:GetChildren()
        ) do

            if isKnifeTool(object) then

                restoreKnife(object)

            end

        end

    end

    local backpack =
        player:FindFirstChild("Backpack")

    if backpack then

        for _, object in ipairs(
            backpack:GetChildren()
        ) do

            if isKnifeTool(object) then

                restoreKnife(object)

            end

        end

    end

    CURRENT_STYLE = "Normal"
    TEXTURE_ID = nil
    BEAM_COLOR = nil
    BEAM_GRADIENT = nil

    updateStyleUI()
    persist()

    status.Text =
        "NORMAL • Original color restored."

end

--==================================================*
-- SELECT STYLE
--==================================================*

local function selectStyle(styleName)

    local selectedStyle = nil

    for _, style in ipairs(Styles) do

        if style.Name == styleName then

            selectedStyle = style
            break

        end

    end

    if not selectedStyle then
        return
    end

    restoreDisplay()

    if equippedKnife then
        restoreKnife(equippedKnife)
    end

    CURRENT_STYLE =
        selectedStyle.Name

    TEXTURE_ID =
        selectedStyle.Texture

    BEAM_COLOR =
        selectedStyle.Beam

    BEAM_GRADIENT =
        selectedStyle.Gradient

    updateStyleUI()
    persist()

    picker.Visible = false

    if CURRENT_STYLE == "Normal" then

        status.Text =
            "NORMAL • Original color restored."

        return

    end

    local target,
        distance,
        errorMessage =
        findNearestKnifeDisplay()

    local heldKnife = getHeldKnife()

    if not target then

        if heldKnife then

            applyStyleToKnife(
                heldKnife
            )

        else

            status.Text =
                errorMessage

        end

        return

    end

    selectedKnifeDisplay =
        target

    local changed =
        changeDisplayTextures(target)

    if changed == 0 then

        status.Text =
            "No editable KnifeDisplay objects found."

    else

        status.Text =
            CURRENT_STYLE
            .. " selected • "
            .. math.floor(distance)
            .. " studs"

    end

    if heldKnife then

        applyStyleToKnife(
            heldKnife
        )

    end

end

--==================================================*
-- STYLE BUTTONS
--==================================================*

for index, style in ipairs(Styles) do

    local button =
        Instance.new("TextButton")

    button.Name =
        style.Name .. "Button"

    button.Size =
        UDim2.new(1, -4, 0, 34)

    button.BackgroundColor3 =
        getStyleColor(style.Name)

    button.BorderSizePixel = 0

    button.Text =
        string.upper(style.Name)

    button.TextColor3 =
        getReadableText(getStyleColor(style.Name))

    button.Font =
        Enum.Font.GothamBold

    button.TextSize = 12

    button.LayoutOrder =
        index

    button.ZIndex = 22
    button.Parent = pickerScroll

    local corner =
        Instance.new("UICorner")

    corner.CornerRadius =
        UDim.new(0, 8)

    corner.Parent = button

    if style.Name == "RainbowScope" then
        Fx.attachRainbowUI(button)
    end

    button.MouseButton1Click:Connect(
        function()

            selectStyle(
                style.Name
            )

        end
    )

end

--==================================================*
-- STYLE PICKER
--==================================================*

styleButton.MouseButton1Click:Connect(
    function()

        picker.Visible =
            not picker.Visible

        if picker.Visible then

            status.Text =
                "Select a style."

        end

    end
)

pickerClose.MouseButton1Click:Connect(
    function()

        picker.Visible = false

    end
)

--==================================================*
-- APPLY BUTTON
--==================================================*

applyButton.MouseButton1Click:Connect(
    function()

        if CURRENT_STYLE == "Normal" then

            status.Text =
                "Select a style before applying."

            return

        end

        local target,
            distance,
            errorMessage =
            findNearestKnifeDisplay()

        if not target then

            status.Text =
                errorMessage

            return

        end

        selectedKnifeDisplay =
            target

        local changed =
            changeDisplayTextures(
                target
            )

        if changed == 0 then

            status.Text =
                "No editable KnifeDisplay objects found."

            return

        end

        local heldKnife = getHeldKnife()

        if heldKnife then

            applyStyleToKnife(
                heldKnife
            )

        end

        status.Text =
            "Applied "
            .. CURRENT_STYLE
            .. " • "
            .. math.floor(distance)
            .. " studs"

    end
)

--==================================================*
-- RESET BUTTON
--==================================================*

resetButton.MouseButton1Click:Connect(
    resetToNormal
)

--==================================================*
-- SAVE BUTTON HANDLERS
--==================================================*

autoSaveButton.MouseButton1Click:Connect(
    function()

        setAutoSave(not autoSaveEnabled)
        updateAutoSaveUI()

        if not saveSupported then

            status.Text =
                "Saving unavailable • no writefile."

        elseif autoSaveEnabled then

            status.Text =
                "Auto-save enabled."

        else

            status.Text =
                "Auto-save disabled."

        end

    end
)

saveNowButton.MouseButton1Click:Connect(
    function()

        if not saveSupported then

            status.Text =
                "Saving unavailable • no writefile."

            return

        end

        persist(true)

        status.Text =
            "Saved • " .. SAVE_FILE

    end
)

clearSaveButton.MouseButton1Click:Connect(
    function()

        clearSavedData()

        status.Text =
            "Saved data cleared."

    end
)

effectsButton.MouseButton1Click:Connect(
    function()

        effectsEnabled = not effectsEnabled

        updateToggleUI()
        persist()

        if effectsEnabled then

            status.Text =
                "Beam effects enabled."

        else

            status.Text =
                "Beam effects disabled."

        end

    end
)

uiAnimButton.MouseButton1Click:Connect(
    function()

        setUiAnimation(not uiAnimEnabled)

        updateToggleUI()

        if uiAnimEnabled then

            status.Text =
                "UI animation enabled."

        else

            status.Text =
                "UI animation disabled."

        end

    end
)

--==================================================*
-- SETUP TOOL
--==================================================*

local function setupTool(tool)

    if not tool:IsA("Tool") then
        return
    end

    if not isKnifeTool(tool) then
        return
    end

    if connectedTools[tool] then
        return
    end

    connectedTools[tool] = true
    toolEffectConnections[tool] = {}

    local function prepareEffect(object)

        if not (
            object:IsA("Beam")
            or object:IsA("Trail")
        ) then

            return

        end

        if string.sub(object.Name, 1, 8) == "ASTROXD_" then
            return
        end

        saveKnifeOriginal(
            object,
            "Color"
        )

        saveKnifeOriginal(
            object,
            "Transparency"
        )

        local connection =
            object:GetPropertyChangedSignal(
                "Color"
            ):Connect(
                function()

                    if equippedKnife ~= tool then
                        return
                    end

                    if CURRENT_STYLE == "Normal"
                        or CURRENT_STYLE == "RainbowScope" then

                        return

                    end

                    if not object.Parent then
                        return
                    end

                    if CURRENT_STYLE == "GhostScope" then

                        changeKnifeObject(
                            object
                        )

                    else

                        applyEffectColor(
                            object
                        )

                    end

                end
            )

        table.insert(
            toolEffectConnections[tool],
            connection
        )

        if equippedKnife == tool
            and CURRENT_STYLE ~= "Normal" then

            changeKnifeObject(
                object
            )

        end

    end

    for _, object in ipairs(
        tool:GetDescendants()
    ) do

        prepareEffect(object)

    end

    knifeDescendantConnections[tool] =
        tool.DescendantAdded:Connect(
            function(object)

                if string.sub(object.Name, 1, 8) == "ASTROXD_" then
                    return
                end

                local isEffect =
                    object:IsA("Beam")
                    or object:IsA("Trail")

                -- ONLY GAME RAY: a beam that another script adds to the
                -- knife is not touched.
                if isEffect and not Perf.allowRay(object) then
                    return
                end

                if isEffect then

                    prepareEffect(object)

                end

                if equippedKnife == tool
                    and CURRENT_STYLE ~= "Normal" then

                    changeKnifeObject(object)

                    if isEffect then

                        task.spawn(Fx.spawn, object)

                    end

                end

            end
        )

    tool.Equipped:Connect(
        function()

            Fx.lastKnifeTime = os.clock()

            equippedKnife = tool

            if CURRENT_STYLE ~= "Normal" then

                applyStyleToKnife(
                    tool
                )

            else

                status.Text =
                    "Knife equipped • NORMAL"

            end

        end
    )

    tool.Unequipped:Connect(
        function()

            Fx.lastKnifeTime = os.clock()

            if CURRENT_STYLE == "GhostScope" then

                restoreKnife(tool)

                status.Text =
                    "Knife unequipped • GhostScope remains on KnifeDisplay."

            else

                restoreKnife(tool)

                status.Text =
                    "Knife unequipped • "
                    .. CURRENT_STYLE

            end

        end
    )

    tool.Destroying:Connect(
        function()

            connectedTools[tool] = nil

            if toolEffectConnections[tool] then

                for _, connection in ipairs(
                    toolEffectConnections[tool]
                ) do

                    connection:Disconnect()

                end

                toolEffectConnections[tool] = nil

            end

            if knifeDescendantConnections[tool] then

                knifeDescendantConnections[tool]:Disconnect()

                knifeDescendantConnections[tool] = nil

            end

        end
    )

end

--==================================================*
-- CHARACTER WATCHER
--==================================================*

local function setupCharacter(character)

    for _, object in ipairs(
        character:GetChildren()
    ) do

        if object:IsA("Tool") then
            setupTool(object)
        end

    end

    character.ChildAdded:Connect(
        function(object)

            if object:IsA("Tool") then
                setupTool(object)
            end

        end
    )

end

--==================================================*
-- BACKPACK WATCHER
--==================================================*

local function setupBackpack()

    local backpack =
        player:WaitForChild(
            "Backpack"
        )

    for _, object in ipairs(
        backpack:GetChildren()
    ) do

        if object:IsA("Tool") then
            setupTool(object)
        end

    end

    backpack.ChildAdded:Connect(
        function(object)

            if object:IsA("Tool") then
                setupTool(object)
            end

        end
    )

end

--==================================================*
-- CHARACTER START
--==================================================*

if player.Character then
    setupCharacter(
        player.Character
    )
end

player.CharacterAdded:Connect(
    function(character)

        equippedKnife = nil
        originalKnifeProperties = {}

        setupCharacter(
            character
        )

    end
)

setupBackpack()

--==================================================*
-- KNIFEDISPLAY WATCHER
--==================================================*

workspace.DescendantAdded:Connect(
    function(object)

        if not isKnifeDisplayName(object.Name)
            or hasDisplayAncestor(object) then

            return

        end

        task.spawn(
            function()

                task.wait(0.15)

                if CURRENT_STYLE == "Normal" then
                    return
                end

                local nearest =
                    findNearestKnifeDisplay()

                if not nearest then
                    return
                end

                selectedKnifeDisplay =
                    nearest

                changeDisplayTextures(
                    nearest
                )

                status.Text =
                    "New KnifeDisplay • "
                    .. CURRENT_STYLE

            end
        )

    end
)

--==================================================*
-- RAYS SPAWNED BY THE GAME WHEN SHOOTING
--==================================================*

local function setupRayWatcher()

    -- Parts with these words in their name are treated as slash /
    -- stab effects and get the beam colour.
    local RAY_PART_WORDS = {
        "slash",
        "swing",
        "trail",
        "stab",
        "tracer",
        "beam"
    }

    -- After you click with the knife, rays that appear during this
    -- time (seconds) are accepted even if they start farther away.
    local SHOT_WINDOW = 1.5

    local lastShotTime = 0
    local lastScanTime = 0

    local styledRays = setmetatable({}, { __mode = "k" })
    local hookedRays = setmetatable({}, { __mode = "k" })

    -- Every Beam / Trail in the workspace. Filled once at the start and
    -- kept up to date by DescendantAdded, so a scan never has to walk
    -- the whole workspace (that is what caused the micro-freezes).
    local rayCache = setmetatable({}, { __mode = "k" })

    local lastClickTime = 0
    local debugLines = {}
    local debugLabel = nil

    -- shortText goes to the on-screen log, longText to the console.
    local function debugLog(shortText, longText)

        if not DEBUG_EFFECTS then
            return
        end

        print("[ASTROXD][DEBUG] " .. (longText or shortText))

        if not debugLabel then

            local playerGui =
                player:FindFirstChildOfClass("PlayerGui")

            if playerGui then

                local debugGui = Instance.new("ScreenGui")
                debugGui.Name = "ASTROXD_Debug"
                debugGui.ResetOnSpawn = false
                debugGui.DisplayOrder = 1000
                debugGui.Parent = playerGui

                debugLabel = Instance.new("TextLabel")
                debugLabel.Name = "ASTROXD_DebugLog"
                debugLabel.Size = UDim2.fromOffset(480, 170)
                debugLabel.Position = UDim2.fromOffset(10, 64)
                debugLabel.BackgroundColor3 = UI_BLACK
                debugLabel.BackgroundTransparency = 0.3
                debugLabel.BorderSizePixel = 0
                debugLabel.TextColor3 = UI_GOLD_TEXT
                debugLabel.Font = Enum.Font.Code
                debugLabel.TextSize = 12
                debugLabel.TextWrapped = true
                debugLabel.TextXAlignment = Enum.TextXAlignment.Left
                debugLabel.TextYAlignment = Enum.TextYAlignment.Top
                debugLabel.Parent = debugGui

            end

        end

        table.insert(debugLines, shortText)

        if #debugLines > 10 then
            table.remove(debugLines, 1)
        end

        if debugLabel then
            debugLabel.Text = table.concat(debugLines, "\n")
        end

    end

    -- The effects module reports what it does in the debug panel.
    Fx.log = debugLog

    local function isOurFx(object)

        return string.sub(object.Name, 1, 8) == "ASTROXD_"

    end

    -- True when a click lands on this script's own buttons (no muzzle
    -- burst when you only press a style button with the knife in hand).
    local function isOverOwnUI(position)

        local playerGui = player:FindFirstChildOfClass("PlayerGui")

        if not playerGui then
            return false
        end

        local ok, objects = pcall(
            playerGui.GetGuiObjectsAtPosition,
            playerGui,
            position.X,
            position.Y
        )

        if not ok then
            return false
        end

        for _, object in ipairs(objects) do

            if object:IsDescendantOf(gui) then
                return true
            end

        end

        return false

    end

    local function isRecentShot()

        return os.clock() - lastShotTime <= SHOT_WINDOW

    end

    -- Seconds after the knife was equipped / unequipped during which rays
    -- still count (take the knife out, shoot, put it away very fast).
    local KNIFE_GRACE = 3

    local function hadKnifeRecently()

        return os.clock() - Fx.lastKnifeTime <= KNIFE_GRACE

    end

    -- The ray this game creates when shooting.
    local function isKnownRay(object)

        return nameIsKnownRay(object.Name)

    end

    local function mayBeMine(object)

        if getHeldKnife() or hadKnifeRecently() then
            return true
        end

        -- No knife at all (shot fired straight from the backpack):
        -- accept the known ray right after you pressed / clicked.
        return isKnownRay(object)
            and os.clock() - lastClickTime <= SHOT_WINDOW

    end

    local function getKnifeOrigin()

        -- Knife in hand: its handle. Knife put away: your character.
        local heldKnife = getHeldKnife()

        local handle =
            heldKnife
            and (
                heldKnife:FindFirstChild(
                    "Handle",
                    true
                )
                or heldKnife:FindFirstChildWhichIsA(
                    "BasePart",
                    true
                )
            )

        if handle and handle:IsA("BasePart") then
            return handle.Position
        end

        local character = player.Character

        local root =
            character
            and character:FindFirstChild(
                "HumanoidRootPart"
            )

        if root then
            return root.Position
        end

        return nil

    end

    local function getEffectPoints(object)

        local points = {}

        if object:IsA("BasePart") then

            table.insert(points, object.Position)

            return points

        end

        if object:IsA("Model") or object:IsA("Tool") then

            local part =
                object:IsA("Model") and object.PrimaryPart
                or object:FindFirstChildWhichIsA(
                    "BasePart",
                    true
                )

            if part then
                table.insert(points, part.Position)
            end

            return points

        end

        if object:IsA("Beam")
            or object:IsA("Trail") then

            local attachment0 = object.Attachment0
            local attachment1 = object.Attachment1

            if attachment0 then
                table.insert(points, attachment0.WorldPosition)
            end

            if attachment1 then
                table.insert(points, attachment1.WorldPosition)
            end

        end

        local parent = object.Parent

        if parent then

            if parent:IsA("BasePart") then

                table.insert(points, parent.Position)

            elseif parent:IsA("Attachment") then

                table.insert(points, parent.WorldPosition)

            end

        end

        return points

    end

    local function distanceToKnife(object)

        local origin = getKnifeOrigin()

        if not origin then
            return nil
        end

        local closest = nil

        for _, point in ipairs(getEffectPoints(object)) do

            local distance = (point - origin).Magnitude

            if not closest or distance < closest then
                closest = distance
            end

        end

        return closest

    end

    local function belongsToOtherPlayer(object)

        local ancestor = object.Parent

        while ancestor do

            if ancestor:IsA("Model") then

                local owner =
                    Players:GetPlayerFromCharacter(
                        ancestor
                    )

                if owner and owner ~= player then
                    return true
                end

            end

            ancestor = ancestor.Parent

        end

        return false

    end

    local function looksLikeRayPart(part)

        local name = string.lower(part.Name)

        for _, word in ipairs(RAY_PART_WORDS) do

            if string.find(name, word, 1, true) then
                return true
            end

        end

        return false

    end

    local function isNearEnough(distance)

        local recentShot = isRecentShot() or hadKnifeRecently()

        if not distance then
            return recentShot
        end

        if distance <= RAY_NEAR_DISTANCE then
            return true
        end

        return recentShot
            and distance <= RAY_NEAR_DISTANCE * 4

    end

    local function applySpawnedRayStyle(object)

        if object:IsA("BasePart") then

            if CURRENT_STYLE == "RainbowScope" then

                Fx.rainbowEffects[object] = true

            elseif CURRENT_STYLE == "GhostScope"
                or CURRENT_STYLE == "VoidScope" then

                object.Color = WHITE

            elseif BEAM_COLOR then

                object.Color = BEAM_COLOR

            end

            return

        end

        applyEffectColor(object, true)

        if hookedRays[object] then
            return
        end

        hookedRays[object] = true

        -- If the game sets the colour again, put ours back.
        -- (The rainbow skips this: it is not re-applied by this hook.)
        local windowStart = os.clock()
        local changes = 0

        object:GetPropertyChangedSignal("Color"):Connect(
            function()

                if CURRENT_STYLE == "Normal"
                    or CURRENT_STYLE == "RainbowScope" then

                    return

                end

                local now = os.clock()

                if now - windowStart > 1 then

                    windowStart = now
                    changes = 0

                end

                changes += 1

                -- Safety net against two scripts fighting every frame.
                if changes > 40 then
                    return
                end

                applyEffectColor(object, true)

            end
        )

    end

    local function claimRay(object, spawned)

        if styledRays[object] == CURRENT_STYLE then
            return
        end

        styledRays[object] = CURRENT_STYLE

        applySpawnedRayStyle(object)

        status.Text =
            "Ray styled • "
            .. object.ClassName
            .. " • "
            .. CURRENT_STYLE

        debugLog(
            "STYLED " .. object.ClassName .. " " .. object.Name
            .. (spawned and " (new)" or " (existing)")
        )

        -- Rays the game re-uses are drawn again every time they switch on.
        if object:IsA("Beam") then
            Fx.watch(object)
        end

        -- New rays wait for their attachments; existing ones do not.
        task.spawn(Fx.spawn, object, not spawned)

    end

    local function styleSpawnedRay(object)

        -- Only rays that appear while you hold the knife (or just after
        -- you used it) can be yours.
        if not mayBeMine(object) then

            if os.clock() - lastClickTime <= SHOT_WINDOW then

                debugLog(
                    "IGNORED " .. object.ClassName .. " " .. object.Name
                    .. " - no knife in hand"
                )

            end

            return

        end

        -- Attachments (or replication) can arrive a moment after the ray.
        -- Right after a click keep checking for about one second;
        -- otherwise only a couple of quick checks.
        local tries = (isRecentShot() or hadKnifeRecently()) and 20 or 3
        local lastDistance = nil

        for _ = 1, tries do

            if not object.Parent
                or CURRENT_STYLE == "Normal" then

                return

            end

            if styledRays[object] == CURRENT_STYLE then
                return
            end

            lastDistance = distanceToKnife(object)

            if isNearEnough(lastDistance) then

                claimRay(object, true)

                return

            end

            task.wait(0.05)

        end

        if os.clock() - lastClickTime <= SHOT_WINDOW + 1 then

            debugLog(
                "IGNORED " .. object.ClassName .. " " .. object.Name
                .. " - too far ("
                .. (lastDistance and string.format("%.0f", lastDistance) or "?")
                .. " studs)"
            )

        end

    end

    ----------------------------------------------------
    -- THROWN KNIVES
    ----------------------------------------------------

    -- Weak keys: destroyed knives are cleaned up automatically.
    local styledThrownKnives = setmetatable({}, { __mode = "k" })

    -- Returns the top-most object with a knife-like name that contains
    -- this part, or nil when the part is not a loose knife (your own
    -- tool, another player's character, a KnifeDisplay...).
    local function findThrownKnifeRoot(object)

        if not object:IsA("BasePart") then
            return nil
        end

        local found = nil
        local current = object

        while current and current ~= workspace do

            if current == equippedKnife then
                return nil
            end

            if isKnifeDisplayName(current.Name) then
                return nil
            end

            if current:IsA("Model")
                and Players:GetPlayerFromCharacter(current) then

                return nil

            end

            if nameHasWord(current.Name, KNIFE_KEYWORDS) then
                found = current
            end

            current = current.Parent

        end

        return found

    end

    local function restyleThrownKnife(root)

        if not root.Parent or CURRENT_STYLE == "Normal" then
            return
        end

        -- Textures / Ghost look (nothing is stored: it is destroyed soon).
        changeDisplayTextures(root, true)

        -- Trails / beams that travel with the knife.
        for _, descendant in ipairs(root:GetDescendants()) do

            if (descendant:IsA("Beam") or descendant:IsA("Trail"))
                and not isOurFx(descendant) then

                applyEffectColor(descendant, true)

            end

        end

    end

    local function styleThrownKnife(root)

        -- Attachments / meshes can arrive a moment after the knife
        -- is parented, so check a few times.
        for _ = 1, 4 do

            if not root.Parent
                or CURRENT_STYLE == "Normal" then

                return

            end

            local distance = distanceToKnife(root)

            if distance and distance <= THROWN_NEAR_DISTANCE then

                restyleThrownKnife(root)

                -- Particles / glow of the style (Snow, Blood, Bee...).
                for _, descendant in ipairs(root:GetDescendants()) do

                    if (descendant:IsA("Beam") or descendant:IsA("Trail"))
                        and not isOurFx(descendant) then

                        task.spawn(Fx.spawn, descendant)

                    end

                end

                local host =
                    root:IsA("BasePart") and root
                    or root:FindFirstChildWhichIsA("BasePart", true)

                if host then
                    task.spawn(Fx.spawn, host)
                end

                -- Apply once more in case children were still loading.
                task.wait(0.15)
                restyleThrownKnife(root)

                return

            end

            task.wait(0.05)

        end

    end

    -- Rays that already exist (the game reuses them) are found by
    -- checking the cache right after every shot.
    local function scanForRays()

        if CURRENT_STYLE == "Normal" then
            return
        end

        for object in pairs(rayCache) do

            if not object.Parent
                or not object:IsDescendantOf(workspace) then

                rayCache[object] = nil

            elseif Perf.allowRay(object)
                and not (
                    equippedKnife
                    and object:IsDescendantOf(equippedKnife)
                )
                and not belongsToOtherPlayer(object) then

                local distance = distanceToKnife(object)

                if distance and distance <= RAY_NEAR_DISTANCE then

                    if styledRays[object] ~= CURRENT_STYLE then

                        claimRay(object, false)

                    elseif object:IsA("Beam") and object.Enabled then

                        -- Already recoloured: draw its effects again for
                        -- this shot (Fx.spawn skips duplicates).
                        task.spawn(Fx.spawn, object, true)

                    end

                end

            end

        end

    end

    local function debugSpawnedObject(object)

        local isRay =
            object:IsA("Beam")
            or object:IsA("Trail")

        if not (
            isRay
            or object:IsA("ParticleEmitter")
            or object:IsA("BasePart")
        ) then

            return

        end

        -- Parts and emitters only matter right after a click.
        if not isRay
            and os.clock() - lastClickTime > SHOT_WINDOW then

            return

        end

        task.wait() -- let attachments / properties settle

        if not object.Parent
            or belongsToOtherPlayer(object) then

            return

        end

        local character = player.Character

        local root =
            character
            and character:FindFirstChild("HumanoidRootPart")

        local distance = nil

        if root then

            for _, point in ipairs(getEffectPoints(object)) do

                local value = (point - root.Position).Magnitude

                if not distance or value < distance then
                    distance = value
                end

            end

        end

        if not isRay
            and (not distance or distance > 40) then

            return

        end

        local info = string.format(
            "%s %s - %s studs",
            object.ClassName,
            object.Name,
            distance and string.format("%.0f", distance) or "?"
        )

        if isRay then

            local okTexture, texture = pcall(function()
                return object.Texture
            end)

            if okTexture then

                info = info
                    .. " - texture: "
                    .. ((texture ~= "") and "yes" or "no")

            end

        end

        local parentName =
            object.Parent and object.Parent.Name or "?"

        debugLog(
            info .. " - in " .. parentName,
            info .. " - " .. object:GetFullName()
        )

    end

    -- Fill the cache once, in small steps so nothing freezes.
    task.spawn(function()

        local count = 0

        for _, object in ipairs(workspace:GetDescendants()) do

            if (object:IsA("Beam") or object:IsA("Trail"))
                and not isOurFx(object)
                and not Perf.isForeign(object) then

                rayCache[object] = true

            end

            count += 1

            if count % 4000 == 0 then
                task.wait()
            end

        end

    end)

    UserInputService.InputBegan:Connect(
        function(input)

            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then

                return

            end

            lastClickTime = os.clock()

            if DEBUG_EFFECTS then

                debugLog(
                    "CLICK - knife in hand: "
                    .. (getHeldKnife() and "yes" or "NO")
                    .. " - style: " .. CURRENT_STYLE
                )

            end

            if CURRENT_STYLE == "Normal"
                or not (getHeldKnife() or hadKnifeRecently()) then

                return

            end

            lastShotTime = os.clock()

            if not isOverOwnUI(input.Position) then
                Fx.muzzle(getKnifeOrigin())
            end

            if lastShotTime - lastScanTime < 0.4 then
                return
            end

            lastScanTime = lastShotTime

            task.spawn(function()

                for _, waitTime in ipairs({ 0.05, 0.15, 0.3 }) do

                    task.wait(waitTime)
                    scanForRays()

                end

            end)

        end
    )

    workspace.DescendantAdded:Connect(
        function(object)

            -- A knife that appears in the world next to you (thrown).
            if CURRENT_STYLE ~= "Normal"
                and object:IsA("BasePart")
                and (getHeldKnife() or hadKnifeRecently()) then

                local thrown = findThrownKnifeRoot(object)

                if thrown and not styledThrownKnives[thrown] then

                    styledThrownKnives[thrown] = true
                    task.spawn(styleThrownKnife, thrown)

                end

            end

            local isEffect =
                object:IsA("Beam")
                or object:IsA("Trail")

            -- Anything that is not a Beam / Trail only matters right
            -- after a shot, so ignore it the rest of the time.
            if not isEffect
                and not DEBUG_EFFECTS
                and (
                    CURRENT_STYLE == "Normal"
                    or not isRecentShot()
                ) then

                return

            end

            if isOurFx(object) then
                return
            end

            -- Effects of other scripts (Visuals, ...) are not rays: they
            -- are not even stored in the cache.
            if Perf.isForeign(object) then
                return
            end

            if DEBUG_EFFECTS then
                task.spawn(debugSpawnedObject, object)
            end

            if isEffect then
                rayCache[object] = true
            end

            if CURRENT_STYLE == "Normal" then
                return
            end

            if not (
                isEffect
                or (
                    object:IsA("BasePart")
                    and looksLikeRayPart(object)
                )
            ) then

                return

            end

            -- Rays inside your knife are handled by the tool watchers.
            if equippedKnife
                and object:IsDescendantOf(equippedKnife) then

                return

            end

            if belongsToOtherPlayer(object) then
                return
            end

            -- ONLY GAME RAY: leave beams / parts of other scripts alone.
            if not Perf.allowRay(object) then
                return
            end

            task.spawn(styleSpawnedRay, object)

        end
    )

end

setupRayWatcher()

--==================================================*
-- OPEN / CLOSE UI
--==================================================*

local mobileButton

local function toggleUI()

    main.Visible =
        not main.Visible

    if main.Visible then

        mobileButton.Text =
            "CLOSE UI"

    else

        mobileButton.Text =
            "OPEN UI"

    end

end

mobileButton =
    Instance.new("TextButton")

mobileButton.Name =
    "OpenPanel"

mobileButton.Size =
    UDim2.fromOffset(
        125,
        48
    )

-- Sits above the Gun Customizer button so both can be used together.
mobileButton.Position =
    UDim2.new(
        1,
        -140,
        1,
        -125
    )

mobileButton.BackgroundColor3 =
    UI_BLACK

mobileButton.BorderSizePixel = 0

mobileButton.Text =
    "CLOSE UI"

mobileButton.TextColor3 =
    UI_YELLOW

mobileButton.Font =
    Enum.Font.GothamBold

mobileButton.TextSize = 14

mobileButton.Parent =
    gui

local mobileCorner =
    Instance.new("UICorner")

mobileCorner.CornerRadius =
    UDim.new(0, 12)

mobileCorner.Parent =
    mobileButton

if savedMobilePosition then
    mobileButton.Position = savedMobilePosition
end

applyGoldTheme(mobileButton, 12, 2.5, false)

getUIPositions = function()

    return main.Position, mobileButton.Position

end

--==================================================*
-- MOBILE BUTTON DRAGGING
--==================================================*

local mobileDragging = false
local mobileDragStart
local mobileStartPosition
local mobileMoved = false

mobileButton.InputBegan:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        mobileDragging = true
        mobileMoved = false
        mobileDragStart = input.Position
        mobileStartPosition = mobileButton.Position

    end

end)

UserInputService.InputChanged:Connect(function(input)

    if not mobileDragging then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then

        return

    end

    local delta =
        input.Position - mobileDragStart

    if math.abs(delta.X) > 5
        or math.abs(delta.Y) > 5 then

        mobileMoved = true

    end

    mobileButton.Position = UDim2.new(
        mobileStartPosition.X.Scale,
        mobileStartPosition.X.Offset + delta.X,
        mobileStartPosition.Y.Scale,
        mobileStartPosition.Y.Offset + delta.Y
    )

end)

UserInputService.InputEnded:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if mobileDragging and not mobileMoved then
            toggleUI()
        elseif mobileDragging and mobileMoved then
            persist()
        end

        mobileDragging = false

    end

end)

--==================================================*
-- KEYBIND
--==================================================*

keybindButton.MouseButton1Click:Connect(
    function()

        if waitingForKey then
            return
        end

        waitingForKey = true

        keybindButton.Text =
            "PRESS A KEY..."

        status.Text =
            "Press a key • ESC to cancel"

    end
)

--==================================================*
-- KEYBOARD
--==================================================*

UserInputService.InputBegan:Connect(
    function(input)

        if input.UserInputType
            ~= Enum.UserInputType.Keyboard then

            return

        end

        if waitingForKey then

            if input.KeyCode
                == Enum.KeyCode.Escape then

                waitingForKey = false

                keybindButton.Text =
                    "HIDE UI: "
                    .. string.upper(hideKey.Name)

                status.Text =
                    "Key change cancelled."

                return

            end

            hideKey =
                input.KeyCode

            waitingForKey = false
            persist()

            keybindButton.Text =
                "HIDE UI: "
                .. string.upper(hideKey.Name)

            status.Text =
                "Hide key: "
                .. hideKey.Name

            return

        end

        if input.KeyCode == hideKey then
            toggleUI()
        end

    end
)

--==================================================*
-- CLOSE BUTTON
--==================================================*

closeButton.MouseButton1Click:Connect(
    function()

        main.Visible = false
        mobileButton.Text = "OPEN UI"

    end
)

--==================================================*
-- INITIAL STATE
--==================================================*

updateStyleUI()
updateAutoSaveUI()

local function restoreSavedStyle()

    local savedStyle = savedData.style

    if type(savedStyle) ~= "string"
        or savedStyle == "Normal" then

        return

    end

    local exists = false

    for _, style in ipairs(Styles) do

        if style.Name == savedStyle then

            exists = true
            break

        end

    end

    if not exists then
        return
    end

    selectStyle(savedStyle)

    local heldKnife = getHeldKnife()

    if heldKnife then
        applyStyleToKnife(heldKnife)
    end

end

restoreSavedStyle()

--==================================================*
-- LOADING SCREEN OUT
--==================================================*

TweenService:Create(
    loadingTitle,
    TweenInfo.new(0.35),
    {
        TextTransparency = 1
    }
):Play()

TweenService:Create(
    loadingSub,
    TweenInfo.new(0.35),
    {
        TextTransparency = 1
    }
):Play()

TweenService:Create(
    loadingBackground,
    TweenInfo.new(0.5),
    {
        BackgroundTransparency = 1
    }
):Play()

task.wait(0.55)

loadingGui:Destroy()

--==================================================*
-- LOADED
--==================================================*

print("========================================")
print("[ASTROXD] Knife Customizer Loaded")
print("[ASTROXD] Local-only system")
print("[ASTROXD] Starting Style: Normal")
print("[ASTROXD] RedScope:", RED_TEXTURE_ID)
print("[ASTROXD] BlueScope:", BLUE_TEXTURE_ID)
print("[ASTROXD] Purple:", PURPLE_TEXTURE_ID)
print("[ASTROXD] VoidScope: WHITE -> BLACK")
print("[ASTROXD] Rosescope: PINK")
print("[ASTROXD] WhiteScope: WHITE")
print("[ASTROXD] GhostScope: KNIFEDISPLAY / NO TEXTURE / WHITE / 50%")
print("[ASTROXD] GhostScope also applies to equipped Knife")
print("[ASTROXD] All scopes use nearest KnifeDisplay")
print("[ASTROXD] Knife keywords:", table.concat(KNIFE_KEYWORDS, ", "))
print("[ASTROXD] Hide Key:", hideKey.Name)
print("[ASTROXD] Save file:", SAVE_FILE, saveSupported and "(enabled)" or "(writefile unavailable)")
print("[ASTROXD] Auto-save:", autoSaveEnabled)
print("[ASTROXD] Styles:", #Styles - 1, "(+ Normal)")
print("[ASTROXD] Beam effects:", effectsEnabled, "• Muzzle:", Perf.muzzle, "• Particles:", Perf.particles, "• Glow:", Perf.glow, "• Mode:", Perf.mode, "• Trail:", Perf.trail)
print("========================================")
