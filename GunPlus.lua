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
local GUN_NAMES = { Gun = true } -- agrega aquí otros nombres si el modded usa otro
local COOLDOWN = 5               -- segundos tras guardar el arma en los que se siguen bloqueando animaciones
local SOUND_ID = "rbxassetid://6968135315"
local SOUND_DELAY = 0.05

-- Estado
local features = { blockAnims = false, equipSound = false }
local gunEquipped = false
local lastUnequip = -math.huge
local charConns = {}
local bindId = 0

local function isGun(child)
    return child:IsA("Tool") and GUN_NAMES[child.Name] == true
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
    gunEquipped = false

    local humanoid = character:WaitForChild("Humanoid", 10)
    local animator = humanoid and humanoid:WaitForChild("Animator", 10)
    if not animator or myId ~= bindId then return end -- respawn mientras esperaba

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
        if isGun(child) then onGunToggled(true) end
    end))

    table.insert(charConns, character.ChildRemoved:Connect(function(child)
        if isGun(child) then onGunToggled(false) end
    end))

    table.insert(charConns, animator.AnimationPlayed:Connect(function(track)
        if not features.blockAnims then return end
        if track.Priority ~= Enum.AnimationPriority.Action then return end
        if gunEquipped or (os.clock() - lastUnequip) <= COOLDOWN then
            track:Stop()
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
