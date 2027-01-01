--[[ @QBH
Name: More accessories Visuals
Author: TuNombre
Description: Accesorios dibujados en el cliente: Grupo A (cabeza) y Grupo B (pies / mano) con estilos Elegant G y Elegant glass, parte del cuerpo elegible, fijado sin animacion, punta suavizada, ropa 2D y pieza central (Grupo C) con dos estilos, ocultar partes del avatar, fisicas con giro y presets
Version: 1.9.0
ModuleId: tunombre/moreaccessoriesvisuals
]]

local API = QueenBeeH_API or odh_shared_plugins
if not API then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer
if not lp then return end

local FOLDER_NAME = "MAV_Accessories"
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local WHITE = Color3.fromRGB(255, 255, 255)
local PINK = Color3.fromRGB(255, 182, 204)

---------------------------------------------------------------------------
-- Datos: piezas y estilos
-- Cada pieza pertenece a un "fkey" (un grupo de un estilo) y tiene un lado
-- (-1 izquierda, 1 derecha). La parte del cuerpo a la que sigue se elige en la
-- interfaz (tabla FOLLOW). Posicion (X derecha, Y arriba, Z hacia atras),
-- rotacion en grados y tamano se miden desde el ancla de esa parte.
-- Los valores def son los predeterminados.
---------------------------------------------------------------------------
local PIECES = {
	-- Elegant G, Grupo A: esferas con punta (sombrero)
	A_L = {
		title = "Esfera izquierda", kind = "sphere", tip = true, group = "A", partner = "A_R",
		fkey = "EGA", side = -1,
		def = {px = -0.25, py = -0.5, pz = -0.3, rx = -97, ry = -21, rz = 29, sx = 0.6, sy = 0.6, sz = 0.6},
	},
	A_R = {
		title = "Esfera derecha", kind = "sphere", tip = true, group = "A", partner = "A_L",
		fkey = "EGA", side = 1,
		def = {px = 0.25, py = -0.5, pz = -0.3, rx = -97, ry = 21, rz = -29, sx = 0.6, sy = 0.6, sz = 0.6},
	},
	-- Elegant G, Grupo B: esferas lisas (zapatos)
	B_L = {
		title = "Esfera izquierda", kind = "sphere", group = "B", partner = "B_R",
		fkey = "EGB", side = -1,
		def = {px = -0.43, py = -0.1, pz = 0.27, rx = -27, ry = -27, rz = 0, sx = 1.05, sy = 1.05, sz = 1.05},
	},
	B_R = {
		title = "Esfera derecha", kind = "sphere", group = "B", partner = "B_L",
		fkey = "EGB", side = 1,
		def = {px = 0.43, py = -0.1, pz = 0.27, rx = -27, ry = 27, rz = 0, sx = 1.05, sy = 1.05, sz = 1.05},
	},
	-- Elegant G, Grupo C: una sola pieza central (frijol con hendidura), entre los pies
	C_BEAN = {
		title = "Pieza central", kind = "bean", group = "C",
		fkey = "EGC", side = 0,
		def = {px = 0, py = 0.02, pz = -0.04, rx = 25, ry = 0, rz = 0, sx = 1.25, sy = 0.64, sz = 0.65},
	},
	-- Elegant glass (prototipos): cilindro en la cabeza y rectangulo en la mano derecha
	G_HAT = {
		title = "Cilindro", kind = "cylinder", group = "A",
		fkey = "GLA", side = 1,
		def = {px = 0, py = 0.6, pz = 0, rx = 0, ry = 0, rz = 0, sx = 1.3, sy = 1.2, sz = 1.3},
	},
	G_GLASS = {
		title = "Rectangulo", kind = "block", group = "B",
		fkey = "GLB", side = 1,
		def = {px = 0, py = 0.1, pz = -0.4, rx = 0, ry = 0, rz = 0, sx = 0.9, sy = 0.2, sz = 0.5},
	},
}

-- Partes del cuerpo a las que puede seguir un grupo: {R15, R6}.
--   c = una sola parte para todo el grupo; sided = L/R segun el lado de cada pieza
--   (en piezas sueltas se usa la derecha).
--   anchor = desde donde se miden las posiciones: "top" arriba, "bottom" abajo, "center" centro.
local FOLLOW = {
	["Cabeza"] = {c = {"Head", "Head"}, anchor = "top"},
	["Torso superior"] = {c = {"UpperTorso", "Torso"}, anchor = "top"},
	["Torso inferior"] = {c = {"LowerTorso", "Torso"}, anchor = "center"},
	["Raiz"] = {c = {"HumanoidRootPart", "HumanoidRootPart"}, anchor = "center"},
	["Brazos"] = {sided = true, L = {"LeftUpperArm", "Left Arm"}, R = {"RightUpperArm", "Right Arm"}, anchor = "center"},
	["Manos"] = {sided = true, L = {"LeftHand", "Left Arm"}, R = {"RightHand", "Right Arm"}, anchor = "bottom"},
	["Piernas"] = {sided = true, L = {"LeftUpperLeg", "Left Leg"}, R = {"RightUpperLeg", "Right Leg"}, anchor = "center"},
	["Pies"] = {sided = true, L = {"LeftFoot", "Left Leg"}, R = {"RightFoot", "Right Leg"}, anchor = "bottom"},
}
local FOLLOW_ORDER = {"Cabeza", "Torso superior", "Torso inferior", "Raiz", "Brazos", "Manos", "Piernas", "Pies"}

-- Pieza central (frijol): conjunto de elipsoides {nombre, cx, cy, cz, ancho, alto, fondo, rol, giroZ, giroX}.
-- Todo en fracciones del tamano (sx, sy, sz) de la pieza; +Y arriba, el frente es -Z, atras +Z.
-- Disenado a partir de las ilustraciones del usuario (vistas abajo, frente, atras y lateral).
--   body = cuerpo blanco: pila de elipsoides que forma un contorno redondeado continuo; abajo cada capa
--          se parte en dos lobulos (izquierda/derecha) que se funden con el resto del cuerpo
--   slit = interior rojo de la ranura (huso largo con curvatura y ligera ondulacion)
--   ao = sombra suave alrededor de la ranura, inner = relieve rosado claro en el centro de la ranura
--   pit1..3 = fosa circular en el eje de la ranura (discos concentricos, de claro a oscuro)
--   halo y pit0 = difuminado extra (toggle "Bordes redondeados")
--   rim = borde rosado, cav = interior rojo-coral, fold = cresta central (estilo 2, cavidad abierta)
-- giroZ y giroX (opcionales, en grados) giran la parte; las "pit" siguen el lado elegido (atras o frente).
-- BEAN_SMOOTH (toggle "Suavizar pieza") sigue el mismo contorno con pocas piezas grandes en vez de capas:
-- la parte blanca queda lisa de frente, atras y de lado. BEAN_BODY es la version anterior por capas.
local BEAN_BODY = {
	{"s0L", -0.0434, -0.4578, 0, 0.106, 0.0388, 0.1743, "body"},
	{"s0R", 0.0434, -0.4578, 0, 0.106, 0.0388, 0.1743, "body"},
	{"s1L", -0.1025, -0.4349, 0, 0.2505, 0.1016, 0.4275, "body"},
	{"s1R", 0.1025, -0.4349, 0, 0.2505, 0.1016, 0.4275, "body"},
	{"s2L", -0.1484, -0.3901, 0, 0.3627, 0.1636, 0.6308, "body"},
	{"s2R", 0.1484, -0.3901, 0, 0.3627, 0.1636, 0.6308, "body"},
	{"s3L", -0.1501, -0.3258, 0, 0.5141, 0.2592, 0.7899, "body"},
	{"s3R", 0.1501, -0.3258, 0, 0.5141, 0.2592, 0.7899, "body"},
	{"s4L", -0.1391, -0.2451, 0, 0.6423, 0.3924, 0.9037, "body"},
	{"s4R", 0.1391, -0.2451, 0, 0.6423, 0.3924, 0.9037, "body"},
	{"s5L", -0.0984, -0.1522, 0, 0.7833, 0.572, 0.9723, "body"},
	{"s5R", 0.0984, -0.1522, 0, 0.7833, 0.572, 0.9723, "body"},
	{"s6L", -0.0521, -0.0516, 0, 0.8959, 0.8968, 1, "body"},
	{"s6R", 0.0521, -0.0516, 0, 0.8959, 0.8968, 1, "body"},
	{"s7", 0, 0.0516, 0, 0.9973, 0.8968, 1, "body"},
	{"s8", 0, 0.1522, 0, 0.9696, 0.572, 0.9723, "body"},
	{"s9", 0, 0.2451, 0, 0.9039, 0.3924, 0.9037, "body"},
	{"s10", 0, 0.3258, 0, 0.795, 0.2592, 0.7899, "body"},
	{"s11", 0, 0.3901, 0, 0.6412, 0.1636, 0.6308, "body"},
	{"s12", 0, 0.4349, 0, 0.4417, 0.1016, 0.4275, "body"},
	{"s13", 0, 0.4578, 0, 0.1867, 0.0388, 0.1743, "body"},
}

local BEAN_SMOOTH = {
	{"b0", 0, -0.0052, 0, 1, 0.9599, 1, "body"},
	{"b1", 0, 0.0801, 0, 0.9955, 0.8398, 0.9867, "body"},
	{"b2", -0.0736, -0.0502, 0, 0.8381, 0.4123, 0.9359, "body"},
	{"b3", 0.0736, -0.0502, 0, 0.8381, 0.4123, 0.9359, "body"},
	{"b4", -0.1418, 0.0791, 0, 0.5863, 0.6934, 0.7857, "body"},
	{"b5", 0.1418, 0.0791, 0, 0.5863, 0.6934, 0.7857, "body"},
	{"b6", -0.0928, -0.1124, 0, 0.8005, 0.7345, 0.9513, "body"},
	{"b7", 0.0928, -0.1124, 0, 0.8005, 0.7345, 0.9513, "body"},
}

local BEAN_SLIT = {
	{"slit0", 0.0088, -0.3468, -0.3505, 0.024, 0.0516, 0.1536, "slit"},
	{"slit1", 0.0125, -0.3918, -0.2914, 0.0389, 0.0659, 0.1536, "slit"},
	{"slit2", 0.0126, -0.4248, -0.2323, 0.0499, 0.0764, 0.1536, "slit"},
	{"slit3", 0.0091, -0.4488, -0.1732, 0.0577, 0.0839, 0.1536, "slit"},
	{"slit4", 0.0033, -0.4648, -0.1141, 0.0624, 0.0885, 0.1536, "slit"},
	{"slit5", -0.0028, -0.4739, -0.055, 0.064, 0.09, 0.1536, "slit"},
	{"slit6", -0.007, -0.4769, 0.0041, 0.0624, 0.0885, 0.1536, "slit"},
	{"slit7", -0.0079, -0.4729, 0.0632, 0.0577, 0.0839, 0.1536, "slit"},
	{"slit8", -0.005, -0.4628, 0.1223, 0.0499, 0.0764, 0.1536, "slit"},
	{"slit9", 0.001, -0.4458, 0.1814, 0.0389, 0.0659, 0.1536, "slit"},
	{"slit10", 0.0083, -0.4208, 0.2405, 0.024, 0.0516, 0.1536, "slit"},
	{"ao0", 0.0107, -0.3568, -0.3258, 0.0799, 0.0718, 0.2817, "ao"},
	{"ao1", 0.012, -0.4218, -0.2175, 0.1266, 0.0963, 0.2817, "ao"},
	{"ao2", 0.0028, -0.4558, -0.1092, 0.1499, 0.1085, 0.2817, "ao"},
	{"ao3", -0.0067, -0.4669, -0.0008, 0.1499, 0.1085, 0.2817, "ao"},
	{"ao4", -0.006, -0.4558, 0.1075, 0.1266, 0.0963, 0.2817, "ao"},
	{"ao5", 0.0052, -0.4218, 0.2158, 0.0799, 0.0718, 0.2817, "ao"},
	{"in0", 0.0123, -0.4518, -0.2175, 0.0193, 0.07, 0.3, "inner"},
	{"in1", 0.0056, -0.4888, -0.0925, 0.0288, 0.07, 0.3, "inner"},
	{"in2", -0.0078, -0.4959, 0.0325, 0.0288, 0.07, 0.3, "inner"},
	{"in3", 0.0019, -0.4738, 0.1575, 0.0193, 0.07, 0.3, "inner"},
	{"pit0", 0, 0.28, 0.4348, 0.19, 0.19, 0.035, "pit1", 0, -22.59},
	{"pit1", 0, 0.28, 0.4388, 0.115, 0.115, 0.035, "pit2", 0, -22.59},
	{"pit2", 0, 0.28, 0.4428, 0.05, 0.05, 0.035, "pit3", 0, -22.59},
}

local BEAN_SOFT = {
	{"halo0", 0.0123, -0.4092, -0.22, 0.1743, 0.0892, 0.264, "halo"},
	{"halo1", 0.0056, -0.4316, -0.1, 0.2596, 0.1165, 0.264, "halo"},
	{"halo2", -0.0078, -0.4406, 0.02, 0.2596, 0.1165, 0.264, "halo"},
	{"halo3", 0.0019, -0.4372, 0.14, 0.1743, 0.0892, 0.264, "halo"},
	{"pit0", 0, 0.28, 0.4328, 0.28, 0.28, 0.03, "pit0", 0, -22.59},
}

-- Estilo 2 (cavidad abierta): mismo cuerpo con la hendidura abierta: borde rosado, interior rojo y cresta central
local BEAN_CAVITY = {
	{"rim0", 0, -0.3123, -0.3429, 0.2312, 0.1309, 0.2543, "rim"},
	{"rim1", 0, -0.3554, -0.2286, 0.5016, 0.1909, 0.4829, "rim"},
	{"rim2", 0, -0.3751, -0.1143, 0.6665, 0.2275, 0.5143, "rim"},
	{"rim3", 0, -0.3809, 0, 0.7228, 0.24, 0.5143, "rim"},
	{"rim4", 0, -0.3751, 0.1143, 0.6665, 0.2275, 0.5143, "rim"},
	{"rim5", 0, -0.3554, 0.2286, 0.5016, 0.1909, 0.4829, "rim"},
	{"rim6", 0, -0.3123, 0.3429, 0.2312, 0.1309, 0.2543, "rim"},
	{"cav0", 0, -0.3333, -0.3257, 0.1943, 0.1309, 0.2886, "cav"},
	{"cav1", 0, -0.3674, -0.2171, 0.4175, 0.1909, 0.4886, "cav"},
	{"cav2", 0, -0.3831, -0.1086, 0.5536, 0.2275, 0.4886, "cav"},
	{"cav3", 0, -0.3879, 0, 0.6, 0.24, 0.4886, "cav"},
	{"cav4", 0, -0.3831, 0.1086, 0.5536, 0.2275, 0.4886, "cav"},
	{"cav5", 0, -0.3674, 0.2171, 0.4175, 0.1909, 0.4886, "cav"},
	{"cav6", 0, -0.3333, 0.3257, 0.1943, 0.1309, 0.2886, "cav"},
	{"fold0", 0, -0.3793, -0.256, 0.0198, 0.145, 0.384, "fold"},
	{"fold1", 0, -0.393, -0.128, 0.0289, 0.2157, 0.384, "fold"},
	{"fold2", 0, -0.3959, 0, 0.032, 0.24, 0.384, "fold"},
	{"fold3", 0, -0.393, 0.128, 0.0289, 0.2157, 0.384, "fold"},
	{"fold4", 0, -0.3793, 0.256, 0.0198, 0.145, 0.384, "fold"},
}

local function joinLists(...)
	local out = {}
	for _, list in ipairs({...}) do
		for _, v in ipairs(list) do out[#out + 1] = v end
	end
	return out
end

local PIT_GREY = Color3.fromRGB(120, 120, 140)
local BEAN_SETS = {["Hendidura fina"] = true, ["Cavidad abierta"] = true}
local BEAN_ORDER = {"Hendidura fina", "Cavidad abierta"}

local STYLES = {
	["Elegant G"] = {A = {"A_L", "A_R"}, B = {"B_L", "B_R"}, C = {"C_BEAN"}},
	["Elegant glass"] = {A = {"G_HAT"}, B = {"G_GLASS"}, C = {}},
}
local STYLE_ORDER = {"Elegant G", "Elegant glass"}

-- Cantidad de bolitas que forman la punta (menos = mas ligero)
local QUAL = {Alta = 12, Media = 8, Baja = 5}
local QUALITY_ORDER = {"Alta", "Media", "Baja"}

-- Campos ajustables de cada pieza: {clave, rotulo, minimo, maximo}
-- (los rangos de posicion llevan .5 para que el slider use pasos decimales)
local FIELDS = {
	{"px", "Posicion X", -3.5, 3.5},
	{"py", "Posicion Y", -3.5, 3.5},
	{"pz", "Posicion Z", -3.5, 3.5},
	{"rx", "Rotacion X (grados)", -180, 180},
	{"ry", "Rotacion Y (grados)", -180, 180},
	{"rz", "Rotacion Z (grados)", -180, 180},
	{"sx", "Tamano X", 0.1, 4},
	{"sy", "Tamano Y", 0.1, 4},
	{"sz", "Tamano Z", 0.1, 4},
}

-- Espejo del lock: como un reflejo izquierda/derecha.
-- X se invierte, Y y Z se copian; en rotacion se invierten Y y Z.
local MIRROR = {px = -1, py = 1, pz = 1, rx = 1, ry = -1, rz = -1, sx = 1, sy = 1, sz = 1}

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
local S = {
	groupA = false, groupB = false, groupC = false,
	style = "Elegant G",
	quality = "Alta",
	mainColor = WHITE, tipColor = PINK,
	tipLen = 0.104, tipThick = 0.286, tipPink = 1,
	smooth = true,
	-- pieza central (Grupo C): color del interior de la ranura y sombra del pliegue
	slitColor = Color3.fromRGB(255, 113, 113), beanAO = true, beanStyle = "Hendidura fina", beanPit = "Atras", beanSmooth = true, beanEdges = true,
	-- ropa: al activar un grupo se quita la ropa 3D y se pone esta ropa 2D
	clothes = true, shirtId = "133455981897455", pantsId = "74824141494444",
	lock = {A = true, B = true},
	-- parte que sigue cada grupo y si va fijado (sin animacion) o pegado a la parte animada
	follow = {EGA = "Torso superior", EGB = "Torso inferior", EGC = "Torso inferior", GLA = "Cabeza", GLB = "Manos"},
	still = {EGA = true, EGB = true, EGC = true, GLA = true, GLB = true},
}

-- Lista de partes de la pieza central segun estilo y suavizado (se guarda para no repetirla)
local beanCache = {}
local function getBeanList()
	local key = tostring(S.beanStyle) .. (S.beanSmooth and "+" or "-")
	local list = beanCache[key]
	if not list then
		local body = S.beanSmooth and BEAN_SMOOTH or BEAN_BODY
		if S.beanStyle == "Cavidad abierta" then
			list = joinLists(body, BEAN_CAVITY)
		else
			list = joinLists(body, BEAN_SLIT, BEAN_SOFT)
		end
		beanCache[key] = list
	end
	return list
end

local P = {} -- ajustes actuales de cada pieza
for key, pc in pairs(PIECES) do
	P[key] = {}
	for f, v in pairs(pc.def) do P[key][f] = v end
end

local ctrls = {}        -- sliders de cada pieza: ctrls[pieza][campo]
local secsByStyle = {}  -- secciones que se muestran segun el estilo
local objs = {}         -- piezas dibujadas ahora mismo
local folder = nil
local token, tries = 0, 0
local syncing, ready = false, false
local statusCtl, charConn

local function setStatus(text, kind)
	if statusCtl then pcall(function() statusCtl:SetValue(text, kind) end) end
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local function mkPart(parent, base, kind)
	local p = Instance.new("Part")
	p.Name = "MAV_Part"
	if kind == "cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif kind == "block" then
		p.Shape = Enum.PartType.Block
	else
		p.Shape = Enum.PartType.Ball
	end
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(1, 1, 1)
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, false
	p.CFrame = base.CFrame
	p.Parent = parent
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = base, p
	w.Parent = p
	return p, w
end

local function place(o, part, weld, cf)
	weld.C0 = cf
	if o.fresh then part.CFrame = o.anchorPart.CFrame * cf end
end

-- Fisicas: cada pieza guarda su desplazamiento (o.pdp, en el espacio de la parte base) y su
-- inclinacion (o.prot). M mueve y gira TODA la pieza junta alrededor de su origen; cada parte
-- guarda su posicion local "loc" respecto a la pieza para poder recalcularla en cada cuadro.
local ZERO3 = Vector3.new(0, 0, 0)
local function physM(o)
	return CFrame.new(o.B.Position + o.pdp) * o.prot * o.Brot
end

local function put(o, part, weld, loc)
	o.items[#o.items + 1] = {weld = weld, loc = loc}
	place(o, part, weld, o.M * loc)
end

-- Aplica los ajustes actuales a una pieza ya creada (tamano, posicion, colores, punta)
local function refresh(o)
	if not (o.body and o.body.Parent) then return end
	local pc, st = o.pc, P[o.key]
	local sx, sy, sz = st.sx, st.sy, st.sz
	local B = o.anchorCF * CFrame.new(st.px, st.py, st.pz)
		* CFrame.Angles(math.rad(st.rx), math.rad(st.ry), math.rad(st.rz))
	o.B = B
	o.Brot = CFrame.new(-B.Position) * B
	o.M = physM(o)
	o.items = {}

	if pc.kind == "bean" then
		-- Frijol: varios elipsoides que se solapan (2 lobulos abajo + cuerpo + tapa) y, en el
		-- pliegue, un huso rojo/rosado con otro mas claro dentro y una sombra suave detras.
		local slit = S.slitColor
		local colors = {
			body = S.mainColor, ao = S.mainColor:Lerp(slit, 0.25), slit = slit, inner = slit:Lerp(WHITE, 0.45),
			cav = slit, rim = slit:Lerp(WHITE, 0.65), fold = slit:Lerp(WHITE, 0.3), halo = S.mainColor:Lerp(slit, 0.1), pit0 = S.mainColor:Lerp(PIT_GREY, 0.07),
			pit1 = S.mainColor:Lerp(PIT_GREY, 0.16), pit2 = S.mainColor:Lerp(PIT_GREY, 0.32),
			pit3 = S.mainColor:Lerp(PIT_GREY, 0.55),
		}
		local pitSign = S.beanPit == "Frente" and -1 or 1
		for i, c in ipairs(o.beanList) do
			local cp = o.comps[i]
			cp.part.Size = Vector3.new(c[5] * sx, c[6] * sy, c[7] * sz)
			cp.part.Color = colors[c[8]]
			local role = c[8]
			local isPit = role:sub(1, 3) == "pit"
			local soft = role == "halo" or role == "pit0"
			local hidden = (role == "ao" and not S.beanAO) or (isPit and S.beanPit == "Ninguna")
				or (soft and not S.beanEdges)
			cp.part.Transparency = hidden and 1 or 0
			local sg = isPit and pitSign or 1
			-- los detalles se midieron sobre el cuerpo por capas; el liso necesita un pequeno ajuste
			local cy, cz, rotX = c[3], c[4], c[10] or 0
			if S.beanSmooth then
				if isPit then
					cz, rotX = cz - 0.0105, rotX - 9.84
				elseif role ~= "body" then
					cy = cy + 0.016
				end
			end
			put(o, cp.part, cp.weld, CFrame.new(c[2] * sx, cy * sy, cz * sz * sg)
				* CFrame.Angles(math.rad(rotX * sg), 0, math.rad(c[9] or 0)))
		end
		o.fresh = false
		return
	end

	o.body.Color = S.mainColor
	if pc.kind == "cylinder" then
		-- el eje del cilindro es X: se gira 90 grados para dejarlo de pie
		o.body.Size = Vector3.new(sy, sx, sz)
		put(o, o.body, o.bodyWeld, CFrame.Angles(0, 0, math.pi / 2))
	else
		o.body.Size = Vector3.new(sx, sy, sz)
		put(o, o.body, o.bodyWeld, CFrame.new())
	end

	-- Punta: bolitas que se afinan hacia arriba (eje Y local, sigue la rotacion de la esfera)
	if o.tips then
		local n = #o.tips
		local steps = math.max(1, n - 1)
		local gap = S.tipLen / steps
		local r0 = S.tipThick * math.min(sx, sz) / 2
		local pink = S.tipPink
		local smooth = S.smooth
		-- Suavizado: la punta nace donde la superficie de la esfera ya mide el grosor de la
		-- punta (sin "cuello"), se ensancha un poco en la base, se afina en curva y el rosa
		-- se mezcla poco a poco en lugar de cortarse de golpe.
		local d0 = sy / 2 * 0.9
		if smooth then
			d0 = sy / 2 * math.sqrt(math.max(0, 1 - S.tipThick * S.tipThick)) * 0.9
		end
		for i = 1, n do
			local t = (i - 1) / steps
			local e = 1 - t
			local r, col
			if smooth then
				r = math.max(r0 * 1.15 * e ^ 1.7, gap * 0.55, 0.02)
				local k = 0
				if pink >= 0.999 then
					k = 1
				elseif pink > 0.001 then
					local x = math.clamp((t - (1 - pink) + 0.15) / 0.3, 0, 1)
					k = x * x * (3 - 2 * x)
				end
				col = S.mainColor:Lerp(S.tipColor, k)
			else
				r = math.max(r0 * e, gap * 0.55, 0.02)
				col = (pink > 0.001 and t >= 1 - pink - 1e-6) and S.tipColor or S.mainColor
			end
			local tp = o.tips[i]
			tp.Size = Vector3.new(r * 2, r * 2, r * 2)
			tp.Color = col
			put(o, tp, o.tipWelds[i], CFrame.new(0, d0 + t * S.tipLen, 0))
		end
	end
	o.fresh = false
end

-- Mapa parte -> Motor6D que la une a su padre (para calcular la pose de reposo)
local function collectJoints(char)
	local m = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 and not m[d.Part1] then m[d.Part1] = d end
	end
	return m
end

-- Posicion de "part" respecto a "root" en reposo: sube por los Motor6D usando solo
-- C0/C1 y NO el Transform, que es donde las animaciones (propias o personalizadas) mueven la pieza.
local function restCF(part, root, joints)
	local cf, p, guard = CFrame.new(), part, 0
	while p ~= root and guard < 16 do
		local j = joints[p]
		if not j then return nil end
		cf = j.C0 * j.C1:Inverse() * cf
		p = j.Part0
		guard = guard + 1
	end
	if p ~= root then return nil end
	return cf
end

-- base = parte a la que se suelda (la parte animada, o la raiz si va fijada)
-- rel = posicion de followPart respecto a base; anchor = desde donde se miden las posiciones
local function buildPiece(parent, base, key, n, followPart, rel, anchor)
	local pc = PIECES[key]
	local o = {key = key, pc = pc, anchorPart = base, fresh = true, pdp = ZERO3, prot = CFrame.new()}
	local k = anchor == "top" and 1 or (anchor == "bottom" and -1 or 0)
	o.anchorCF = rel * CFrame.new(0, k * followPart.Size.Y / 2, 0)
	if pc.kind == "bean" then
		o.comps = {}
		o.beanList = getBeanList()
		for i = 1, #o.beanList do
			local part, weld = mkPart(parent, base, "sphere")
			o.comps[i] = {part = part, weld = weld}
		end
		o.body, o.bodyWeld = o.comps[1].part, o.comps[1].weld
	else
		o.body, o.bodyWeld = mkPart(parent, base, pc.kind)
	end
	if pc.tip then
		o.tips, o.tipWelds = {}, {}
		for i = 1, n do
			o.tips[i], o.tipWelds[i] = mkPart(parent, base, "sphere")
		end
	end
	refresh(o)
	return o
end

local function destroyAll()
	objs = {}
	if folder then folder:Destroy() folder = nil end
	local char = lp.Character
	local old = char and char:FindFirstChild(FOLDER_NAME)
	if old then old:Destroy() end
end

local request

---------------------------------------------------------------------------
-- BodyPartPhysics: resortes secundarios (saltar, caer, caminar y correr)
-- Solo usa el movimiento de la raiz del personaje, por eso es independiente de las animaciones.
---------------------------------------------------------------------------
local PH_DEF = {posK = 1, rotK = 1, freq = 4.71, damp = 0.28, limit = 0.95, gravK = 0, walk = 0, spin = 1, spinMax = 45}
local PH = {on = true, collide = true, gravity = true, spinOn = true, spinInv = false, groups = {A = true, B = true, C = false}}
for k, v in pairs(PH_DEF) do PH[k] = v end
local Phys = {conn = nil, lastV = nil, phase = 0, ang = 0, angV = 0}

local function physApply(o)
	o.M = physM(o)
	for _, it in ipairs(o.items) do it.weld.C0 = o.M * it.loc end
end

local function physReset(o)
	if not o.phActive then return end
	o.phActive, o.ph = false, nil
	o.pdp, o.prot = ZERO3, CFrame.new()
	physApply(o)
end

local function physStep(dt)
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and next(objs)) then
		Phys.lastV = nil
		return
	end
	dt = math.clamp(dt, 1 / 240, 1 / 20)

	-- aceleracion del personaje (se limita para que un tiron no lance las piezas)
	local v = root.AssemblyLinearVelocity
	local af = ZERO3
	if Phys.lastV then af = (v - Phys.lastV) / dt end
	Phys.lastV = v
	if af.Magnitude > 250 then af = af.Unit * 250 end

	-- rebote al caminar/correr: la raiz avanza lisa, asi que se anade un vaiven segun la velocidad
	local hum = char:FindFirstChildOfClass("Humanoid")
	local grounded = hum ~= nil and hum.FloorMaterial ~= Enum.Material.Air
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local bounce = 0
	if grounded and speed > 1 and PH.walk > 0 then
		Phys.phase = (Phys.phase + dt * speed * 0.9) % (math.pi * 2)
		bounce = math.sin(Phys.phase) * math.min(speed / 16, 1.6) * 110 * PH.walk
	end

	local force = Vector3.new(0, bounce, 0) - af
	if PH.gravity then force = force - Vector3.new(0, workspace.Gravity * PH.gravK, 0) end
	force = force * PH.posK

	local w = 2 * math.pi * PH.freq
	local k, c = w * w, 2 * PH.damp * w
	local steps = math.clamp(math.ceil(dt * 240), 1, 12)
	local h = dt / steps
	local limit = PH.limit

	-- giro: al subir la pieza levanta el frente, al bajar lo agacha y al aterrizar rebota.
	-- Tiene su propio resorte (un poco mas blando) para que acompane al movimiento.
	if PH.spinOn then
		local vy = math.abs(v.Y) > 3 and v.Y or 0
		local maxA = math.rad(PH.spinMax)
		local target = math.clamp((vy * 0.012 + bounce * 0.0012) * PH.spin, -maxA, maxA)
		local sw = 2 * math.pi * math.max(1, PH.freq * 0.7)
		local sk, sc = sw * sw, 2 * PH.damp * sw
		for _ = 1, steps do
			Phys.angV = Phys.angV + (sk * (target - Phys.ang) - sc * Phys.angV) * h
			Phys.ang = Phys.ang + Phys.angV * h
		end
		if math.abs(Phys.ang) > maxA * 1.3 then
			Phys.ang, Phys.angV = math.clamp(Phys.ang, -maxA * 1.3, maxA * 1.3), 0
		end
	else
		Phys.ang, Phys.angV = 0, 0
	end
	local spinAngle = PH.spinInv and -Phys.ang or Phys.ang
	local right = root.CFrame.RightVector

	for _, o in pairs(objs) do
		local base = o.anchorPart
		if PH.groups[o.pc.group] and base and base.Parent and o.B then
			local state = o.ph
			if not state then
				state = {p = ZERO3, v = ZERO3}
				o.ph = state
			end
			local p, vel = state.p, state.v
			local bcf = base.CFrame
			-- eje "hacia el cuerpo": del centro de la pieza a la raiz del personaje
			local n = nil
			if PH.collide then
				local d = root.Position - bcf:PointToWorldSpace(o.B.Position)
				n = d.Magnitude > 0.3 and d.Unit or Vector3.new(0, 1, 0)
			end
			for _ = 1, steps do
				vel = vel + (force - p * k - vel * c) * h
				p = p + vel * h
				local m = p.Magnitude
				if m > limit then
					local u = p / m
					p = u * limit
					local out = vel:Dot(u)
					if out > 0 then vel = vel - u * out end
				end
				if n then
					local into = p:Dot(n)
					if into > 0 then -- tope contra el personaje
						p = p - n * into
						local vn = vel:Dot(n)
						if vn > 0 then vel = vel - n * vn end
					end
				end
			end
			state.p, state.v = p, vel

			local off = bcf:VectorToObjectSpace(p)
			local rx = math.clamp(off.Z * 0.9 * PH.rotK, -0.7, 0.7)
			local rz = math.clamp(-off.X * 0.9 * PH.rotK, -0.7, 0.7)
			local spin = CFrame.fromAxisAngle(bcf:VectorToObjectSpace(right), spinAngle)
			o.pdp, o.prot, o.phActive = off, spin * CFrame.Angles(rx, 0, rz), true
			physApply(o)
		else
			physReset(o)
		end
	end
end

local function physSync()
	if PH.on and not Phys.conn then
		Phys.lastV = nil
		Phys.conn = RunService.Heartbeat:Connect(function(dt)
			local ok, err = pcall(physStep, dt)
			if not ok and not Phys.warned then
				Phys.warned = true
				warn("[More accessories Visuals] fisicas: " .. tostring(err))
			end
		end)
	elseif not PH.on and Phys.conn then
		Phys.conn:Disconnect()
		Phys.conn = nil
		Phys.ang, Phys.angV = 0, 0
		for _, o in pairs(objs) do physReset(o) end
	end
end

---------------------------------------------------------------------------
-- Primera persona: Roblox oculta el personaje de cerca; esto lo vuelve a mostrar
---------------------------------------------------------------------------
local FP = {body = true, models = true, head = false, bound = false}
local FP_NAME = "MAV_FirstPerson"

local function fpStep()
	local char, cam = lp.Character, workspace.CurrentCamera
	if not (char and cam) then return end
	if (cam.CFrame.Position - cam.Focus.Position).Magnitude > 2.5 then return end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local show
			if d.Name == "MAV_Part" then
				show = FP.models
			elseif d.Name == "Head" or (d.Parent and d.Parent:IsA("Accessory")) then
				show = FP.head
			else
				show = FP.body
			end
			if show then d.LocalTransparencyModifier = 0 end
		end
	end
end

local function fpSync()
	local want = FP.body or FP.models or FP.head
	if want and not FP.bound then
		-- despues de la camara, que es quien aplica la transparencia
		RunService:BindToRenderStep(FP_NAME, Enum.RenderPriority.Camera.Value + 5, fpStep)
		FP.bound = true
	elseif not want and FP.bound then
		pcall(function() RunService:UnbindFromRenderStep(FP_NAME) end)
		FP.bound = false
	end
end

local function build()
	destroyAll()
	if not (S.groupA or S.groupB or S.groupC) then
		setStatus("Apagado", "info")
		return
	end
	local char = lp.Character
	local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		setStatus("Esperando personaje", "warn")
		return
	end
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local style = STYLES[S.style] or STYLES["Elegant G"]
	local n = QUAL[S.quality] or QUAL.Alta
	if S.smooth then n = n * 2 end -- mas bolitas = punta continua, sin "cuentas"
	local f = Instance.new("Folder")
	f.Name = FOLDER_NAME
	local root = char:FindFirstChild("HumanoidRootPart")
	local joints = collectJoints(char)
	local made, missing, loose = 0, 0, 0
	for _, grp in ipairs({"A", "B", "C"}) do
		if S["group" .. grp] then
			for _, key in ipairs(style[grp]) do
				local pc = PIECES[key]
				local opt = FOLLOW[S.follow[pc.fkey]] or FOLLOW["Cabeza"]
				-- pieza central (side 0) con opcion de lados: va en el punto medio entre izquierda y derecha
				local center = pc.side == 0 and opt.sided == true
				local names = opt.c or ((center or pc.side < 0) and opt.L or opt.R)
				local part = char:FindFirstChild(r15 and names[1] or names[2])
				local mate = nil
				if center then
					local rn = opt.R
					mate = char:FindFirstChild(r15 and rn[1] or rn[2])
				end
				if part and part:IsA("BasePart") and (not center or (mate and mate:IsA("BasePart"))) then
					local base, rel = part, CFrame.new()
					if center then
						rel = CFrame.new(part.CFrame:PointToObjectSpace((part.Position + mate.Position) / 2))
					end
					if S.still[pc.fkey] then
						local r = root and restCF(part, root, joints)
						local r2 = center and root and restCF(mate, root, joints) or nil
						if r and (not center or r2) then
							base = root
							rel = center and CFrame.new((r.Position + r2.Position) / 2) or r
						else
							loose = loose + 1 -- rig raro: se queda pegada a la parte animada
						end
					end
					objs[key] = buildPiece(f, base, key, n, part, rel, opt.anchor)
					made = made + 1
				else
					missing = missing + 1
				end
			end
		end
	end
	f.Parent = char
	folder = f
	if missing > 0 then
		if tries < 3 then
			tries = tries + 1
			request(1, true)
		end
		setStatus(string.format("Activo: %d piezas, faltan %d partes del cuerpo", made, missing), "warn")
	elseif loose > 0 then
		setStatus(string.format("Activo: %d piezas, %d no se pudieron fijar (rig distinto)", made, loose), "warn")
	else
		setStatus(string.format("Activo: %d piezas (%s)", made, S.quality), "ok")
	end
end

-- Reconstruye con un pequeno retraso para no repetir trabajo
function request(delay, keepTries)
	if not keepTries then tries = 0 end
	token = token + 1
	local mine = token
	task.delay(delay or 0.12, function()
		if mine ~= token then return end
		local ok, err = pcall(build)
		if not ok then
			warn("[More accessories Visuals] " .. tostring(err))
			setStatus("Error al dibujar", "error")
		end
	end)
end

---------------------------------------------------------------------------
-- Ropa: quita la ropa 3D (en capas) y pone ropa 2D (camisa y pantalon) mientras haya
-- un grupo activo. Los accesorios normales (sombreros, pelo...) se quedan.
-- Nada se destruye: lo quitado se guarda y se devuelve al apagar los grupos.
---------------------------------------------------------------------------
local templateCache = {}

-- Un ID de catalogo de ropa no siempre sirve directo como plantilla de imagen:
-- si el ejecutor tiene GetObjects se lee la plantilla real del Shirt/Pants.
local function resolveTemplate(id, class)
	local key = class .. id
	local hit = templateCache[key]
	if hit then return hit end
	local direct = "rbxassetid://" .. id
	local url = direct
	local prop = class == "Shirt" and "ShirtTemplate" or "PantsTemplate"
	local ok, objs = pcall(function() return game:GetObjects(direct) end)
	if ok and type(objs) == "table" then
		for _, o in ipairs(objs) do
			local inst = o:IsA(class) and o or o:FindFirstChildWhichIsA(class, true)
			if inst then
				local t = inst[prop]
				if type(t) == "string" and t ~= "" then url = t end
			end
			pcall(function() o:Destroy() end)
			if url ~= direct then break end
		end
	end
	templateCache[key] = url
	return url
end

local Cloth = {on = false, saved = {}, ours = {}}

-- ropa 3D = Accessory con WrapLayer (ropa en capas)
local function isLayered(obj)
	return obj:IsA("Accessory") and obj:FindFirstChildWhichIsA("WrapLayer", true) ~= nil
end

local function isClothing(obj)
	return obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") or isLayered(obj)
end

function Cloth.take(obj)
	Cloth.saved[#Cloth.saved + 1] = {obj = obj, parent = obj.Parent}
	obj.Parent = nil
end

function Cloth.isOurs(obj)
	return obj == Cloth.ours.shirt or obj == Cloth.ours.pants
end

-- Si el servidor o el juego agrega ropa despues, tambien se quita
function Cloth.watch(char)
	if Cloth.conn then Cloth.conn:Disconnect() end
	Cloth.conn = char.ChildAdded:Connect(function(c)
		if not Cloth.on or Cloth.isOurs(c) then return end
		task.delay(0.15, function() -- da tiempo a que lleguen los hijos del accesorio
			if Cloth.on and c.Parent == char and not Cloth.isOurs(c) and isClothing(c) then Cloth.take(c) end
		end)
	end)
end

function Cloth.setTemplates()
	local shirt, pants = Cloth.ours.shirt, Cloth.ours.pants
	local sid, pid = S.shirtId, S.pantsId
	task.spawn(function()
		local st = resolveTemplate(sid, "Shirt")
		local pt = resolveTemplate(pid, "Pants")
		if Cloth.on and shirt and shirt.Parent and S.shirtId == sid then shirt.ShirtTemplate = st end
		if Cloth.on and pants and pants.Parent and S.pantsId == pid then pants.PantsTemplate = pt end
	end)
end

function Cloth.apply(char)
	Cloth.on = true
	for _, c in ipairs(char:GetChildren()) do
		if not Cloth.isOurs(c) and isClothing(c) then Cloth.take(c) end
	end
	if not (Cloth.ours.shirt and Cloth.ours.shirt.Parent) then
		local s = Instance.new("Shirt")
		s.Name = "MAV_Shirt"
		s.ShirtTemplate = "rbxassetid://" .. S.shirtId
		s.Parent = char
		Cloth.ours.shirt = s
	end
	if not (Cloth.ours.pants and Cloth.ours.pants.Parent) then
		local p = Instance.new("Pants")
		p.Name = "MAV_Pants"
		p.PantsTemplate = "rbxassetid://" .. S.pantsId
		p.Parent = char
		Cloth.ours.pants = p
	end
	Cloth.watch(char)
	Cloth.setTemplates()
end

function Cloth.restore()
	Cloth.on = false
	if Cloth.conn then Cloth.conn:Disconnect() Cloth.conn = nil end
	for _, o in pairs(Cloth.ours) do pcall(function() o:Destroy() end) end
	Cloth.ours = {}
	for _, r in ipairs(Cloth.saved) do
		if r.obj and r.parent and r.parent.Parent then pcall(function() r.obj.Parent = r.parent end) end
	end
	Cloth.saved = {}
end

-- Personaje nuevo: lo guardado era del anterior y ya no sirve
function Cloth.forget()
	Cloth.on = false
	if Cloth.conn then Cloth.conn:Disconnect() Cloth.conn = nil end
	Cloth.ours, Cloth.saved = {}, {}
end

function Cloth.sync()
	local want = S.clothes and (S.groupA or S.groupB or S.groupC)
	local char = lp.Character
	if want and char and char.Parent then
		if not Cloth.on then Cloth.apply(char) end
	elseif Cloth.on then
		Cloth.restore()
	end
end

---------------------------------------------------------------------------
-- Ocultar partes del avatar (solo en tu pantalla) para ver mejor las piezas.
-- Se guarda la transparencia original de cada parte y se devuelve al apagar.
---------------------------------------------------------------------------
local HIDE_GROUPS = {
	["Cabeza"] = {"Head"},
	["Torso"] = {"UpperTorso", "LowerTorso", "Torso"},
	["Brazos"] = {"LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "Left Arm", "Right Arm"},
	["Manos"] = {"LeftHand", "RightHand"},
	["Piernas"] = {"LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg", "Left Leg", "Right Leg"},
	["Pies"] = {"LeftFoot", "RightFoot"},
}
local HIDE_BODY = {"Cabeza", "Torso", "Brazos", "Manos", "Piernas", "Pies"}

local Hide = {on = {}, saved = {}, conn = nil, pending = false}

function Hide.any()
	for _, v in pairs(Hide.on) do
		if v then return true end
	end
	return false
end

local function hideCollect(char, g, want)
	if g == "Todo el cuerpo" then
		for _, bg in ipairs(HIDE_BODY) do hideCollect(char, bg, want) end
		return
	end
	if g == "Accesorios" then
		for _, a in ipairs(char:GetChildren()) do
			if a:IsA("Accessory") then
				for _, d in ipairs(a:GetDescendants()) do
					if d:IsA("BasePart") then want[d] = g end
				end
			end
		end
		return
	end
	for _, name in ipairs(HIDE_GROUPS[g] or {}) do
		local part = char:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			want[part] = g
			if name == "Head" then
				for _, d in ipairs(part:GetDescendants()) do
					if d:IsA("Decal") or d:IsA("Texture") then want[d] = g end
				end
			end
		end
	end
end

function Hide.apply()
	local char = lp.Character
	local want = {}
	if char then
		for g, on in pairs(Hide.on) do
			if on then hideCollect(char, g, want) end
		end
	end
	for inst, rec in pairs(Hide.saved) do
		if not want[inst] then
			Hide.saved[inst] = nil
			if inst.Parent then pcall(function() inst.Transparency = rec.orig end) end
		end
	end
	for inst, g in pairs(want) do
		if not Hide.saved[inst] then Hide.saved[inst] = {orig = inst.Transparency, group = g} end
		if inst.Transparency ~= 1 then pcall(function() inst.Transparency = 1 end) end
	end
end

-- Junta varios cambios seguidos (el avatar carga partes poco a poco)
function Hide.schedule()
	if Hide.pending then return end
	Hide.pending = true
	task.delay(0.15, function()
		Hide.pending = false
		pcall(Hide.apply)
	end)
end

function Hide.watch(char)
	if Hide.conn then Hide.conn:Disconnect() Hide.conn = nil end
	if not char then return end
	Hide.conn = char.DescendantAdded:Connect(function(d)
		if d.Name == "MAV_Part" or d:IsA("Weld") then return end -- piezas propias
		if Hide.any() then Hide.schedule() end
	end)
end

function Hide.restoreAll()
	Hide.on = {}
	pcall(Hide.apply)
	Hide.saved = {}
	if Hide.conn then Hide.conn:Disconnect() Hide.conn = nil end
end

---------------------------------------------------------------------------
-- Ajustes por pieza (con lock espejo)
---------------------------------------------------------------------------
local function onField(key, f, v)
	P[key][f] = v
	local o = objs[key]
	if o then refresh(o) end
	local pc = PIECES[key]
	if pc.partner and ready and not syncing and S.lock[pc.group] then
		local other = ctrls[pc.partner] and ctrls[pc.partner][f]
		if other then
			syncing = true
			pcall(function() other:SetValue(v * MIRROR[f]) end)
			syncing = false
		end
	end
end

local function addPieceControls(parent, key)
	ctrls[key] = {}
	for _, fd in ipairs(FIELDS) do
		local f = fd[1]
		local def = PIECES[key].def[f]
		local c = parent:AddSlider(fd[2], fd[3], fd[4], def, function(v) onField(key, f, v) end)
		ctrls[key][f] = c
		P[key][f] = tonumber(c.Value) or def
	end
end

local function resetKeys(keys)
	syncing = true
	for _, key in ipairs(keys) do
		for _, fd in ipairs(FIELDS) do
			local c = ctrls[key] and ctrls[key][fd[1]]
			if c then pcall(function() c:SetValue(PIECES[key].def[fd[1]]) end) end
		end
	end
	syncing = false
end

local function updateVis()
	for name, list in pairs(secsByStyle) do
		for _, sec in ipairs(list) do
			pcall(function() sec:SetVisible(name == S.style) end)
		end
	end
end

---------------------------------------------------------------------------
-- Interfaz
---------------------------------------------------------------------------
local tab = API.CreateTab("More Accessories")

---------------------------------------------------------------------------
-- Registro de controles: cada ajuste queda anotado para poder guardarlo en un preset
---------------------------------------------------------------------------
local REG, REG_ORDER = {}, {}

local function register(key, ctl, cb, kind, def, last)
	local base, i = key, 1
	while REG[key] do
		i = i + 1
		key = base .. "#" .. i
	end
	REG[key] = {ctl = ctl, cb = cb, kind = kind, def = def, last = last, key = key}
	REG_ORDER[#REG_ORDER + 1] = key
	return ctl
end

local function wrap(sec, path)
	local w = {}
	function w:AddToggle(name, cb, def)
		return register(path .. "/" .. name, sec:AddToggle(name, cb, def), cb, "toggle", def == true)
	end
	function w:AddSlider(name, min, max, def, cb)
		return register(path .. "/" .. name, sec:AddSlider(name, min, max, def, cb), cb, "slider", def)
	end
	function w:AddDropdown(name, list, cb)
		return register(path .. "/" .. name, sec:AddDropdown(name, list, cb), cb, "dropdown")
	end
	function w:AddColorpicker(name, def, cb)
		local last = {color = def}
		local function tracked(c)
			last.color = c
			return cb(c)
		end
		return register(path .. "/" .. name, sec:AddColorpicker(name, def, tracked), tracked, "color", def, last)
	end
	function w:AddTextBox(name, cb)
		return register(path .. "/" .. name, sec:AddTextBox(name, cb), cb, "text")
	end
	function w:AddButton(name, cb) return sec:AddButton(name, cb) end
	function w:AddStatus(...) return sec:AddStatus(...) end
	function w:AddFolder(name, open) return wrap(sec:AddFolder(name, open), path .. "/" .. name) end
	function w:SetVisible(on) return sec:SetVisible(on) end
	return w
end

local function section(id, title, desc)
	return wrap(tab:AddSection(title, desc), id)
end

-- valores iniciales de listas y cuadros de texto (se anotan antes de crear los controles)
local DEF_EXTRA = {
	["G/Estilo"] = S.style, ["G/Calidad"] = S.quality,
	["G/ID camisa 2D"] = S.shirtId, ["G/ID pantalon 2D"] = S.pantsId,
	["CG/Estilo de la pieza"] = S.beanStyle, ["CG/Lado de la fosa circular"] = S.beanPit,
	["AG/Seguir a"] = S.follow.EGA, ["BG/Seguir a"] = S.follow.EGB, ["CG/Seguir a"] = S.follow.EGC,
	["GLA/Seguir a"] = S.follow.GLA, ["GLB/Seguir a"] = S.follow.GLB,
}

---------------------------------------------------------------------------
-- Presets
---------------------------------------------------------------------------
local BASE_NAME = "Predeterminado"
local PRESET_FILE = "presets.json"
local Presets = {list = {}, selected = BASE_NAME, name = ""}
local hasFiles = type(writefile) == "function" and type(readfile) == "function"

local function loadPresetFile()
	if not hasFiles then return end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(PRESET_FILE)) end)
	if ok and type(data) == "table" then
		if type(data.presets) == "table" then Presets.list = data.presets end
	end
end

local function savePresetFile()
	if not hasFiles then return false end
	return pcall(function()
		writefile(PRESET_FILE, HttpService:JSONEncode({presets = Presets.list}))
	end)
end

local function toHex(c) return "#" .. c:ToHex() end

-- valor actual de un control, en un formato que se puede guardar como texto
local function readValue(e)
	if e.kind == "dropdown" then return e.ctl:GetValue() or DEF_EXTRA[e.key] end
	local v = e.ctl.Value
	if e.kind == "color" then
		if typeof(v) ~= "Color3" then v = e.last.color end
		return toHex(v)
	end
	return v
end

local function snapshot()
	local values = {}
	for _, key in ipairs(REG_ORDER) do
		local ok, v = pcall(readValue, REG[key])
		if ok and v ~= nil then values[key] = v end
	end
	return values
end

local function setOne(key, value)
	local e = REG[key]
	if not e or value == nil then return end
	if e.kind == "dropdown" then
		pcall(function() e.ctl:Select(value) end) -- Select ya llama al callback
		return
	end
	if e.kind == "color" then
		local ok, c = pcall(Color3.fromHex, value)
		if not ok then return end
		value = c
		pcall(function() e.ctl:SetRGBValue(c, true) end)
	elseif e.kind == "slider" then
		pcall(function() e.ctl:SetValue(value) end)
		value = tonumber(e.ctl.Value) or value
	else
		pcall(function() e.ctl:SetValue(value, true) end)
	end
	if e.cb then pcall(e.cb, value) end
end

local function applyValues(values)
	-- los "Lock" se apagan mientras se cargan las piezas para que no se copien entre si
	local locks = {["AG/Lock"] = true, ["BG/Lock"] = true}
	local after = {}
	for key in pairs(locks) do
		local want = values[key]
		if want == nil and REG[key] then want = REG[key].ctl.Value end
		after[key] = want
		setOne(key, false)
	end
	for _, key in ipairs(REG_ORDER) do
		if not locks[key] then setOne(key, values[key]) end
	end
	for key, v in pairs(after) do setOne(key, v) end
end

-- "Predeterminado": los mismos valores con los que arranca el plugin
local function baseValues()
	local values = {}
	for _, key in ipairs(REG_ORDER) do
		local e = REG[key]
		local v = DEF_EXTRA[key]
		if v == nil then v = e.def end
		if e.kind == "color" and typeof(v) == "Color3" then v = toHex(v) end
		values[key] = v
	end
	return values
end

local function presetNames()
	local names = {}
	for name in pairs(Presets.list) do names[#names + 1] = name end
	table.sort(names)
	table.insert(names, 1, BASE_NAME)
	return names
end

loadPresetFile()

-- General
local secG = section("G", "More accessories Visuals", "Accesorios dibujados en tu cliente")
statusCtl = secG:AddStatus("Estado", "Apagado", "info")

local tglA = secG:AddToggle("Grupo A", function(on)
	S.groupA = on == true
	request(0.05)
	Cloth.sync()
end, true)
S.groupA = tglA.Value == true

local tglB = secG:AddToggle("Grupo B", function(on)
	S.groupB = on == true
	request(0.05)
	Cloth.sync()
end, true)
S.groupB = tglB.Value == true

local tglC = secG:AddToggle("Grupo C", function(on)
	S.groupC = on == true
	request(0.05)
	Cloth.sync()
end, true)
S.groupC = tglC.Value == true

local tglSmooth = secG:AddToggle("Suavizar punta", function(on)
	S.smooth = on == true
	request(0.05)
end, true)
S.smooth = tglSmooth.Value == true

local tglCloth = secG:AddToggle("Cambiar ropa (2D) y quitar 3D", function(on)
	S.clothes = on == true
	Cloth.sync()
end, true)
S.clothes = tglCloth.Value == true

-- IDs de la ropa 2D (solo numeros)
local function idBox(label, key)
	local c = secG:AddTextBox(label, function(txt)
		local id = tostring(txt or ""):match("%d+")
		if not id then
			API.Notify("ID no valido, usa solo numeros", 2, nil, "x")
			return
		end
		S[key] = id
		if Cloth.on then Cloth.setTemplates() end
	end)
	local cur = type(c.Value) == "string" and c.Value:match("%d+") or nil
	if cur then S[key] = cur else pcall(function() c:SetValue(S[key], true) end) end
end
idBox("ID camisa 2D", "shirtId")
idBox("ID pantalon 2D", "pantsId")

local ddStyle = secG:AddDropdown("Estilo", STYLE_ORDER, function(v)
	if not STYLES[v] then return end
	S.style = v
	updateVis()
	request(0.05)
end)
do
	local cur = ddStyle:GetValue()
	if cur ~= nil and STYLES[cur] then S.style = cur else ddStyle:Select(S.style) end
end

local cpMain = secG:AddColorpicker("Color principal", WHITE, function(c)
	S.mainColor = c
	for _, o in pairs(objs) do refresh(o) end
end)
if typeof(cpMain.Value) == "Color3" then S.mainColor = cpMain.Value end

local cpTip = secG:AddColorpicker("Color de la punta", PINK, function(c)
	S.tipColor = c
	for _, o in pairs(objs) do refresh(o) end
end)
if typeof(cpTip.Value) == "Color3" then S.tipColor = cpTip.Value end

local ddQuality = secG:AddDropdown("Calidad", QUALITY_ORDER, function(v)
	if not QUAL[v] then return end
	S.quality = v
	request(0.05)
end)
do
	local cur = ddQuality:GetValue()
	if cur ~= nil and QUAL[cur] then S.quality = cur else ddQuality:Select(S.quality) end
end

-- Selector de parte del cuerpo + fijado sin animacion (uno por grupo de cada estilo)
local function addFollow(sec, fkey)
	local dd = sec:AddDropdown("Seguir a", FOLLOW_ORDER, function(v)
		if not FOLLOW[v] then return end
		S.follow[fkey] = v
		request(0.05)
	end)
	local cur = dd:GetValue()
	if cur ~= nil and FOLLOW[cur] then S.follow[fkey] = cur else dd:Select(S.follow[fkey]) end

	local t = sec:AddToggle("Fijar (sin animacion)", function(on)
		S.still[fkey] = on == true
		request(0.05)
	end, true)
	S.still[fkey] = t.Value == true
end

-- Copia la configuracion actual como texto para mandarla y dejarla como predeterminada
local function configText()
	return "-- More accessories Visuals v1.9.0 - configuracion\n" .. HttpService:JSONEncode(snapshot())
end

local function copyConfig()
	local text = configText()
	local setter = rawget(_G, "setclipboard") or rawget(_G, "toclipboard")
		or (syn and syn.write_clipboard) or (getgenv and getgenv().setclipboard)
	local ok = false
	if type(setter) == "function" then
		ok = pcall(setter, text)
	end
	if ok then
		API.Notify("Configuracion copiada, pegala en el chat", 3, nil, "check")
		return
	end
	-- sin portapapeles: se imprime en la consola y se guarda en un archivo
	print("[More accessories Visuals]\n" .. text)
	local saved = false
	if type(writefile) == "function" then
		saved = pcall(writefile, "config.txt", text)
	end
	API.Notify(saved and "Sin portapapeles: guardada en config.txt y en la consola"
		or "Sin portapapeles: revisa la consola (F9)", 4, nil, "info")
end

-- Presets
do
	local secPr = tab:AddSection("Presets", "Guarda tus configuraciones y cambia entre ellas")
	local ddPreset = secPr:AddDropdown("Preset", presetNames, function(v) Presets.selected = v end)
	do
		local cur = ddPreset:GetValue()
		if cur == BASE_NAME or Presets.list[cur or ""] then Presets.selected = cur
		else ddPreset:Select(BASE_NAME) end
	end
	local boxName = secPr:AddTextBox("Nombre para guardar", function(txt) Presets.name = tostring(txt or "") end)

	local function typedName()
		local box = boxName.TextBox
		local txt = box and box.Text or Presets.name
		return (tostring(txt or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	end

	secPr:AddButton("Cargar preset", function()
		local name = Presets.selected
		local values = name == BASE_NAME and baseValues() or Presets.list[name]
		if not values then
			API.Notify("Ese preset ya no existe", 2, nil, "x")
			return
		end
		applyValues(values)
		API.Notify("Preset cargado: " .. name, 2, nil, "check")
	end)

	secPr:AddButton("Guardar preset", function()
		local name = typedName()
		if name == "" and Presets.selected ~= BASE_NAME then name = Presets.selected end
		if name == "" then
			local i = 1
			while Presets.list["Preset " .. i] do i = i + 1 end
			name = "Preset " .. i
		end
		if name == BASE_NAME then
			API.Notify("Usa otro nombre, ese es el predeterminado", 2, nil, "x")
			return
		end
		Presets.list[name] = snapshot()
		local saved = savePresetFile()
		pcall(function() ddPreset:ChangeItems(presetNames()) end)
		pcall(function() ddPreset:Select(name) end)
		Presets.selected = name
		API.Notify(saved and ("Guardado: " .. name) or ("Guardado solo por esta sesion: " .. name), 3, nil, "check")
	end)

	secPr:AddButton("Borrar preset", function()
		local name = Presets.selected
		if name == BASE_NAME or not Presets.list[name] then
			API.Notify("Elige uno de tus presets", 2, nil, "info")
			return
		end
		Presets.list[name] = nil
		savePresetFile()
		pcall(function() ddPreset:ChangeItems(presetNames()) end)
		pcall(function() ddPreset:Select(BASE_NAME) end)
		Presets.selected = BASE_NAME
		API.Notify("Borrado: " .. name, 2, nil, "check")
	end)

	secPr:AddButton("Copiar configuracion", copyConfig)
end

-- Elegant G - Grupo A
local secAG = section("AG", "Elegant G - Grupo A (cabeza)", "Dos esferas con punta, como sombrero")
do
	local lock = secAG:AddToggle("Lock", function(on) S.lock.A = on == true end, true)
	S.lock.A = lock.Value == true
	addFollow(secAG, "EGA")

	local function live(label, key, min, max, def)
		local c = secAG:AddSlider(label, min, max, def, function(v)
			S[key] = v
			for _, o in pairs(objs) do refresh(o) end
		end)
		S[key] = tonumber(c.Value) or def
	end
	live("Largo de la punta", "tipLen", 0.1, 1, S.tipLen)
	live("Grosor de la punta", "tipThick", 0.1, 0.6, S.tipThick)
	live("Rosa en la punta (0 a 1)", "tipPink", 0, 1.001, S.tipPink)

	addPieceControls(secAG:AddFolder("Esfera izquierda", false), "A_L")
	addPieceControls(secAG:AddFolder("Esfera derecha", false), "A_R")
	secAG:AddButton("Restablecer grupo A", function() resetKeys({"A_L", "A_R"}) end)
end

-- Elegant G - Grupo B
local secBG = section("BG", "Elegant G - Grupo B (pies)", "Dos esferas lisas, como zapatos")
do
	local lock = secBG:AddToggle("Lock", function(on) S.lock.B = on == true end, true)
	S.lock.B = lock.Value == true
	addFollow(secBG, "EGB")
	addPieceControls(secBG:AddFolder("Esfera izquierda", false), "B_L")
	addPieceControls(secBG:AddFolder("Esfera derecha", false), "B_R")
	secBG:AddButton("Restablecer grupo B", function() resetKeys({"B_L", "B_R"}) end)
end

-- Elegant G - Grupo C
local secCG = section("CG", "Elegant G - Grupo C (centro de los pies)", "Pieza central tipo frijol con hendidura")
do
	local ddBean = secCG:AddDropdown("Estilo de la pieza", BEAN_ORDER, function(v)
		if not BEAN_SETS[v] then return end
		S.beanStyle = v
		request(0.05)
	end)
	do
		local cur = ddBean:GetValue()
		if cur ~= nil and BEAN_SETS[cur] then S.beanStyle = cur else ddBean:Select(S.beanStyle) end
	end

	local tglBeanSmooth = secCG:AddToggle("Suavizar pieza", function(on)
		S.beanSmooth = on == true
		request(0.05)
	end, true)
	S.beanSmooth = tglBeanSmooth.Value == true

	local tglBeanEdges = secCG:AddToggle("Bordes redondeados", function(on)
		S.beanEdges = on == true
		for _, o in pairs(objs) do refresh(o) end
	end, true)
	S.beanEdges = tglBeanEdges.Value == true

	local PIT_OPTIONS = {"Atras", "Frente", "Ninguna"}
	local ddPit = secCG:AddDropdown("Lado de la fosa circular", PIT_OPTIONS, function(v)
		if v ~= "Atras" and v ~= "Frente" and v ~= "Ninguna" then return end
		S.beanPit = v
		for _, o in pairs(objs) do refresh(o) end
	end)
	do
		local cur = ddPit:GetValue()
		if cur == "Atras" or cur == "Frente" or cur == "Ninguna" then S.beanPit = cur else ddPit:Select(S.beanPit) end
	end

	addFollow(secCG, "EGC")

	local cpSlit = secCG:AddColorpicker("Color de la hendidura", S.slitColor, function(c)
		S.slitColor = c
		for _, o in pairs(objs) do refresh(o) end
	end)
	if typeof(cpSlit.Value) == "Color3" then S.slitColor = cpSlit.Value end

	local tglAO = secCG:AddToggle("Sombra suave en el pliegue", function(on)
		S.beanAO = on == true
		for _, o in pairs(objs) do refresh(o) end
	end, true)
	S.beanAO = tglAO.Value == true

	addPieceControls(secCG, "C_BEAN")
	secCG:AddButton("Restablecer pieza central", function() resetKeys({"C_BEAN"}) end)
	secCG:AddButton("Copiar configuracion", copyConfig)
end

-- Elegant glass (prototipos)
local secAGl = section("GLA", "Elegant glass - Grupo A (cabeza)", "Cilindro sobre la cabeza (prototipo)")
addFollow(secAGl, "GLA")
addPieceControls(secAGl, "G_HAT")
secAGl:AddButton("Restablecer cilindro", function() resetKeys({"G_HAT"}) end)

local secBGl = section("GLB", "Elegant glass - Grupo B (mano)", "Rectangulo horizontal en la mano derecha (prototipo)")
addFollow(secBGl, "GLB")
addPieceControls(secBGl, "G_GLASS")
secBGl:AddButton("Restablecer rectangulo", function() resetKeys({"G_GLASS"}) end)

secsByStyle["Elegant G"] = {secAG, secBG, secCG}
secsByStyle["Elegant glass"] = {secAGl, secBGl}
updateVis()

-- Ocultar partes del avatar
local secH = section("H", "Ocultar partes del avatar", "Solo en tu pantalla, para ver mejor las piezas")
local hideToggles = {}
for _, g in ipairs({"Todo el cuerpo", "Cabeza", "Torso", "Brazos", "Manos", "Piernas", "Pies", "Accesorios"}) do
	local t = secH:AddToggle("Ocultar " .. g, function(on)
		Hide.on[g] = on == true
		Hide.apply()
	end)
	Hide.on[g] = t.Value == true
	hideToggles[#hideToggles + 1] = t
end
Hide.watch(lp.Character)
Hide.apply()
secH:AddButton("Mostrar todo", function()
	for _, t in ipairs(hideToggles) do pcall(function() t:SetValue(false) end) end
end)

-- BodyPartPhysics
local secPh = section("PH", "BodyPartPhysics", "Los modelos se mueven al caminar, correr, saltar y caer")
local physToggles = {}
local physSliders = {}
do
	local tglPh = secPh:AddToggle("BodyPartPhysics", function(on)
		PH.on = on == true
		physSync()
	end, true)
	PH.on = tglPh.Value == true
	physToggles.main = tglPh

	local tglCol = secPh:AddToggle("Chocar con el personaje", function(on) PH.collide = on == true end, true)
	PH.collide = tglCol.Value == true

	local tglGrav = secPh:AddToggle("Obedecer gravedad", function(on) PH.gravity = on == true end, true)
	PH.gravity = tglGrav.Value == true

	local tglSpin = secPh:AddToggle("Girar al saltar y caer", function(on) PH.spinOn = on == true end, true)
	PH.spinOn = tglSpin.Value == true

	local tglInv = secPh:AddToggle("Invertir el giro", function(on) PH.spinInv = on == true end)
	PH.spinInv = tglInv.Value == true

	for _, sl in ipairs({
		{"posK", "Fuerza de posicion", 0, 3.5},
		{"rotK", "Fuerza de rotacion", 0, 3.5},
		{"freq", "Rigidez del resorte", 1, 10},
		{"damp", "Amortiguacion", 0.05, 1.5},
		{"limit", "Limite de movimiento", 0.05, 1.5},
		{"walk", "Rebote al caminar", 0, 3.5},
		{"gravK", "Peso (gravedad)", 0, 1.001},
		{"spin", "Fuerza del giro al saltar", 0, 3.5},
		{"spinMax", "Angulo maximo de giro", 5, 60},
	}) do
		local key = sl[1]
		local ctl = secPh:AddSlider(sl[2], sl[3], sl[4], PH_DEF[key], function(v)
			if type(v) == "number" then PH[key] = v end
		end)
		if ctl and type(ctl.Value) == "number" then PH[key] = ctl.Value end
		physSliders[key] = ctl
	end

	for _, g in ipairs({"A", "B", "C"}) do
		local t = secPh:AddToggle("Fisica en Grupo " .. g, function(on) PH.groups[g] = on == true end, PH.groups[g])
		PH.groups[g] = t.Value == true
	end

	secPh:AddButton("Restablecer fisica", function()
		for key, c in pairs(physSliders) do
			PH[key] = PH_DEF[key]
			pcall(function() c:SetValue(PH_DEF[key]) end)
		end
	end)
end
physSync()

-- Primera persona
local secFP = section("FP", "Primera persona", "Ver tu cuerpo y los modelos generados")
do
	for _, item in ipairs({
		{"models", "Ver modelos en primera persona"},
		{"body", "Ver cuerpo en primera persona"},
		{"head", "Ver cabeza y accesorios en primera persona"},
	}) do
		local key = item[1]
		local t = secFP:AddToggle(item[2], function(on)
			FP[key] = on == true
			fpSync()
		end, FP[key])
		FP[key] = t.Value == true
	end
end
fpSync()

-- Utilidades
local secU = tab:AddSection("Utilidades", "Mantenimiento")
secU:AddButton("Redibujar todo", function()
	if S.groupA or S.groupB or S.groupC then
		request(0.02)
	else
		API.Notify("Activa algun grupo primero", 2, nil, "info")
	end
end)
secU:AddButton("Apagar todo", function()
	tglA:SetValue(false)
	tglB:SetValue(false)
	tglC:SetValue(false)
end)
secU:AddButton("Copiar configuracion", copyConfig)

---------------------------------------------------------------------------
-- Personaje y limpieza
---------------------------------------------------------------------------
charConn = lp.CharacterAdded:Connect(function(char)
	Cloth.forget()
	Phys.lastV = nil
	Phys.ang, Phys.angV = 0, 0
	task.spawn(function()
		char:WaitForChild("HumanoidRootPart", 10)
		char:WaitForChild("Head", 10)
		task.wait(0.4)
		Hide.saved = {}
		Hide.watch(char)
		Hide.apply()
		if S.groupA or S.groupB or S.groupC then request(0.05) end
		Cloth.sync()
	end)
end)

API.OnUnload(function()
	token = token + 1
	Cloth.restore()
	Hide.restoreAll()
	PH.on, FP.body, FP.models, FP.head = false, false, false, false
	physSync()
	fpSync()
	if charConn then charConn:Disconnect() charConn = nil end
	destroyAll()
end)

-- Los valores guardados se restauran en diferido: hasta entonces el lock no refleja cambios
task.delay(1, function() ready = true end)

if S.groupA or S.groupB or S.groupC then request(0.2) end
Cloth.sync()
API.Notify("More accessories Visuals cargado", 2, nil, "check")
