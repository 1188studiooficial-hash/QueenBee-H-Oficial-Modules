--> FE Animations (R15) - Overdrive H On Top (version optimizada)

local shared = odh_shared_plugins
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local R15 = Enum.HumanoidRigType.R15
local ASSET = "rbxassetid://"

local function notify(text, seconds)
    pcall(shared.Notify, text, seconds or 3)
end

task.spawn(function()
    local ok, err = pcall(shared.load_from_github_url, "/aux0on/CrashHandler/refs/heads/main/Prevention.lua")
    if not ok then warn("[FE Anims] CrashHandler no cargo:", err) end
end)

--------------------------------------------------------------------------
-- Maid (DoCleaning es reutilizable; Destroy es definitivo)
--------------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid

local function cleanupTask(task)
    local kind = typeof(task)
    if kind == "RBXScriptConnection" then
        task:Disconnect()
    elseif kind == "Instance" then
        task:Destroy()
    elseif kind == "function" then
        task()
    elseif kind == "table" and type(task.Destroy) == "function" then
        task:Destroy()
    end
end

function Maid.new()
    return setmetatable({ _tasks = {}, _destroyed = false }, Maid)
end

function Maid:GiveTask(task)
    if self._destroyed then
        pcall(cleanupTask, task)
        return task
    end
    self._tasks[#self._tasks + 1] = task
    return task
end

function Maid:DoCleaning()
    local tasks = self._tasks
    self._tasks = {}
    for i = #tasks, 1, -1 do
        pcall(cleanupTask, tasks[i])
    end
end

function Maid:Destroy()
    self._destroyed = true
    self:DoCleaning()
end

--------------------------------------------------------------------------
-- Presets (solo IDs; se arma el URL al aplicar)
-- Orden: idle1, idle2, walk, run, jump, climb, fall   (idle2 = nil -> igual a idle1)
--------------------------------------------------------------------------
local PRESETS, PRESET_ORDER = {}, {}

local function preset(name, idle1, idle2, walk, run, jump, climb, fall)
    PRESETS[name] = { idle1, idle2 or idle1, walk, run, jump, climb, fall }
    PRESET_ORDER[#PRESET_ORDER + 1] = name
end

-- Preset parcial: solo cambia el slot de run (4)
local RUN_ONLY_NAME = "OG Rthro Run"
PRESETS[RUN_ONLY_NAME] = { [4] = 9801814462 }

preset("Vampire",        1083445855, 1083450166, 1083473930, 1083462077, 1083455352, 1083439238, 1083443587)
preset("Hero",           616111295,  616113536,  616122287,  616117076,  616115533,  616104706,  616108001)
preset("Zombie Classic", 616158929,  616160636,  616168032,  616163682,  616161997,  616156119,  616157476)
preset("Mage",           707742142,  707855907,  707897309,  707861613,  707853694,  707826056,  707829716)
preset("Ghost",          616006778,  616008087,  616010382,  616013216,  616008936,  616003713,  616005863)
preset("Elder",          845397899,  845400520,  845403856,  845386501,  845398858,  845392038,  845396048)
preset("Levitation",     616006778,  616008087,  616013216,  616010382,  616008936,  616003713,  616005863)
preset("Astronaut",      891621366,  891633237,  891667138,  891636393,  891627522,  891609353,  891617961)
preset("Ninja",          656117400,  656118341,  656121766,  656118852,  656117878,  656114359,  656115606)
preset("Werewolf",       1083195517, 1083214717, 1083178339, 1083216690, 1083218792, 1083182000, 1083189019)
preset("Cartoon",        742637544,  742638445,  742640026,  742638842,  742637942,  742636889,  742637151)
preset("Pirate",         750781874,  750782770,  750785693,  750783738,  750782230,  750779899,  750780242)
preset("Sneaky",         1132473842, 1132477671, 1132510133, 1132494274, 1132489853, 1132461372, 1132469004)
preset("Toy",            782841498,  782845736,  782843345,  782842708,  782847020,  782843869,  782846423)
preset("Knight",         657595757,  657568135,  657552124,  657564596,  658409194,  658360781,  657600338)
preset("Confident",      1069977950, 1069987858, 1070017263, 1070001516, 1069984524, 1069946257, 1069973677)
preset("Popstar",        1212900985, nil,        1212980338, 1212980348, 1212954642, 1213044953, 1212900995)
preset("Princess",       941003647,  941013098,  941028902,  941015281,  941008832,  940996062,  941000007)
preset("Cowboy",         1014390418, 1014398616, 1014421541, 1014401683, 1014394726, 1014380606, 1014384571)
preset("Patrol",         1149612882, 1150842221, 1151231493, 1150967949, 1150944216, 1148811837, 1148863382)
preset("Zombie FE",      3489171152, nil,        3489174223, 3489173414, 616161997,  616156119,  616157476)
preset("Catwalk Glam",   133806214992291, nil,   109168724482748, 81024476153754,  116936326516985, 119377220967554, 92294537340807)
preset("Amazon Unboxed", 98281136301627,  nil,   90478085024465,  134824450619865, 121454505477205, 121145883950231, 94788218468396)
preset("Glow Motion",    137764781910579, nil,   85809016093530,  101925097435036, 74159004634379,  108236155509584, 98070939608691)
preset("Bubbly",         10921054344, nil,       10980888364, 10921057244, 10921062673, 10921053544, 10921061530)
preset("Adidas Comm",    122257458498464, nil,   122150855457006, 82598234841035,  75290611992385,  88763136693023,  98600215928904)
preset("KATSEYE",        108187809145790, nil,   99182913548783,  73117360545482,  103632305262747, 106213237973858, 127802717128367)
preset("Wicked Popular", 118832222982049, nil,   92072849924640,  72301599441680,  104325245285198, 131326830509784, 121152442762481)
preset("Dizzy",          132806359718468, nil,   110106034100313, 138305342272849, 108564434408211, 93550710314258,  138967706335414)
preset("WDTL",           92849173543269,  nil,   73718308412641,  135515454877967, 78508480717326,  129447497744818, 78147885297412)
preset("Billie Eilish",  102934602884410, nil,   81877886552514,  100920560634123, 117602630922781, 117873469361430, 81072141180299)
preset("Cute Bouncy",    88464649697812,  nil,   98713727778027,  133955346539948, 124147147418885, 95542189442725,  128620818122982)
preset("Cute",           85735421117197,  nil,   140409718187215, 118375157537412, 132381016103721, 86318575131600,  77496925287217)
preset("Jolly",          136145727878709, nil,   83277136078444,  124419804298310, 122115816220842, 107190574095036, 85263802503331)
preset("Cute Kawaii",    72311682331639,  nil,   107212872423561, 118582510545072, 112952548321695, 126383408493776, 83307333809322)
preset("Doll 3.0",       83032187271383,  nil,   78434960966537,  129768396663808, 75369057994828,  112371892133970, 81027444073311)
preset("Victoria Model", 132069965396465, nil,   84814915379579,  84814915379579,  78163261581163,  87772134905508,  110073924253388)
preset("Bike/Bicyclist", 126390120399173, 136791517336633, 98707881660541, 102775737211919, 129144847881258, 88267082364595, 110684787086498)
preset("Animal",         128838183008466, 99689776099970,  112238064449133, 97412731442167, 123565665274439, 75085836535654, 124705831982259)
preset("It-Girl Essential Model", 132232079260125, 102440789796215, 86579666661215, 83336349930143, 103382156539106, 77385815954046, 127262648208409)
preset("Oldschool",      10921230744, 10921232093, 10921244891, 10921240218, 10921242013, 10921229866, 10921241244)
preset("Spider",         112316814377814, 103439018552145, 109976439277879, 119985832593347, 87979233462906, 119278342251995, 71112238570777)
preset("Joy",            119957475250242, 101200477339169, 112597572150963, 96521659811743, 82500357520736, 110061716873830, 132095139090357)
preset("Flying Aura",    122426844584505, nil,   83077254246622,  77053251062908,  125422018244301, 95973965948476,  109790195947848)
preset("FHA V2",         77320840005481,  nil,   134493251445479, 122214533401932, 80078165493816,  114562994724647, 98383265864436)
preset("Silent Nurse",   111047244862844, nil,   94196382152901,  94196382152901,  106098057235980, 108985375609705, 131579609334755)
preset("Supermodel",     91917730726110,  nil,   90320132970213,  112051258179255, 91931403363860,  82728029306069,  119173466228299)
preset("Enchanted Fairy",73650178233095,  nil,   94547195663763,  76909584337943,  120533712803667, 140663406485180, 100947971756348)
preset("Furry",          111821292044705, nil,   104011441852459, 87770060317862,  102635582722041, 76660530164497,  137079985547592)
preset("Vlada Model",    100139116433530, nil,   77983757225444,  116717848244930, 120751055172567, 70966616077778,  136118518255777)
preset("R6 Converter",   90040240627854,  nil,   92149852708428,  72259383092959,  130519980521511, 80369171706383,  130011792193300)

-- Listas de opciones derivadas automaticamente (sin duplicar nombres a mano)
local ALL_OPTIONS = { "Default" }
local RUN_OPTIONS = { "Default", RUN_ONLY_NAME }
for _, name in ipairs(PRESET_ORDER) do
    ALL_OPTIONS[#ALL_OPTIONS + 1] = name
    RUN_OPTIONS[#RUN_OPTIONS + 1] = name
end

--------------------------------------------------------------------------
-- Slots del script Animate de R15
--------------------------------------------------------------------------
local SLOTS = {
    { type = "idle",  folder = "idle",  child = "Animation1", idx = 1 },
    { type = "idle",  folder = "idle",  child = "Animation2", idx = 2 },
    { type = "walk",  folder = "walk",  child = "WalkAnim",   idx = 3 },
    { type = "run",   folder = "run",   child = "RunAnim",    idx = 4 },
    { type = "jump",  folder = "jump",  child = "JumpAnim",   idx = 5 },
    { type = "climb", folder = "climb", child = "ClimbAnim",  idx = 6 },
    { type = "fall",  folder = "fall",  child = "FallAnim",   idx = 7 },
}

local TYPES = {
    { key = "idle",  label = "Idle Animation"  },
    { key = "walk",  label = "Walk Animation"  },
    { key = "run",   label = "Run Animation"   },
    { key = "jump",  label = "Jump Animation"  },
    { key = "climb", label = "Climb Animation" },
    { key = "fall",  label = "Fall Animation"  },
}

--------------------------------------------------------------------------
-- Estado
--------------------------------------------------------------------------
local selection = { all = "Default" }
for _, t in ipairs(TYPES) do selection[t.key] = "Default" end

local enabled = false
local originals = {}      -- [slot.idx] = AnimationId original del personaje actual
local generation = 0      -- invalida tareas de personajes anteriores
local syncing = false     -- evita bucles cuando se usa dropdown:Select()
local busy, dirty = false, false
local dropdowns = {}

local FEAnimMaid = Maid.new()

--------------------------------------------------------------------------
-- Utilidades de personaje
--------------------------------------------------------------------------
local function getRig()
    local character = LocalPlayer.Character
    if not character then return end
    return character,
        character:FindFirstChildOfClass("Humanoid"),
        character:FindFirstChild("Animate")
end

local function waitForAnimate(character, timeout)
    local deadline = os.clock() + timeout
    local function left() return math.max(deadline - os.clock(), 0.1) end

    local animate = character:WaitForChild("Animate", timeout)
    if not animate then return nil end

    for _, slot in ipairs(SLOTS) do
        local folder = animate:WaitForChild(slot.folder, left())
        local anim = folder and folder:WaitForChild(slot.child, left())
        if not anim then return nil end

        local t0 = os.clock()
        while anim.AnimationId == "" and os.clock() - t0 < 1 do
            task.wait(0.05)
        end
    end
    return animate
end

local function snapshotOriginals(animate)
    originals = {}
    for _, slot in ipairs(SLOTS) do
        local folder = animate:FindFirstChild(slot.folder)
        local anim = folder and folder:FindFirstChild(slot.child)
        if anim and anim.AnimationId ~= "" then
            originals[slot.idx] = anim.AnimationId
        end
    end
end

-- ID objetivo de un slot: preset del tipo > preset global > original
local function targetId(slot, restore)
    if not restore then
        local name = selection[slot.type]
        if name == "Default" then name = selection.all end
        local ids = PRESETS[name]
        local id = ids and ids[slot.idx]
        if id then return ASSET .. id end
    end
    return originals[slot.idx]
end

-- Aplica (o restaura) solo lo que realmente cambio; sin parpadeos innecesarios
local function applyNow(restore)
    local _, humanoid, animate = getRig()
    if not (humanoid and animate) or humanoid.RigType ~= R15 then return end

    local pending = {}
    for _, slot in ipairs(SLOTS) do
        local folder = animate:FindFirstChild(slot.folder)
        local anim = folder and folder:FindFirstChild(slot.child)
        local id = targetId(slot, restore)
        if anim and id and anim.AnimationId ~= id then
            pending[#pending + 1] = { anim, id }
        end
    end
    if #pending == 0 then return end

    for _, track in ipairs(humanoid:GetPlayingAnimationTracks()) do
        track:Stop(0)
    end

    animate.Disabled = true
    task.wait(0.1)
    for _, p in ipairs(pending) do
        p[1].AnimationId = p[2]
    end
    animate.Disabled = false
end

-- Serializa las aplicaciones: si llegan cambios mientras se aplica, repite al final
local function sync()
    if busy then
        dirty = true
        return
    end
    busy = true
    task.spawn(function()
        repeat
            dirty = false
            local ok, err = pcall(applyNow, not enabled)
            if not ok then warn("[FE Anims]", err) end
        until not dirty
        busy = false
    end)
end

local function onCharacter(character)
    generation = generation + 1
    local gen = generation

    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or gen ~= generation or not enabled then return end

    if humanoid.RigType ~= R15 then
        notify("FE Anims: solo funciona con personajes R15.", 4)
        return
    end

    local animate = waitForAnimate(character, 10)
    if not animate or gen ~= generation or not enabled then return end

    snapshotOriginals(animate)
    sync()

    -- Segundo pase por si el juego pisa los IDs justo al spawnear (no hace nada si no cambio)
    task.delay(0.5, function()
        if gen == generation and enabled then sync() end
    end)
end

local function enableFEAnims()
    enabled = true
    if LocalPlayer.Character then
        task.spawn(onCharacter, LocalPlayer.Character)
    end
    FEAnimMaid:GiveTask(LocalPlayer.CharacterAdded:Connect(function(character)
        task.spawn(onCharacter, character)
    end))
end

local function disableFEAnims()
    enabled = false
    generation = generation + 1
    FEAnimMaid:DoCleaning()   -- el Maid sigue siendo reutilizable
    sync()                    -- restaura las animaciones originales
end

-- Pone los dropdowns individuales (y opcionalmente el global) en "Default"
local function resetSelections(includeAll)
    syncing = true
    if includeAll then
        selection.all = "Default"
        local dd = dropdowns.all
        if dd and dd.Select then pcall(dd.Select, dd, "Default") end
    end
    for _, t in ipairs(TYPES) do
        selection[t.key] = "Default"
        local dd = dropdowns[t.key]
        if dd and dd.Select then pcall(dd.Select, dd, "Default") end
    end
    syncing = false
end

--------------------------------------------------------------------------
-- UI (API de Overdrive H plugins)
--------------------------------------------------------------------------
-- Icono: https://github.com/1188studiooficial-hash/AstroAnimationsPlus/blob/main/FE%20Animations%20Icon.png
-- (espacios como %20, sin .png, con "/" inicial y refs/heads/main)
local ICON = "/1188studiooficial-hash/AstroAnimationsPlus/refs/heads/main/FE%20Animations%20Icon"
local tab = shared.CreateTab("FE Animations", ICON)
local section = tab:AddSection("FE Animations", "R15")

section:AddParagraph("Info", "Solo R15. Cada cambio se aplica al instante. Un tipo en 'Default' usa lo elegido en 'All Animations'.")

section:AddToggle("Enable FE Anims", function(state)
    if state == enabled then return end
    if state then
        enableFEAnims()
    else
        disableFEAnims()
    end
end)

dropdowns.all = section:AddDropdown("All Animations", ALL_OPTIONS, function(selected)
    if syncing or type(selected) ~= "string" then return end
    selection.all = selected
    resetSelections(false) -- "All" manda: limpia las elecciones individuales
    if enabled then sync() end
end)

for _, t in ipairs(TYPES) do
    local key = t.key
    dropdowns[key] = section:AddDropdown(t.label, key == "run" and RUN_OPTIONS or ALL_OPTIONS, function(selected)
        if syncing or type(selected) ~= "string" then return end
        selection[key] = selected
        if enabled then sync() end
    end)
end

section:AddButton("Reset to Default", function()
    resetSelections(true)
    if enabled then sync() end
    notify("FE Anims: selecciones restablecidas.", 2)
end)
