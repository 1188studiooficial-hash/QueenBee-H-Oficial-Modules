-- @Name: Visuals
-- @Author: TuNombre
-- @Description: Efectos visuales holograficos en el cliente: alas, halos, Crystal Skin, muerte, Spirit, aura, huellas, coronas, cintas, espadas, escudos, armadura, cola, sombreros, Headless/Korblox y rendimiento
-- @Version: 1.3
-- @ModuleId: tunombre/visuals

local API = odh_shared_plugins
if not API then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer
if not lp then return end

local FOLDER_NAME = "QBH_Visuals_Wings"
local HALO_FOLDER = "QBH_Visuals_Halo"
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

---------------------------------------------------------------------------
-- Modelos de color (cambian TODOS los efectos de la seccion de alas)
---------------------------------------------------------------------------
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local PALETTES = {
	Sol = {
		line = C(255, 214, 90), lineEm = 1,
		fill = C(255, 160, 40), fillEm = 1, fillTr = 0.78,
		glow = C(255, 225, 130), glowTr = 0.80,
		spark = ColorSequence.new(C(255, 245, 190), C(255, 170, 50)),
		light = C(255, 200, 90),
	},
	Hielo = {
		line = C(175, 238, 255), lineEm = 1,
		fill = C(90, 190, 255), fillEm = 1, fillTr = 0.80,
		glow = C(210, 248, 255), glowTr = 0.82,
		spark = ColorSequence.new(C(255, 255, 255), C(120, 200, 255)),
		light = C(150, 220, 255),
	},
	-- Gotico: nucleo oscuro (sin emision, si no el negro aditivo seria invisible) y halo violeta
	Gotico = {
		line = C(36, 28, 52), lineEm = 0,
		fill = C(12, 10, 18), fillEm = 0, fillTr = 0.50,
		glow = C(150, 80, 230), glowTr = 0.72,
		spark = ColorSequence.new(C(190, 120, 255), C(50, 15, 90)),
		light = C(140, 70, 220),
	},
	Blood = {
		line = C(255, 50, 60), lineEm = 1,
		fill = C(170, 0, 25), fillEm = 0.7, fillTr = 0.72,
		glow = C(255, 60, 70), glowTr = 0.80,
		spark = ColorSequence.new(C(255, 90, 90), C(120, 0, 10)),
		light = C(255, 40, 50),
	},
	Purpura = {
		line = C(205, 135, 255), lineEm = 1,
		fill = C(130, 60, 230), fillEm = 1, fillTr = 0.80,
		glow = C(225, 175, 255), glowTr = 0.82,
		spark = ColorSequence.new(C(240, 200, 255), C(150, 70, 240)),
		light = C(180, 110, 255),
	},
}
local COLOR_ORDER = {"Sol", "Hielo", "Gotico", "Blood", "Purpura"}

---------------------------------------------------------------------------
-- Formas de las alas (coordenadas 2D: x hacia afuera, y hacia arriba, raiz en 0,0)
--   arm   = borde de ataque (lista de puntos, el primero es la raiz)
--   edge  = borde de salida (de la punta hacia el cuerpo); b = indice del punto
--           de arm de donde sale su hueso/pluma
--   notch = que tanto se hunde la muesca entre puntas (0 = liso)
--   focus = indice de arm hacia el que se hunden las muescas (por defecto la raiz)
--   lines = lineas extra {x1, y1, x2, y2, factorDeGrosor}
---------------------------------------------------------------------------
local function pt(x, y, b) return {x = x, y = y, b = b} end

-- Alas redondeadas tipo elipse con la raiz en un extremo (abeja, cute)
local function ellipsePanel(rx, ry, rotDeg, nTop, nBot, opts)
	local r = math.rad(rotDeg)
	local cr, sr = math.cos(r), math.sin(r)
	local function at(th)
		local ex, ey = rx + rx * math.cos(th), ry * math.sin(th)
		return {x = ex * cr - ey * sr, y = ex * sr + ey * cr}
	end
	local arm, edge = {}, {}
	for i = 0, nTop + 1 do arm[#arm + 1] = at(math.pi - i * math.pi / (nTop + 1)) end
	for k = 1, nBot do
		local p = at(-k * math.pi / (nBot + 1))
		p.b = 1
		edge[#edge + 1] = p
	end
	local panel = {arm = arm, edge = edge, armBones = true}
	if opts then for k, v in pairs(opts) do panel[k] = v end end
	if panel.axis ~= false then
		local tip = arm[#arm]
		panel.lines = {{0, 0, tip.x, tip.y, 0.8}}
	end
	return panel
end

local MODELS = {
	Angel = {
		flapSpeed = 2.0, flapAmp = 16, lift = 8, pSize = 1, drift = -0.9,
		panels = {{
			arm = {pt(0, 0), pt(1.5, 2.4), pt(3.8, 3.5), pt(6.2, 3.0)},
			edge = {pt(7.3, 1.3, 4), pt(6.8, -0.4, 4), pt(5.9, -1.7, 3), pt(4.7, -2.8, 3),
				pt(3.4, -3.5, 2), pt(2.1, -3.7, 2), pt(1.0, -3.0, 1)},
			notch = 0.14,
		}},
	},
	Abeja = {
		flapSpeed = 26, flapAmp = 9, lift = 14, pSize = 0.8, drift = -0.3,
		panels = {
			ellipsePanel(3.1, 1.25, 24, 4, 4),
			ellipsePanel(2.2, 0.95, -20, 3, 3),
		},
	},
	Demonio = {
		flapSpeed = 1.6, flapAmp = 20, lift = 10, pSize = 1, drift = 1.2,
		panels = {{
			arm = {pt(0, 0), pt(1.3, 3.0), pt(3.9, 4.4), pt(6.1, 3.7)},
			edge = {pt(8.2, 1.4, 4), pt(7.4, -1.3, 4), pt(5.8, -3.4, 4), pt(3.4, -4.0, 4), pt(1.2, -2.4, 1)},
			notch = 0.35, focus = 4,
			lines = {{6.1, 3.7, 6.6, 5.2, 1}, {3.9, 4.4, 3.9, 5.4, 1}},
		}},
	},
	-- Gato: dos lobulos con forma de oreja y tres bigotes
	Gato = {
		flapSpeed = 3.0, flapAmp = 10, lift = 12, pSize = 1, drift = -0.5,
		panels = {
			{
				arm = {pt(0, 0), pt(0.9, 2.3), pt(2.1, 4.9)},
				edge = {pt(3.7, 3.0, 1), pt(4.5, 1.0, 1), pt(3.2, -0.3, 1)},
				lines = {{3.5, 0.4, 7.0, 1.4, 0.55}, {3.6, -0.1, 7.2, 0.3, 0.55}, {3.3, -0.6, 6.8, -1.6, 0.55}},
			},
			{
				arm = {pt(0, 0), pt(1.5, -0.5), pt(2.9, -1.5)},
				edge = {pt(3.2, -3.0, 1), pt(1.9, -3.7, 1), pt(0.7, -2.6, 1)},
			},
		},
	},
	-- Cute: alas redondas y esponjosas (borde ondulado) con brillos mas grandes
	Cute = {
		flapSpeed = 4.0, flapAmp = 14, lift = 10, pSize = 1.6, drift = 0.4,
		panels = {
			ellipsePanel(2.6, 2.0, 48, 4, 4, {notch = 0.17, notchArm = true, axis = false}),
			ellipsePanel(1.8, 1.3, -32, 3, 3, {notch = 0.17, notchArm = true, axis = false}),
		},
	},
}
local MODEL_ORDER = {"Angel", "Abeja", "Demonio", "Gato", "Cute"}
local QUALITY_ORDER = {"Alta", "Media", "Baja"}
local QUALITIES = {Alta = true, Media = true, Baja = true}

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local S = {
	enabled = false, model = "Angel", color = "Sol",
	size = 1, spread = 35, flapSpeed = 1, flapAmp = 1,
	quality = isMobile and "Media" or "Alta",
	fill = true, glow = true, particles = true, flap = true, pulse = true, light = false,
	halo = false, hModel = "Angel", hColor = "Sol", hSize = 1, hHeight = 1.3, hTilt = 50, hSpin = 1, hAnim = true,
	headless = false, korblox = false,
	-- Crystal Skin (banderas propias: c*)
	crystal = false, cModel = "Angel", cColor = "Sol", cSize = 1, cDensity = 1,
	cGlow = true, cParticles = true, cPulse = true, cLight = false,
	-- Efectos de muerte / reset / reaparicion (d*)
	dOn = false, dDeath = true, dSpawn = true, dModel = "Angel", dColor = "Sol", dSize = 1, dIntensity = 1,
	dRune = true, dPillar = true, dParticles = true, dFlash = true, dFade = true,
	-- Spirit Companion (sp*)
	spirit = false, spModel = "Angel", spColor = "Sol", spMode = "Orbitar", spSize = 1, spDist = 3.5, spSpeed = 1,
	spGlow = true, spParticles = true, spPulse = true, spLight = false, spFlap = true,
}

local wingsFolder, animConn = nil, nil
local pulseBeams = {}
local rebuildToken = 0
local charConn
local status, haloStatus
local haloFolder, haloConn, haloPulse, haloToken = nil, nil, {}, 0
-- Estado de los efectos nuevos (en tablas para no gastar variables locales)
local Crystal = {pulse = {}, objs = {}, token = 0}
local Death = {fx = {}, token = 0}
local Spirit = {pulse = {}, token = 0}

local HAS_BRIGHTNESS = pcall(function()
	local b = Instance.new("Beam")
	local _ = b.Brightness
	b:Destroy()
end)

local function setStatus(text, kind)
	if status then pcall(function() status:SetValue(text, kind) end) end
end

local function setHaloStatus(text, kind)
	if haloStatus then pcall(function() haloStatus:SetValue(text, kind) end) end
end

-- Efectos realmente activos: banderas propias de cada efecto (src) recortadas por la calidad elegida.
-- density = multiplicador de cantidad (1 / 0.6 / 0.3) para cristales y rafagas de particulas.
local function effOf(src)
	local e = {
		fill = src.fill, glow = src.glow, particles = src.particles, light = src.light,
		pulse = src.pulse, flap = src.flap, interval = 1 / 45, pulseInterval = 0.1, nSeg = 28, density = 1,
	}
	if S.quality == "Media" then
		e.particles, e.light, e.pulse = false, false, false
		e.interval, e.nSeg, e.density = 1 / 30, 20, 0.6
	elseif S.quality == "Baja" then
		e.fill, e.glow, e.particles, e.light, e.pulse = false, false, false, false, false
		e.interval, e.nSeg, e.density = 1 / 24, 14, 0.3
	end
	return e
end

-- Alas y halos usan las banderas globales de "Efectos y rendimiento"
local function eff() return effOf(S) end

---------------------------------------------------------------------------
-- Motor holografico: puntos 2D -> lineas brillantes (Beams) + relleno + glow
---------------------------------------------------------------------------
local function dist(a, b)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy)
end

local function withNotches(chain, amt, fx, fy)
	if not amt or amt <= 0 then return chain end
	local out = {}
	for i, p in ipairs(chain) do
		out[#out + 1] = p
		local nx = chain[i + 1]
		if nx then
			local mx, my = (p.x + nx.x) / 2, (p.y + nx.y) / 2
			out[#out + 1] = {x = mx + (fx - mx) * amt, y = my + (fy - my) * amt, n = true}
		end
	end
	return out
end

local function addBeam(ctx, root, a0, a1, w0, w1, color, em, tr, pulses)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Color = ColorSequence.new(color)
	b.LightEmission = em
	b.LightInfluence = 0
	b.Transparency = tr
	b.Width0 = w0
	b.Width1 = w1
	b.FaceCamera = true
	b.Segments = 1
	b.Parent = root
	ctx.beams = ctx.beams + 1
	if pulses then ctx.pulse[#ctx.pulse + 1] = b end
	return b
end

local function addSparks(ctx, att)
	local em = Instance.new("ParticleEmitter")
	em.Texture = SPARK_TEXTURE
	em.Color = ctx.pal.spark
	em.LightEmission = 1
	em.LightInfluence = 0
	local size = 0.28 * ctx.model.pSize * math.sqrt(math.max(ctx.sc, 0.6))
	em.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0)})
	em.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
	em.Lifetime = NumberRange.new(0.9, 1.7)
	em.Rate = 3
	em.Speed = NumberRange.new(0.1, 0.7)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Acceleration = Vector3.new(0, ctx.model.drift or 0, 0)
	em.Drag = 1.5
	em.Rotation = NumberRange.new(0, 360)
	em.RotSpeed = NumberRange.new(-60, 60)
	em.Parent = att
	ctx.sparks = ctx.sparks + 1
end

local function drawPanel(ctx, root, panel)
	local sc, pal, e = ctx.sc, ctx.pal, ctx.e
	local atts = ctx.atts
	local focus = panel.arm[panel.focus or 1]
	local arm = panel.notchArm and withNotches(panel.arm, panel.notch, focus.x, focus.y) or panel.arm
	local edge = withNotches(panel.edge, panel.notch, focus.x, focus.y)

	local function A(p)
		local a = atts[p]
		if not a then
			a = Instance.new("Attachment")
			a.Position = Vector3.new(p.x * sc, p.y * sc, 0)
			a.Parent = root
			atts[p] = a
		end
		return a
	end

	-- Contorno completo: borde de ataque, borde de salida y cierre hacia la raiz
	local segs = {}
	for i = 1, #arm - 1 do segs[#segs + 1] = {arm[i], arm[i + 1]} end
	segs[#segs + 1] = {arm[#arm], edge[1]}
	for i = 1, #edge - 1 do segs[#segs + 1] = {edge[i], edge[i + 1]} end
	segs[#segs + 1] = {edge[#edge], arm[1]}

	-- 1) Relleno holografico: abanico de cintas desde la raiz (transparente cerca de la raiz)
	if e.fill then
		local ring = {}
		for i = 2, #arm do ring[#ring + 1] = arm[i] end
		for _, p in ipairs(edge) do ring[#ring + 1] = p end
		local rootA = A(arm[1])
		local fillTr = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, math.min(1, pal.fillTr + 0.12)),
			NumberSequenceKeypoint.new(1, pal.fillTr),
		})
		for i, p in ipairs(ring) do
			local d1 = ring[i - 1] and dist(ring[i - 1], p) or nil
			local d2 = ring[i + 1] and dist(p, ring[i + 1]) or nil
			local w = ((d1 or d2 or 0.5) + (d2 or d1 or 0.5)) / 2 * sc * 1.08
			addBeam(ctx, root, rootA, A(p), 0.05, w, pal.fill, pal.fillEm, fillTr, true)
		end
	end

	-- 2) Resplandor: cinta ancha y tenue detras de cada linea del contorno
	if e.glow then
		local gw = 0.5 * math.clamp(sc, 0.6, 2.2)
		local gtr = NumberSequence.new(pal.glowTr)
		for _, s in ipairs(segs) do
			addBeam(ctx, root, A(s[1]), A(s[2]), gw, gw, pal.glow, 1, gtr, true)
		end
	end

	-- 3) Lineas brillantes: contorno, huesos/plumas y lineas extra
	local lw = 0.07 * math.clamp(sc, 0.7, 2)
	local ltr = NumberSequence.new(0.05)
	for _, s in ipairs(segs) do
		addBeam(ctx, root, A(s[1]), A(s[2]), lw, lw, pal.line, pal.lineEm, ltr, false)
	end
	for _, p in ipairs(edge) do
		if p.b and not p.n then
			local base = panel.arm[p.b]
			if base then
				addBeam(ctx, root, A(base), A(p), lw * 0.8, lw * 0.8, pal.line, pal.lineEm, ltr, false)
			end
		end
	end
	if panel.armBones then
		for i = 3, #arm - 1 do
			if not arm[i].n then
				addBeam(ctx, root, A(arm[1]), A(arm[i]), lw * 0.7, lw * 0.7, pal.line, pal.lineEm, ltr, false)
			end
		end
	end
	for _, l in ipairs(panel.lines or {}) do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(l[1] * sc, l[2] * sc, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(l[3] * sc, l[4] * sc, 0)
		a1.Parent = root
		local w = lw * (l[5] or 1)
		addBeam(ctx, root, a0, a1, w, w, pal.line, pal.lineEm, ltr, false)
	end

	-- 4) Particulas simples en las puntas (maximo 2 emisores por panel)
	if e.particles then
		local tips = {}
		for _, p in ipairs(edge) do if not p.n then tips[#tips + 1] = p end end
		if #tips > 0 then
			addSparks(ctx, A(tips[1]))
			if #tips > 2 then addSparks(ctx, A(tips[math.ceil(#tips / 2)])) end
		end
	end
end

---------------------------------------------------------------------------
-- Halos: figuras de solo lineas (puntos 2D en el plano del halo)
---------------------------------------------------------------------------
local function newL() return {seen = {}} end

-- Agrega un segmento {x1, y1, x2, y2, factorDeGrosor}; ignora los repetidos (panal)
local function seg(L, x1, y1, x2, y2, w)
	local k1, k2 = string.format("%.2f,%.2f", x1, y1), string.format("%.2f,%.2f", x2, y2)
	if k1 > k2 then k1, k2 = k2, k1 end
	local k = k1 .. "|" .. k2
	if L.seen[k] then return end
	L.seen[k] = true
	L[#L + 1] = {x1, y1, x2, y2, w}
end

local function poly(L, pts, closed, w)
	for i = 1, #pts - 1 do seg(L, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], w) end
	if closed then seg(L, pts[#pts][1], pts[#pts][2], pts[1][1], pts[1][2], w) end
end

local function ellipse(L, cx, cy, rx, ry, n, w)
	local pts = {}
	for i = 0, n - 1 do
		local a = i * 2 * math.pi / n
		pts[#pts + 1] = {cx + rx * math.cos(a), cy + ry * math.sin(a)}
	end
	poly(L, pts, true, w)
end

local function arc(L, cx, cy, r, d0, d1, n, w)
	local pts = {}
	for i = 0, n do
		local a = math.rad(d0 + (d1 - d0) * i / n)
		pts[#pts + 1] = {cx + r * math.cos(a), cy + r * math.sin(a)}
	end
	poly(L, pts, false, w)
end

local function heart(L, cx, cy, k, n, w)
	local pts = {}
	for i = 0, n - 1 do
		local t = i * 2 * math.pi / n
		local x = 16 * math.sin(t) ^ 3
		local y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
		pts[#pts + 1] = {cx + x * k, cy + y * k}
	end
	poly(L, pts, true, w)
end

-- spin = giro en rad/s (0 = no gira). build(L, n) dibuja la figura y devuelve puntos para chispas.
local HALO_MODELS = {
	-- Doble aro con rayos divinos (los 4 largos sueltan chispas)
	Angel = {
		spin = 0.5, pSize = 1, drift = -0.6,
		build = function(L, n)
			ellipse(L, 0, 0, 1.3, 1.3, n)
			ellipse(L, 0, 0, 1.12, 1.12, n, 0.7)
			local sp = {}
			for i = 0, 15 do
				local a = i * math.pi / 8
				local c, s = math.cos(a), math.sin(a)
				local long = i % 4 == 0
				local r1 = long and 1.7 or 1.54
				seg(L, 1.38 * c, 1.38 * s, r1 * c, r1 * s, long and 1 or 0.7)
				if long then sp[#sp + 1] = {r1 * c, r1 * s} end
			end
			return sp
		end,
	},
	-- Doble aro con un panal de 7 celdas hexagonales
	Abeja = {
		spin = 0.6, pSize = 0.8, drift = -0.3,
		build = function(L, n)
			ellipse(L, 0, 0, 1.35, 1.35, n)
			ellipse(L, 0, 0, 1.2, 1.2, n, 0.7)
			local h = 0.34
			ellipse(L, 0, 0, h, h, 6)
			for k = 0, 5 do
				local a = math.rad(30 + 60 * k)
				ellipse(L, math.sqrt(3) * h * math.cos(a), math.sqrt(3) * h * math.sin(a), h, h, 6)
			end
			local sp = {}
			for k = 0, 3 do
				local a = math.rad(45 + 90 * k)
				sp[#sp + 1] = {1.35 * math.cos(a), 1.35 * math.sin(a)}
			end
			return sp
		end,
	},
	-- Circulo ritual doble con pentagrama y cinco cuernos
	Demonio = {
		spin = 1.0, pSize = 1, drift = 1.2,
		build = function(L, n)
			ellipse(L, 0, 0, 1.3, 1.3, n)
			ellipse(L, 0, 0, 1.46, 1.46, n, 0.7)
			local v = {}
			for k = 0, 4 do
				local a = math.rad(90 + 72 * k)
				v[k + 1] = {1.3 * math.cos(a), 1.3 * math.sin(a)}
			end
			for k = 0, 4 do
				local p, q = v[k + 1], v[(k + 2) % 5 + 1]
				seg(L, p[1], p[2], q[1], q[2])
			end
			local sp = {}
			local d = math.rad(9)
			for k = 0, 4 do
				local a = math.rad(90 + 72 * k)
				local tx, ty = 1.84 * math.cos(a), 1.84 * math.sin(a)
				seg(L, 1.46 * math.cos(a - d), 1.46 * math.sin(a - d), tx, ty)
				seg(L, tx, ty, 1.46 * math.cos(a + d), 1.46 * math.sin(a + d))
				sp[#sp + 1] = {tx, ty}
			end
			return sp
		end,
	},
	-- Cara de gato (orejas, ojos, nariz, boca y bigotes) dentro del aro; no gira para que se lea bien
	Gato = {
		spin = 0, pSize = 1, drift = -0.4,
		build = function(L, n)
			ellipse(L, 0, 0, 1.4, 1.4, n)
			ellipse(L, 0, 0, 1.26, 1.26, n, 0.7)
			arc(L, 0, -0.05, 0.7, 150, 390, 14)
			arc(L, 0, -0.05, 0.7, 70, 110, 3)
			for _, m in ipairs({-1, 1}) do
				seg(L, m * 0.606, 0.30, m * 0.62, 0.95)
				seg(L, m * 0.62, 0.95, m * 0.239, 0.608)
				ellipse(L, m * 0.27, 0.12, 0.09, 0.09, 8)
				seg(L, m * 0.40, -0.08, m * 1.05, 0.02, 0.6)
				seg(L, m * 0.42, -0.16, m * 1.08, -0.16, 0.6)
				seg(L, m * 0.40, -0.24, m * 1.02, -0.34, 0.6)
				seg(L, 0, -0.27, m * 0.14, -0.33)
				seg(L, m * 0.14, -0.33, m * 0.26, -0.27)
			end
			poly(L, {{-0.07, -0.1}, {0.07, -0.1}, {0, -0.19}}, true)
			seg(L, 0, -0.19, 0, -0.27)
			return {{-0.62, 0.95}, {0.62, 0.95}}
		end,
	},
	-- Aro con un mono encima y tres corazones adentro
	Cute = {
		spin = 0, pSize = 1.6, drift = 0.4,
		build = function(L, n)
			ellipse(L, 0, 0, 1.3, 1.3, n)
			local bx, by = 0, 1.62
			ellipse(L, bx - 0.4, by, 0.4, 0.26, 12)
			ellipse(L, bx + 0.4, by, 0.4, 0.26, 12)
			ellipse(L, bx, by, 0.1, 0.1, 8)
			poly(L, {{bx - 0.03, by - 0.1}, {bx - 0.30, by - 0.40}, {bx - 0.12, by - 0.30}}, true)
			poly(L, {{bx + 0.03, by - 0.1}, {bx + 0.30, by - 0.40}, {bx + 0.12, by - 0.30}}, true)
			heart(L, 0, -0.12, 0.028, 14)
			heart(L, -0.85, 0.2, 0.012, 10, 0.8)
			heart(L, 0.85, 0.2, 0.012, 10, 0.8)
			return {{bx - 0.8, by}, {bx + 0.8, by}}
		end,
	},
}

-- Dibuja una lista de segmentos: resplandor detras y lineas brillantes encima (sin relleno)
local function drawLines(ctx, root, L, sparkPts)
	local sc, pal, e = ctx.sc, ctx.pal, ctx.e
	local cache = {}
	local d3 = L.d3
	local function A(x, y, z)
		z = z or 0
		local k = string.format("%.3f,%.3f,%.3f", x, y, z)
		local a = cache[k]
		if not a then
			a = Instance.new("Attachment")
			a.Position = Vector3.new(x * sc, y * sc, z * sc)
			a.Parent = root
			cache[k] = a
		end
		return a
	end
	-- extremos y grosor de un segmento (2D: x1,y1,x2,y2,w  /  3D: x1,y1,z1,x2,y2,z2,w)
	local function ends(s)
		if d3 then return A(s[1], s[2], s[3]), A(s[4], s[5], s[6]), s[7] end
		return A(s[1], s[2]), A(s[3], s[4]), s[5]
	end
	if e.glow then
		local gw = ctx.gw or 0.4 * math.clamp(sc, 0.6, 2.2)
		local gtr = NumberSequence.new(pal.glowTr)
		for _, s in ipairs(L) do
			local a0, a1 = ends(s)
			addBeam(ctx, root, a0, a1, gw, gw, pal.glow, 1, gtr, true)
		end
	end
	local lw = ctx.lw or 0.07 * math.clamp(sc, 0.7, 2)
	local ltr = NumberSequence.new(0.05)
	for _, s in ipairs(L) do
		local a0, a1, wf = ends(s)
		local w = lw * (wf or 1)
		addBeam(ctx, root, a0, a1, w, w, pal.line, pal.lineEm, ltr, false)
	end
	if e.particles then
		for _, p in ipairs(sparkPts or {}) do addSparks(ctx, A(p[1], p[2], p[3])) end
	end
	return cache
end

---------------------------------------------------------------------------
-- Alas: construccion, animacion y limpieza
---------------------------------------------------------------------------
local function wingCF(side, flap, cfg)
	local yaw = side == 1 and -cfg.spread or (math.pi + cfg.spread)
	return CFrame.new(side * 0.35, cfg.rootY, 0.55)
		* CFrame.Angles(0, 0, side * (cfg.lift + flap))
		* CFrame.Angles(0, yaw, 0)
end

-- Pieza invisible soldada a otra parte; de ella cuelgan los attachments, beams y particulas
local function makeRoot(folder, attachTo, c0)
	local root = Instance.new("Part")
	root.Name = "VRoot"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.CanCollide, root.CanTouch, root.CanQuery, root.Massless = false, false, false, true
	root.CastShadow = false
	root.CFrame = attachTo.CFrame
	root.Parent = folder
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = attachTo, root
	weld.C0 = c0
	weld.Parent = root
	return root, weld
end

local function destroyWings()
	if animConn then animConn:Disconnect() animConn = nil end
	if wingsFolder then wingsFolder:Destroy() wingsFolder = nil end
	local char = lp.Character
	local old = char and char:FindFirstChild(FOLDER_NAME)
	if old then old:Destroy() end
	pulseBeams = {}
end

local function startAnim(cfg, model, e, welds, humanoid, folder)
	local doFlap = e.flap
	local doPulse = e.pulse and HAS_BRIGHTNESS and #pulseBeams > 0
	if not (doFlap or doPulse) then return end
	local accF, accP, phase = 0, 0, 0
	local baseSpeed = model.flapSpeed or 2
	local baseAmp = math.rad(model.flapAmp or 14)
	animConn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then return end
		local now = os.clock()
		if doFlap then
			accF = accF + dt
			if accF >= e.interval then
				local fast = humanoid and humanoid.Parent and humanoid.FloorMaterial == Enum.Material.Air
				local sp = baseSpeed * S.flapSpeed * (fast and 1.8 or 1)
				local amp = baseAmp * S.flapAmp * (fast and 1.35 or 1)
				phase = phase + accF * sp
				accF = 0
				local a = math.sin(phase) * amp
				welds[1].C0 = wingCF(1, a, cfg)
				welds[-1].C0 = wingCF(-1, a, cfg)
			end
		end
		if doPulse then
			accP = accP + dt
			if accP >= e.pulseInterval then
				accP = 0
				for i, b in ipairs(pulseBeams) do
					b.Brightness = 1 + 0.5 * math.sin(now * 2.4 + i * 0.6)
				end
			end
		end
	end)
end

local function buildWings()
	destroyWings()
	if not S.enabled then
		setStatus("Apagado", "info")
		return
	end
	local char = lp.Character
	if not (char and char.Parent) then
		setStatus("Esperando personaje", "warn")
		return
	end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then
		setStatus("No se encontro el torso", "error")
		return
	end

	local model = MODELS[S.model] or MODELS.Angel
	local pal = PALETTES[S.color] or PALETTES.Sol
	local e = eff()
	local cfg = {spread = math.rad(S.spread), lift = math.rad(model.lift or 8), rootY = 0.45}
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	local ctx = {sc = S.size, pal = pal, e = e, model = model, pulse = {}, beams = 0, sparks = 0}
	local welds, roots = {}, {}

	for _, side in ipairs({1, -1}) do
		local root, weld = makeRoot(folder, torso, wingCF(side, 0, cfg))
		welds[side] = weld
		roots[side] = root
		ctx.atts = {}
		for _, panel in ipairs(model.panels) do drawPanel(ctx, root, panel) end
	end

	if e.light then
		local light = Instance.new("PointLight")
		light.Color = pal.light
		light.Range = math.clamp(8 * S.size, 6, 18)
		light.Brightness = 0.8
		light.Shadows = false
		light.Parent = roots[1]
	end

	folder.Parent = char
	wingsFolder = folder
	pulseBeams = ctx.pulse
	startAnim(cfg, model, e, welds, char:FindFirstChildOfClass("Humanoid"), folder)
	setStatus(string.format("Activo: %d lineas/cintas, %d particulas (%s)", ctx.beams, ctx.sparks, S.quality), "ok")
end

-- Reconstruye con un pequeno retraso para no repetir trabajo mientras se arrastra un slider
local function requestRebuild(delay)
	rebuildToken = rebuildToken + 1
	local mine = rebuildToken
	task.delay(delay or 0.15, function()
		if mine ~= rebuildToken then return end
		local ok, err = pcall(buildWings)
		if not ok then
			warn("[Visuals] " .. tostring(err))
			setStatus("Error al dibujar las alas", "error")
		end
	end)
end

---------------------------------------------------------------------------
-- Halos: construccion, animacion y limpieza
---------------------------------------------------------------------------
-- Inclinacion: 0 grados = plano (horizontal), 90 = vertical detras de la cabeza.
-- Con inclinacion intermedia el borde trasero queda mas alto (como un halo recostado).
local function haloCF(cfg, t, spin)
	local bob = cfg.float and math.sin(t * 1.6) * 0.08 or 0
	return CFrame.new(0, cfg.height + bob, cfg.back)
		* CFrame.Angles(math.pi / 2 - cfg.tilt, 0, 0)
		* CFrame.Angles(0, 0, spin)
end

local function destroyHalo()
	if haloConn then haloConn:Disconnect() haloConn = nil end
	if haloFolder then haloFolder:Destroy() haloFolder = nil end
	local char = lp.Character
	local old = char and char:FindFirstChild(HALO_FOLDER)
	if old then old:Destroy() end
	haloPulse = {}
end

local function buildHalo()
	destroyHalo()
	if not S.halo then
		setHaloStatus("Apagado", "info")
		return
	end
	local char = lp.Character
	local head = char and char.Parent and char:FindFirstChild("Head")
	if not head then
		setHaloStatus("Esperando personaje", "warn")
		return
	end

	local model = HALO_MODELS[S.hModel] or HALO_MODELS.Angel
	local pal = PALETTES[S.hColor] or PALETTES.Sol
	local e = eff()
	local cfg = {tilt = math.rad(S.hTilt), height = S.hHeight, float = S.hAnim}
	cfg.back = 0.35 * math.sin(cfg.tilt)
	local folder = Instance.new("Folder")
	folder.Name = HALO_FOLDER
	local ctx = {sc = S.hSize, pal = pal, e = e, model = model, pulse = {}, beams = 0, sparks = 0}

	local root, weld = makeRoot(folder, head, haloCF(cfg, 0, 0))
	local L = newL()
	local sparkPts = model.build(L, e.nSeg)
	drawLines(ctx, root, L, sparkPts)

	if e.light then
		local light = Instance.new("PointLight")
		light.Color = pal.light
		light.Range = math.clamp(6 * S.hSize, 5, 14)
		light.Brightness = 0.9
		light.Shadows = false
		light.Parent = root
	end

	folder.Parent = char
	haloFolder = folder
	haloPulse = ctx.pulse

	local doAnim = S.hAnim
	local doPulse = e.pulse and HAS_BRIGHTNESS and #haloPulse > 0
	if doAnim or doPulse then
		local accA, accP, spin = 0, 0, 0
		haloConn = RunService.Heartbeat:Connect(function(dt)
			if not folder.Parent then return end
			local now = os.clock()
			if doAnim then
				accA = accA + dt
				if accA >= e.interval then
					spin = spin + accA * (model.spin or 0) * S.hSpin
					accA = 0
					weld.C0 = haloCF(cfg, now, spin)
				end
			end
			if doPulse then
				accP = accP + dt
				if accP >= e.pulseInterval then
					accP = 0
					for i, b in ipairs(haloPulse) do
						b.Brightness = 1 + 0.5 * math.sin(now * 2.4 + i * 0.6)
					end
				end
			end
		end)
	end
	setHaloStatus(string.format("Activo: %d lineas, %d particulas (%s)", ctx.beams, ctx.sparks, S.quality), "ok")
end

local function requestHalo(delay)
	haloToken = haloToken + 1
	local mine = haloToken
	task.delay(delay or 0.15, function()
		if mine ~= haloToken then return end
		local ok, err = pcall(buildHalo)
		if not ok then
			warn("[Visuals] " .. tostring(err))
			setHaloStatus("Error al dibujar el halo", "error")
		end
	end)
end

---------------------------------------------------------------------------
-- Avatar: Headless y Korblox (cosmeticos locales y reversibles)
---------------------------------------------------------------------------
local avatar, avatarTok = {}, {}

local function newData()
	return {locks = {}, decals = {}, meshes = {}, wraps = {}, removed = {}, extras = {}}
end

local function lockT(part)
	local rec = {part = part, tr = part.Transparency, ltm = part.LocalTransparencyModifier}
	rec.conn = part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
		if part.Parent and part.LocalTransparencyModifier ~= 1 then part.LocalTransparencyModifier = 1 end
	end)
	part.Transparency = 1
	part.LocalTransparencyModifier = 1
	return rec
end

local function unlockT(rec)
	if rec.conn then rec.conn:Disconnect() end
	if rec.part and rec.part.Parent then
		rec.part.Transparency = rec.tr
		rec.part.LocalTransparencyModifier = rec.ltm
	end
end

-- Quita SurfaceAppearance/WrapTarget y apaga WrapLayer, guardando como volver
local function strip(data, holder)
	for _, c in ipairs(holder:GetChildren()) do
		if c:IsA("SurfaceAppearance") or c:IsA("WrapTarget") then
			data.removed[#data.removed + 1] = {obj = c, parent = holder}
			c.Parent = nil
		elseif c:IsA("WrapLayer") then
			data.wraps[#data.wraps + 1] = {obj = c, value = c.Enabled}
			c.Enabled = false
		end
	end
end

local function restoreAvatar(data)
	if not data then return end
	for _, o in ipairs(data.extras) do if o.Parent then o:Destroy() end end
	for _, r in ipairs(data.locks) do unlockT(r) end
	for _, d in ipairs(data.decals) do if d.obj.Parent then d.obj.Transparency = d.value end end
	for _, m in ipairs(data.meshes) do if m.obj.Parent then m.obj.Scale = m.value end end
	for _, w in ipairs(data.wraps) do if w.obj.Parent then w.obj.Enabled = w.value end end
	for _, r in ipairs(data.removed) do pcall(function() r.obj.Parent = r.parent end) end
end

local function applyHeadless(char)
	local head = char:WaitForChild("Head", 8)
	if not head then return nil end
	local data = newData()
	data.locks[1] = lockT(head)
	for _, o in ipairs(head:GetChildren()) do
		if o:IsA("Decal") then
			data.decals[#data.decals + 1] = {obj = o, value = o.Transparency}
			o.Transparency = 1
		elseif o:IsA("SpecialMesh") then
			data.meshes[#data.meshes + 1] = {obj = o, value = o.Scale}
			o.Scale = Vector3.zero
		end
	end
	strip(data, head)
	return data
end

local function applyKorblox(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local data = newData()
	if hum.RigType == Enum.HumanoidRigType.R15 then
		local upper = char:WaitForChild("RightUpperLeg", 8)
		local lower = char:WaitForChild("RightLowerLeg", 8)
		local foot = char:WaitForChild("RightFoot", 8)
		if not (upper and lower and foot) then return nil end
		for _, p in ipairs({upper, lower, foot}) do
			data.locks[#data.locks + 1] = lockT(p)
			strip(data, p)
		end
		local old = upper:FindFirstChild("KorbloxVisualPart")
		if old then old:Destroy() end
		local part = Instance.new("Part")
		part.Name = "KorbloxVisualPart"
		part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = upper.CFrame
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = "rbxassetid://902942096"
		mesh.TextureId = "rbxassetid://902843398"
		mesh.Parent = part
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = upper, part
		weld.Parent = part
		part.Parent = upper
		data.extras[1] = part
	else
		local leg = char:WaitForChild("Right Leg", 8)
		if not leg then return nil end
		for _, c in ipairs(char:GetChildren()) do
			if c:IsA("CharacterMesh") and c.BodyPart == Enum.BodyPart.RightLeg then
				data.removed[#data.removed + 1] = {obj = c, parent = char}
				c.Parent = nil
			end
		end
		for _, c in ipairs(leg:GetChildren()) do
			if c:IsA("SpecialMesh") or c:IsA("CharacterMesh") then
				data.removed[#data.removed + 1] = {obj = c, parent = leg}
				c.Parent = nil
			end
		end
		strip(data, leg)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = "rbxassetid://101851696"
		mesh.TextureId = "rbxassetid://101851254"
		mesh.Parent = leg
		data.extras[1] = mesh
	end
	return data
end

-- Aplica o quita un efecto de avatar; el contador evita que dos llamadas seguidas se pisen
local function refreshAvatar(key, apply)
	if avatar[key] then
		restoreAvatar(avatar[key])
		avatar[key] = nil
	end
	avatarTok[key] = (avatarTok[key] or 0) + 1
	local tok, char = avatarTok[key], lp.Character
	if not (S[key] and char) then return end
	task.spawn(function()
		local data = apply(char)
		if avatarTok[key] == tok and S[key] and lp.Character == char then
			avatar[key] = data
		else
			restoreAvatar(data)
		end
	end)
end

---------------------------------------------------------------------------
-- Utilidades compartidas de los efectos nuevos
---------------------------------------------------------------------------
local function statusOf(t, text, kind)
	if t.status then pcall(function() t.status:SetValue(text, kind) end) end
end

-- CFrame ubicado en pos cuyo eje +Y apunta hacia dir
local function lookCF(pos, dir)
	local up = math.abs(dir.Unit.Y) > 0.98 and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
	return CFrame.lookAt(pos, pos + dir, up) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Pieza invisible, anclada y sin colision (para efectos sueltos en el mundo)
local function fxPart(parent, size, cf)
	local p = Instance.new("Part")
	p.Size = size or Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	if cf then p.CFrame = cf end
	p.Parent = parent
	return p
end

-- Punto del suelo bajo pos (ignora al personaje); si no hay suelo cerca, 3 studs mas abajo
local function groundAt(pos, char)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char}
	local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
	if hit then return hit.Position + Vector3.new(0, 0.08, 0) end
	return pos - Vector3.new(0, 3, 0)
end

---------------------------------------------------------------------------
-- Crystal Skin: cristales de lineas luminosas pegados al cuerpo
-- Cada cristal es una bipiramide (anillo de lados + punta) dibujada con Beams.
-- Colocacion: {parte, fx, fy, fz, dx, dy, dz, escala}; fx/fy/fz son fracciones del
-- tamano de la parte (+X derecha, +Y arriba, +Z espalda) y d* la direccion del cristal.
---------------------------------------------------------------------------
Crystal.name = "QBH_Visuals_Crystal"

Crystal.rig = {
	R15 = {head = "Head", torso = "UpperTorso", low = "LowerTorso", armL = "LeftUpperArm", armR = "RightUpperArm",
		foreL = "LeftLowerArm", foreR = "RightLowerArm", handL = "LeftHand", handR = "RightHand",
		legL = "LeftUpperLeg", legR = "RightUpperLeg", shinL = "LeftLowerLeg", shinR = "RightLowerLeg",
		footL = "LeftFoot", footR = "RightFoot"},
	R6 = {head = "Head", torso = "Torso", low = "Torso", armL = "Left Arm", armR = "Right Arm",
		foreL = "Left Arm", foreR = "Right Arm", handL = "Left Arm", handR = "Right Arm",
		legL = "Left Leg", legR = "Right Leg", shinL = "Left Leg", shinR = "Right Leg",
		footL = "Left Leg", footR = "Right Leg"},
}

-- sides = lados del anillo, len/wid = largo y radio, ring = altura del anillo (fraccion del largo)
Crystal.style = {
	Angel = {sides = 4, len = 0.95, wid = 0.10, ring = 0.25, spark = 1.0, drift = 0.8},
	Abeja = {sides = 6, len = 0.50, wid = 0.17, ring = 0.40, spark = 0.8, drift = 0.2},
	Demonio = {sides = 3, len = 1.10, wid = 0.11, ring = 0.20, spark = 1.0, drift = 1.0, jitter = 0.35},
	Gato = {sides = 4, len = 0.55, wid = 0.08, ring = 0.30, spark = 0.8, drift = 0.1},
	Cute = {sides = 4, len = 0.45, wid = 0.15, ring = 0.55, spark = 1.6, drift = 0.5},
}

-- El orden importa: con menos densidad solo se usan los primeros (siempre por pares)
Crystal.place = {
	-- Angel: esquirlas esbeltas que irradian de la espalda y los hombros
	Angel = {
		{"torso", -0.28, 0.45, 0.52, -0.4, 1, 0.5, 1.2}, {"torso", 0.28, 0.45, 0.52, 0.4, 1, 0.5, 1.2},
		{"armL", -0.5, 0.5, 0, -0.7, 1, 0, 1.0}, {"armR", 0.5, 0.5, 0, 0.7, 1, 0, 1.0},
		{"head", -0.45, 0.4, 0.3, -0.5, 1, 0.5, 0.7}, {"head", 0.45, 0.4, 0.3, 0.5, 1, 0.5, 0.7},
		{"torso", 0, 0.1, 0.52, 0, 1, 0.8, 1.4}, {"low", 0, -0.2, 0.52, 0, 0.3, 1, 0.8},
		{"foreL", -0.5, 0, 0, -1, 0.1, 0, 0.7}, {"foreR", 0.5, 0, 0, 1, 0.1, 0, 0.7},
		{"shinL", -0.5, 0.2, 0, -1, 0, 0, 0.6}, {"shinR", 0.5, 0.2, 0, 1, 0, 0, 0.6},
	},
	-- Abeja: bloques hexagonales de ambar, bajos y gruesos
	Abeja = {
		{"torso", -0.3, 0.3, 0.55, -0.3, 0.4, 1, 1.0}, {"torso", 0.3, 0.3, 0.55, 0.3, 0.4, 1, 1.0},
		{"armL", -0.55, 0.3, 0, -1, 0.5, 0, 0.9}, {"armR", 0.55, 0.3, 0, 1, 0.5, 0, 0.9},
		{"head", -0.5, 0.3, 0, -1, 0.7, 0, 0.7}, {"head", 0.5, 0.3, 0, 1, 0.7, 0, 0.7},
		{"torso", 0, -0.2, 0.55, 0, 0.2, 1, 1.2}, {"low", 0, 0, 0.55, 0, -0.3, 1, 1.0},
		{"handL", -0.55, 0, 0, -1, 0, 0, 0.6}, {"handR", 0.55, 0, 0, 1, 0, 0, 0.6},
		{"legL", -0.55, 0.1, 0, -1, 0, 0, 0.8}, {"legR", 0.55, 0.1, 0, 1, 0, 0, 0.8},
	},
	-- Demonio: puas irregulares en cuernos, hombros, espalda, antebrazos y rodillas
	Demonio = {
		{"head", -0.35, 0.5, -0.1, -0.5, 1, -0.2, 1.1}, {"head", 0.35, 0.5, -0.1, 0.5, 1, -0.2, 1.1},
		{"armL", -0.55, 0.5, 0, -0.8, 1, 0, 1.5}, {"armR", 0.55, 0.5, 0, 0.8, 1, 0, 1.5},
		{"torso", 0, 0.4, 0.55, 0, 0.8, 1, 1.4}, {"torso", 0, -0.1, 0.55, 0, 0.5, 1, 1.2},
		{"foreL", -0.55, 0, 0, -1, -0.2, 0, 1.0}, {"foreR", 0.55, 0, 0, 1, -0.2, 0, 1.0},
		{"legL", -0.3, -0.3, -0.55, -0.2, 0.2, -1, 1.0}, {"legR", 0.3, -0.3, -0.55, 0.2, 0.2, -1, 1.0},
		{"shinL", -0.55, 0.1, 0.1, -1, 0.1, 0.3, 0.9}, {"shinR", 0.55, 0.1, 0.1, 1, 0.1, 0.3, 0.9},
		{"low", 0, -0.3, 0.55, 0, -0.2, 1, 1.0},
	},
	-- Gato: orejas en la cabeza, garras en manos y pies, hilera pequena en la espalda
	Gato = {
		{"head", -0.3, 0.5, 0, -0.35, 1, 0, 0.95}, {"head", 0.3, 0.5, 0, 0.35, 1, 0, 0.95},
		{"handL", -0.28, -0.5, -0.2, -0.2, -1, -0.5, 0.7}, {"handR", 0.28, -0.5, -0.2, 0.2, -1, -0.5, 0.7},
		{"handL", 0, -0.5, -0.25, 0, -1, -0.6, 0.8}, {"handR", 0, -0.5, -0.25, 0, -1, -0.6, 0.8},
		{"handL", 0.28, -0.5, -0.2, 0.2, -1, -0.5, 0.7}, {"handR", -0.28, -0.5, -0.2, -0.2, -1, -0.5, 0.7},
		{"torso", 0, 0.4, 0.55, 0, 0.6, 1, 0.7}, {"torso", 0, 0, 0.55, 0, 0.4, 1, 0.7},
		{"footL", -0.3, -0.5, -0.4, -0.2, -1, -0.6, 0.6}, {"footR", 0.3, -0.5, -0.4, 0.2, -1, -0.6, 0.6},
		{"low", 0, 0, 0.55, 0, 0.2, 1, 0.7},
	},
	-- Cute: gemas cortas y gorditas en mejillas, hombros, pecho y manos
	Cute = {
		{"head", -0.55, 0.1, -0.2, -1, 0.3, -0.4, 1.0}, {"head", 0.55, 0.1, -0.2, 1, 0.3, -0.4, 1.0},
		{"armL", -0.55, 0.45, 0, -0.6, 1, 0, 1.0}, {"armR", 0.55, 0.45, 0, 0.6, 1, 0, 1.0},
		{"torso", 0, 0.1, -0.55, 0, 0.2, -1, 1.2}, {"head", 0, 0.55, 0.35, 0, 1, 0.4, 0.8},
		{"torso", -0.3, 0.45, 0.55, -0.3, 0.5, 1, 0.9}, {"torso", 0.3, 0.45, 0.55, 0.3, 0.5, 1, 0.9},
		{"handL", -0.55, 0, 0, -1, 0, 0, 0.8}, {"handR", 0.55, 0, 0, 1, 0, 0, 0.8},
		{"footL", -0.3, 0.2, -0.55, -0.2, 0.2, -1, 0.7}, {"footR", 0.3, 0.2, -0.55, 0.2, 0.2, -1, 0.7},
	},
}

function Crystal.destroy()
	if Crystal.conn then Crystal.conn:Disconnect() Crystal.conn = nil end
	if Crystal.folder then Crystal.folder:Destroy() Crystal.folder = nil end
	for _, o in ipairs(Crystal.objs) do if o.Parent then o:Destroy() end end
	Crystal.objs = {}
	Crystal.pulse = {}
	local char = lp.Character
	local old = char and char:FindFirstChild(Crystal.name)
	if old then old:Destroy() end
end

-- Dibuja un cristal sobre "part". Los attachments viven en la parte (posicion local), los Beams en la carpeta.
function Crystal.add(ctx, folder, part, p, st, idx)
	local sc, pal, e = ctx.sc, ctx.pal, ctx.e
	local sz = part.Size
	local pos = Vector3.new(p[2] * sz.X, p[3] * sz.Y, p[4] * sz.Z)
	local dir = Vector3.new(p[5], p[6], p[7])
	if st.jitter then
		local r1 = (idx * 0.6180339) % 1
		local r2 = (idx * 0.7548776) % 1
		dir = dir + Vector3.new((r1 - 0.5) * st.jitter * 2, (r2 - 0.5) * st.jitter, (r1 * r2 - 0.25) * st.jitter * 2)
	end
	if dir.Magnitude < 0.05 then dir = Vector3.new(0, 1, 0) end
	local cf = lookCF(pos, dir)
	local len, wid = st.len * p[8] * sc, st.wid * p[8] * sc
	local sides = st.sides
	if e.density < 0.5 then sides = math.min(sides, 3) elseif e.density < 1 then sides = math.min(sides, 4) end

	local function A(v)
		local a = Instance.new("Attachment")
		a.Position = cf * v
		a.Parent = part
		Crystal.objs[#Crystal.objs + 1] = a
		return a
	end
	local top = A(Vector3.new(0, len, 0))
	local base = A(Vector3.new(0, 0, 0))
	local ring = {}
	for k = 0, sides - 1 do
		local a = k * 2 * math.pi / sides + idx
		ring[#ring + 1] = A(Vector3.new(wid * math.cos(a), st.ring * len, wid * math.sin(a)))
	end

	local lw = 0.045 * math.clamp(sc, 0.7, 1.6)
	local ltr = NumberSequence.new(0.05)
	for k = 1, sides do
		local r1, r2 = ring[k], ring[k % sides + 1]
		addBeam(ctx, folder, r1, r2, lw, lw, pal.line, pal.lineEm, ltr, false)
		addBeam(ctx, folder, r1, top, lw, lw * 0.6, pal.line, pal.lineEm, ltr, false)
	end
	if e.glow then
		-- nucleo translucido + resplandor ancho a lo largo del eje
		addBeam(ctx, folder, base, top, wid * 2.6, wid * 0.3, pal.fill, pal.fillEm, NumberSequence.new(pal.fillTr), true)
		addBeam(ctx, folder, base, top, wid * 4.2, wid * 0.4, pal.glow, 1, NumberSequence.new(math.min(1, pal.glowTr + 0.08)), true)
	end
	if e.particles and idx % 2 == 1 then addSparks(ctx, top) end
end

function Crystal.build()
	Crystal.destroy()
	if not S.crystal then
		statusOf(Crystal, "Apagado", "info")
		return
	end
	local char = lp.Character
	local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		statusOf(Crystal, "Esperando personaje", "warn")
		return
	end
	local rig = Crystal.rig[hum.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"]
	local list = Crystal.place[S.cModel] or Crystal.place.Angel
	local st = Crystal.style[S.cModel] or Crystal.style.Angel
	local pal = PALETTES[S.cColor] or PALETTES.Sol
	local e = effOf({glow = S.cGlow, particles = S.cParticles, pulse = S.cPulse, light = S.cLight})
	local folder = Instance.new("Folder")
	folder.Name = Crystal.name
	local ctx = {sc = S.cSize, pal = pal, e = e, model = {pSize = st.spark, drift = st.drift}, pulse = {}, beams = 0, sparks = 0}

	local count = math.clamp(math.ceil(#list * S.cDensity * e.density), 2, #list)
	local placed = 0
	for i = 1, count do
		local p = list[i]
		local part = char:FindFirstChild(rig[p[1]])
		if part and part:IsA("BasePart") then
			Crystal.add(ctx, folder, part, p, st, i)
			placed = placed + 1
		end
	end

	if e.light then
		local torso = char:FindFirstChild(rig.torso)
		if torso then
			local light = Instance.new("PointLight")
			light.Color = pal.light
			light.Range = math.clamp(8 * S.cSize, 6, 16)
			light.Brightness = 0.8
			light.Shadows = false
			light.Parent = torso
			Crystal.objs[#Crystal.objs + 1] = light
		end
	end

	folder.Parent = char
	Crystal.folder = folder
	Crystal.pulse = ctx.pulse
	if e.pulse and HAS_BRIGHTNESS and #ctx.pulse > 0 then
		local acc = 0
		Crystal.conn = RunService.Heartbeat:Connect(function(dt)
			if not folder.Parent then return end
			acc = acc + dt
			if acc < e.pulseInterval then return end
			acc = 0
			local now = os.clock()
			for i, b in ipairs(Crystal.pulse) do
				b.Brightness = 1 + 0.6 * math.sin(now * 2.2 + i * 0.9)
			end
		end)
	end
	statusOf(Crystal, string.format("Activo: %d cristales, %d lineas, %d particulas (%s)", placed, ctx.beams, ctx.sparks, S.quality), "ok")
end

function Crystal.request(delay)
	Crystal.token = Crystal.token + 1
	local mine = Crystal.token
	task.delay(delay or 0.15, function()
		if mine ~= Crystal.token then return end
		local ok, err = pcall(Crystal.build)
		if not ok then
			warn("[Visuals] " .. tostring(err))
			statusOf(Crystal, "Error al dibujar los cristales", "error")
		end
	end)
end

---------------------------------------------------------------------------
-- Efectos de muerte, reset y reaparicion
-- Circulo magico (la figura del halo del modelo, en el suelo) + pilar de luz +
-- rafaga de particulas + destello. La muerte expande y sube; la reaparicion converge.
---------------------------------------------------------------------------
Death.interval = 1 / 30

Death.style = {
	Angel = {count = 45, speed = {3, 9}, life = {1.0, 2.0}, size = 0.55, accel = Vector3.new(0, 5, 0), drag = 1.5,
		shape = "Sphere", tex = SPARK_TEXTURE, pillar = 40},
	Abeja = {count = 60, speed = {8, 16}, life = {1.0, 1.8}, size = 0.35, accel = Vector3.new(0, -1, 0), drag = 4,
		shape = "Sphere", tex = SPARK_TEXTURE, pillar = 14},
	Demonio = {count = 45, speed = {4, 10}, life = {0.9, 1.7}, size = 1.0, accel = Vector3.new(0, 8, 0), drag = 1.2,
		shape = "Disc", tex = "rbxasset://textures/particles/fire_main.dds", pillar = 28, smoke = true},
	Gato = {count = 40, speed = {10, 18}, life = {0.8, 1.4}, size = 0.45, accel = Vector3.new(0, -28, 0), drag = 0.3,
		shape = "Sphere", tex = SPARK_TEXTURE, pillar = 10},
	Cute = {count = 50, speed = {5, 12}, life = {1.1, 2.0}, size = 0.95, accel = Vector3.new(0, -9, 0), drag = 0.8,
		shape = "Sphere", tex = SPARK_TEXTURE, pillar = 18},
}

-- Emisor de rafaga (Enabled = false; se dispara con :Emit). inward = converge hacia el centro (reaparicion).
function Death.emitter(parent, st, pal, sc, inward, tex, color, sizeMul)
	local em = Instance.new("ParticleEmitter")
	em.Enabled = false
	em.Texture = tex
	em.Color = color
	em.LightEmission = 1
	em.LightInfluence = 0
	em.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, st.size * sc * sizeMul), NumberSequenceKeypoint.new(1, 0)})
	em.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rotation = NumberRange.new(0, 360)
	em.RotSpeed = NumberRange.new(-120, 120)
	if inward then
		local r = 3 * sc
		em.Lifetime = NumberRange.new(0.7, 0.9)
		em.Speed = NumberRange.new(r / 0.8 * 0.85, r / 0.8 * 1.15)
		em.Acceleration = Vector3.zero
		em.Drag = 0
	else
		em.Lifetime = NumberRange.new(st.life[1], st.life[2])
		em.Speed = NumberRange.new(st.speed[1] * sc, st.speed[2] * sc)
		em.Acceleration = st.accel
		em.Drag = st.drag
	end
	pcall(function()
		em.Shape = Enum.ParticleEmitterShape[st.shape]
		em.ShapeInOut = inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward
	end)
	em.Parent = parent
	return em
end

function Death.play(kind, char, preview)
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not root then return end
	local st = Death.style[S.dModel] or Death.style.Angel
	local pal = PALETTES[S.dColor] or PALETTES.Sol
	local e = effOf({glow = true, light = S.dFlash})
	local sc = S.dSize
	local spawn = kind == "spawn"
	local center = root.Position
	local ground = groundAt(center, char)

	-- maximo 3 efectos a la vez
	while #Death.fx >= 3 do
		local old = table.remove(Death.fx, 1)
		if old.folder then old.folder:Destroy() end
	end

	local folder = Instance.new("Folder")
	folder.Name = "QBH_Visuals_DeathFx"
	folder.Parent = workspace
	local fx = {folder = folder, t0 = os.clock(), dur = 2.4, updates = {}}
	local ups = fx.updates

	-- 1) Rafaga de particulas
	if S.dParticles then
		local n = math.max(4, math.floor(st.count * S.dIntensity * e.density * (spawn and 0.8 or 1)))
		local size = spawn and Vector3.new(6, 6, 6) * sc or Vector3.new(1.5, 1.5, 1.5) * sc
		local core = fxPart(folder, size, CFrame.new(center))
		Death.emitter(core, st, pal, sc, spawn, st.tex, pal.spark, 1):Emit(n)
		if st.smoke and not spawn then
			local dark = ColorSequence.new(pal.glow:Lerp(Color3.new(0, 0, 0), 0.55))
			local sm = Death.emitter(core, st, pal, sc, false, "rbxasset://textures/particles/smoke_main.dds", dark, 2.2)
			sm.LightEmission = 0
			sm:Emit(math.max(3, math.floor(n * 0.35)))
		end
	end

	-- 2) Pilar de luz (cinta vertical que se desvanece hacia arriba)
	if S.dPillar then
		local h = st.pillar * math.max(sc, 0.7)
		local pil = fxPart(folder, nil, CFrame.new(ground))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = pil, pil
		a1.Position = Vector3.new(0, h, 0)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = ColorSequence.new(pal.glow)
		b.LightEmission, b.LightInfluence = 1, 0
		b.Width0, b.Width1 = 2.2 * sc, 0.3
		b.FaceCamera = true
		b.Segments = 1
		b.Parent = pil
		local function pillarTr(tr)
			return NumberSequence.new({NumberSequenceKeypoint.new(0, tr), NumberSequenceKeypoint.new(1, 1)})
		end
		b.Transparency = pillarTr(0.35)
		ups[#ups + 1] = function(t)
			b.Transparency = pillarTr(0.35 + 0.65 * math.clamp((t - 0.25) / 1.3, 0, 1))
		end
	end

	-- 3) Destello de luz
	if e.light then
		local flashPart = fxPart(folder, nil, CFrame.new(center))
		local light = Instance.new("PointLight")
		light.Color = pal.light
		light.Range = 20 * sc
		light.Brightness = 4
		light.Shadows = false
		light.Parent = flashPart
		ups[#ups + 1] = function(t)
			light.Brightness = 4 * math.max(0, 1 - t / 0.8) ^ 2
		end
	end

	-- 4) Circulo magico: la figura del halo del modelo, tumbada en el suelo
	if S.dRune then
		local hm = HALO_MODELS[S.dModel] or HALO_MODELS.Angel
		local rune = fxPart(folder, nil, CFrame.new(ground))
		local rctx = {sc = 2.2 * sc, pal = pal, e = e, model = {pSize = 1, drift = 0}, pulse = {}, beams = 0, sparks = 0}
		local L = newL()
		hm.build(L, e.nSeg)
		local cache = drawLines(rctx, rune, L, nil)
		local atts, beams = {}, {}
		for _, a in pairs(cache) do atts[#atts + 1] = {a, a.Position} end
		for _, ch in ipairs(rune:GetChildren()) do
			if ch:IsA("Beam") then beams[#beams + 1] = {ch, ch.Transparency.Keypoints[1].Value} end
		end
		local spinRate = ((hm.spin or 0) > 0 and hm.spin or 0.4) * 2
		ups[#ups + 1] = function(t)
			local p = math.clamp(t / 1.8, 0, 1)
			local ease = 1 - (1 - p) * (1 - p)
			local k = spawn and (1.7 - 1.0 * ease) or (0.35 + 1.25 * ease)
			local f = math.clamp((p - 0.35) / 0.65, 0, 1)
			local rise = spawn and 0 or p * 0.8
			rune.CFrame = CFrame.new(ground + Vector3.new(0, rise, 0)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, t * spinRate)
			for _, it in ipairs(atts) do it[1].Position = it[2] * k end
			for _, it in ipairs(beams) do
				it[1].Transparency = NumberSequence.new(it[2] + (1 - it[2]) * f)
			end
		end
	end

	-- 5) Desvanecer el cuerpo (solo muerte real; quita antes las decoraciones propias)
	if S.dFade and not spawn and not preview then
		destroyWings()
		destroyHalo()
		Crystal.destroy()
		local list = {}
		for _, d in ipairs(char:GetDescendants()) do
			if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") or d:IsA("Texture") then
				list[#list + 1] = {d, d.Transparency}
			end
		end
		ups[#ups + 1] = function(t)
			local f = math.clamp((t - 0.15) / 1.1, 0, 1)
			for _, it in ipairs(list) do
				if it[1].Parent then it[1].Transparency = it[2] + (1 - it[2]) * f end
			end
		end
	end

	Death.fx[#Death.fx + 1] = fx
	Death.interval = e.interval
	if not Death.conn then
		local acc = 0
		Death.conn = RunService.Heartbeat:Connect(function(dt)
			acc = acc + dt
			if acc < Death.interval then return end
			acc = 0
			local now = os.clock()
			for i = #Death.fx, 1, -1 do
				local f = Death.fx[i]
				local t = now - f.t0
				if t >= f.dur or not f.folder.Parent then
					f.folder:Destroy()
					table.remove(Death.fx, i)
				else
					for _, fn in ipairs(f.updates) do fn(t) end
				end
			end
			if #Death.fx == 0 and Death.conn then
				Death.conn:Disconnect()
				Death.conn = nil
			end
		end)
	end
	statusOf(Death, string.format("Ultimo: %s (%s / %s, %s)", spawn and "reaparicion" or "muerte", S.dModel, S.dColor, S.quality), "ok")
end

-- Enlaza Humanoid.Died del personaje (cubre muerte y reset: ambos terminan en Died)
function Death.hook(char)
	if Death.deathConn then Death.deathConn:Disconnect() Death.deathConn = nil end
	if not char then return end
	local tok = Death.token
	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if not hum or tok ~= Death.token then return end
	Death.deathConn = hum.Died:Connect(function()
		if S.dOn and S.dDeath then
			local ok, err = pcall(Death.play, "death", char)
			if not ok then warn("[Visuals] " .. tostring(err)) end
		end
	end)
end

-- Al reaparecer: enlaza la nueva muerte y lanza el efecto de aparicion
function Death.onSpawn(char)
	Death.hook(char)
	if S.dOn and S.dSpawn and char and char.Parent then
		local ok, err = pcall(Death.play, "spawn", char)
		if not ok then warn("[Visuals] " .. tostring(err)) end
	end
end

function Death.preview(kind)
	local char = lp.Character
	if not char then
		API.Notify("No hay personaje", 2, nil, "x")
		return
	end
	local ok, err = pcall(Death.play, kind, char, true)
	if not ok then
		warn("[Visuals] " .. tostring(err))
		statusOf(Death, "Error al dibujar el efecto", "error")
	end
end

function Death.clear()
	Death.token = Death.token + 1
	if Death.deathConn then Death.deathConn:Disconnect() Death.deathConn = nil end
	if Death.conn then Death.conn:Disconnect() Death.conn = nil end
	for _, f in ipairs(Death.fx) do if f.folder then f.folder:Destroy() end end
	Death.fx = {}
end

---------------------------------------------------------------------------
-- Spirit Companion: criatura espiritual que flota cerca del jugador
-- Cuerpo = esfera neon con ojos; las alitas reutilizan las formas de las alas;
-- los adornos (aureola, antenas, cuernos, orejas, mono) son lineas en el plano frontal.
---------------------------------------------------------------------------
Spirit.name = "QBH_Visuals_Spirit"
Spirit.modes = {"Orbitar", "Hombro", "Detras"}
Spirit.modeOk = {Orbitar = true, Hombro = true, Detras = true}

-- wings = modelo de alas a imitar, wsc = escala de las alas, flap = aleteos (rad/s), amp = amplitud (rad)
-- orbit = velocidad de giro, bob = vaiven, height = altura al orbitar, wobble = vuelo errante
Spirit.style = {
	Angel = {wings = "Angel", wsc = 0.17, flap = 5, amp = 0.45, orbit = 0.55, bob = 0.18, height = 2.6},
	Abeja = {wings = "Abeja", wsc = 0.15, flap = 38, amp = 0.35, orbit = 1.1, bob = 0.3, height = 2.4, wobble = true},
	Demonio = {wings = "Demonio", wsc = 0.16, flap = 3.5, amp = 0.5, orbit = 0.7, bob = 0.15, height = 2.8},
	Gato = {orbit = 0.45, bob = 0.14, height = 2.2},
	Cute = {wings = "Cute", wsc = 0.14, flap = 6, amp = 0.5, orbit = 0.9, bob = 0.28, height = 2.5},
}

-- Adornos en unidades donde el radio del cuerpo vale 0.7; y/z desplazan, tilt inclina (grados)
Spirit.decor = {
	Angel = {
		{y = 1.1, tilt = 60, fn = function(L) ellipse(L, 0, 0, 0.45, 0.45, 16) end},
	},
	Abeja = {
		{z = -0.2, fn = function(L) ellipse(L, 0, 0, 0.72, 0.72, 14) end},
		{z = 0.22, fn = function(L) ellipse(L, 0, 0, 0.72, 0.72, 14) end},
		{fn = function(L)
			seg(L, -0.2, 0.66, -0.38, 1.15)
			seg(L, 0.2, 0.66, 0.38, 1.15)
			ellipse(L, -0.4, 1.2, 0.07, 0.07, 6)
			ellipse(L, 0.4, 1.2, 0.07, 0.07, 6)
		end},
	},
	Demonio = {
		{fn = function(L)
			for _, m in ipairs({-1, 1}) do
				poly(L, {{m * 0.42, 0.56}, {m * 0.66, 1.2}, {m * 0.14, 0.69}}, true)
			end
			poly(L, {{0.45, -0.5}, {0.85, -0.78}, {1.1, -0.5}, {1.3, -0.55}}, false)
			poly(L, {{1.3, -0.55}, {1.18, -0.3}, {1.48, -0.38}}, true)
		end},
	},
	Gato = {
		{fn = function(L)
			for _, m in ipairs({-1, 1}) do
				poly(L, {{m * 0.62, 0.33}, {m * 0.5, 1.0}, {m * 0.12, 0.69}}, true)
				seg(L, m * 0.66, 0.0, m * 1.2, 0.12, 0.6)
				seg(L, m * 0.68, -0.12, m * 1.25, -0.12, 0.6)
				seg(L, m * 0.66, -0.24, m * 1.18, -0.38, 0.6)
			end
			arc(L, 0.5, -0.78, 0.45, 160, 430, 10)
		end},
	},
	Cute = {
		{fn = function(L)
			ellipse(L, -0.34, 0.86, 0.32, 0.2, 10)
			ellipse(L, 0.34, 0.86, 0.32, 0.2, 10)
			ellipse(L, 0, 0.86, 0.08, 0.08, 6)
			poly(L, {{-0.04, 0.8}, {-0.3, 0.5}, {-0.12, 0.6}}, true)
			poly(L, {{0.04, 0.8}, {0.3, 0.5}, {0.12, 0.6}}, true)
			heart(L, 1.05, 0.1, 0.014, 10)
		end},
	},
}

-- Igual que wingCF pero con los desplazamientos a escala de la criatura
function Spirit.wingCF(side, flap, cfg)
	local yaw = side == 1 and -cfg.spread or (math.pi + cfg.spread)
	return CFrame.new(side * cfg.dx, cfg.dy, cfg.dz)
		* CFrame.Angles(0, 0, side * (cfg.lift + flap))
		* CFrame.Angles(0, yaw, 0)
end

function Spirit.destroy()
	if Spirit.conn then Spirit.conn:Disconnect() Spirit.conn = nil end
	if Spirit.folder then Spirit.folder:Destroy() Spirit.folder = nil end
	local old = workspace:FindFirstChild(Spirit.name)
	if old then old:Destroy() end
	Spirit.pulse = {}
end

function Spirit.build()
	Spirit.destroy()
	if not S.spirit then
		statusOf(Spirit, "Apagado", "info")
		return
	end
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		statusOf(Spirit, "Esperando personaje", "warn")
		return
	end

	local st = Spirit.style[S.spModel] or Spirit.style.Angel
	local pal = PALETTES[S.spColor] or PALETTES.Sol
	local e = effOf({fill = S.spGlow, glow = S.spGlow, particles = S.spParticles, pulse = S.spPulse, light = S.spLight, flap = S.spFlap})
	local size = S.spSize
	local u = 0.5 * size
	local d = 0.7 * size
	local folder = Instance.new("Folder")
	folder.Name = Spirit.name
	local ctx = {sc = u, pal = pal, e = e, model = {pSize = 0.8, drift = 0.4}, pulse = {}, beams = 0, sparks = 0}

	-- cuerpo: esfera neon (en gotico se oscurece el color y los ojos brillan)
	local bodyColor = pal.fillEm > 0 and pal.glow or pal.glow:Lerp(Color3.new(0, 0, 0), 0.45)
	local eyeColor = pal.fillEm > 0 and Color3.fromRGB(20, 20, 30) or Color3.fromRGB(235, 235, 255)
	local startPos = root.Position + Vector3.new(S.spDist, st.height, 0)
	local body = fxPart(folder, Vector3.new(d, d, d), CFrame.new(startPos))
	body.Name = "SpiritBody"
	body.Shape = Enum.PartType.Ball
	body.Material = Enum.Material.Neon
	body.Color = bodyColor
	body.Transparency = 0.15

	local es = 0.16 * d
	for _, x in ipairs({-0.2, 0.2}) do
		local eye = Instance.new("Part")
		eye.Name = "SpiritEye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(es, es, es)
		eye.Material = Enum.Material.SmoothPlastic
		eye.Color = eyeColor
		eye.CanCollide, eye.CanTouch, eye.CanQuery, eye.Massless, eye.CastShadow = false, false, false, true, false
		eye.CFrame = body.CFrame
		eye.Parent = folder
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = body, eye
		w.C0 = CFrame.new(x * d, 0.1 * d, -0.45 * d)
		w.Parent = eye
	end

	-- alitas (mismas formas que las alas del jugador, en miniatura)
	local welds, wcfg = {}, nil
	if st.wings then
		wcfg = {spread = math.rad(38), lift = math.rad(10), dx = 0.13 * size, dy = 0.1 * size, dz = 0.2 * size}
		local wctx = {sc = st.wsc * size, pal = pal, e = e, model = {pSize = 0.7, drift = 0.3}, pulse = ctx.pulse, beams = 0, sparks = 0}
		for _, side in ipairs({1, -1}) do
			local wroot, weld = makeRoot(folder, body, Spirit.wingCF(side, 0, wcfg))
			welds[side] = weld
			wctx.atts = {}
			for _, panel in ipairs(MODELS[st.wings].panels) do drawPanel(wctx, wroot, panel) end
		end
		ctx.beams = ctx.beams + wctx.beams
		ctx.sparks = ctx.sparks + wctx.sparks
	end

	-- adornos de lineas del modelo
	for _, dd in ipairs(Spirit.decor[S.spModel] or {}) do
		local L = newL()
		dd.fn(L)
		local dr = makeRoot(folder, body, CFrame.new(0, (dd.y or 0) * u, (dd.z or 0) * u) * CFrame.Angles(math.rad(dd.tilt or 0), 0, 0))
		drawLines(ctx, dr, L, nil)
	end

	-- estela de chispas y luz propia
	if e.particles then
		local em = Instance.new("ParticleEmitter")
		em.Texture = SPARK_TEXTURE
		em.Color = pal.spark
		em.LightEmission = 1
		em.LightInfluence = 0
		em.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2 * size), NumberSequenceKeypoint.new(1, 0)})
		em.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
		em.Lifetime = NumberRange.new(0.8, 1.4)
		em.Rate = 9
		em.Speed = NumberRange.new(0.1, 0.6)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Acceleration = Vector3.new(0, 0.4, 0)
		em.Drag = 1.5
		em.Parent = body
	end
	if e.light then
		local light = Instance.new("PointLight")
		light.Color = pal.light
		light.Range = math.clamp(7 * size, 5, 14)
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = body
	end

	folder.Parent = workspace
	Spirit.folder = folder
	Spirit.pulse = ctx.pulse

	-- seguimiento suave, aleteo y pulso
	local pos = startPos
	local t0, acc, phase, accP = os.clock(), 0, 0, 0
	local doPulse = e.pulse and HAS_BRIGHTNESS and #ctx.pulse > 0
	Spirit.conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then return end
		acc = acc + dt
		if acc < e.interval then return end
		local step = acc
		acc = 0
		local ch = lp.Character
		local rt = ch and ch:FindFirstChild("HumanoidRootPart")
		if not rt then return end
		local now = os.clock() - t0
		local rp = rt.Position
		local dist, speed, mode = S.spDist, S.spSpeed, S.spMode

		local target
		if mode == "Hombro" then
			target = (rt.CFrame * CFrame.new(1.6 + dist * 0.05, 2.2 + math.sin(now * 2.2) * st.bob, 0.3)).Position
		elseif mode == "Detras" then
			target = (rt.CFrame * CFrame.new(math.sin(now * 0.9) * 0.8, 2.3 + math.sin(now * 2.0) * st.bob, dist)).Position
		else
			local ang = now * st.orbit * speed
			target = rp + Vector3.new(math.cos(ang) * dist, st.height + math.sin(now * 1.8) * st.bob, math.sin(ang) * dist)
		end
		if st.wobble then
			target = target + Vector3.new(math.sin(now * 3.1) * 0.6, math.sin(now * 4.7) * 0.35, math.cos(now * 2.3) * 0.6)
		end
		if (target - pos).Magnitude > 70 then
			pos = target
		else
			pos = pos:Lerp(target, 1 - math.exp(-5 * speed * step))
		end

		-- orbitando mira al jugador; en hombro y detras mira hacia donde mira el jugador
		local lookAt = mode == "Orbitar" and (rp + Vector3.new(0, 1.5, 0)) or (pos + rt.CFrame.LookVector * 5)
		if (lookAt - pos).Magnitude > 0.1 then
			body.CFrame = CFrame.lookAt(pos, lookAt)
		else
			body.CFrame = CFrame.new(pos)
		end

		if wcfg and e.flap and welds[1] then
			phase = phase + step * st.flap
			local a = math.sin(phase) * st.amp
			welds[1].C0 = Spirit.wingCF(1, a, wcfg)
			welds[-1].C0 = Spirit.wingCF(-1, a, wcfg)
		end
		if doPulse then
			accP = accP + step
			if accP >= e.pulseInterval then
				accP = 0
				for i, b in ipairs(ctx.pulse) do
					b.Brightness = 1 + 0.5 * math.sin(now * 2.4 + i * 0.6)
				end
			end
		end
	end)
	statusOf(Spirit, string.format("Activo: %d lineas, %d particulas (%s)", ctx.beams, ctx.sparks, S.quality), "ok")
end

function Spirit.request(delay)
	Spirit.token = Spirit.token + 1
	local mine = Spirit.token
	task.delay(delay or 0.15, function()
		if mine ~= Spirit.token then return end
		local ok, err = pcall(Spirit.build)
		if not ok then
			warn("[Visuals] " .. tostring(err))
			statusOf(Spirit, "Error al dibujar la criatura", "error")
		end
	end)
end

---------------------------------------------------------------------------
-- v1.3 - Motor generico de efectos (Fx), ayudas 3D y biblioteca de figuras
-- Cada efecto nuevo se declara con Fx.def(clave, {...}) y define build(env).
-- env = {s = ajustes, pal, e (calidad), char, hum, root, folder, ctx, rig, upd = {...}}
-- Los actualizadores env.upd[i](dt, now) corren en un Heartbeat limitado por la calidad.
-- Toda la logica nueva vive en las tablas Fx y FIG para no gastar variables locales.
---------------------------------------------------------------------------
local Fx = {list = {}, order = {}}
local FIG = {}

function Fx.status(f, text, kind)
	if f.status then pcall(function() f.status:SetValue(text, kind) end) end
end

-- Declara un efecto. d = {title, sub, short, size, noSize, animLabel, world, exit, sliders, opts, build}
function Fx.def(key, d)
	local f = {key = key, def = d, token = 0,
		s = {on = false, model = "Angel", color = "Sol", size = d.size or 1,
			glow = true, particles = true, pulse = true, light = false, anim = true}}
	for _, x in ipairs(d.sliders or {}) do f.s[x.key] = x.def end
	for _, x in ipairs(d.opts or {}) do f.s[x.key] = x.def end
	Fx.list[key] = f
	Fx.order[#Fx.order + 1] = f
	return f
end

---------------------------------------------------------------------------
-- Geometria: listas 3D {x1,y1,z1,x2,y2,z2,w} (drawLines las entiende con L.d3)
---------------------------------------------------------------------------
local function newL3() return {seen = {}, d3 = true} end

function Fx.seg3(L, x1, y1, z1, x2, y2, z2, w)
	local k1 = string.format("%.2f,%.2f,%.2f", x1, y1, z1)
	local k2 = string.format("%.2f,%.2f,%.2f", x2, y2, z2)
	if k1 > k2 then k1, k2 = k2, k1 end
	local k = k1 .. "|" .. k2
	if L.seen[k] then return end
	L.seen[k] = true
	L[#L + 1] = {x1, y1, z1, x2, y2, z2, w}
end

-- Polilinea 3D con puntos {x, y, z}
function Fx.poly3(L, pts, closed, w)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		Fx.seg3(L, a[1], a[2], a[3], b[1], b[2], b[3], w)
	end
	if closed and #pts > 2 then
		local a, b = pts[#pts], pts[1]
		Fx.seg3(L, a[1], a[2], a[3], b[1], b[2], b[3], w)
	end
end

-- Anillo horizontal (plano XZ) de radios rx, rz centrado en (cx, cy, cz)
function Fx.ring3(L, cx, cy, cz, rx, rz, n, w)
	local px, pz
	for i = 0, n do
		local a = i * 2 * math.pi / n
		local x, z = cx + rx * math.cos(a), cz + rz * math.sin(a)
		if i > 0 then Fx.seg3(L, px, cy, pz, x, cy, z, w) end
		px, pz = x, z
	end
end

-- Anillo en el plano YZ (perpendicular al eje X), centrado en (cx, cy, 0)
function Fx.ringX(L, cx, cy, r, n, w)
	local py, pz
	for i = 0, n do
		local a = i * 2 * math.pi / n
		local y, z = cy + r * math.cos(a), r * math.sin(a)
		if i > 0 then Fx.seg3(L, cx, py, pz, cx, y, z, w) end
		py, pz = y, z
	end
end

-- Pua triangular: base en p (ancho wid), apunta hacia dir con largo len
function Fx.spike(L, p, dir, len, wid, w)
	dir = dir.Unit
	local up = math.abs(dir.Y) > 0.9 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
	local side = dir:Cross(up).Unit * wid
	local a, b, t = p + side, p - side, p + dir * len
	Fx.poly3(L, {{a.X, a.Y, a.Z}, {t.X, t.Y, t.Z}, {b.X, b.Y, b.Z}}, false, w)
end

-- Mete una figura 2D (fn) en una lista 3D: origen o, ejes ax/ay (Vector3) y escala s
function Fx.embed(L3, fn, o, ax, ay, s)
	local T = newL()
	fn(T, 12)
	for _, g in ipairs(T) do
		local a = o + ax * (g[1] * s) + ay * (g[2] * s)
		local b = o + ax * (g[3] * s) + ay * (g[4] * s)
		Fx.seg3(L3, a.X, a.Y, a.Z, b.X, b.Y, b.Z, g[5])
	end
end

-- Mete una figura 2D en otra lista 2D: posicion (x, y), escala s y giro rot (rad)
function Fx.put(L, fn, x, y, s, rot)
	local T = newL()
	fn(T, 12)
	local c, sn = math.cos(rot or 0), math.sin(rot or 0)
	for _, g in ipairs(T) do
		seg(L,
			(g[1] * c - g[2] * sn) * s + x, (g[1] * sn + g[2] * c) * s + y,
			(g[3] * c - g[4] * sn) * s + x, (g[3] * sn + g[4] * c) * s + y, g[5])
	end
end

-- Contorno de un tubo que sigue la curva pts ({x,y}) con ancho w(u) en 2D
function Fx.tube(L, pts, wfn)
	local left, right = {}, {}
	for i, p in ipairs(pts) do
		local a, b = pts[math.max(1, i - 1)], pts[math.min(#pts, i + 1)]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local m = math.sqrt(dx * dx + dy * dy)
		if m < 1e-6 then m = 1 end
		local nx, ny = -dy / m, dx / m
		local w = wfn((i - 1) / math.max(1, #pts - 1))
		left[#left + 1] = {p[1] + nx * w, p[2] + ny * w}
		right[#right + 1] = {p[1] - nx * w, p[2] - ny * w}
	end
	poly(L, left, false)
	poly(L, right, false)
	local lt, rt = left[#left], right[#right]
	seg(L, lt[1], lt[2], rt[1], rt[2])
	seg(L, left[1][1], left[1][2], right[1][1], right[1][2])
end

---------------------------------------------------------------------------
-- Dibujo: contextos hijos, figuras sueltas ("floaters") y orientacion
---------------------------------------------------------------------------
-- Contexto para una figura con su propia escala (comparte pulsos y contadores del efecto)
function Fx.sub(env, sc, gw, lw)
	local c = env.ctx
	return {sc = sc, pal = env.pal, e = env.e, model = c.model, pulse = c.pulse, beams = 0, sparks = 0, gw = gw, lw = lw}
end

-- Dibuja la lista L colgando de root; devuelve el cache de attachments
function Fx.draw(env, root, L, sc, sparkPts, gw, lw)
	local sub = Fx.sub(env, sc, gw, lw)
	local cache = drawLines(sub, root, L, sparkPts)
	env.ctx.beams = env.ctx.beams + sub.beams
	env.ctx.sparks = env.ctx.sparks + sub.sparks
	return cache
end

-- Figura sobre una pieza anclada que se mueve por codigo; o.scale(k) la encoge o agranda
function Fx.floater(env, fn, sc, gw, lw)
	local part = fxPart(env.folder, nil, CFrame.new(0, -500, 0))
	local L = newL()
	local sp = fn(L, env.e.nSeg)
	local cache = Fx.draw(env, part, L, sc, sp, gw, lw)
	local atts = {}
	for _, a in pairs(cache) do atts[#atts + 1] = {a, a.Position} end
	local o = {part = part, atts = atts, k = 1, thr = 0.03}
	function o.scale(k)
		if math.abs(k - o.k) < o.thr then return end
		o.k = k
		for _, it in ipairs(atts) do it[1].Position = it[2] * k end
	end
	return o
end

-- Orienta la pieza para que su plano XY mire a la camara
function Fx.face(part, pos)
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - pos).Magnitude > 0.5 then
		part.CFrame = CFrame.lookAt(pos, cam.CFrame.Position)
	else
		part.CFrame = CFrame.new(pos)
	end
end

-- CFrame de una figura 2D tumbada en el suelo (su +Y apunta hacia dir si se da)
function Fx.flat(pos, dir, spin)
	local cf = dir and (CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0))
		or (CFrame.new(pos) * CFrame.Angles(math.pi / 2, 0, 0))
	if spin and spin ~= 0 then cf = cf * CFrame.Angles(0, 0, spin) end
	return cf
end

---------------------------------------------------------------------------
-- Ciclo de vida: build / start / destroy / stop / request
---------------------------------------------------------------------------
function Fx.destroy(f)
	if f.conn then f.conn:Disconnect() f.conn = nil end
	if f.env and f.env.folder then f.env.folder:Destroy() end
	f.env = nil
	local name = "QBH_Visuals_" .. f.key
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
	local char = lp.Character
	local oc = char and char:FindFirstChild(name)
	if oc then oc:Destroy() end
end

function Fx.start(f)
	local env = f.env
	local acc, accP = 0, 0
	local t0 = os.clock()
	local pulse = env.ctx.pulse
	local doPulse = env.e.pulse and HAS_BRIGHTNESS and #pulse > 0
	f.conn = RunService.Heartbeat:Connect(function(dt)
		if not env.folder.Parent or not env.root.Parent then return end
		acc = acc + dt
		if acc < env.e.interval then return end
		local step = acc
		acc = 0
		local now = os.clock() - t0
		env.now = now
		local k = math.clamp(now / 0.45, 0, 1)
		if env.leaving then k = 1 - math.clamp((os.clock() - env.leaving) / (f.def.exit or 0.35), 0, 1) end
		env.k = k * k * (3 - 2 * k)
		for i, fn in ipairs(env.upd) do
			local ok, err = pcall(fn, step, now)
			if not ok then
				warn("[Visuals] " .. f.key .. ": " .. tostring(err))
				env.upd[i] = function() end
			end
		end
		if doPulse then
			accP = accP + step
			if accP >= env.e.pulseInterval then
				accP = 0
				for i, b in ipairs(pulse) do
					b.Brightness = 1 + 0.5 * math.sin(now * 2.4 + i * 0.6)
				end
			end
		end
	end)
end

function Fx.build(f)
	Fx.destroy(f)
	local s = f.s
	if not s.on then
		Fx.status(f, "Apagado", "info")
		return
	end
	local char = lp.Character
	local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) then
		Fx.status(f, "Esperando personaje", "warn")
		return
	end
	local pal = PALETTES[s.color] or PALETTES.Sol
	local e = effOf({fill = s.glow, glow = s.glow, particles = s.particles, pulse = s.pulse, light = s.light, flap = s.anim})
	local folder = Instance.new("Folder")
	folder.Name = "QBH_Visuals_" .. f.key
	local env = {
		f = f, s = s, char = char, hum = hum, root = root, pal = pal, e = e, folder = folder, upd = {}, k = 0, now = 0,
		rig = Crystal.rig[hum.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"],
		ctx = {sc = s.size, pal = pal, e = e, model = {pSize = 1, drift = 0}, pulse = {}, beams = 0, sparks = 0},
	}
	f.env = env
	f.def.build(env)
	if e.light then
		local lroot = makeRoot(folder, root, CFrame.new(0, 0.5, 0))
		local light = Instance.new("PointLight")
		light.Color = pal.light
		light.Range = math.clamp(9 * s.size, 6, 18)
		light.Brightness = 0.8
		light.Shadows = false
		light.Parent = lroot
	end
	folder.Parent = f.def.world and workspace or char
	Fx.start(f)
	Fx.status(f, string.format("Activo: %d lineas, %d particulas (%s)", env.ctx.beams, env.ctx.sparks, S.quality), "ok")
end

function Fx.request(f, delay)
	f.token = f.token + 1
	local mine = f.token
	task.delay(delay or 0.15, function()
		if mine ~= f.token then return end
		local ok, err = pcall(Fx.build, f)
		if not ok then
			warn("[Visuals] " .. f.key .. ": " .. tostring(err))
			Fx.destroy(f)
			Fx.status(f, "Error al dibujar el efecto", "error")
		end
	end)
end

-- Apaga con animacion de salida si el efecto la tiene (d.exit = segundos)
function Fx.stop(f)
	f.token = f.token + 1
	local env = f.env
	if f.def.exit and env then
		env.leaving = os.clock()
		local tok = f.token
		task.delay(f.def.exit, function()
			if f.token == tok then
				Fx.destroy(f)
				Fx.status(f, "Apagado", "info")
			end
		end)
	else
		Fx.destroy(f)
		Fx.status(f, "Apagado", "info")
	end
end

function Fx.rebuildAll(delay)
	for _, f in ipairs(Fx.order) do
		if f.s.on then Fx.request(f, delay) end
	end
end

function Fx.anyOn()
	for _, f in ipairs(Fx.order) do
		if f.s.on then return true end
	end
	return false
end

function Fx.destroyAll()
	for _, f in ipairs(Fx.order) do
		f.token = f.token + 1
		Fx.destroy(f)
	end
end

---------------------------------------------------------------------------
-- Biblioteca de figuras 2D (radio unitario, +Y hacia arriba); fn(L, n)
---------------------------------------------------------------------------
FIG.star4 = function(L)
	poly(L, {{0, 1}, {0.2, 0.2}, {1, 0}, {0.2, -0.2}, {0, -1}, {-0.2, -0.2}, {-1, 0}, {-0.2, 0.2}}, true)
end

FIG.star5 = function(L)
	local pts = {}
	for k = 0, 9 do
		local r = k % 2 == 0 and 1 or 0.45
		local a = math.rad(90 + 36 * k)
		pts[#pts + 1] = {r * math.cos(a), r * math.sin(a)}
	end
	poly(L, pts, true)
end

FIG.feather = function(L)
	poly(L, {{0, -1}, {0.32, -0.45}, {0.42, 0.15}, {0.25, 0.7}, {0, 1}, {-0.25, 0.7}, {-0.42, 0.15}, {-0.32, -0.45}}, true)
	seg(L, 0, -1, 0, 1)
	for _, m in ipairs({-1, 1}) do
		seg(L, 0, -0.35, m * 0.37, 0.05, 0.7)
		seg(L, 0, 0.05, m * 0.33, 0.45, 0.7)
	end
end

FIG.hex = function(L) ellipse(L, 0, 0, 1, 1, 6) end

FIG.drop = function(L)
	poly(L, {{0, 1}, {0.35, 0.4}, {0.6, -0.2}, {0.55, -0.6}, {0, -1}, {-0.55, -0.6}, {-0.6, -0.2}, {-0.35, 0.4}}, true)
end

FIG.claw = function(L)
	for i = -1, 1 do
		seg(L, i * 0.45 - 0.2, 1, i * 0.45 + 0.2, -1, i == 0 and 1 or 0.8)
	end
end

FIG.paw = function(L)
	ellipse(L, 0, -0.3, 0.6, 0.48, 10)
	for _, p in ipairs({{-0.78, 0.22}, {-0.27, 0.68}, {0.27, 0.68}, {0.78, 0.22}}) do
		ellipse(L, p[1], p[2], 0.22, 0.22, 6)
	end
end

FIG.moon = function(L)
	arc(L, 0, 0, 1, 70, 290, 12)
	arc(L, 0.5, 0, 0.953, 99.7, 260.3, 10)
end

FIG.heart = function(L) heart(L, 0, 0.14, 0.055, 14) end

FIG.flower = function(L)
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		ellipse(L, 0.55 * math.cos(a), 0.55 * math.sin(a), 0.33, 0.33, 7)
	end
	ellipse(L, 0, 0, 0.2, 0.2, 6)
end

FIG.bubble = function(L)
	ellipse(L, 0, 0, 1, 1, 14)
	arc(L, 0, 0, 0.62, 105, 165, 4)
end

FIG.candy = function(L)
	ellipse(L, 0, 0, 0.58, 0.58, 10)
	for _, m in ipairs({-1, 1}) do
		poly(L, {{m * 0.58, 0}, {m, 0.42}, {m, -0.42}}, true)
	end
	seg(L, -0.3, 0.45, 0.3, -0.45)
end

FIG.spike = function(L)
	poly(L, {{0, 1}, {0.35, -0.8}, {0, -0.4}, {-0.35, -0.8}}, true)
end

FIG.flame = function(L)
	poly(L, {{0.05, 1}, {0.5, 0.2}, {0.35, -0.5}, {0, -1}, {-0.4, -0.5}, {-0.45, 0.2}, {-0.15, 0.35}}, true)
	seg(L, 0, -0.7, 0.05, 0)
end

FIG.bell = function(L)
	ellipse(L, 0, 0, 1, 1, 8)
	seg(L, -1, -0.25, 1, -0.25)
	seg(L, 0, -1, 0, -0.25)
end

FIG.pentagram = function(L)
	local v = {}
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		v[k + 1] = {math.cos(a), math.sin(a)}
	end
	for k = 0, 4 do
		local p, q = v[k + 1], v[(k + 2) % 5 + 1]
		seg(L, p[1], p[2], q[1], q[2])
	end
end

-- Cara de gato: orejas, ojos, nariz, boca y bigotes (sin aro exterior)
FIG.catface = function(L)
	arc(L, 0, -0.05, 0.7, 150, 390, 14)
	arc(L, 0, -0.05, 0.7, 70, 110, 3)
	for _, m in ipairs({-1, 1}) do
		seg(L, m * 0.606, 0.30, m * 0.62, 0.95)
		seg(L, m * 0.62, 0.95, m * 0.239, 0.608)
		ellipse(L, m * 0.27, 0.12, 0.09, 0.09, 8)
		seg(L, m * 0.40, -0.08, m * 1.05, 0.02, 0.6)
		seg(L, m * 0.42, -0.16, m * 1.08, -0.16, 0.6)
		seg(L, m * 0.40, -0.24, m * 1.02, -0.34, 0.6)
		seg(L, 0, -0.27, m * 0.14, -0.33)
		seg(L, m * 0.14, -0.33, m * 0.26, -0.27)
	end
	poly(L, {{-0.07, -0.1}, {0.07, -0.1}, {0, -0.19}}, true)
	seg(L, 0, -0.19, 0, -0.27)
end

---------------------------------------------------------------------------
-- Emisor de particulas generico para los efectos nuevos
-- o = {tex, color (ColorSequence), rate, size, speed, acc, life, drag, tr, em, spread}
---------------------------------------------------------------------------
function Fx.emitter(parent, o)
	local em = Instance.new("ParticleEmitter")
	em.Texture = o.tex or SPARK_TEXTURE
	em.Color = o.color
	em.LightEmission = o.em or 1
	em.LightInfluence = 0
	em.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, o.size), NumberSequenceKeypoint.new(1, 0)})
	em.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, o.tr or 0.1), NumberSequenceKeypoint.new(1, 1)})
	em.Lifetime = NumberRange.new(o.life or 1.2, (o.life or 1.2) * 1.8)
	em.Rate = o.rate
	em.Speed = NumberRange.new(o.speed * 0.5, o.speed)
	em.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	em.Acceleration = Vector3.new(0, o.acc or 0, 0)
	em.Drag = o.drag or 1
	em.Rotation = NumberRange.new(0, 360)
	em.RotSpeed = NumberRange.new(-60, 60)
	em.Parent = parent
	return em
end

---------------------------------------------------------------------------
-- 1) Aura System: figuras que suben girando alrededor + particulas ambientales
-- figs = figuras (FIG) que se reparten, n = cantidad en calidad Alta, rise = subida,
-- h = altura del recorrido, rate/psize/pspeed/pacc = particulas
---------------------------------------------------------------------------
Fx.AURA = {
	Angel = {figs = {"feather", "feather", "star4"}, n = 6, sc = 0.34, rise = 0.16, radius = 2.4, spin = 0.5, h = 5.5,
		rate = 10, psize = 0.4, pspeed = 1, pacc = 0.8},
	Abeja = {figs = {"hex", "drop", "hex"}, n = 6, sc = 0.3, rise = 0.14, radius = 2.2, spin = 0.9, h = 5,
		rate = 12, psize = 0.3, pspeed = 1.2, pacc = -0.4},
	Demonio = {figs = {"flame", "spike", "flame"}, n = 6, sc = 0.34, rise = 0.28, radius = 2.1, spin = 0.7, h = 5.5,
		rate = 14, psize = 0.55, pspeed = 2, pacc = 1.5, smoke = true},
	Gato = {figs = {"paw", "star5", "paw"}, n = 6, sc = 0.3, rise = 0.15, radius = 2.4, spin = 0.5, h = 5,
		rate = 8, psize = 0.35, pspeed = 1, pacc = 0.3},
	Cute = {figs = {"heart", "bubble", "star4"}, n = 6, sc = 0.32, rise = 0.17, radius = 2.4, spin = 0.6, h = 5,
		rate = 10, psize = 0.45, pspeed = 1, pacc = 0.5},
}

Fx.def("aura", {
	world = true,
	title = "Aura System", sub = "Un efecto ambiental que rodea al personaje", short = "aura",
	sliders = {{key = "amount", label = "Cantidad de figuras", min = 0.3, max = 1.5, def = 1}},
	build = function(env)
		local st = Fx.AURA[env.s.model] or Fx.AURA.Angel
		local e, pal, size = env.e, env.pal, env.s.size
		env.ctx.model.pSize, env.ctx.model.drift = 0.8, st.pacc
		local n = math.max(1, math.floor(st.n * env.s.amount * e.density + 0.5))
		local fl = {}
		for i = 1, n do
			fl[i] = Fx.floater(env, FIG[st.figs[(i - 1) % #st.figs + 1]], st.sc * size, 0.1, 0.035)
			fl[i].ph = (i - 1) / n
		end
		-- particulas desde un disco bajo el personaje (suben)
		if e.particles then
			local ep = makeRoot(env.folder, env.root, CFrame.new(0, -1.5, 0))
			ep.Size = Vector3.new(3 * size, 0.3, 3 * size)
			Fx.emitter(ep, {color = pal.spark, rate = st.rate * e.density * env.s.amount, size = st.psize * size,
				speed = st.pspeed, acc = st.pacc, life = 1.3, drag = 1.2})
			if st.smoke then
				local dark = ColorSequence.new(pal.glow:Lerp(Color3.new(0, 0, 0), 0.6))
				Fx.emitter(ep, {tex = "rbxasset://textures/particles/smoke_main.dds", color = dark, rate = 5 * e.density,
					size = 1.3 * size, speed = 1.2, acc = 1, life = 1.6, em = 0, tr = 0.5, spread = 40})
			end
			env.ctx.sparks = env.ctx.sparks + 1
		end
		env.upd[#env.upd + 1] = function(dt, now)
			local rp = env.root.Position
			for i, o in ipairs(fl) do
				local u = (now * st.rise + o.ph) % 1
				local a = o.ph * 2 * math.pi + now * st.spin * (i % 2 == 0 and -1 or 1)
				local r = st.radius * size * (0.85 + 0.2 * math.sin(i * 1.7 + now * 0.5))
				local pos = rp + Vector3.new(math.cos(a) * r, -1.8 + u * st.h, math.sin(a) * r)
				o.scale(math.max(0.04, (math.sin(u * math.pi) ^ 0.6) * env.k))
				Fx.face(o.part, pos)
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 2) Footprints: huellas (piscina reutilizable) que se encogen y desaparecen
---------------------------------------------------------------------------
Fx.PRINTS = {
	Angel = {"feather", "star4"},
	Abeja = {"hex", "drop"},
	Demonio = {"claw", "spike"},
	Gato = {"paw"},
	Cute = {"heart", "flower", "star4"},
}

Fx.def("footprints", {
	title = "Footprints", sub = "Huellas que aparecen al caminar", short = "huellas", world = true,
	sliders = {{key = "life", label = "Duracion de huellas (s)", min = 1, max = 6, def = 2.5, live = true}},
	build = function(env)
		local names = Fx.PRINTS[env.s.model] or Fx.PRINTS.Angel
		local base = math.max(4, math.floor(10 * env.e.density + 0.5))
		local pool = math.ceil(base / #names) * #names
		local sc = 0.55 * env.s.size
		local P = {}
		for i = 1, pool do
			local o = Fx.floater(env, FIG[names[(i - 1) % #names + 1]], sc, 0.1, 0.035)
			o.scale(0.04)
			o.born = -1e9
			P[i] = o
		end
		local nxt, side, dist = 1, 1, 0
		env.upd[#env.upd + 1] = function(dt, now)
			local s = env.s
			for _, o in ipairs(P) do
				local age = now - o.born
				if age < s.life + 0.2 then
					o.scale(math.max(0.04, math.min(age / 0.15, (s.life - age) / 0.7, 1)))
				elseif o.k > 0.05 then
					o.scale(0.04)
				end
			end
			local rt = env.root
			local v = rt.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z)
			if env.hum.FloorMaterial ~= Enum.Material.Air and hv.Magnitude > 2.5 then
				dist = dist + hv.Magnitude * dt
				if dist >= 2.2 then
					dist = dist - 2.2
					side = -side
					local right = rt.CFrame.RightVector
					right = Vector3.new(right.X, 0, right.Z).Unit
					local pos = groundAt(rt.Position + right * (0.55 * side), env.char)
					local o = P[nxt]
					nxt = nxt % #P + 1
					o.born = now
					o.part.CFrame = Fx.flat(pos + Vector3.new(0, 0.05, 0), hv.Unit)
					o.scale(0.04)
				end
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 3) Ground Circle: figura (radio 1) tumbada en el suelo que sigue al personaje
---------------------------------------------------------------------------
Fx.GROUND = {}

Fx.GROUND.Angel = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.88, 0.88, n, 0.7)
	ellipse(L, 0, 0, 0.4, 0.4, math.max(10, math.floor(n / 2)))
	for k = 0, 15 do
		local a = math.rad(22.5 * k)
		seg(L, 0.88 * math.cos(a), 0.88 * math.sin(a), math.cos(a), math.sin(a), 0.7)
	end
	for k = 0, 7 do
		local a = math.rad(45 * k + 22.5)
		Fx.put(L, k % 2 == 0 and FIG.star4 or FIG.star5, 0.64 * math.cos(a), 0.64 * math.sin(a), 0.11, a)
	end
	Fx.put(L, FIG.star5, 0, 0, 0.26, 0)
end

Fx.GROUND.Abeja = function(L, n)
	ellipse(L, 0, 0, 1.22, 1.22, 6)
	ellipse(L, 0, 0, 1.12, 1.12, 6, 0.7)
	local h = 0.25
	local cells = {{0, 0}}
	for k = 0, 5 do
		local a, b = math.rad(30 + 60 * k), math.rad(60 * k)
		cells[#cells + 1] = {math.sqrt(3) * h * math.cos(a), math.sqrt(3) * h * math.sin(a)}
		cells[#cells + 1] = {2 * math.sqrt(3) * h * math.cos(a), 2 * math.sqrt(3) * h * math.sin(a)}
		cells[#cells + 1] = {3 * h * math.cos(b), 3 * h * math.sin(b)}
	end
	for _, c in ipairs(cells) do ellipse(L, c[1], c[2], h, h, 6) end
end

Fx.GROUND.Demonio = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.9, 0.9, n, 0.7)
	local v = {}
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		v[k + 1] = {0.9 * math.cos(a), 0.9 * math.sin(a)}
	end
	for k = 0, 4 do
		local p, q = v[k + 1], v[(k + 2) % 5 + 1]
		seg(L, p[1], p[2], q[1], q[2])
	end
	ellipse(L, 0, 0, 0.34, 0.34, 12, 0.8)
	local d = math.rad(8)
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		local tx, ty = 1.32 * math.cos(a), 1.32 * math.sin(a)
		seg(L, math.cos(a - d), math.sin(a - d), tx, ty)
		seg(L, tx, ty, math.cos(a + d), math.sin(a + d))
		local b = a + math.rad(36)
		Fx.put(L, FIG.flame, 0.62 * math.cos(b), 0.62 * math.sin(b), 0.1, b - math.pi / 2)
	end
end

Fx.GROUND.Gato = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.9, 0.9, n, 0.7)
	ellipse(L, 0, 0, 0.42, 0.42, 12, 0.8)
	Fx.put(L, FIG.paw, 0, 0, 0.26, 0)
	for k = 0, 5 do
		local a = math.rad(60 * k + 30)
		local x, y = 0.68 * math.cos(a), 0.68 * math.sin(a)
		if k % 2 == 0 then
			Fx.put(L, FIG.paw, x, y, 0.15, a - math.pi / 2)
		else
			Fx.put(L, FIG.moon, x, y, 0.14, a)
		end
	end
end

Fx.GROUND.Cute = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.9, 0.9, n, 0.7)
	ellipse(L, 0, 0, 0.5, 0.5, 14, 0.7)
	for k = 0, 9 do
		local a = math.rad(36 * k + 18)
		Fx.put(L, k % 2 == 0 and FIG.heart or FIG.star5, 0.72 * math.cos(a), 0.72 * math.sin(a), 0.13, a - math.pi / 2)
	end
	Fx.put(L, FIG.heart, 0, 0, 0.36, 0)
end

Fx.def("ground", {
	title = "Ground Circle", sub = "Un circulo decorativo bajo tus pies", short = "circulo",
	world = true, animLabel = "Girar circulo",
	sliders = {{key = "spin", label = "Velocidad de giro", min = 0, max = 3, def = 1, live = true}},
	build = function(env)
		local part = fxPart(env.folder, nil, CFrame.new(0, -500, 0))
		local L = newL()
		local fn = Fx.GROUND[env.s.model] or Fx.GROUND.Angel
		fn(L, env.e.nSeg)
		Fx.draw(env, part, L, 3.4 * env.s.size, nil, 0.3, 0.06)
		local y = groundAt(env.root.Position, env.char).Y
		local spin, tick = 0, 0
		env.upd[#env.upd + 1] = function(dt, now)
			tick = tick + 1
			local rp = env.root.Position
			if tick % 2 == 1 then y = y + (groundAt(rp, env.char).Y - y) * 0.5 end
			if env.s.anim then spin = spin + dt * env.s.spin * 0.6 end
			part.CFrame = Fx.flat(Vector3.new(rp.X, y + 0.05, rp.Z), nil, spin)
		end
	end,
})

---------------------------------------------------------------------------
-- 4) Energy Pulse: anillos que se expanden desde los pies (piscina de anillos)
---------------------------------------------------------------------------
Fx.PULSE = {}

Fx.PULSE.Angel = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.94, 0.94, n, 0.6)
	for k = 0, 7 do
		local a = math.rad(45 * k)
		Fx.put(L, FIG.star4, math.cos(a), math.sin(a), 0.12, 0)
	end
end

Fx.PULSE.Abeja = function(L, n)
	ellipse(L, 0, 0, 1, 1, 6)
	ellipse(L, 0, 0, 0.9, 0.9, 6, 0.6)
	for k = 0, 5 do
		local a = math.rad(60 * k)
		ellipse(L, math.cos(a), math.sin(a), 0.14, 0.14, 6)
	end
end

Fx.PULSE.Demonio = function(L, n)
	local pts = {}
	for k = 0, 23 do
		local a = math.rad(15 * k)
		local r = k % 2 == 0 and 1 or 0.82
		pts[#pts + 1] = {r * math.cos(a), r * math.sin(a)}
	end
	poly(L, pts, true)
	ellipse(L, 0, 0, 0.7, 0.7, n, 0.6)
end

Fx.PULSE.Gato = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	for k = 0, 5 do
		local a = math.rad(60 * k + 30)
		Fx.put(L, FIG.paw, math.cos(a), math.sin(a), 0.15, a - math.pi / 2)
	end
end

Fx.PULSE.Cute = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.92, 0.92, n, 0.6)
	for k = 0, 5 do
		local a = math.rad(60 * k + 30)
		Fx.put(L, FIG.heart, math.cos(a), math.sin(a), 0.14, 0)
	end
end

Fx.def("pulse", {
	title = "Energy Pulse", sub = "Ondas que se expanden periodicamente", short = "pulso",
	world = true, size = 1,
	sliders = {{key = "interval", label = "Tiempo entre ondas (s)", min = 1, max = 6, def = 2.5, live = true}},
	build = function(env)
		local fn = Fx.PULSE[env.s.model] or Fx.PULSE.Angel
		local dur = 1.8
		local count = env.e.density >= 1 and 3 or (env.e.density >= 0.6 and 2 or 1)
		local R = {}
		for i = 1, count do
			local o = Fx.floater(env, fn, 6 * env.s.size, 0.25, 0.06)
			o.thr = 0.004
			o.scale(0.05)
			o.active = false
			o.beams = {}
			for _, ch in ipairs(o.part:GetChildren()) do
				if ch:IsA("Beam") then o.beams[#o.beams + 1] = {ch, ch.Width0, ch.Width1} end
			end
			R[i] = o
		end
		local last = -1e9
		env.upd[#env.upd + 1] = function(dt, now)
			if now - last >= env.s.interval then
				for _, o in ipairs(R) do
					if not o.active then
						last = now
						o.active = true
						o.born = now
						o.part.CFrame = Fx.flat(groundAt(env.root.Position, env.char) + Vector3.new(0, 0.06, 0))
						break
					end
				end
			end
			for _, o in ipairs(R) do
				if o.active then
					local p = (now - o.born) / dur
					if p >= 1 then
						o.active = false
						o.part.CFrame = CFrame.new(0, -500, 0)
						o.scale(0.05)
					else
						o.scale(0.1 + 0.9 * (1 - (1 - p) * (1 - p)))
						local w = 1 - p * p
						for _, b in ipairs(o.beams) do
							b[1].Width0 = b[2] * w
							b[1].Width1 = b[3] * w
						end
					end
				end
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 5) Royal Crown: corona flotante (3D de lineas) sobre la cabeza
-- Coordenadas en studs relativas a la cabeza; +Y arriba, el frente es -Z.
---------------------------------------------------------------------------
Fx.CROWN = {}

-- Punto de un anillo de radio r, angulo a y altura y
function Fx.rp(r, a, y) return {r * math.cos(a), y, r * math.sin(a)} end

Fx.CROWN.Angel = function(L, n)
	local r = 0.8
	Fx.ring3(L, 0, 0, 0, r, r, n)
	Fx.ring3(L, 0, 0.14, 0, r, r, n, 0.7)
	local sp = {}
	for k = 0, 6 do
		local a = k * 2 * math.pi / 7
		local c, s = math.cos(a), math.sin(a)
		local h = k % 2 == 0 and 0.95 or 0.6
		local d = 0.16 / r
		local tip = {r * c, 0.14 + h, r * s}
		Fx.poly3(L, {Fx.rp(r, a - d, 0.14), tip, Fx.rp(r, a + d, 0.14)}, false)
		if k % 2 == 0 then
			local o = Vector3.new(r * c, 0.14 + h + 0.14, r * s)
			Fx.embed(L, FIG.star4, o, Vector3.new(-s, 0, c), Vector3.new(0, 1, 0), 0.11)
			sp[#sp + 1] = {o.X, o.Y, o.Z}
		end
	end
	return sp
end

Fx.CROWN.Abeja = function(L, n)
	local r = 0.8
	Fx.ring3(L, 0, 0, 0, r, r, n)
	Fx.ring3(L, 0, 0.14, 0, r, r, n, 0.7)
	local sp = {}
	for k = 0, 4 do
		local a = k * 2 * math.pi / 5
		local c, s = math.cos(a), math.sin(a)
		local d = 0.2 / r
		local h = k % 2 == 0 and 0.8 or 0.55
		local tx, ty, tz = r * c, 0.14 + h, r * s
		Fx.poly3(L, {Fx.rp(r, a - d, 0.14), {tx, ty, tz}, Fx.rp(r, a + d, 0.14)}, false)
		Fx.ring3(L, tx, ty + 0.1, tz, 0.11, 0.11, 6)
		sp[#sp + 1] = {tx, ty + 0.1, tz}
	end
	return sp
end

Fx.CROWN.Demonio = function(L, n)
	local r = 0.8
	Fx.ring3(L, 0, 0, 0, r, r, n)
	Fx.ring3(L, 0, 0.12, 0, r, r, n, 0.7)
	local sp = {}
	for _, m in ipairs({-1, 1}) do
		local outer, inner = {}, {}
		for i = 0, 8 do
			local u = i / 8
			local cx = m * (0.7 + 0.5 * math.sin(u * 2.0))
			local cy = 0.12 + 1.35 * u ^ 1.1
			local w = 0.15 * (1 - u) + 0.01
			outer[#outer + 1] = {cx + m * w, cy, 0}
			inner[#inner + 1] = {cx - m * w, cy, 0}
		end
		Fx.poly3(L, outer, false)
		Fx.poly3(L, inner, false)
		Fx.seg3(L, outer[1][1], outer[1][2], 0, inner[1][1], inner[1][2], 0)
		sp[#sp + 1] = {outer[9][1], outer[9][2], 0}
	end
	for _, it in ipairs({{-math.pi / 2, 0.7}, {-math.pi / 2 + 0.6, 0.45}, {-math.pi / 2 - 0.6, 0.45}}) do
		local c, s = math.cos(it[1]), math.sin(it[1])
		Fx.spike(L, Vector3.new(r * c, 0.12, r * s), Vector3.new(0.2 * c, 1, 0.2 * s), it[2], 0.12)
	end
	return sp
end

Fx.CROWN.Gato = function(L, n)
	local r = 0.8
	Fx.ring3(L, 0, 0, 0, r, r, n)
	Fx.ring3(L, 0, 0.12, 0, r, r, n, 0.7)
	for _, m in ipairs({-1, 1}) do
		local a = -math.pi / 2 + m * 0.9
		local c, s = math.cos(a), math.sin(a)
		local bx, bz = r * c, r * s
		local t = Vector3.new(-s, 0, c)
		local b1 = Vector3.new(bx, 0.12, bz) - t * 0.26
		local b2 = Vector3.new(bx, 0.12, bz) + t * 0.26
		Fx.poly3(L, {{b1.X, b1.Y, b1.Z}, {bx * 1.1, 0.97, bz * 1.1}, {b2.X, b2.Y, b2.Z}}, false)
		local i1, i2 = b1 + t * 0.09, b2 - t * 0.09
		Fx.poly3(L, {{i1.X, 0.14, i1.Z}, {bx * 1.08, 0.72, bz * 1.08}, {i2.X, 0.14, i2.Z}}, false)
	end
end

Fx.CROWN.Cute = function(L, n)
	local r = 0.8
	Fx.ring3(L, 0, 0, 0, r, r, n)
	Fx.ring3(L, 0, 0.12, 0, r, r, n, 0.7)
	local sp = {}
	for k = 0, 4 do
		local a = k * 2 * math.pi / 5
		local c, s = math.cos(a), math.sin(a)
		local o = Vector3.new(r * c, 0.48, r * s)
		Fx.embed(L, FIG.heart, o, Vector3.new(-s, 0, c), Vector3.new(0, 1, 0), 0.36)
		sp[#sp + 1] = {o.X, o.Y + 0.4, o.Z}
	end
	return sp
end

Fx.def("crown", {
	title = "Royal Crown", sub = "Una corona flotante sobre la cabeza", short = "corona",
	animLabel = "Flotar y girar",
	sliders = {{key = "height", label = "Altura sobre la cabeza", min = 0.2, max = 2, def = 0.8, live = true}},
	build = function(env)
		local head = env.char:FindFirstChild("Head")
		if not head then error("sin cabeza") end
		local model = env.s.model
		local root, weld = makeRoot(env.folder, head, CFrame.new(0, 1, 0))
		local L = newL3()
		local sp = (Fx.CROWN[model] or Fx.CROWN.Angel)(L, env.e.nSeg)
		Fx.draw(env, root, L, env.s.size, sp, 0.16, 0.05)
		local spinRate = (model == "Angel" and 0.6) or (model == "Abeja" and 0.4) or 0
		local half = head.Size.Y / 2
		env.upd[#env.upd + 1] = function(dt, now)
			local bob = env.s.anim and math.sin(now * 1.8) * 0.07 or 0
			local spin = env.s.anim and now * spinRate or 0
			weld.C0 = CFrame.new(0, half + env.s.height + bob, 0) * CFrame.Angles(0, spin, 0)
		end
	end,
})

---------------------------------------------------------------------------
-- 12) Hats: accesorios pegados a la cabeza; cada modelo arma sus piezas y animaciones
---------------------------------------------------------------------------
Fx.HATS = {}

-- Angel: corona de espinas (dos hilos trenzados con espinas)
Fx.HATS.Angel = function(env, head)
	local half = head.Size.Y / 2
	local root = makeRoot(env.folder, head, CFrame.new(0, half + 0.02, 0))
	local L = newL3()
	local r, n = 0.72, 36
	local A, B = {}, {}
	for i = 0, n do
		local a = i * 2 * math.pi / n
		A[#A + 1] = {r * math.cos(a), 0.07 * math.sin(a * 4), r * math.sin(a)}
		B[#B + 1] = {(r + 0.04) * math.cos(a), -0.07 * math.sin(a * 4), (r + 0.04) * math.sin(a)}
	end
	Fx.poly3(L, A, false)
	Fx.poly3(L, B, false)
	local sp = {}
	for i = 0, 11 do
		local a = i * 2 * math.pi / 12
		local c, s = math.cos(a), math.sin(a)
		local p = Vector3.new((r + 0.02) * c, 0, (r + 0.02) * s)
		local up = i % 2 == 0
		local dir = Vector3.new(c * 0.7, up and 1 or -0.3, s * 0.7)
		Fx.spike(L, p, dir, up and 0.32 or 0.2, 0.05)
		if up and i % 4 == 0 then sp[#sp + 1] = {p.X, 0.32, p.Z} end
	end
	Fx.draw(env, root, L, env.s.size, sp, 0.1, 0.035)
end

-- Abeja: dos antenas con bulbo que se balancean
Fx.HATS.Abeja = function(env, head)
	local half = head.Size.Y / 2
	local welds = {}
	for _, m in ipairs({-1, 1}) do
		local root, weld = makeRoot(env.folder, head, CFrame.new(m * 0.3, half, -0.1))
		welds[m] = weld
		local L = newL3()
		local pts = {}
		for i = 0, 10 do
			local u = i / 10
			pts[#pts + 1] = {m * 0.6 * u ^ 1.3, 1.2 * u ^ 0.85, 0}
		end
		Fx.poly3(L, pts, false)
		local tip = pts[#pts]
		Fx.ring3(L, tip[1], tip[2], 0, 0.12, 0.12, 8)
		Fx.ringX(L, tip[1], tip[2], 0.12, 8)
		Fx.draw(env, root, L, env.s.size, {{tip[1], tip[2] + 0.1, 0}}, 0.1, 0.035)
	end
	env.upd[#env.upd + 1] = function(dt, now)
		for _, m in ipairs({-1, 1}) do
			local sway = env.s.anim and math.sin(now * 2.2 + m) * 0.12 or 0
			local side = env.s.anim and m * 0.12 * math.sin(now * 1.7) or 0
			welds[m].C0 = CFrame.new(m * 0.3, half, -0.1) * CFrame.Angles(-0.35 + sway, 0, side)
		end
	end
end

-- Demonio: dos cuernos curvos
Fx.HATS.Demonio = function(env, head)
	local half = head.Size.Y / 2
	for _, m in ipairs({-1, 1}) do
		local root = makeRoot(env.folder, head, CFrame.new(m * 0.45, half - 0.05, -0.05) * CFrame.Angles(0, 0, -m * 0.25))
		local L = newL3()
		local outer, inner = {}, {}
		for i = 0, 8 do
			local u = i / 8
			local cx = m * 0.5 * math.sin(u * 1.9)
			local cy = 1.3 * u
			local w = 0.14 * (1 - u) + 0.01
			outer[#outer + 1] = {cx + m * w, cy, 0}
			inner[#inner + 1] = {cx - m * w, cy, 0}
		end
		Fx.poly3(L, outer, false)
		Fx.poly3(L, inner, false)
		Fx.seg3(L, outer[1][1], 0, 0, inner[1][1], 0, 0)
		for _, idx in ipairs({3, 5}) do
			Fx.seg3(L, outer[idx][1], outer[idx][2], 0, inner[idx][1], inner[idx][2], 0, 0.7)
		end
		Fx.draw(env, root, L, env.s.size, {{outer[9][1], outer[9][2], 0}}, 0.12, 0.04)
	end
end

-- Gato: dos orejas con capa doble; se mueven de vez en cuando
Fx.HATS.Gato = function(env, head)
	local half = head.Size.Y / 2
	local welds = {}
	for _, m in ipairs({-1, 1}) do
		local root, weld = makeRoot(env.folder, head, CFrame.new(m * 0.5, half - 0.05, -0.05))
		welds[m] = weld
		local L = newL3()
		local layers = {}
		for zi, z in ipairs({-0.07, 0.07}) do
			local pts = {{-0.3, 0, z}, {m * 0.12, 0.85, z}, {0.3, 0, z}}
			Fx.poly3(L, pts, true)
			layers[zi] = pts
		end
		for i = 1, 3 do
			local a, b = layers[1][i], layers[2][i]
			Fx.seg3(L, a[1], a[2], a[3], b[1], b[2], b[3])
		end
		Fx.poly3(L, {{-0.17, 0.04, -0.07}, {m * 0.1, 0.6, -0.07}, {0.17, 0.04, -0.07}}, true, 0.8)
		Fx.draw(env, root, L, env.s.size, nil, 0.1, 0.035)
	end
	env.upd[#env.upd + 1] = function(dt, now)
		for _, m in ipairs({-1, 1}) do
			local tw = env.s.anim and (math.max(0, math.sin(now * 1.3 + m * 2)) ^ 24) * 0.35 or 0
			welds[m].C0 = CFrame.new(m * 0.5, half - 0.05, -0.05) * CFrame.Angles(0, 0, -m * (0.15 + tw))
		end
	end
end

-- Cute: una paleta (palito + espiral) pegada al costado de la cabeza
Fx.HATS.Cute = function(env, head)
	local half = head.Size.Y / 2
	local root = makeRoot(env.folder, head,
		CFrame.new(0.55, half - 0.1, -0.15) * CFrame.Angles(0, math.rad(-25), math.rad(-30)))
	local L = newL()
	seg(L, 0, 0, 0, 0.85)
	ellipse(L, 0, 1.35, 0.5, 0.5, 14)
	local pts = {}
	for i = 0, 28 do
		local t = i / 28
		local a = t * 6 * math.pi
		local r = 0.06 + 0.4 * t
		pts[#pts + 1] = {r * math.cos(a), 1.35 + r * math.sin(a)}
	end
	poly(L, pts, false, 0.8)
	Fx.put(L, FIG.star4, 0.62, 1.9, 0.12, 0)
	Fx.draw(env, root, L, env.s.size, {{0.62, 1.9}}, 0.1, 0.035)
end

Fx.def("hats", {
	title = "Hats", sub = "Accesorios para la cabeza segun el estilo", short = "sombrero",
	animLabel = "Animacion (antenas y orejas)",
	build = function(env)
		local head = env.char:FindFirstChild("Head")
		if not head then error("sin cabeza") end
		local fn = Fx.HATS[env.s.model] or Fx.HATS.Angel
		fn(env, head)
	end,
})

---------------------------------------------------------------------------
-- 6) Magic Ribbons: cintas (Trail) que orbitan el cuerpo en espiral
-- speed = giro, r = radio (rv = variacion, rf = frecuencia), y/amp/vf = altura y vaiven,
-- life = largo de la cinta, head = figura que lidera la cinta
---------------------------------------------------------------------------
Fx.RIB = {
	Angel = {speed = 1.0, r = 1.9, rv = 0.15, rf = 1.1, y = 0.1, amp = 1.5, vf = 1.3, life = 1.5, width = 0.5, head = "star4"},
	Abeja = {speed = 2.0, r = 1.8, rv = 0.3, rf = 3.0, y = 0.1, amp = 1.2, vf = 3.2, life = 0.9, width = 0.4, head = "hex"},
	Demonio = {speed = 1.7, r = 1.9, rv = 0.25, rf = 2.2, y = 0.1, amp = 1.6, vf = 2.0, life = 1.1, width = 0.45, head = "flame", jag = 0.35},
	Gato = {speed = 0.8, r = 2.3, rv = 0.2, rf = 0.9, y = 0.0, amp = 1.3, vf = 1.0, life = 1.9, width = 0.5, head = "bell"},
	Cute = {speed = 1.2, r = 2.0, rv = 0.2, rf = 1.6, y = 0.1, amp = 1.2, vf = 2.4, life = 1.4, width = 0.5, head = "heart", bounce = true},
}

Fx.def("ribbons", {
	world = true,
	title = "Magic Ribbons", sub = "Cintas animadas que rodean el cuerpo", short = "cintas",
	sliders = {
		{key = "count", label = "Cantidad de cintas", min = 1, max = 4, def = 3},
		{key = "speed", label = "Velocidad", min = 0.3, max = 2.5, def = 1, live = true},
	},
	build = function(env)
		local st = Fx.RIB[env.s.model] or Fx.RIB.Angel
		local e, pal, size = env.e, env.pal, env.s.size
		local n = math.max(1, math.floor(env.s.count * e.density + 0.5))
		local R = {}
		for i = 1, n do
			local part = fxPart(env.folder, nil, env.root.CFrame)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position = Vector3.new(0, st.width / 2 * size, 0)
			a1.Position = Vector3.new(0, -st.width / 2 * size, 0)
			a0.Parent, a1.Parent = part, part
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = st.life * (e.density < 1 and 0.7 or 1)
			tr.MinLength = 0.04
			tr.FaceCamera = true
			tr.LightEmission = pal.lineEm > 0 and 1 or 0.35
			tr.LightInfluence = 0
			tr.Color = ColorSequence.new(pal.glow, pal.line)
			tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
			tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15)})
			tr.Parent = part
			env.ctx.beams = env.ctx.beams + 1
			local head = Fx.floater(env, FIG[st.head], 0.22 * size, 0.08, 0.03)
			R[i] = {part = part, head = head, ph = (i - 1) / n * 2 * math.pi}
		end
		env.upd[#env.upd + 1] = function(dt, now)
			local rp = env.root.Position
			local sp = env.s.speed
			for i, o in ipairs(R) do
				local th = o.ph + now * st.speed * sp
				local r = st.r * size * (1 + st.rv * math.sin(now * st.rf + i))
				if st.jag then r = r + st.jag * (math.sin(now * 9 + i * 2) > 0 and 1 or -1) end
				local h = st.amp * math.sin(now * st.vf * sp + o.ph)
				if st.bounce then h = st.amp * (math.abs(math.sin(now * st.vf * sp + o.ph)) * 1.6 - 0.8) end
				local pos = rp + Vector3.new(math.cos(th) * r, st.y + h, math.sin(th) * r)
				o.part.CFrame = CFrame.new(pos)
				o.head.scale(math.max(0.05, env.k))
				Fx.face(o.head.part, pos)
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 7) Back Swords: dos espadas cruzadas tras la espalda (figura 2D, hoja hacia +Y, empunadura en 0,0)
-- Aparecen deslizandose desde el torso, flotan suavemente y se guardan al apagar (exit).
-- Los constructores reciben m (-1 izquierda, 1 derecha) para espejar lo que sea asimetrico.
---------------------------------------------------------------------------
Fx.SWORD = {}

Fx.SWORD.Angel = function(L, n, m)
	poly(L, {{-0.12, 0.45}, {-0.1, 2.0}, {0, 2.55}, {0.1, 2.0}, {0.12, 0.45}}, true)
	seg(L, 0, 0.5, 0, 2.3, 0.7)
	poly(L, {{-0.9, 0.55}, {-0.45, 0.4}, {0.45, 0.4}, {0.9, 0.55}, {0.45, 0.28}, {-0.45, 0.28}}, true)
	seg(L, -0.9, 0.55, -1.0, 0.9)
	seg(L, 0.9, 0.55, 1.0, 0.9)
	poly(L, {{-0.07, 0.28}, {-0.07, -0.3}, {0.07, -0.3}, {0.07, 0.28}}, true)
	ellipse(L, 0, -0.42, 0.13, 0.13, 8)
	ellipse(L, 0, 0.34, 0.06, 0.06, 6)
	return {{0, 2.55}, {-1.0, 0.9}, {1.0, 0.9}}
end

Fx.SWORD.Abeja = function(L, n, m)
	poly(L, {{-0.16, 0.45}, {-0.05, 2.2}, {0, 2.6}, {0.05, 2.2}, {0.16, 0.45}}, true)
	for _, y in ipairs({1.35, 1.85}) do
		for _, s in ipairs({-1, 1}) do
			poly(L, {{s * 0.1, y}, {s * 0.3, y - 0.18}, {s * 0.09, y - 0.28}}, false)
		end
	end
	ellipse(L, 0, 0.95, 0.1, 0.1, 6)
	ellipse(L, 0, 0.7, 0.1, 0.1, 6)
	ellipse(L, 0, 0.4, 0.42, 0.42, 6)
	poly(L, {{-0.07, 0.0}, {-0.07, -0.3}, {0.07, -0.3}, {0.07, 0.0}}, true)
	ellipse(L, 0, -0.45, 0.14, 0.14, 6)
	return {{0, 2.6}}
end

Fx.SWORD.Demonio = function(L, n, m)
	poly(L, {{-0.14, 0.45}, {-0.3, 0.9}, {-0.12, 1.2}, {-0.34, 1.7}, {-0.1, 2.0}, {0, 2.65},
		{0.08, 2.1}, {0.3, 1.8}, {0.1, 1.3}, {0.26, 1.0}, {0.14, 0.45}}, true)
	poly(L, {{0, 0.5}, {0.06, 1.0}, {-0.06, 1.5}, {0.05, 2.0}}, false, 0.8)
	for _, s in ipairs({-1, 1}) do
		poly(L, {{s * 0.1, 0.4}, {s * 0.5, 0.3}, {s * 0.9, 0.7}, {s * 0.62, 0.18}, {s * 0.1, 0.26}}, false)
	end
	poly(L, {{-0.07, 0.26}, {-0.07, -0.3}, {0.07, -0.3}, {0.07, 0.26}}, true)
	for _, y in ipairs({0.1, -0.1}) do seg(L, -0.08, y, 0.08, y - 0.06, 0.8) end
	poly(L, {{-0.12, -0.3}, {0, -0.7}, {0.12, -0.3}}, true)
	return {{0, 2.65}, {-0.9, 0.7}, {0.9, 0.7}}
end

Fx.SWORD.Gato = function(L, n, m)
	local left, right = {}, {}
	for i = 0, 10 do
		local u = i / 10
		local cx = m * 0.5 * u ^ 1.6
		local cy = 0.45 + 2.1 * u
		local w = 0.17 * (1 - u * u) + 0.01
		left[#left + 1] = {cx - w, cy}
		right[#right + 1] = {cx + w, cy}
	end
	poly(L, left, false)
	poly(L, right, false)
	seg(L, left[1][1], left[1][2], right[1][1], right[1][2])
	ellipse(L, 0, 0.36, 0.38, 0.1, 8)
	poly(L, {{-0.07, 0.26}, {-0.07, -0.25}, {0.07, -0.25}, {0.07, 0.26}}, true)
	Fx.put(L, FIG.paw, 0, -0.55, 0.2, 0)
	return {{left[11][1], left[11][2]}}
end

Fx.SWORD.Cute = function(L, n, m)
	poly(L, {{0, 0.45}, {-0.28, 1.1}, {0, 2.55}, {0.28, 1.1}}, true)
	seg(L, 0, 0.45, 0, 2.55, 0.7)
	seg(L, -0.28, 1.1, 0.28, 1.1, 0.7)
	seg(L, -0.28, 1.1, 0, 1.85, 0.6)
	seg(L, 0.28, 1.1, 0, 1.85, 0.6)
	Fx.put(L, FIG.heart, 0, 0.36, 0.3, 0)
	poly(L, {{-0.07, 0.15}, {-0.07, -0.3}, {0.07, -0.3}, {0.07, 0.15}}, true)
	Fx.put(L, FIG.candy, 0, -0.55, 0.22, 0)
	return {{0, 2.55}, {0, 1.1}}
end

Fx.def("swords", {
	title = "Back Swords", sub = "Dos espadas cruzadas flotando tras tu espalda", short = "espadas",
	animLabel = "Flotar y animar", exit = 0.4,
	build = function(env)
		local torso = env.char:FindFirstChild(env.rig.torso)
		if not torso then error("sin torso") end
		local fn = Fx.SWORD[env.s.model] or Fx.SWORD.Angel
		local zb = torso.Size.Z / 2 + 0.3
		local W = {}
		for _, m in ipairs({-1, 1}) do
			local root, weld = makeRoot(env.folder, torso, CFrame.new(0, 0, zb))
			local L = newL()
			local sp = fn(L, env.e.nSeg, m)
			Fx.draw(env, root, L, env.s.size, sp, 0.14, 0.045)
			W[m] = weld
		end
		env.upd[#env.upd + 1] = function(dt, now)
			local k = env.k
			for _, m in ipairs({-1, 1}) do
				local bob = env.s.anim and math.sin(now * 1.6 + m) * 0.09 or 0
				local sway = env.s.anim and math.sin(now * 1.1 + m * 1.7) * 0.05 or 0
				W[m].C0 = CFrame.new(m * 0.55 * k, -0.55 + 0.35 * (1 - k) + bob, zb * (0.5 + 0.5 * k) + 0.2 * k)
					* CFrame.Angles(0, 0, m * (math.rad(35) * k + sway))
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 8) Shoulder Guards: dos placas flotantes sobre los hombros (figura 2D de unos 1.4 studs)
---------------------------------------------------------------------------
Fx.SHOULDER = {}

Fx.SHOULDER.Angel = function(L, n)
	local pts = {{-0.7, -0.1}, {-0.5, 0.45}, {0, 0.7}, {0.5, 0.45}, {0.7, -0.1}, {0.35, -0.35}, {-0.35, -0.35}}
	poly(L, pts, true)
	local inner = {}
	for i, p in ipairs(pts) do inner[i] = {p[1] * 0.72, p[2] * 0.72 + 0.04} end
	poly(L, inner, true, 0.7)
	Fx.put(L, FIG.feather, -0.5, 0.7, 0.4, 0.6)
	Fx.put(L, FIG.feather, 0, 0.98, 0.45, 0)
	Fx.put(L, FIG.feather, 0.5, 0.7, 0.4, -0.6)
	Fx.put(L, FIG.star4, 0, 0.05, 0.14, 0)
	return {{0, 1.4}}
end

Fx.SHOULDER.Abeja = function(L, n)
	ellipse(L, 0, 0, 0.7, 0.7, 6)
	ellipse(L, 0, 0, 0.52, 0.52, 6, 0.7)
	ellipse(L, 0, 0, 0.22, 0.22, 6)
	poly(L, {{-0.35, 0.6}, {-0.42, 1.0}, {-0.16, 0.82}, {0, 1.12}, {0.16, 0.82}, {0.42, 1.0}, {0.35, 0.6}}, false)
	return {{0, 1.12}}
end

Fx.SHOULDER.Demonio = function(L, n)
	ellipse(L, 0, 0, 0.65, 0.65, n)
	ellipse(L, 0, 0, 0.55, 0.55, n, 0.7)
	local v = {}
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		v[k + 1] = {0.55 * math.cos(a), 0.55 * math.sin(a)}
	end
	for k = 0, 4 do
		local p, q = v[k + 1], v[(k + 2) % 5 + 1]
		seg(L, p[1], p[2], q[1], q[2])
	end
	local d = 0.12
	for _, deg in ipairs({90, 50, 130}) do
		local a = math.rad(deg)
		local len = deg == 90 and 0.7 or 0.5
		poly(L, {{0.65 * math.cos(a - d), 0.65 * math.sin(a - d)}, {(0.65 + len) * math.cos(a), (0.65 + len) * math.sin(a)},
			{0.65 * math.cos(a + d), 0.65 * math.sin(a + d)}}, false)
	end
	return {{0, 1.35}}
end

Fx.SHOULDER.Gato = function(L, n)
	Fx.put(L, FIG.catface, 0, 0, 0.8, 0)
	return {{-0.5, 0.76}, {0.5, 0.76}}
end

Fx.SHOULDER.Cute = function(L, n)
	Fx.put(L, FIG.candy, 0, 0, 0.85, 0)
	Fx.put(L, FIG.star4, 0.62, 0.55, 0.16, 0)
	Fx.put(L, FIG.heart, -0.5, 0.55, 0.14, 0)
	return {{0.62, 0.55}}
end

Fx.def("shoulders", {
	title = "Shoulder Guards", sub = "Placas flotantes sobre los hombros", short = "hombreras",
	animLabel = "Flotar",
	sliders = {{key = "height", label = "Altura de las placas", min = 0.5, max = 1.8, def = 1.1, live = true}},
	build = function(env)
		local torso = env.char:FindFirstChild(env.rig.torso)
		if not torso then error("sin torso") end
		local fn = Fx.SHOULDER[env.s.model] or Fx.SHOULDER.Angel
		local xo = torso.Size.X / 2 + 0.2
		local W = {}
		for _, m in ipairs({-1, 1}) do
			local root, weld = makeRoot(env.folder, torso, CFrame.new(m * xo, 1, 0))
			local L = newL()
			local sp = fn(L, env.e.nSeg)
			Fx.draw(env, root, L, env.s.size, sp, 0.14, 0.045)
			W[m] = weld
		end
		env.upd[#env.upd + 1] = function(dt, now)
			for _, m in ipairs({-1, 1}) do
				local bob = env.s.anim and math.sin(now * 1.7 + m * 1.3) * 0.07 or 0
				W[m].C0 = CFrame.new(m * xo, env.s.height - 0.1 + bob, 0)
					* CFrame.Angles(0, m * math.rad(55), 0) * CFrame.Angles(0, 0, -m * 0.2)
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 9) Floating Shields: paneles que orbitan mirando hacia afuera (figura 2D de radio ~1)
-- Cute: ademas de las lineas lleva una burbuja translucida.
---------------------------------------------------------------------------
Fx.SHIELD = {}

Fx.SHIELD.Angel = function(L, n)
	local pts = {{0, -1}, {0.55, -0.45}, {0.5, 0.45}, {0, 0.75}, {-0.5, 0.45}, {-0.55, -0.45}}
	poly(L, pts, true)
	local inner = {}
	for i, p in ipairs(pts) do inner[i] = {p[1] * 0.74, p[2] * 0.74 - 0.02} end
	poly(L, inner, true, 0.7)
	Fx.put(L, FIG.star4, 0, 0, 0.2, 0)
	for _, m in ipairs({-1, 1}) do
		Fx.put(L, FIG.feather, m * 0.85, 0.35, 0.5, -m * 1.2)
		Fx.put(L, FIG.feather, m * 0.95, -0.08, 0.46, -m * 1.6)
		Fx.put(L, FIG.feather, m * 0.82, -0.45, 0.42, -m * 2.0)
	end
	return {{-1.4, 0.5}, {1.4, 0.5}}
end

Fx.SHIELD.Abeja = function(L, n)
	local h = 0.34
	ellipse(L, 0, 0, h, h, 6)
	for k = 0, 5 do
		local a = math.rad(30 + 60 * k)
		ellipse(L, math.sqrt(3) * h * math.cos(a), math.sqrt(3) * h * math.sin(a), h, h, 6)
	end
	return {{0.9, 0.5}}
end

Fx.SHIELD.Demonio = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	ellipse(L, 0, 0, 0.86, 0.86, n, 0.7)
	local v = {}
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		v[k + 1] = {0.86 * math.cos(a), 0.86 * math.sin(a)}
	end
	for k = 0, 4 do
		local p, q = v[k + 1], v[(k + 2) % 5 + 1]
		seg(L, p[1], p[2], q[1], q[2])
	end
	local d = 0.12
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		poly(L, {{math.cos(a - d), math.sin(a - d)}, {1.28 * math.cos(a), 1.28 * math.sin(a)}, {math.cos(a + d), math.sin(a + d)}}, false)
	end
	return {{0, 1.28}}
end

Fx.SHIELD.Gato = function(L, n)
	ellipse(L, 0, 0, 1, 1, 6)
	ellipse(L, 0, 0, 0.88, 0.88, 6, 0.7)
	Fx.put(L, FIG.paw, 0, 0, 0.42, 0)
	Fx.put(L, FIG.star4, 0, 0.72, 0.1, 0)
end

Fx.SHIELD.Cute = function(L, n)
	ellipse(L, 0, 0, 1, 1, n)
	arc(L, 0, 0, 0.72, 105, 165, 5)
	arc(L, 0, 0, 0.72, 190, 205, 2, 0.8)
	Fx.put(L, FIG.heart, 0, -0.05, 0.22, 0)
end

Fx.def("shields", {
	world = true,
	title = "Floating Shields", sub = "Paneles defensivos que giran lentamente", short = "escudos",
	animLabel = "Girar escudos",
	sliders = {
		{key = "count", label = "Cantidad de escudos", min = 1, max = 6, def = 3},
		{key = "radius", label = "Distancia", min = 2.5, max = 6, def = 3.6, live = true},
		{key = "speed", label = "Velocidad de giro", min = 0.2, max = 3, def = 1, live = true},
	},
	build = function(env)
		local fn = Fx.SHIELD[env.s.model] or Fx.SHIELD.Angel
		local n = math.max(1, math.floor(env.s.count * env.e.density + 0.5))
		local Sh = {}
		for i = 1, n do
			local part = fxPart(env.folder, nil, CFrame.new(0, -500, 0))
			local L = newL()
			local sp = fn(L, env.e.nSeg)
			Fx.draw(env, part, L, 0.9 * env.s.size, sp, 0.18, 0.055)
			if env.s.model == "Cute" then
				local d = 1.9 * env.s.size
				local ball = Instance.new("Part")
				ball.Name = "ShieldBubble"
				ball.Shape = Enum.PartType.Ball
				ball.Size = Vector3.new(d, d, d)
				ball.Material = Enum.Material.Neon
				ball.Color = env.pal.glow
				ball.Transparency = 0.82
				ball.CanCollide, ball.CanTouch, ball.CanQuery, ball.Massless, ball.CastShadow = false, false, false, true, false
				ball.CFrame = part.CFrame
				ball.Parent = env.folder
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = part, ball
				w.Parent = ball
			end
			Sh[i] = part
		end
		local ang = 0
		env.upd[#env.upd + 1] = function(dt, now)
			if env.s.anim then ang = ang + dt * 0.7 * env.s.speed end
			local rp = env.root.Position
			local r = env.s.radius * (0.3 + 0.7 * env.k)
			for i, part in ipairs(Sh) do
				local a = ang + (i - 1) * 2 * math.pi / #Sh
				local pos = rp + Vector3.new(math.cos(a) * r, 0.5 + math.sin(now * 1.4 + i) * 0.15, math.sin(a) * r)
				part.CFrame = CFrame.lookAt(pos, rp + Vector3.new(0, 0.5, 0))
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 10) Energy Armor: placas, bandas y puas pegadas a cada parte del cuerpo (listas 3D locales de la parte)
-- fn(L, clave, tamano): clave = torso, low, armL, armR, foreL, foreR, handL, handR, legL, legR, shinL, shinR, footL, footR
-- El frente de la pieza es -Z; el lado izquierdo del personaje es -X.
---------------------------------------------------------------------------
FIG.bow = function(L)
	ellipse(L, -0.55, 0, 0.5, 0.34, 10)
	ellipse(L, 0.55, 0, 0.5, 0.34, 10)
	ellipse(L, 0, 0, 0.13, 0.13, 6)
	poly(L, {{-0.05, -0.1}, {-0.35, -0.8}, {-0.1, -0.65}}, true)
	poly(L, {{0.05, -0.1}, {0.35, -0.8}, {0.1, -0.65}}, true)
end

-- Poligono en coordenadas normalizadas (u, v en -1..1) de la cara de la parte, a profundidad z
function Fx.uvpoly(L, sz, pts, z, closed, k)
	local out = {}
	for i, p in ipairs(pts) do out[i] = {p[1] * sz.X / 2 * (k or 1), p[2] * sz.Y / 2 * (k or 1), z} end
	Fx.poly3(L, out, closed)
end

-- Banda alrededor de la parte a la altura frac (fraccion de su alto, -0.5..0.5)
function Fx.band(L, sz, frac, grow, n)
	Fx.ring3(L, 0, frac * sz.Y, 0, sz.X / 2 + grow, sz.Z / 2 + grow, n or 14)
end

-- Figura 2D pegada a la cara frontal (-1) o trasera (1) de la parte
function Fx.onFace(L, fn, sz, face, x, y, s)
	local z = face * (sz.Z / 2 + 0.07)
	Fx.embed(L, fn, Vector3.new(x, y, z), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), s)
end

Fx.PLATE = {{-0.85, 0.8}, {-1.0, 0.2}, {-0.7, -0.75}, {0.7, -0.75}, {1.0, 0.2}, {0.85, 0.8}}

Fx.ARMOR = {}

Fx.ARMOR.Angel = function(L, name, sz)
	if name == "torso" then
		for _, face in ipairs({-1, 1}) do
			local z = face * (sz.Z / 2 + 0.07)
			Fx.uvpoly(L, sz, Fx.PLATE, z, true)
			Fx.uvpoly(L, sz, Fx.PLATE, z, true, 0.8)
		end
		Fx.onFace(L, FIG.star4, sz, -1, 0, 0.1 * sz.Y, 0.28)
		Fx.onFace(L, FIG.feather, sz, 1, 0, 0, 0.5)
		Fx.band(L, sz, 0.85, 0.06)
	elseif name == "low" then
		Fx.band(L, sz, 0.3, 0.06)
		Fx.band(L, sz, -0.3, 0.06)
	else
		Fx.band(L, sz, 0.3, 0.06)
		Fx.band(L, sz, 0.17, 0.06, 10)
	end
end

Fx.ARMOR.Abeja = function(L, name, sz)
	if name == "torso" then
		local plate = {{-0.9, 0.8}, {0, 1.0}, {0.9, 0.8}, {0.9, -0.6}, {0, -0.95}, {-0.9, -0.6}}
		for _, face in ipairs({-1, 1}) do
			local z = face * (sz.Z / 2 + 0.07)
			Fx.uvpoly(L, sz, plate, z, true)
			Fx.uvpoly(L, sz, plate, z, true, 0.82)
		end
		Fx.onFace(L, FIG.hex, sz, -1, 0, 0.25, 0.3)
		Fx.onFace(L, FIG.hex, sz, -1, -0.35, -0.15, 0.3)
		Fx.onFace(L, FIG.hex, sz, -1, 0.35, -0.15, 0.3)
		Fx.onFace(L, FIG.hex, sz, 1, 0, 0.05, 0.4)
		Fx.band(L, sz, 0.85, 0.06, 6)
	elseif name == "low" then
		Fx.band(L, sz, 0, 0.06, 6)
	else
		Fx.band(L, sz, 0.3, 0.06, 6)
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			Fx.ring3(L, (sz.X / 2 + 0.09) * math.cos(a), 0.3 * sz.Y, (sz.Z / 2 + 0.09) * math.sin(a), 0.07, 0.07, 6)
		end
	end
end

Fx.ARMOR.Demonio = function(L, name, sz)
	local side = name:sub(-1) == "L" and -1 or 1
	if name == "torso" then
		local plate = {{-1, 0.7}, {-0.8, -0.2}, {-0.5, -0.8}, {0, -1.0}, {0.5, -0.8}, {0.8, -0.2}, {1, 0.7}, {0.5, 0.9}, {0, 0.6}, {-0.5, 0.9}}
		for _, face in ipairs({-1, 1}) do
			Fx.uvpoly(L, sz, plate, face * (sz.Z / 2 + 0.07), true)
		end
		Fx.onFace(L, FIG.pentagram, sz, -1, 0, 0.05 * sz.Y, 0.4)
		Fx.onFace(L, function(T) ellipse(T, 0, 0, 1, 1, 12) end, sz, -1, 0, 0.05 * sz.Y, 0.4)
		for _, x in ipairs({-0.45, 0, 0.45}) do
			for _, y in ipairs({0.3, -0.1}) do
				Fx.spike(L, Vector3.new(x, y * sz.Y, sz.Z / 2 + 0.07), Vector3.new(0, 0.3, 1), 0.5, 0.12)
			end
		end
		Fx.band(L, sz, 0.85, 0.06)
	elseif name == "low" then
		Fx.band(L, sz, 0, 0.06)
	elseif name:find("^arm") or name:find("^fore") then
		Fx.band(L, sz, 0.3, 0.06)
		Fx.spike(L, Vector3.new(side * (sz.X / 2 + 0.03), sz.Y * 0.25, 0), Vector3.new(side, 0.35, 0), 0.55, 0.12)
		Fx.spike(L, Vector3.new(side * (sz.X / 2 + 0.03), -sz.Y * 0.15, 0), Vector3.new(side, 0.2, 0), 0.4, 0.1)
	elseif name:find("^leg") or name:find("^shin") then
		Fx.band(L, sz, 0.3, 0.06)
		Fx.spike(L, Vector3.new(0, 0.1 * sz.Y, -(sz.Z / 2 + 0.03)), Vector3.new(0, 0.25, -1), 0.45, 0.12)
	else
		Fx.band(L, sz, 0, 0.06)
	end
end

Fx.ARMOR.Gato = function(L, name, sz)
	if name == "torso" then
		for _, face in ipairs({-1, 1}) do
			local z = face * (sz.Z / 2 + 0.07)
			Fx.uvpoly(L, sz, Fx.PLATE, z, true)
		end
		Fx.onFace(L, FIG.catface, sz, -1, 0, 0, 0.62)
		Fx.onFace(L, FIG.paw, sz, 1, 0, 0, 0.4)
		Fx.band(L, sz, 0.85, 0.06)
	elseif name == "low" then
		Fx.band(L, sz, 0, 0.06)
	else
		Fx.band(L, sz, 0.3, 0.06)
		Fx.band(L, sz, 0.17, 0.06, 10)
		if name:find("^hand") or name:find("^foot") then return end
		local side = name:sub(-1) == "L" and -1 or 1
		Fx.embed(L, FIG.paw, Vector3.new(side * (sz.X / 2 + 0.07), -0.1 * sz.Y, 0),
			Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), 0.2)
	end
end

Fx.ARMOR.Cute = function(L, name, sz)
	if name == "torso" then
		for _, face in ipairs({-1, 1}) do
			local z = face * (sz.Z / 2 + 0.07)
			Fx.uvpoly(L, sz, Fx.PLATE, z, true, 0.92)
		end
		Fx.onFace(L, FIG.heart, sz, -1, 0, 0, 0.5)
		Fx.onFace(L, FIG.bow, sz, 1, 0, 0.1 * sz.Y, 0.4)
		Fx.band(L, sz, 0.85, 0.06)
	elseif name == "low" then
		Fx.band(L, sz, 0, 0.06)
	else
		Fx.band(L, sz, 0.3, 0.06)
		if name:find("^hand") or name:find("^foot") then return end
		local side = name:sub(-1) == "L" and -1 or 1
		Fx.embed(L, FIG.heart, Vector3.new(side * (sz.X / 2 + 0.07), 0, 0),
			Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), 0.2)
	end
end

Fx.def("armor", {
	title = "Energy Armor", sub = "Una armadura de energia sobre el personaje", short = "armadura", noSize = true,
	build = function(env)
		local fn = Fx.ARMOR[env.s.model] or Fx.ARMOR.Angel
		local order = {"torso", "low", "armL", "armR", "foreL", "foreR", "handL", "handR",
			"legL", "legR", "shinL", "shinR", "footL", "footR"}
		local dens = env.e.density
		local seen = {}
		for _, key in ipairs(order) do
			local skip = (dens < 1 and (key:find("^hand") or key:find("^foot")))
				or (dens < 0.5 and (key == "low" or key:find("^fore") or key:find("^shin")))
			local pname = env.rig[key]
			local part = pname and env.char:FindFirstChild(pname)
			if part and part:IsA("BasePart") and not seen[part] and not skip then
				seen[part] = true
				local root = makeRoot(env.folder, part, CFrame.new())
				local L = newL3()
				fn(L, key, part.Size)
				Fx.draw(env, root, L, 1, nil, 0.12, 0.04)
			end
		end
	end,
})

---------------------------------------------------------------------------
-- 11) Trails (cola): figura 3D que sale de la espalda baja; en la figura +X es "hacia atras"
---------------------------------------------------------------------------
Fx.TAIL = {}

-- Tubo 3D a lo largo de pts ({x, y, 0}): anillos YZ y lineas superior e inferior; w0 -> w1 es el radio
function Fx.tail3(L, pts, w0, w1)
	local top, bot = {}, {}
	for i, p in ipairs(pts) do
		local w = w0 + (w1 - w0) * (i - 1) / math.max(1, #pts - 1)
		Fx.ringX(L, p[1], p[2], w, 6)
		top[i] = {p[1], p[2] + w, 0}
		bot[i] = {p[1], p[2] - w, 0}
	end
	Fx.poly3(L, top, false)
	Fx.poly3(L, bot, false)
end

-- Angel: cola emplumada de ave (abanico horizontal de cinco plumas)
Fx.TAIL.Angel = function(L, n)
	local sp = {}
	for _, a in ipairs({-0.55, -0.28, 0, 0.28, 0.55}) do
		local dir = Vector3.new(math.cos(a), 0.12, math.sin(a)).Unit
		local len = 1.7 - 0.4 * math.abs(a)
		Fx.embed(L, FIG.feather, dir * (len / 2), Vector3.new(0, 1, 0):Cross(dir).Unit, dir, len / 2)
		sp[#sp + 1] = {dir.X * len, dir.Y * len, dir.Z * len}
	end
	return sp
end

-- Abeja: aguijon (tres anillos que se afinan, punta y dos pas)
Fx.TAIL.Abeja = function(L, n)
	local rings = {{0, 0, 0.26}, {0.5, -0.05, 0.2}, {1.0, -0.18, 0.11}}
	for _, r in ipairs(rings) do Fx.ringX(L, r[1], r[2], r[3], 8) end
	local tip = {1.6, -0.4, 0}
	for k = 0, 3 do
		local a = k * math.pi / 2
		local prev
		for i, r in ipairs(rings) do
			local p = {r[1], r[2] + r[3] * math.cos(a), r[3] * math.sin(a)}
			if prev then Fx.seg3(L, prev[1], prev[2], prev[3], p[1], p[2], p[3]) end
			prev = p
		end
		Fx.seg3(L, prev[1], prev[2], prev[3], tip[1], tip[2], tip[3])
	end
	for _, s in ipairs({-1, 1}) do
		Fx.spike(L, Vector3.new(1.2, -0.25, 0), Vector3.new(0.1, 0.1, s), 0.22, 0.06)
	end
	return {tip}
end

-- Demonio: cola en S con punta de lanza
Fx.TAIL.Demonio = function(L, n)
	local pts = {}
	for i = 0, 12 do
		local u = i / 12
		pts[#pts + 1] = {2.3 * u, 0.55 * math.sin(u * math.pi * 1.5) - 0.1 * u, 0}
	end
	Fx.tail3(L, pts, 0.14, 0.06)
	local e = pts[#pts]
	local tip = {e[1] + 0.55, e[2], 0}
	Fx.poly3(L, {{e[1], e[2] + 0.28, 0}, tip, {e[1], e[2] - 0.28, 0}}, false)
	Fx.poly3(L, {{e[1], e[2], 0.28}, tip, {e[1], e[2], -0.28}}, false)
	return {tip}
end

-- Gato: cola larga que sube y se curva
Fx.TAIL.Gato = function(L, n)
	local pts = {}
	for i = 0, 14 do
		local u = i / 14
		pts[#pts + 1] = {2.4 * u, 0.1 + 1.5 * u ^ 2.2 - 0.2 * math.sin(u * math.pi * 2), 0}
	end
	Fx.tail3(L, pts, 0.12, 0.09)
	local e = pts[#pts]
	return {{e[1], e[2] + 0.1, 0}}
end

-- Cute: colita de conejo, una bolita esponjosa
Fx.TAIL.Cute = function(L, n)
	local rings = {{0.3, 0.32}, {0.55, 0.42}, {0.8, 0.32}}
	for _, r in ipairs(rings) do Fx.ringX(L, r[1], 0, r[2], 10) end
	for k = 0, 3 do
		local a = k * math.pi / 2
		local prev
		for _, r in ipairs(rings) do
			local p = {r[1], r[2] * math.cos(a), r[2] * math.sin(a)}
			if prev then Fx.seg3(L, prev[1], prev[2], prev[3], p[1], p[2], p[3]) end
			prev = p
		end
	end
	local pts = {}
	for i = 0, 15 do
		local a = i * 2 * math.pi / 16
		local r = i % 2 == 0 and 0.42 or 0.5
		pts[#pts + 1] = {0.55, r * math.cos(a), r * math.sin(a)}
	end
	Fx.poly3(L, pts, true)
	return {{0.55, 0.5, 0}}
end

Fx.def("tail", {
	title = "Trails (Cola)", sub = "Colas y extensiones traseras", short = "cola",
	animLabel = "Balanceo",
	sliders = {{key = "sway", label = "Fuerza del balanceo", min = 0, max = 2, def = 1, live = true}},
	build = function(env)
		local low = env.char:FindFirstChild(env.rig.low)
		if not low then error("sin torso") end
		local z0 = low.Size.Z / 2 + 0.05
		local root, weld = makeRoot(env.folder, low, CFrame.new(0, 0, z0))
		local L = newL3()
		local sp = (Fx.TAIL[env.s.model] or Fx.TAIL.Angel)(L, env.e.nSeg)
		Fx.draw(env, root, L, env.s.size, sp, 0.12, 0.04)
		env.upd[#env.upd + 1] = function(dt, now)
			local v = env.root.AssemblyLinearVelocity
			local run = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 16, 0, 1)
			local sway, lift = 0, -0.1
			if env.s.anim then
				sway = math.sin(now * (1.6 + run * 2)) * 0.35 * env.s.sway * (0.6 + 0.6 * run)
				lift = -(0.1 + run * 0.35)
			end
			weld.C0 = CFrame.new(0, -0.1, z0) * CFrame.Angles(lift, sway, 0) * CFrame.Angles(0, -math.pi / 2, 0)
		end
	end,
})

---------------------------------------------------------------------------
-- Interfaz generica de los efectos de la v1.3 (una seccion por efecto)
---------------------------------------------------------------------------
function Fx.pick(ctrl, t, key, valid)
	local cur = ctrl:GetValue()
	if cur ~= nil and valid[cur] then t[key] = cur else ctrl:Select(t[key]) end
end

function Fx.ui(tab, f)
	local d, s = f.def, f.s
	local sec = tab:AddSection(d.title, d.sub)
	f.status = sec:AddStatus("Estado", "Apagado", "info")
	local function redo() if s.on then Fx.request(f) end end

	f.toggle = sec:AddToggle("Activar " .. d.short, function(on)
		s.on = on == true
		if s.on then Fx.request(f, 0.05) else Fx.stop(f) end
	end)
	s.on = f.toggle.Value == true

	local ddM = sec:AddDropdown("Modelo de estilo", MODEL_ORDER, function(v)
		if not MODELS[v] then return end
		s.model = v
		redo()
	end)
	Fx.pick(ddM, s, "model", MODELS)

	local ddC = sec:AddDropdown("Modelo de color", COLOR_ORDER, function(v)
		if not PALETTES[v] then return end
		s.color = v
		redo()
	end)
	Fx.pick(ddC, s, "color", PALETTES)

	if not d.noSize then
		local c = sec:AddSlider("Tamano", 0.4, 2.5, s.size, function(v)
			s.size = v
			redo()
		end)
		s.size = c.Value
	end
	for _, x in ipairs(d.sliders or {}) do
		local c = sec:AddSlider(x.label, x.min, x.max, x.def, function(v)
			s[x.key] = v
			if not x.live then redo() end
		end)
		s[x.key] = c.Value
	end

	-- optimizadores propios del efecto (la calidad global tambien los recorta)
	local function flag(label, key, def)
		local c = sec:AddToggle(label, function(on)
			s[key] = on == true
			redo()
		end, def)
		s[key] = c.Value == true
	end
	flag("Resplandor", "glow", true)
	if not d.noParticles then flag("Particulas", "particles", true) end
	flag("Pulso de brillo", "pulse", true)
	flag("Luz puntual", "light", false)
	if d.animLabel then flag(d.animLabel, "anim", true) end
end

Fx.uiOrder = {"aura", "footprints", "ground", "pulse", "crown", "ribbons", "swords", "shoulders", "shields", "armor", "tail", "hats"}

---------------------------------------------------------------------------
-- Interfaz
---------------------------------------------------------------------------
local function pickDropdown(ctrl, key, valid)
	local cur = ctrl:GetValue()
	if cur ~= nil and valid[cur] then S[key] = cur else ctrl:Select(S[key]) end
end

-- Alas y halos (las banderas globales de "Efectos y rendimiento" solo les afectan a ellos)
local function rebuildWingsHalo()
	if S.enabled then requestRebuild() end
	if S.halo then requestHalo() end
end

-- La calidad afecta a todos los efectos
local function rebuildAll()
	rebuildWingsHalo()
	if S.crystal then Crystal.request() end
	if S.spirit then Spirit.request() end
	Fx.rebuildAll()
end

local function addFlag(sec, label, key, default)
	local c = sec:AddToggle(label, function(on)
		S[key] = on == true
		rebuildWingsHalo()
	end, default)
	S[key] = c.Value == true
	return c
end

-- Interruptor con bandera propia de un efecto; onChange se llama al cambiarlo
local function addOpt(sec, label, key, default, onChange)
	local c = sec:AddToggle(label, function(on)
		S[key] = on == true
		if onChange then onChange() end
	end, default)
	S[key] = c.Value == true
	return c
end

local Tgl = {}

local tab = API.CreateTab("Visuals")

local secWings = tab:AddSection("Alas", "Holograficas, dibujadas en tu cliente")
status = secWings:AddStatus("Estado", "Apagado", "info")

local tglOn = secWings:AddToggle("Activar alas", function(on)
	S.enabled = on == true
	if S.enabled then requestRebuild(0.05) else rebuildToken = rebuildToken + 1 destroyWings() setStatus("Apagado", "info") end
end)
S.enabled = tglOn.Value == true

local ddModel = secWings:AddDropdown("Modelo de alas", MODEL_ORDER, function(v)
	if not MODELS[v] then return end
	S.model = v
	if S.enabled then requestRebuild() end
end)
pickDropdown(ddModel, "model", MODELS)

local ddColor = secWings:AddDropdown("Modelo de color", COLOR_ORDER, function(v)
	if not PALETTES[v] then return end
	S.color = v
	if S.enabled then requestRebuild() end
end)
pickDropdown(ddColor, "color", PALETTES)

local sSize = secWings:AddSlider("Tamano", 0.4, 3, 1, function(v)
	S.size = v
	if S.enabled then requestRebuild() end
end)
S.size = sSize.Value

local sSpread = secWings:AddSlider("Apertura (grados)", 10, 80, 35, function(v)
	S.spread = v
	if S.enabled then requestRebuild() end
end)
S.spread = sSpread.Value

local sSpeed = secWings:AddSlider("Velocidad de aleteo", 0.2, 3, 1, function(v) S.flapSpeed = v end)
S.flapSpeed = sSpeed.Value

local sAmp = secWings:AddSlider("Amplitud de aleteo", 0.1, 2, 1, function(v) S.flapAmp = v end)
S.flapAmp = sAmp.Value

-- Halos: modelo y color propios (por defecto igual que las alas)
local secHalo = tab:AddSection("Halos", "Solo lineas, flotan sobre tu cabeza")
haloStatus = secHalo:AddStatus("Estado", "Apagado", "info")

local tglHalo = secHalo:AddToggle("Activar halo", function(on)
	S.halo = on == true
	if S.halo then
		requestHalo(0.05)
	else
		haloToken = haloToken + 1
		destroyHalo()
		setHaloStatus("Apagado", "info")
	end
end)
S.halo = tglHalo.Value == true

local ddHModel = secHalo:AddDropdown("Modelo de halo", MODEL_ORDER, function(v)
	if not HALO_MODELS[v] then return end
	S.hModel = v
	if S.halo then requestHalo() end
end)
pickDropdown(ddHModel, "hModel", HALO_MODELS)

local ddHColor = secHalo:AddDropdown("Color del halo", COLOR_ORDER, function(v)
	if not PALETTES[v] then return end
	S.hColor = v
	if S.halo then requestHalo() end
end)
pickDropdown(ddHColor, "hColor", PALETTES)

local sHSize = secHalo:AddSlider("Tamano del halo", 0.4, 2.5, 1, function(v)
	S.hSize = v
	if S.halo then requestHalo() end
end)
S.hSize = sHSize.Value

local sHHeight = secHalo:AddSlider("Altura sobre la cabeza", 0.6, 3, 1.3, function(v)
	S.hHeight = v
	if S.halo then requestHalo() end
end)
S.hHeight = sHHeight.Value

local sHTilt = secHalo:AddSlider("Inclinacion (grados)", 0, 90, 50, function(v)
	S.hTilt = v
	if S.halo then requestHalo() end
end)
S.hTilt = sHTilt.Value

local sHSpin = secHalo:AddSlider("Velocidad de giro", 0, 3, 1, function(v) S.hSpin = v end)
S.hSpin = sHSpin.Value

local tglHAnim = secHalo:AddToggle("Giro y flotacion", function(on)
	S.hAnim = on == true
	if S.halo then requestHalo() end
end, true)
S.hAnim = tglHAnim.Value == true

-- Avatar: se restauran solos al apagarlos o al descargar el modulo
local secAvatar = tab:AddSection("Avatar", "Headless y Korblox (solo lo ves tu)")

local tglHeadless = secAvatar:AddToggle("Headless", function(on)
	S.headless = on == true
	refreshAvatar("headless", applyHeadless)
end)
S.headless = tglHeadless.Value == true

local tglKorblox = secAvatar:AddToggle("Korblox pierna derecha", function(on)
	S.korblox = on == true
	refreshAvatar("korblox", applyKorblox)
end)
S.korblox = tglKorblox.Value == true

-- Crystal Skin
do
	local sec = tab:AddSection("Crystal Skin", "Cristales luminosos sobre tu personaje")
	Crystal.status = sec:AddStatus("Estado", "Apagado", "info")
	local function redo() if S.crystal then Crystal.request() end end

	Tgl.crystal = sec:AddToggle("Activar Crystal Skin", function(on)
		S.crystal = on == true
		if S.crystal then
			Crystal.request(0.05)
		else
			Crystal.token = Crystal.token + 1
			Crystal.destroy()
			statusOf(Crystal, "Apagado", "info")
		end
	end)
	S.crystal = Tgl.crystal.Value == true

	local ddM = sec:AddDropdown("Modelo de cristales", MODEL_ORDER, function(v)
		if not Crystal.style[v] then return end
		S.cModel = v
		redo()
	end)
	pickDropdown(ddM, "cModel", Crystal.style)

	local ddC = sec:AddDropdown("Color de cristales", COLOR_ORDER, function(v)
		if not PALETTES[v] then return end
		S.cColor = v
		redo()
	end)
	pickDropdown(ddC, "cColor", PALETTES)

	local sSz = sec:AddSlider("Tamano de cristales", 0.5, 2, 1, function(v)
		S.cSize = v
		redo()
	end)
	S.cSize = sSz.Value

	local sDen = sec:AddSlider("Cantidad de cristales", 0.2, 1, 1, function(v)
		S.cDensity = v
		redo()
	end)
	S.cDensity = sDen.Value

	addOpt(sec, "Resplandor y nucleo", "cGlow", true, redo)
	addOpt(sec, "Particulas", "cParticles", true, redo)
	addOpt(sec, "Pulso de brillo", "cPulse", true, redo)
	addOpt(sec, "Luz puntual", "cLight", false, redo)
end

-- Efectos de muerte, reset y reaparicion
do
	local sec = tab:AddSection("Muerte y reaparicion", "Destellos al morir, resetear o reaparecer")
	Death.status = sec:AddStatus("Estado", "Apagado", "info")

	Tgl.death = sec:AddToggle("Activar efectos", function(on)
		S.dOn = on == true
		statusOf(Death, S.dOn and "Listo" or "Apagado", S.dOn and "ok" or "info")
	end)
	S.dOn = Tgl.death.Value == true
	if S.dOn then statusOf(Death, "Listo", "ok") end

	addOpt(sec, "Efecto al morir o resetear", "dDeath", true)
	addOpt(sec, "Efecto al reaparecer", "dSpawn", true)

	local ddM = sec:AddDropdown("Modelo de efecto", MODEL_ORDER, function(v)
		if not Death.style[v] then return end
		S.dModel = v
	end)
	pickDropdown(ddM, "dModel", Death.style)

	local ddC = sec:AddDropdown("Color del efecto", COLOR_ORDER, function(v)
		if not PALETTES[v] then return end
		S.dColor = v
	end)
	pickDropdown(ddC, "dColor", PALETTES)

	local sSz = sec:AddSlider("Tamano del efecto", 0.5, 2.5, 1, function(v) S.dSize = v end)
	S.dSize = sSz.Value
	local sInt = sec:AddSlider("Intensidad de particulas", 0.2, 2, 1, function(v) S.dIntensity = v end)
	S.dIntensity = sInt.Value

	addOpt(sec, "Circulo magico (lineas)", "dRune", true)
	addOpt(sec, "Pilar de luz", "dPillar", true)
	addOpt(sec, "Particulas", "dParticles", true)
	addOpt(sec, "Destello de luz", "dFlash", true)
	addOpt(sec, "Desvanecer cuerpo al morir", "dFade", true)

	sec:AddButton("Probar efecto de muerte", function() Death.preview("death") end)
	sec:AddButton("Probar efecto de reaparicion", function() Death.preview("spawn") end)
end

-- Spirit Companion
do
	local sec = tab:AddSection("Spirit Companion", "Una criatura espiritual flota cerca de ti")
	Spirit.status = sec:AddStatus("Estado", "Apagado", "info")
	local function redo() if S.spirit then Spirit.request() end end

	Tgl.spirit = sec:AddToggle("Activar companero", function(on)
		S.spirit = on == true
		if S.spirit then
			Spirit.request(0.05)
		else
			Spirit.token = Spirit.token + 1
			Spirit.destroy()
			statusOf(Spirit, "Apagado", "info")
		end
	end)
	S.spirit = Tgl.spirit.Value == true

	local ddM = sec:AddDropdown("Modelo de criatura", MODEL_ORDER, function(v)
		if not Spirit.style[v] then return end
		S.spModel = v
		redo()
	end)
	pickDropdown(ddM, "spModel", Spirit.style)

	local ddC = sec:AddDropdown("Color de la criatura", COLOR_ORDER, function(v)
		if not PALETTES[v] then return end
		S.spColor = v
		redo()
	end)
	pickDropdown(ddC, "spColor", PALETTES)

	-- estos tres se leen en vivo, no hace falta redibujar
	local ddMode = sec:AddDropdown("Comportamiento", Spirit.modes, function(v)
		if Spirit.modeOk[v] then S.spMode = v end
	end)
	pickDropdown(ddMode, "spMode", Spirit.modeOk)

	local sSz = sec:AddSlider("Tamano de la criatura", 0.5, 2.5, 1, function(v)
		S.spSize = v
		redo()
	end)
	S.spSize = sSz.Value
	local sDist = sec:AddSlider("Distancia", 1.5, 8, 3.5, function(v) S.spDist = v end)
	S.spDist = sDist.Value
	local sSpd = sec:AddSlider("Velocidad", 0.3, 2, 1, function(v) S.spSpeed = v end)
	S.spSpeed = sSpd.Value

	addOpt(sec, "Resplandor y relleno", "spGlow", true, redo)
	addOpt(sec, "Estela de particulas", "spParticles", true, redo)
	addOpt(sec, "Pulso de brillo", "spPulse", true, redo)
	addOpt(sec, "Luz puntual", "spLight", false, redo)
	addOpt(sec, "Aleteo animado", "spFlap", true, redo)
end

-- Efectos de la v1.3 (una seccion generica por efecto)
for _, key in ipairs(Fx.uiOrder) do Fx.ui(tab, Fx.list[key]) end

local secFx = tab:AddSection("Efectos y rendimiento", "Apaga lo que pese en dispositivos lentos")
secFx:AddParagraph("Calidad",
	"<b>Alta</b>: todo lo que dejes activado.\n<b>Media</b>: sin particulas continuas, luz ni pulso; menos cantidad.\n<b>Baja</b>: solo lineas, sin glow ni relleno; cantidad minima. La calidad afecta a todos los efectos; las opciones de abajo solo a alas y halos (cada efecto nuevo tiene sus propios interruptores).")

local ddQuality = secFx:AddDropdown("Calidad", QUALITY_ORDER, function(v)
	if not QUALITIES[v] then return end
	S.quality = v
	rebuildAll()
end)
pickDropdown(ddQuality, "quality", QUALITIES)

addFlag(secFx, "Relleno holografico (alas)", "fill", true)
addFlag(secFx, "Resplandor (alas y halos)", "glow", true)
addFlag(secFx, "Particulas (alas y halos)", "particles", true)
addFlag(secFx, "Aleteo animado (alas)", "flap", true)
addFlag(secFx, "Pulso de brillo (alas y halos)", "pulse", true)
addFlag(secFx, "Luz puntual (alas y halos)", "light", false)

local secUtil = tab:AddSection("Utilidades", "Mantenimiento")
secUtil:AddButton("Redibujar todo", function()
	if S.enabled or S.halo or S.crystal or S.spirit or Fx.anyOn() then
		if S.enabled then requestRebuild(0.02) end
		if S.halo then requestHalo(0.02) end
		if S.crystal then Crystal.request(0.02) end
		if S.spirit then Spirit.request(0.02) end
		Fx.rebuildAll(0.02)
	else
		API.Notify("Activa algun efecto primero", 2, nil, "info")
	end
end)
secUtil:AddButton("Apagar todo", function()
	tglOn:SetValue(false)
	tglHalo:SetValue(false)
	tglHeadless:SetValue(false)
	tglKorblox:SetValue(false)
	Tgl.crystal:SetValue(false)
	Tgl.death:SetValue(false)
	Tgl.spirit:SetValue(false)
	for _, f in ipairs(Fx.order) do f.toggle:SetValue(false) end
end)

---------------------------------------------------------------------------
-- Personaje y limpieza
---------------------------------------------------------------------------
charConn = lp.CharacterAdded:Connect(function(char)
	task.spawn(function()
		char:WaitForChild("HumanoidRootPart", 10)
		-- efecto de aparicion y enlace de la proxima muerte
		Death.onSpawn(char)
		task.wait(0.4)
		if S.enabled then requestRebuild(0.05) end
		if S.halo then requestHalo(0.05) end
		if S.crystal then Crystal.request(0.05) end
		Fx.rebuildAll(0.05)
		-- la criatura vive en el mundo: solo se vuelve a crear si no existe
		if S.spirit and not Spirit.folder then Spirit.request(0.05) end
		if S.headless then refreshAvatar("headless", applyHeadless) end
		if S.korblox then refreshAvatar("korblox", applyKorblox) end
	end)
end)

API.OnUnload(function()
	rebuildToken = rebuildToken + 1
	haloToken = haloToken + 1
	Crystal.token = Crystal.token + 1
	Spirit.token = Spirit.token + 1
	if charConn then charConn:Disconnect() charConn = nil end
	destroyWings()
	destroyHalo()
	Crystal.destroy()
	Spirit.destroy()
	Fx.destroyAll()
	Death.clear()
	for key in pairs(avatarTok) do avatarTok[key] = avatarTok[key] + 1 end
	for key, data in pairs(avatar) do restoreAvatar(data) avatar[key] = nil end
end)

if S.enabled then requestRebuild(0.2) end
if S.halo then requestHalo(0.2) end
if S.crystal then Crystal.request(0.2) end
if S.spirit then Spirit.request(0.2) end
Fx.rebuildAll(0.2)
if lp.Character then task.spawn(Death.hook, lp.Character) end
if S.headless then refreshAvatar("headless", applyHeadless) end
if S.korblox then refreshAvatar("korblox", applyKorblox) end
API.Notify("Visuals cargado", 2, nil, "check")
