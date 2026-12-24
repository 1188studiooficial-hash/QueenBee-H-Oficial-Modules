--> GunPlus | Murder Mystery 2 + Murder Mystery Modded
local shared = odh_shared_plugins

task.spawn(function()
    shared.load_from_github_url("/aux0on/CrashHandler/refs/heads/main/Prevention.lua")
end)

local game_name = shared.game_name
local SUPPORTED = {
    ["Murder Mystery 2"] = "MM2",
    ["Murder Mystery Modded"] = "MMM",
}
if not SUPPORTED[game_name] then return end

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local LocalPlayer = Players.LocalPlayer

-- Config
local GUN_NAMES = { Gun = true } -- nombres exactos; también se acepta cualquier Tool que contenga "gun"
local COOLDOWN = 5               -- segundos tras guardar el arma en los que se siguen bloqueando animaciones
local SOUND_ID = "rbxassetid://6968135315"
local SOUND_DELAY = 0.05

-- Config Dual Gun: rot = grados X/Y/Z, pos = centésimas de stud X/Y/Z (respecto a la mano izquierda)
local DUAL_DEFAULT = { rot = { 180, 160, 0 }, pos = { -10, -40, -50 } }
local DUAL_MAX_PARTS = 12
local DUAL_DELAY = 0.15   -- espera a que el juego suelde el arma a la mano
local DUAL_RESYNC = 0.5   -- segunda lectura de la posición por si la soldadura llegó tarde
local DUAL_CHECK = 0.5    -- cada cuánto se revisa que la copia siga ahí
local DUAL_VISUAL = {
    SpecialMesh = true, BlockMesh = true, CylinderMesh = true, FileMesh = true,
    Decal = true, Texture = true, SurfaceAppearance = true,
}

-- Config animación de sostener (solo con Dual Gun activo y el arma en la mano)
local HOLD_ANIM_ID = "rbxassetid://101928848598930"
local HOLD_FADE = 0.15
local HOLD_IGNORED = {} -- IDs del juego que NO deben pausar la pose, ej: ["rbxassetid://123"] = true
local AVATAR_FOLDERS = { -- carpetas de "Animate" que son del avatar (los emotes quedan fuera)
    idle = true, walk = true, run = true, jump = true, fall = true, climb = true,
    sit = true, swim = true, swimidle = true, toolnone = true, mood = true,
}

-- Estado
local features = { blockAnims = false, equipSound = false }
local gunEquipped = false
local lastUnequip = -math.huge
local charConns = {}
local bindId = 0

local function isGun(child)
    if not child:IsA("Tool") then return false end
    return GUN_NAMES[child.Name] == true or child.Name:lower():find("gun", 1, true) ~= nil
end

-- Dual Gun: copia visual (local) del arma en la otra mano
local dual = {
    on = false,
    folder = nil,
    tool = nil,
    right = nil,
    parts = {},
    loopId = 0,
    rot = table.clone(DUAL_DEFAULT.rot),
    pos = table.clone(DUAL_DEFAULT.pos),
}

-- Espejo respecto al plano YZ
local function mirror(cf)
    local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
    return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end

local function dualOffset()
    local pos, rot = dual.pos, dual.rot
    return CFrame.new(pos[1] / 100, pos[2] / 100, pos[3] / 100)
        * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
end

-- Aplica los ajustes en vivo, sin reconstruir el modelo
local function refitDual()
    local offset = dualOffset()
    for _, p in ipairs(dual.parts) do
        if p.weld.Parent then
            p.weld.C0 = offset * p.base
        end
    end
end

local function clearDual()
    if dual.folder then
        dual.folder:Destroy()
    end
    dual.folder, dual.tool, dual.right = nil, nil, nil
    table.clear(dual.parts)
end

-- Vuelve a leer dónde está cada pieza respecto a la mano derecha
local function syncDual(folder)
    local right = dual.right
    if dual.folder ~= folder or not (right and right.Parent) then return end
    for _, p in ipairs(dual.parts) do
        if p.src.Parent then
            p.base = mirror(right.CFrame:ToObjectSpace(p.src.CFrame))
        end
    end
    refitDual()
end

local function findGun(character)
    local exact = character:FindFirstChild("Gun")
    if exact and exact:IsA("Tool") then return exact end
    for _, child in ipairs(character:GetChildren()) do
        if isGun(child) then return child end
    end
    return nil
end

local function buildDual(character, tool)
    clearDual()

    local right = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
    local left = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
    if not (right and left) then return end

    local folder = Instance.new("Folder")
    folder.Name = "GunPlus_DualGun"
    local offset = dualOffset()

    for _, part in ipairs(tool:GetDescendants()) do
        if #dual.parts >= DUAL_MAX_PARTS then break end
        if part:IsA("BasePart") then
            local wasArchivable = part.Archivable
            part.Archivable = true -- Clone() devuelve nil con piezas no archivables
            local copy = part:Clone()
            part.Archivable = wasArchivable

            if copy then
                -- solo mallas y texturas: sin scripts, sonidos ni soldaduras
                for _, child in ipairs(copy:GetChildren()) do
                    if not DUAL_VISUAL[child.ClassName] then child:Destroy() end
                end
                copy.Anchored = false
                copy.CanCollide = false
                copy.CanQuery = false
                copy.CanTouch = false
                copy.Massless = true

                local base = mirror(right.CFrame:ToObjectSpace(part.CFrame))
                local weld = Instance.new("Weld")
                weld.Part0, weld.Part1 = left, copy
                weld.C0 = offset * base
                copy.Parent = folder
                weld.Parent = copy

                table.insert(dual.parts, { src = part, weld = weld, base = base })
            end
        end
    end

    if #dual.parts == 0 then -- el arma aún no cargó; se reintenta en la siguiente revisión
        folder:Destroy()
        return
    end

    folder.Parent = character
    dual.folder, dual.tool, dual.right = folder, tool, right
    task.delay(DUAL_RESYNC, syncDual, folder)
end

-- Animación de sostener: se pausa con animaciones que no son del avatar y vuelve al terminar
local hold = { on = false, animId = nil, character = nil, humanoid = nil, animator = nil, track = nil, reported = {} }

local function isAvatarAnim(id, priority)
    local animate = hold.character:FindFirstChild("Animate")
    if not animate then return priority == Enum.AnimationPriority.Core end
    for _, folder in ipairs(animate:GetChildren()) do
        if AVATAR_FOLDERS[folder.Name] then
            for _, anim in ipairs(folder:GetChildren()) do
                if anim:IsA("Animation") and anim.AnimationId == id then return true end
            end
        end
    end
    return false
end

local function interruptsHold(track)
    if track == hold.track then return false end
    local priority = track.Priority
    if priority == Enum.AnimationPriority.Idle or priority == Enum.AnimationPriority.Movement then return false end
    -- una animación Action en bucle suele ser la pose de arma del propio juego: se tapa
    if priority == Enum.AnimationPriority.Action and track.Looped then return false end
    local id = track.Animation and track.Animation.AnimationId or ""
    if HOLD_IGNORED[id] then return false end
    return not isAvatarAnim(id, priority)
end

local function loadHoldTrack()
    if hold.track or not hold.animId then return hold.track end

    local animation = Instance.new("Animation")
    animation.AnimationId = hold.animId
    local ok, track = pcall(function()
        return hold.animator:LoadAnimation(animation)
    end)
    if not ok then return nil end

    track.Priority = Enum.AnimationPriority.Action4
    track.Looped = true
    hold.track = track

    task.delay(3, function()
        if hold.track == track and track.Length == 0 then
            shared.Notify("GunPlus: la animación de sostener no cargó en este juego", 5)
        end
    end)
    return track
end

local function updateHold()
    local humanoid = hold.humanoid
    local shouldPlay = hold.on and dual.on and dual.folder ~= nil
        and humanoid ~= nil and humanoid.Health > 0

    if shouldPlay then
        for _, track in ipairs(hold.animator:GetPlayingAnimationTracks()) do
            if track.IsPlaying and interruptsHold(track) then
                shouldPlay = false
                local id = track.Animation and track.Animation.AnimationId or "?"
                if not hold.reported[id] then
                    hold.reported[id] = true
                    print("[GunPlus] pose en pausa por:", id, track.Priority.Name)
                end
                break
            end
        end
    end

    if shouldPlay then
        local track = loadHoldTrack()
        if track and not track.IsPlaying then track:Play(HOLD_FADE) end
    elseif hold.track and hold.track.IsPlaying then
        hold.track:Stop(HOLD_FADE)
    end
end

local function setHold(state)
    hold.on = state
    updateHold()
end

-- Si el ID es de un emote del catálogo, obtiene la animación real que trae dentro
task.spawn(function()
    local id = HOLD_ANIM_ID
    local ok, objects = pcall(function()
        return game:GetObjects(id)
    end)
    local first = ok and objects and objects[1]
    if first then
        local animation = first:IsA("Animation") and first or first:FindFirstChildWhichIsA("Animation", true)
        if animation then id = animation.AnimationId end
    end
    hold.animId = id
    updateHold()
end)

-- Crea, reconstruye o limpia la copia según lo que haya en la mano
local function checkDual()
    if not dual.on then return end

    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local tool = humanoid and humanoid.Health > 0 and findGun(character)

    if not tool then
        clearDual()
    elseif tool ~= dual.tool or not (dual.folder and dual.folder.Parent == character) then
        buildDual(character, tool)
    end
    updateHold()
end

local function setDual(state)
    dual.on = state
    dual.loopId += 1
    if not state then
        clearDual()
        updateHold()
        return
    end

    local myId = dual.loopId
    task.spawn(function()
        while dual.on and dual.loopId == myId do
            checkDual()
            task.wait(DUAL_CHECK)
        end
    end)
end

local function disconnectChar()
    for i = #charConns, 1, -1 do
        charConns[i]:Disconnect()
        charConns[i] = nil
    end
end

local function playSound(character)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local sound = Instance.new("Sound")
    sound.SoundId = SOUND_ID
    sound.Volume = 1
    sound.Parent = hrp
    sound.Ended:Once(function()
        sound:Destroy()
    end)
    sound:Play()
    Debris:AddItem(sound, 5) -- respaldo por si Ended nunca se dispara
end

local function bindCharacter(character)
    bindId += 1
    local myId = bindId

    disconnectChar()
    clearDual()
    gunEquipped = false
    hold.character, hold.humanoid, hold.animator, hold.track = nil, nil, nil, nil

    local humanoid = character:WaitForChild("Humanoid", 10)
    local animator = humanoid and humanoid:WaitForChild("Animator", 10)
    if not animator or myId ~= bindId then return end -- respawn mientras esperaba
    hold.character, hold.humanoid, hold.animator = character, humanoid, animator

    for _, child in ipairs(character:GetChildren()) do
        if isGun(child) then
            gunEquipped = true
            break
        end
    end

    local function onGunToggled(equipped)
        gunEquipped = equipped
        if not equipped then
            lastUnequip = os.clock()
        end
        -- no sonar si el arma desaparece por muerte/respawn
        if features.equipSound and character.Parent and humanoid.Health > 0 then
            task.delay(SOUND_DELAY, playSound, character)
        end
    end

    table.insert(charConns, character.ChildAdded:Connect(function(child)
        if isGun(child) then
            onGunToggled(true)
            task.delay(DUAL_DELAY, checkDual)
        end
    end))

    table.insert(charConns, character.ChildRemoved:Connect(function(child)
        if child == dual.tool then
            clearDual()
            updateHold()
        end
        if isGun(child) then onGunToggled(false) end
    end))

    table.insert(charConns, humanoid.Died:Connect(function()
        clearDual()
        updateHold()
    end))

    table.insert(charConns, animator.AnimationPlayed:Connect(function(track)
        if features.blockAnims and track.Priority == Enum.AnimationPriority.Action
            and (gunEquipped or (os.clock() - lastUnequip) <= COOLDOWN) then
            track:Stop()
            return
        end
        if hold.on and dual.on and interruptsHold(track) then
            updateHold()
            track.Stopped:Once(updateHold)
        end
    end))
end

LocalPlayer.CharacterAdded:Connect(bindCharacter)
if LocalPlayer.Character then
    task.spawn(bindCharacter, LocalPlayer.Character)
end

-- UI
local tab = shared.CreateTab("GunPlus", "/1188studiooficial-hash/AstroGunPlus/refs/heads/main/GunPlus%20Icon")
local section = tab:AddSection("GunPlus", SUPPORTED[game_name])

section:AddToggle("Disable Gun Animations", function(state)
    features.blockAnims = state
end)

section:AddToggle("Enable Un/Equip Sounds", function(state)
    features.equipSound = state
end)

local dualSection = tab:AddSection("Dual Gun", SUPPORTED[game_name])

dualSection:AddToggle("Enable Dual Gun", setDual)
dualSection:AddToggle("Enable Dual Hold Animation", setHold)

local sliders = {}

local function addAdjustSlider(label, key, axis, limit)
    local slider = dualSection:AddSlider(label, -limit, limit, DUAL_DEFAULT[key][axis], function(value)
        dual[key][axis] = value
        refitDual()
    end)
    table.insert(sliders, { slider = slider, default = DUAL_DEFAULT[key][axis] })
end

addAdjustSlider("Rotation X", "rot", 1, 180)
addAdjustSlider("Rotation Y", "rot", 2, 180)
addAdjustSlider("Rotation Z", "rot", 3, 180)
addAdjustSlider("Position X", "pos", 1, 200)
addAdjustSlider("Position Y", "pos", 2, 200)
addAdjustSlider("Position Z", "pos", 3, 200)

dualSection:AddButton("Reset Dual Gun Adjustments", function()
    for _, entry in ipairs(sliders) do
        entry.slider:SetValue(entry.default)
    end
end)
