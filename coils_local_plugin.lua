--> Overdrive H On Top. | Speed Coil + Gravity Coil + Golden Magic Carpet + Crossbow of the Sea (locales, solo cliente)

local shared = odh_shared_plugins

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local tab = shared.CreateTab("Coils", "/1188studiooficial-hash/AstroCoilsGears/refs/heads/main/Coils%20Icon")
local section = tab:AddSection("Local Coils", "CLIENT ONLY")

--------------------------------------------------------------------
-- CONFIG (editable desde los sliders)
--------------------------------------------------------------------
local config = {
    walkSpeed = 32,           -- Speed Coil: velocidad al caminar
    gravityPercent = 75,      -- Gravity Coil: % de gravedad que se cancela (original: 0.75)

    carpetSpeed = 120,        -- Carpet: velocidad de vuelo
    carpetFollowPitch = true, -- Carpet: true = se inclina hacia donde apunta la cámara (como /fly)
    carpetScale = 1,          -- Carpet: escala del mesh (ajústala si sale muy grande/chica)
    carpetYaw = 0,            -- Carpet: rotación del agarre en Y (botón en la UI)
    carpetPitch = 0,          -- Carpet: rotación del agarre en X (botón en la UI)
    carpetArmAngle = 100,     -- Carpet: qué tanto levanta el brazo derecho (0 = abajo, 90 = al frente)

    waterSize = 12,           -- Crossbow: diámetro de la bola de agua (studs)
    waterDuration = 2,        -- Crossbow: segundos antes de que el agua desaparezca
    arrowSpeed = 200,         -- Crossbow: velocidad de la flecha
    crossbowYaw = 0,          -- Crossbow: rotación del agarre (0/90/180/270), botón en la UI
    bouncePower = 70,         -- Crossbow: impulso mínimo al rebotar en el agua (0 = sin rebote)
}

local enabled = { speed = false, gravity = false, carpet = false, crossbow = false }
local tools = {}

--------------------------------------------------------------------
-- DATOS DEL SCANNER (coils)
--------------------------------------------------------------------
local COILS = {
    speed = {
        name = "SpeedCoil",
        grip = CFrame.new(
            -3.39994735e-08, 3.39994877e-08, -0.99999994,
            -0.707106709, -0.707106829, 1.16108947e-15,
            0.707106829, -0.707106709, 1.16108926e-15,
            0, -1.64202843e-15, 1
        ),
        size = Vector3.new(1.3, 1.3, 2.4),
        color = Color3.new(0.768627, 0.156863, 0.109804),
        meshId = "rbxassetid://16606212",
        textureId = "rbxassetid://99170547",
        soundId = "rbxassetid://99173388",
        iconId = "rbxassetid://99170415", -- icono del Backpack
    },
    gravity = {
        name = "GravityCoil",
        grip = CFrame.new(
            0, 0, 1,
            -1, 0, 0,
            0, 1, 0,
            0, 0, -1
        ),
        size = Vector3.new(1, 1.2, 2),
        color = Color3.new(0.803922, 0.803922, 0.803922),
        meshId = "rbxassetid://16606212",
        textureId = "rbxassetid://16606141",
        soundId = "rbxassetid://16619553",
        iconId = "rbxassetid://16619617", -- icono del Backpack
    },
}

--------------------------------------------------------------------
-- CONSTRUCTOR DEL TOOL (Handle + Mesh + Sound + Attachment)
--------------------------------------------------------------------
local function buildTool(data)
    local tool = Instance.new("Tool")
    tool.Name = data.name
    tool.RequiresHandle = true
    tool.CanBeDropped = false -- evita que se caiga y quede huérfano
    tool.Grip = data.grip
    tool.TextureId = data.iconId

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = data.size
    handle.Color = data.color
    handle.Material = Enum.Material.Plastic
    handle.Transparency = 0
    handle.Reflectance = 0
    handle.CanCollide = true
    handle.Parent = tool

    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "Mesh"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = data.meshId
    mesh.TextureId = data.textureId
    mesh.Scale = Vector3.new(0.7, 0.7, 0.7)
    mesh.Offset = Vector3.zero
    mesh.VertexColor = Vector3.one
    mesh.Parent = handle

    local sound = Instance.new("Sound")
    sound.Name = "CoilSound"
    sound.SoundId = data.soundId
    sound.Volume = 1
    sound.PlaybackSpeed = 1
    sound.Looped = false
    sound.RollOffMaxDistance = 10000
    sound.Parent = handle

    local grip = Instance.new("Attachment")
    grip.Name = "RightGripAttachment"
    grip.Position = Vector3.new(0, 0, -1)
    grip.Orientation = Vector3.new(0, 0, 135)
    grip.Parent = handle

    return tool
end

--------------------------------------------------------------------
-- LÓGICA: SPEED COIL
--------------------------------------------------------------------
local function setupSpeed(tool)
    local humanoid, originalSpeed

    local function restore()
        if humanoid and humanoid.Parent and originalSpeed then
            humanoid.WalkSpeed = originalSpeed
        end
        humanoid, originalSpeed = nil, nil
    end

    tool.Equipped:Connect(function()
        local character = tool.Parent
        humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end

        originalSpeed = humanoid.WalkSpeed
        humanoid.WalkSpeed = config.walkSpeed
        humanoid.Died:Once(restore)
    end)

    tool.Unequipped:Connect(restore)
    tool.Destroying:Connect(restore)

    -- permite aplicar cambios del slider en vivo
    return function()
        if humanoid and humanoid.Parent then
            humanoid.WalkSpeed = config.walkSpeed
        end
    end
end

--------------------------------------------------------------------
-- LÓGICA: GRAVITY COIL
--------------------------------------------------------------------
local function setupGravity(tool)
    local force, attachment

    local function remove()
        if force then force:Destroy() force = nil end
        if attachment then attachment:Destroy() attachment = nil end
    end

    local function refresh()
        if not force then return end
        local root = attachment and attachment.Parent
        if not root then return end
        force.Force = Vector3.new(
            0,
            workspace.Gravity * root.AssemblyMass * (config.gravityPercent / 100),
            0
        )
    end

    tool.Equipped:Connect(function()
        local character = tool.Parent
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root then return end

        remove()

        attachment = Instance.new("Attachment")
        attachment.Name = "GravityCoilAttachment"
        attachment.Parent = root

        force = Instance.new("VectorForce")
        force.Name = "GravityCoilForce"
        force.Attachment0 = attachment
        force.RelativeTo = Enum.ActuatorRelativeTo.World
        force.ApplyAtCenterOfMass = true
        force.Parent = root

        task.defer(refresh) -- espera a que el Handle se suelde (cuenta en la masa)
        humanoid.Died:Once(remove)
    end)

    tool.Unequipped:Connect(remove)
    tool.Destroying:Connect(remove)

    return refresh
end

--------------------------------------------------------------------
-- GOLDEN MAGIC CARPET (gear 1016183873) - la sostienes en la mano
--------------------------------------------------------------------
local CARPET = {
    name = "Golden Magic Carpet",
    meshId = "rbxassetid://223079737",
    textureId = "rbxassetid://1014108463",
    iconId = "rbxassetid://1014109561", -- icono del Backpack (Tool.TextureId)
    handleSize = Vector3.new(4, 0.2, 5), -- aproximado (sin datos del scanner)
}

local function carpetGrip()
    return CFrame.Angles(math.rad(config.carpetPitch), math.rad(config.carpetYaw), 0)
end

local function buildCarpetTool()
    local tool = Instance.new("Tool")
    tool.Name = CARPET.name
    tool.ToolTip = CARPET.name
    tool.TextureId = CARPET.iconId
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.Grip = carpetGrip()

    -- La alfombra visible ES el Handle: se queda en la mano
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = CARPET.handleSize
    handle.CanCollide = false
    handle.Massless = true
    handle.Parent = tool

    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "Mesh"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = CARPET.meshId
    mesh.TextureId = CARPET.textureId
    mesh.Scale = Vector3.one * config.carpetScale
    mesh.Parent = handle

    return tool
end

local function findRightShoulder(character)
    for _, d in ipairs(character:GetDescendants()) do
        if d:IsA("Motor6D") and (d.Name == "RightShoulder" or d.Name == "Right Shoulder") then
            return d
        end
    end
end

-- Gira el hombro sobre el eje X del torso (positivo = brazo hacia el frente)
local function raisedC0(base, angleDeg)
    local pivot = CFrame.new(base.Position)
    return pivot * CFrame.Angles(math.rad(angleDeg), 0, 0) * (pivot:Inverse() * base)
end

local function setupCarpet(tool)
    local humanoid, root, animate
    local trailPart, attachment, velocity, align, loop
    local savedAutoRotate, savedAnimateDisabled
    local shoulder, shoulderBaseC0
    local conns = {}

    local function freezePose()
        -- Detiene cualquier animación para que el personaje quede estático
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        local list = animator and animator:GetPlayingAnimationTracks()
            or (humanoid and humanoid:GetPlayingAnimationTracks())
        if list then
            for _, track in ipairs(list) do
                track:Stop(0)
            end
        end
    end

    local function stop()
        if loop then loop:Disconnect() loop = nil end
        for _, c in ipairs(conns) do c:Disconnect() end
        table.clear(conns)

        for _, inst in ipairs({ trailPart, velocity, align, attachment }) do
            if inst then inst:Destroy() end
        end
        trailPart, attachment, velocity, align = nil, nil, nil, nil

        if humanoid and humanoid.Parent then
            if savedAutoRotate ~= nil then humanoid.AutoRotate = savedAutoRotate end
            humanoid.PlatformStand = false
        end
        if shoulder and shoulder.Parent and shoulderBaseC0 then
            shoulder.C0 = shoulderBaseC0 -- baja el brazo
        end
        shoulder, shoulderBaseC0 = nil, nil

        if animate and animate.Parent and savedAnimateDisabled ~= nil then
            animate.Disabled = savedAnimateDisabled
        end
        humanoid, root, animate = nil, nil, nil
        savedAutoRotate, savedAnimateDisabled = nil, nil
    end

    -- Estela dorada (parte invisible pegada al personaje, sin rotación)
    local function buildTrail()
        trailPart = Instance.new("Part")
        trailPart.Name = "CarpetTrailAnchor"
        trailPart.Size = Vector3.new(0.2, 0.2, 0.2)
        trailPart.Transparency = 1
        trailPart.CanCollide = false
        trailPart.CanTouch = false
        trailPart.CanQuery = false
        trailPart.Massless = true
        trailPart.CFrame = root.CFrame * CFrame.new(0, -1, 0)
        trailPart.Parent = root.Parent

        local weld = Instance.new("Weld")
        weld.Part0 = root
        weld.Part1 = trailPart
        weld.C0 = CFrame.new(0, -1, 0)
        weld.Parent = trailPart

        local a0 = Instance.new("Attachment")
        a0.Position = Vector3.new(-1.5, 0, 1.5)
        a0.Parent = trailPart
        local a1 = Instance.new("Attachment")
        a1.Position = Vector3.new(1.5, 0, 1.5)
        a1.Parent = trailPart

        local trail = Instance.new("Trail")
        trail.Attachment0 = a0
        trail.Attachment1 = a1
        trail.Lifetime = 1.5
        trail.MinLength = 0.05
        trail.FaceCamera = true
        trail.LightEmission = 0.6
        trail.Color = ColorSequence.new(Color3.fromRGB(255, 225, 90), Color3.fromRGB(255, 170, 0))
        trail.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.1),
            NumberSequenceKeypoint.new(1, 1),
        })
        trail.Parent = trailPart
    end

    tool.Equipped:Connect(function()
        stop()

        local character = tool.Parent
        humanoid = character and character:FindFirstChildOfClass("Humanoid")
        root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root then return end

        savedAutoRotate = humanoid.AutoRotate
        humanoid.AutoRotate = false
        humanoid.PlatformStand = true -- sin caminar / caer / saltar

        -- Desactiva el script de animaciones => pose estática (alfombra en la mano)
        animate = character:FindFirstChild("Animate")
        if animate and (animate:IsA("LocalScript") or animate:IsA("Script")) then
            savedAnimateDisabled = animate.Disabled
            animate.Disabled = true
        else
            animate = nil
        end
        freezePose()

        -- Brazo derecho (R6 y R15): se levanta para sostener la alfombra
        shoulder = findRightShoulder(character)
        shoulderBaseC0 = shoulder and shoulder.C0

        attachment = Instance.new("Attachment")
        attachment.Name = "CarpetAttachment"
        attachment.Parent = root

        -- Velocidad 0 cuando no hay input => se queda flotando fijo
        velocity = Instance.new("LinearVelocity")
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        velocity.MaxForce = math.huge
        velocity.VectorVelocity = Vector3.zero
        velocity.Parent = root

        align = Instance.new("AlignOrientation")
        align.Attachment0 = attachment
        align.Mode = Enum.OrientationAlignmentMode.OneAttachment
        align.RigidityEnabled = true -- orientación fija, sin deslizarse
        align.Responsiveness = 200
        align.MaxTorque = math.huge
        align.CFrame = root.CFrame.Rotation
        align.Parent = root

        buildTrail()

        table.insert(conns, humanoid.Died:Connect(stop))

        loop = RunService.RenderStepped:Connect(function()
            if not (humanoid and root and root.Parent) then return end
            local cam = workspace.CurrentCamera
            if not cam then return end

            freezePose()

            if shoulder and shoulder.Parent and shoulderBaseC0 then
                shoulder.C0 = raisedC0(shoulderBaseC0, config.carpetArmAngle)
            end

            local look = cam.CFrame.LookVector
            local right = cam.CFrame.RightVector
            local dir = Vector3.zero

            if not UserInputService:GetFocusedTextBox() then
                local K = Enum.KeyCode
                if UserInputService:IsKeyDown(K.W) or UserInputService:IsKeyDown(K.Up) then dir += look end
                if UserInputService:IsKeyDown(K.S) or UserInputService:IsKeyDown(K.Down) then dir -= look end
                if UserInputService:IsKeyDown(K.D) or UserInputService:IsKeyDown(K.Right) then dir += right end
                if UserInputService:IsKeyDown(K.A) or UserInputService:IsKeyDown(K.Left) then dir -= right end
            end

            local flatLook = Vector3.new(look.X, 0, look.Z)

            -- Móvil / gamepad: usa MoveDirection como respaldo
            if dir.Magnitude == 0 and flatLook.Magnitude > 0.01 then
                local md = humanoid.MoveDirection
                if md.Magnitude > 0 then
                    local fl = flatLook.Unit
                    local fr = Vector3.new(right.X, 0, right.Z).Unit
                    dir = look * md:Dot(fl) + right * md:Dot(fr)
                end
            end

            -- Movimiento instantáneo: velocidad exacta con input, 0 al soltar
            local target = Vector3.zero
            if dir.Magnitude > 0 then
                target = dir.Unit * config.carpetSpeed
            end
            velocity.VectorVelocity = target

            -- El personaje queda fijo mirando hacia donde apunta la cámara
            if config.carpetFollowPitch then
                align.CFrame = CFrame.lookAt(Vector3.zero, look)
            elseif flatLook.Magnitude > 0.01 then
                align.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
            end
        end)
    end)

    tool.Unequipped:Connect(stop)
    tool.Destroying:Connect(stop)

    -- aplica cambios de tamaño / rotación del agarre en vivo
    return function()
        local handle = tool:FindFirstChild("Handle")
        local mesh = handle and handle:FindFirstChildOfClass("SpecialMesh")
        if mesh then mesh.Scale = Vector3.one * config.carpetScale end
        tool.Grip = carpetGrip()
    end
end

--------------------------------------------------------------------
-- CROSSBOW OF THE SEA (gear 236438668) - flechas que crean agua (solo cliente)
--------------------------------------------------------------------
local CROSSBOW = {
    name = "Crossbow of the Sea",
    iconId = "rbxassetid://235108271",
    meshId = "rbxassetid://235107551",
    textureId = "rbxassetid://235107780",
    handleSize = Vector3.new(1, 1, 2), -- aproximado (sin datos del scanner)
    meshScale = Vector3.one,
    cooldown = 0.6,
}

local Terrain = workspace.Terrain
local VOXEL = 4
local activeWaters = {} -- en orden de creación

local function regionMin(region)
    return region.CFrame.Position - region.Size / 2
end

local function regionsOverlap(a, b)
    local aMin, bMin = regionMin(a), regionMin(b)
    local aMax, bMax = aMin + a.Size, bMin + b.Size
    return aMin.X < bMax.X and aMax.X > bMin.X
        and aMin.Y < bMax.Y and aMax.Y > bMin.Y
        and aMin.Z < bMax.Z and aMax.Z > bMin.Z
end

-- Cada snapshot guarda SOLO el terreno original (sin agua de otras bolas).
-- Si la zona se solapa con una bola activa, copia los datos "limpios" de ella.
local function inheritBase(entry)
    local mats, occs = entry.materials, entry.occupancies
    local sx, sy, sz = #mats, #mats[1], #mats[1][1]
    local nMin = regionMin(entry.region)

    for _, old in ipairs(activeWaters) do
        if old.materials and regionsOverlap(entry.region, old.region) then
            local oMin = regionMin(old.region)
            local ox = math.round((nMin.X - oMin.X) / VOXEL)
            local oy = math.round((nMin.Y - oMin.Y) / VOXEL)
            local oz = math.round((nMin.Z - oMin.Z) / VOXEL)
            local oMats, oOccs = old.materials, old.occupancies
            local osx, osy, osz = #oMats, #oMats[1], #oMats[1][1]

            for i = 1, sx do
                local oi = i + ox
                if oi >= 1 and oi <= osx then
                    for j = 1, sy do
                        local oj = j + oy
                        if oj >= 1 and oj <= osy then
                            for k = 1, sz do
                                local ok = k + oz
                                if ok >= 1 and ok <= osz then
                                    mats[i][j][k] = oMats[oi][oj][ok]
                                    occs[i][j][k] = oOccs[oi][oj][ok]
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function restoreWater(entry)
    if entry.restored then return end
    entry.restored = true

    local idx = table.find(activeWaters, entry)
    if idx then table.remove(activeWaters, idx) end

    if entry.materials then
        -- Devuelve el terreno original de la zona
        Terrain:WriteVoxels(entry.region, VOXEL, entry.materials, entry.occupancies)
        -- Vuelve a dibujar las bolas que seguían activas y se solapaban con esta zona
        for _, other in ipairs(activeWaters) do
            if regionsOverlap(entry.region, other.region) then
                Terrain:FillBall(other.pos, other.radius, Enum.Material.Water)
            end
        end
    else
        Terrain:FillBall(entry.pos, entry.radius, Enum.Material.Air)
    end
end

local function restoreAllWater()
    for i = #activeWaters, 1, -1 do
        restoreWater(activeWaters[i])
    end
end

local function spawnTemporaryWater(hitPosition, hitNormal, hitEntry)
    local radius = config.waterSize / 2
    local normal = hitNormal or Vector3.yAxis
    local center = hitPosition
    local used = {}

    -- Si la flecha pegó en una bola de agua, la nueva se pega justo en ESE lado
    -- (arriba, costado o abajo), un poco encimada para que se junten
    if hitEntry then
        used[hitEntry] = true
        center = hitEntry.pos + normal * (hitEntry.radius + radius) * 0.85
    end

    -- Si ese lugar ya está ocupado por otra bola, la cadena sigue en la misma dirección
    local found = true
    while found do
        found = false
        for _, e in ipairs(activeWaters) do
            if not used[e] and (e.pos - center).Magnitude < (e.radius + radius) * 0.7 then
                used[e] = true
                center = e.pos + normal * (e.radius + radius) * 0.85
                found = true
                break
            end
        end
    end

    local margin = Vector3.one * VOXEL
    local region = Region3.new(
        center - Vector3.one * radius - margin,
        center + Vector3.one * radius + margin
    ):ExpandToGrid(VOXEL)

    local entry = {
        pos = center,
        radius = radius,
        region = region,
    }

    -- Guarda el terreno original de la zona para restaurarlo después
    local ok, materials, occupancies = pcall(function()
        return Terrain:ReadVoxels(region, VOXEL)
    end)
    if ok then
        entry.materials, entry.occupancies = materials, occupancies
        inheritBase(entry)
    end

    Terrain:FillBall(center, radius, Enum.Material.Water)
    table.insert(activeWaters, entry)

    task.delay(config.waterDuration, restoreWater, entry)
end

-- Intersección segmento-esfera: t (0..1) del primer impacto viniendo desde fuera
local function raySphere(origin, step, center, radius)
    local oc = origin - center
    local a = step:Dot(step)
    if a < 1e-6 then return nil end
    local c = oc:Dot(oc) - radius * radius
    if c < 0 then return nil end -- el origen ya está dentro de la bola
    local b = 2 * oc:Dot(step)
    local disc = b * b - 4 * a * c
    if disc < 0 then return nil end
    local t = (-b - math.sqrt(disc)) / (2 * a)
    if t >= 0 and t <= 1 then return t end
    return nil
end

--------------------------------------------------------------------
-- REBOTE EN EL AGUA (trampolín): caer sobre una bola te impulsa hacia arriba,
-- y saltar dentro/sobre ella te da un salto más alto
--------------------------------------------------------------------
local lastBounce = 0

local function contactVector(root, e)
    local feet = root.Position - Vector3.new(0, 2.5, 0)
    local dRoot = root.Position - e.pos
    local dFeet = feet - e.pos
    return (dFeet.Magnitude < dRoot.Magnitude) and dFeet or dRoot
end

RunService.Heartbeat:Connect(function()
    if config.bouncePower <= 0 or #activeWaters == 0 then return end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local now = os.clock()
    if now - lastBounce < 0.2 then return end

    local v = root.AssemblyLinearVelocity
    for _, e in ipairs(activeWaters) do
        local d = contactVector(root, e)
        local dist = d.Magnitude
        if dist < e.radius and dist > 0.01 then
            local n = d / dist
            local vn = v:Dot(n)
            -- solo rebota al caer sobre la parte de arriba (no al caminar contra un costado)
            if n.Y > 0.3 and vn < -8 then
                local out = v - 1.9 * vn * n -- reflejo con 90% de energía
                local outSpeed = out:Dot(n)
                if outSpeed < config.bouncePower then
                    out += n * (config.bouncePower - outSpeed)
                end
                root.AssemblyLinearVelocity = out
                lastBounce = now
                break
            end
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if config.bouncePower <= 0 or #activeWaters == 0 then return end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local inside = false
    for _, e in ipairs(activeWaters) do
        if contactVector(root, e).Magnitude < e.radius + 1.5 then
            inside = true
            break
        end
    end
    if not inside then return end

    RunService.Heartbeat:Wait() -- deja que el salto normal se aplique primero
    if root.Parent then
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, config.bouncePower), v.Z)
    end
end)

local function fireWaterArrow(origin, direction, character)
    local arrow = Instance.new("Part")
    arrow.Name = "WaterArrow"
    arrow.Size = Vector3.new(0.3, 0.3, 3)
    arrow.Anchored = true
    arrow.CanCollide = false
    arrow.CanTouch = false
    arrow.CanQuery = false
    arrow.Material = Enum.Material.Neon
    arrow.Color = Color3.fromRGB(60, 170, 255)
    arrow.CFrame = CFrame.lookAt(origin, origin + direction)

    local a0 = Instance.new("Attachment")
    a0.Position = Vector3.new(0, 0.15, 1.5)
    a0.Parent = arrow
    local a1 = Instance.new("Attachment")
    a1.Position = Vector3.new(0, -0.15, 1.5)
    a1.Parent = arrow
    local trail = Instance.new("Trail")
    trail.Attachment0 = a0
    trail.Attachment1 = a1
    trail.Lifetime = 0.4
    trail.FaceCamera = true
    trail.LightEmission = 0.5
    trail.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(30, 120, 255))
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(1, 1),
    })
    trail.Parent = arrow

    arrow.Parent = workspace

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character, arrow }
    params.IgnoreWater = true
    params.RespectCanCollide = true

    local pos = origin
    local vel = direction * config.arrowSpeed
    local life = 0
    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        life += dt
        vel += Vector3.new(0, -workspace.Gravity * 0.15 * dt, 0) -- caída leve

        local step = vel * dt
        local result = workspace:Raycast(pos, step, params)

        -- ¿Choca primero con una bola de agua activa? (para pegarse por ese lado)
        local bestT = math.huge
        if result and step.Magnitude > 0 then
            bestT = (result.Position - pos).Magnitude / step.Magnitude
        end
        local waterHit
        for _, e in ipairs(activeWaters) do
            local t = raySphere(pos, step, e.pos, e.radius)
            if t and t < bestT then
                bestT = t
                waterHit = e
            end
        end

        if waterHit then
            local hitPoint = pos + step * bestT
            local normal = (hitPoint - waterHit.pos).Unit
            conn:Disconnect()
            arrow:Destroy()
            spawnTemporaryWater(hitPoint, normal, waterHit)
            return
        elseif result then
            conn:Disconnect()
            arrow:Destroy()
            spawnTemporaryWater(result.Position)
            return
        end

        pos += step
        arrow.CFrame = CFrame.lookAt(pos, pos + vel)

        if life > 6 then
            conn:Disconnect()
            arrow:Destroy()
        end
    end)
end

local function buildCrossbowTool()
    local tool = Instance.new("Tool")
    tool.Name = CROSSBOW.name
    tool.ToolTip = CROSSBOW.name
    tool.TextureId = CROSSBOW.iconId
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.Grip = CFrame.Angles(0, math.rad(config.crossbowYaw), 0)

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = CROSSBOW.handleSize
    handle.CanCollide = false
    handle.Parent = tool

    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "Mesh"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = CROSSBOW.meshId
    mesh.TextureId = CROSSBOW.textureId
    mesh.Scale = CROSSBOW.meshScale
    mesh.Parent = handle

    return tool
end

local function setupCrossbow(tool)
    local lastShot = 0

    tool.Activated:Connect(function()
        local now = os.clock()
        if now - lastShot < CROSSBOW.cooldown then return end

        local character = tool.Parent
        local handle = tool:FindFirstChild("Handle")
        if not character or not handle or not character:FindFirstChildOfClass("Humanoid") then return end
        lastShot = now

        -- Apunta hacia donde está el mouse / toque en pantalla
        local cam = workspace.CurrentCamera
        local mouse = player:GetMouse()
        local ray = cam:ScreenPointToRay(mouse.X, mouse.Y)

        local aimParams = RaycastParams.new()
        aimParams.FilterType = Enum.RaycastFilterType.Exclude
        aimParams.FilterDescendantsInstances = { character }
        aimParams.IgnoreWater = true
        local aimHit = workspace:Raycast(ray.Origin, ray.Direction * 1000, aimParams)
        local target = aimHit and aimHit.Position or (ray.Origin + ray.Direction * 1000)

        local origin = handle.Position
        local dir = target - origin
        dir = (dir.Magnitude > 1) and dir.Unit or ray.Direction
        origin += dir * 2.5

        fireWaterArrow(origin, dir, character)
    end)

    -- aplica la rotación del agarre en vivo
    return function()
        tool.Grip = CFrame.Angles(0, math.rad(config.crossbowYaw), 0)
    end
end

--------------------------------------------------------------------
-- DAR / QUITAR TOOLS
--------------------------------------------------------------------
local updaters = {}

local function removeCoil(key)
    if tools[key] then
        tools[key]:Destroy()
        tools[key] = nil
        updaters[key] = nil
    end
end

local function giveCoil(key)
    removeCoil(key)

    local backpack = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 5)
    if not backpack then return end

    local tool
    if key == "carpet" then
        tool = buildCarpetTool()
        updaters[key] = setupCarpet(tool)
    elseif key == "crossbow" then
        tool = buildCrossbowTool()
        updaters[key] = setupCrossbow(tool)
    else
        tool = buildTool(COILS[key])
        updaters[key] = (key == "speed") and setupSpeed(tool) or setupGravity(tool)
    end
    tool.Parent = backpack -- aparece en la hotbar
    tools[key] = tool
end

-- al reaparecer, el Backpack se limpia: re-entregar los gears activos
player.CharacterAdded:Connect(function()
    task.wait(1)
    for key, on in pairs(enabled) do
        if on then giveCoil(key) end
    end
end)

--------------------------------------------------------------------
-- UI
--------------------------------------------------------------------
section:AddLabel("Coils locales (solo los ves tú)")

section:AddToggle("Speed Coil", function(state)
    enabled.speed = state
    if state then giveCoil("speed") else removeCoil("speed") end
end)

section:AddToggle("Gravity Coil", function(state)
    enabled.gravity = state
    if state then giveCoil("gravity") else removeCoil("gravity") end
end)

section:AddSlider("Walk Speed", 16, 100, config.walkSpeed, function(value)
    config.walkSpeed = value
    if updaters.speed then updaters.speed() end
end)

section:AddSlider("Gravity Cancel %", 0, 100, config.gravityPercent, function(value)
    config.gravityPercent = value
    if updaters.gravity then updaters.gravity() end
end)

section:AddLabel("Golden Magic Carpet (W/A/S/D o flechas)")

section:AddToggle("Golden Magic Carpet", function(state)
    enabled.carpet = state
    if state then giveCoil("carpet") else removeCoil("carpet") end
end)

section:AddSlider("Carpet Speed", 10, 400, config.carpetSpeed, function(value)
    config.carpetSpeed = value
end)

section:AddSlider("Carpet Size", 0.05, 5, config.carpetScale, function(value)
    config.carpetScale = value
    if updaters.carpet then updaters.carpet() end
end)

section:AddSlider("Carpet Arm Angle", 0, 180, config.carpetArmAngle, function(value)
    config.carpetArmAngle = value
end)

section:AddButton("Rotar carpet (eje Y) 90°", function()
    config.carpetYaw = (config.carpetYaw + 90) % 360
    if updaters.carpet then updaters.carpet() end
    shared.Notify("Carpet Y: " .. config.carpetYaw .. "°", 1)
end)

section:AddButton("Rotar carpet (eje X) 90°", function()
    config.carpetPitch = (config.carpetPitch + 90) % 360
    if updaters.carpet then updaters.carpet() end
    shared.Notify("Carpet X: " .. config.carpetPitch .. "°", 1)
end)

section:AddLabel("Crossbow of the Sea (click = flecha de agua)")

section:AddToggle("Crossbow of the Sea", function(state)
    enabled.crossbow = state
    if state then giveCoil("crossbow") else removeCoil("crossbow") end
end)

section:AddSlider("Water Size", 4, 32, config.waterSize, function(value)
    config.waterSize = value
end)

section:AddSlider("Water Duration", 1, 10, config.waterDuration, function(value)
    config.waterDuration = value
end)

section:AddSlider("Water Bounce Power", 0, 150, config.bouncePower, function(value)
    config.bouncePower = value
end)

section:AddButton("Rotar agarre del Crossbow 90°", function()
    config.crossbowYaw = (config.crossbowYaw + 90) % 360
    if updaters.crossbow then updaters.crossbow() end
    shared.Notify("Rotación: " .. config.crossbowYaw .. "°", 1)
end)

section:AddButton("Quitar todos los gears", function()
    enabled.speed, enabled.gravity, enabled.carpet, enabled.crossbow = false, false, false, false
    removeCoil("speed")
    removeCoil("gravity")
    removeCoil("carpet")
    removeCoil("crossbow")
    restoreAllWater()
    shared.Notify("Gears eliminados", 2)
end)
