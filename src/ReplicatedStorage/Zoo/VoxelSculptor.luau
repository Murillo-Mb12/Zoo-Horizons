-- VoxelSculptor: ferramentas para esculpir animais voxel de alta densidade
-- (skill zoo-art-direction / zoo-voxel-sculptor: 30 a 60+ peças, silhueta em degraus, grupos articulados).
-- Coordenadas no espaço do modelo, montado na origem: frente = -Z, pés em Y = 0.
-- Cada peça é soldada (WeldConstraint) ao pivô do grupo atual. Os grupos se ligam por Welds
-- "<Grupo>Joint" com o atributo Kind (hip, neck, head, tail, wing, leg), que o cliente anima.
local VS = {}

local V = Vector3.new
local RGB = Color3.fromRGB
VS.DARK = RGB(28, 28, 32)

function VS.shade(c, f)
	if f >= 0 then return c:Lerp(Color3.new(1, 1, 1), f) end
	return c:Lerp(Color3.new(0, 0, 0), -f)
end

-- reflete um CFrame no plano X = 0 (posição e rotação)
function VS.mirrorCF(cf)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end

local function setup(p, size, cf, color)
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

local STYLE = {
	main = { Enum.Material.Plastic, Enum.SurfaceType.Studs },     -- blocos estruturais
	detail = { Enum.Material.SmoothPlastic, Enum.SurfaceType.Smooth }, -- olhos, garras, chifres, membranas
	neon = { Enum.Material.Neon, Enum.SurfaceType.Smooth },
}

local Sculptor = {}
Sculptor.__index = Sculptor

function VS.newRig(name)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	setup(root, V(1, 0.2, 1), CFrame.new(), Color3.new(1, 1, 1))
	root.Anchored = true
	root.Massless = false
	root.Transparency = 1
	root.Material = Enum.Material.SmoothPlastic
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Sculpted", true)
	local self = setmetatable({ model = model, root = root, groups = {}, count = 0 }, Sculptor)
	-- Root (ancorada, o servidor move) -> Hip (pulos, inclinação e balanço)
	local hip = self:_pivot("Hip", CFrame.new())
	local joint = Instance.new("Weld")
	joint.Name = "HipJoint"
	joint.Part0 = root
	joint.Part1 = hip
	joint:SetAttribute("Kind", "hip")
	joint.Parent = hip
	self.groups.Hip = hip
	self.current = hip
	return self
end

function Sculptor:_pivot(name, cf)
	local p = Instance.new("Part")
	p.Name = name
	setup(p, V(0.2, 0.2, 0.2), cf, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.Parent = self.model
	return p
end

-- novo grupo articulado com pivô em cf; as próximas peças passam a ser dele
function Sculptor:group(name, cf, parentName, kind, attrs)
	local parent = self.groups[parentName or "Hip"]
	local pivot = self:_pivot(name .. "Pivot", cf)
	local joint = Instance.new("Weld")
	joint.Name = name .. "Joint"
	joint.Part0 = parent
	joint.Part1 = pivot
	joint.C0 = parent.CFrame:ToObjectSpace(cf)
	joint:SetAttribute("Kind", kind)
	if attrs then
		for k, v in pairs(attrs) do joint:SetAttribute(k, v) end
	end
	joint.Parent = pivot
	self.groups[name] = pivot
	self.current = pivot
	return pivot
end

function Sculptor:use(name)
	self.current = self.groups[name] or self.groups.Hip
end

function Sculptor:part(name, size, cf, color, style, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	setup(p, size, cf, color)
	local s = STYLE[style or "detail"]
	p.Material = s[1]
	p.TopSurface = s[2]
	if style == "neon" then p.CastShadow = false end
	local w = Instance.new("WeldConstraint")
	w.Part0 = self.current
	w.Part1 = p
	w.Parent = p
	p.Parent = self.model
	self.count += 1
	return p
end

function Sculptor:wedge(name, size, cf, color, style)
	return self:part(name, size, cf, color, style, "WedgePart")
end

-- mirrorX: cria a peça em +X e a cópia espelhada em -X
function Sculptor:mirrorX(name, size, cf, color, style, class)
	return self:part(name, size, cf, color, style, class), self:part(name, size, VS.mirrorCF(cf), color, style, class)
end

-- Placas em degraus empilhadas no eixo +Y de baseCF: a primeira no tamanho dado, as próximas menores.
function VS.addSteppedPlate(S, name, baseCF, size, colors, layers, shrink, style)
	layers = layers or #colors
	shrink = shrink or 0.7
	local y = -0.01 -- afunda 0.01 na superfície: nada de faces coplanares
	local sx, sy, sz = size.X, size.Y, size.Z
	local parts = {}
	for i = 1, layers do
		parts[i] = S:part(name, V(sx, sy, sz), baseCF * CFrame.new(0, y + sy / 2, 0), colors[(i - 1) % #colors + 1], style or "main")
		y += sy - 0.01
		sx *= shrink
		sz *= shrink
		sy = math.max(0.06, sy * 0.85)
	end
	return parts
end

-- Perna articulada: coxa/ombro, canela, pata mais larga e 3 dedos/garras na frente.
-- o.top = ponto da junta (onde a perna encontra o tronco). Pivô da perna = o.top.
function VS.buildClawedLeg(S, o)
	local x, top, z, w = o.top.X, o.top.Y, o.top.Z, o.width
	local name = o.name or "Leg"
	S:group(name, CFrame.new(x, top, z), o.parent, "leg", { Side = x < 0 and -1 or 1, Front = o.front == true })
	local pawH = o.pawH or 0.22
	local thighBottom = top * 0.5
	local thighH = top - thighBottom + 0.25 -- sobe 0.25 para dentro do tronco
	S:part(name .. "Thigh", V(w * 1.18, thighH, w * 1.12), CFrame.new(x, thighBottom + thighH / 2, z), o.thigh or o.color, "main")
	local shinBottom, shinTop = pawH - 0.03, thighBottom + 0.05
	S:part(name .. "Shin", V(w, shinTop - shinBottom, w), CFrame.new(x, (shinTop + shinBottom) / 2, z), o.color, "main")
	local pawW, pawD = w * 1.16, w * 1.3
	local pawZ = z - w * 0.12
	S:part(name .. "Paw", V(pawW, pawH, pawD), CFrame.new(x, pawH / 2, pawZ), o.paw or o.color, "main")
	local n = o.toes or 3
	local tw = pawW / n
	for i = 1, n do
		local tx = x - pawW / 2 + tw * (i - 0.5)
		S:part(o.hoof and "Hoof" or "Claw", V(tw * 0.72, pawH * 0.62, 0.16), CFrame.new(tx, pawH * 0.31, pawZ - pawD / 2 - 0.06), o.claw or VS.DARK, "detail")
	end
end

-- Perna de ave: coxa emplumada (opcional), canela fina, 3 dedos para a frente e 1 para trás
-- (o.web = pé de pinguim: placa de membrana, sem dedo de trás).
function VS.buildBirdLeg(S, o)
	local x, top, z = o.top.X, o.top.Y, o.top.Z
	local name = o.name or "Leg"
	S:group(name, CFrame.new(x, top, z), o.parent, "leg", { Side = x < 0 and -1 or 1, Front = false })
	if o.thigh then S:part(name .. "Thigh", o.thigh, CFrame.new(x, top, z), o.thighColor or o.color, "main") end
	local w = o.width or 0.16
	local shankTop = top - (o.thigh and o.thigh.Y * 0.3 or 0)
	S:part(name .. "Shank", V(w, shankTop - 0.06, w), CFrame.new(x, 0.06 + (shankTop - 0.06) / 2, z), o.color, "main")
	local toeY, toeH = 0.04, 0.08
	if o.web then
		S:part(name .. "Web", V(0.5, 0.1, 0.5), CFrame.new(x, 0.05, z - 0.12), o.toeColor or o.color, "main")
		toeY, toeH = 0.055, 0.11
	end
	local toeColor = o.toeColor or o.color
	S:part("Toe", V(0.12, toeH, 0.42), CFrame.new(x, toeY, z - 0.21), toeColor, "detail")
	for _, a in ipairs({ -1, 1 }) do
		S:part("Toe", V(0.1, toeH, 0.38), CFrame.new(x, toeY, z) * CFrame.Angles(0, math.rad(28) * a, 0) * CFrame.new(0, 0, -0.19), toeColor, "detail")
	end
	if not o.web then
		S:part("Toe", V(0.1, toeH, 0.24), CFrame.new(x, toeY, z + 0.14), toeColor, "detail")
	end
end

-- Cauda em segmentos que afinam (o.taper) e curvam (o.curve, negativo = para cima).
-- o.base: CFrame da raiz, com +Z apontando para fora do corpo. Pivô da cauda = o.base.
function VS.buildSegmentedTail(S, o)
	local name = o.name or "Tail"
	S:group(name, o.base, o.parent, "tail")
	local cf, size, prevLen = o.base, o.size, 0
	local segs = o.segments or 4
	for i = 1, segs do
		if i == 1 then
			cf = cf * CFrame.new(0, 0, size.Z / 2 - 0.1)
		else
			cf = cf * CFrame.new(0, 0, prevLen / 2 - 0.05) * CFrame.Angles(o.curve or 0, 0, 0) * CFrame.new(0, 0, size.Z / 2)
		end
		local color = o.colors and o.colors[(i - 1) % #o.colors + 1] or o.color
		S:part(name .. "Seg", size, cf, color, "main")
		if o.spikes then
			local h = o.spikes.h * (1 - (i - 1) * 0.15)
			S:part("Spike", V(size.X * 0.4, h, size.Z * 0.45), cf * CFrame.new(0, size.Y / 2 + h / 2 - 0.03, 0), o.spikes.color, "detail")
		end
		prevLen = size.Z
		size = V(size.X * (o.taper or 0.8), size.Y * (o.taper or 0.8), size.Z * (o.lenTaper or 0.95))
	end
	if o.tip then
		local t = o.tip
		local tcf = cf * CFrame.new(0, 0, prevLen / 2 + t.size.Z / 2 - 0.08) * (t.rot or CFrame.new())
		S:part(name .. "Tip", t.size, tcf, t.color, t.style or "main", t.class)
	end
end

-- Asa articulada: osso ombro -> cotovelo -> punho (garra), dedos que abrem a membrana e
-- 3 painéis em degraus (cada um mais curto e mais inclinado), com camada interna de cor contrastante.
-- o.feathers = asa de ave: os painéis viram penas com pontas coloridas (o.tip).
function VS.buildArticulatedWing(S, o)
	local sx = o.side
	local name = o.name or (sx < 0 and "WingL" or "WingR")
	S:group(name, CFrame.new(o.shoulder), o.parent, "wing", { Side = sx })
	local W = CFrame.new(o.shoulder) * CFrame.Angles(0, -sx * (o.sweep or 0), 0) * CFrame.Angles(0, 0, sx * (o.elev or 0))
	local b, a1, a2, chord = o.bone or 0.3, o.arm, o.forearm, o.chord
	local span = a1 + a2
	S:part(name .. "Arm", V(a1 + b * 0.4, b, b), W * CFrame.new(sx * a1 / 2, 0, 0), o.boneColor, "main")
	S:part(name .. "Elbow", V(b * 1.3, b * 1.25, b * 1.3), W * CFrame.new(sx * a1, 0, 0), o.joint or o.boneColor, "main")
	S:part(name .. "Forearm", V(a2, b * 0.8, b * 0.8), W * CFrame.new(sx * (a1 + a2 / 2), 0, 0), o.boneColor, "main")
	if o.claw then
		S:part("Claw", V(b * 0.6, b * 0.6, 0.45), W * CFrame.new(sx * (span + 0.02), 0, -0.22), o.claw, "detail")
	end
	local droop0, droopStep = o.droop or math.rad(6), o.droopStep or math.rad(5)
	if not o.feathers then
		for i, u in ipairs({ a1, a1 + a2 * 0.55 }) do
			local d = droop0 + (i + 0.5) * droopStep
			S:part(name .. "Finger", V(b * 0.5, b * 0.5, chord * 0.9), W * CFrame.new(sx * u, -b * 0.1, 0) * CFrame.Angles(d, 0, 0) * CFrame.new(0, 0, chord * 0.45), o.boneColor, "detail")
		end
	end
	local cuts = { { 0, a1 }, { a1, a1 + a2 * 0.55 }, { a1 + a2 * 0.55, span } }
	local t = o.thickness or 0.1
	for i, cut in ipairs(cuts) do
		local u0, u1 = cut[1], cut[2]
		local len = u1 - u0
		local droop = droop0 + i * droopStep
		local edge = W * CFrame.new(sx * (u0 + len / 2), -b * 0.3 - (i - 1) * 0.03, 0) * CFrame.Angles(droop, 0, 0)
		if o.feathers then
			local c = chord * (0.85 + (i - 1) * 0.2) -- penas de fora mais longas
			S:part(name .. "Feather", V(len + 0.06, t * 1.4, c), edge * CFrame.new(0, 0, c / 2), o.featherColors[i], "main")
			S:part(name .. "FeatherTip", V(len * 0.9, t * 1.2, 0.32), edge * CFrame.new(0, 0.02, c + 0.1), o.tip, o.tipStyle or "neon")
		else
			local c = chord * (1 - (i - 1) * 0.18)
			if i == 3 then
				-- ponta triangular: cheia junto ao punho, afinando até a garra
				local vY, vZ = V(sx, 0, 0), V(0, 0, -1)
				local rot = CFrame.fromMatrix(Vector3.zero, vY:Cross(vZ), vY, vZ)
				S:part(name .. "Membrane", V(t, len, c), edge * CFrame.new(0, 0, c / 2) * rot, o.membrane, "main", "WedgePart")
				S:part(name .. "MembraneInner", V(t * 0.6, len * 0.8, c * 0.8), edge * CFrame.new(-sx * len * 0.1, -t * 0.8, c * 0.45) * rot, o.inner, "detail", "WedgePart")
			else
				S:part(name .. "Membrane", V(len + 0.04, t, c), edge * CFrame.new(0, 0, c / 2), o.membrane, "main")
				S:part(name .. "MembraneInner", V(len * 0.86, t * 0.6, c * 0.8), edge * CFrame.new(0, -t * 0.8, c * 0.45), o.inner, "detail")
			end
		end
	end
end

-- Asa dobrada de ave (tucano, pinguim): camadas de penas em degraus coladas à lateral do corpo.
function VS.buildFoldedWing(S, o)
	local sx = o.side
	local name = o.name or (sx < 0 and "WingL" or "WingR")
	S:group(name, CFrame.new(o.shoulder), o.parent, "wing", { Side = sx })
	local base = CFrame.new(o.shoulder) * CFrame.Angles(0, 0, sx * (o.tilt or 0))
	local t = o.thickness or 0.12
	local n = #o.colors
	for i = 1, n do
		local len = o.length * (1 - (i - 1) * 0.16)
		local dep = o.depth * (1 - (i - 1) * 0.14)
		local x = sx * (t / 2 - 0.01 + (i - 1) * t * 0.75)
		S:part(name .. "Feather", V(t, len, dep), base * CFrame.new(x, -len / 2 - (i - 1) * 0.08, (i - 1) * 0.1), o.colors[i], i == 1 and "main" or "detail")
	end
	if o.tip then
		S:part(name .. "Tip", V(t * 0.8, o.length * 0.25, o.depth * 0.4), base * CFrame.new(sx * (t / 2 + (n - 1) * t * 0.75), -o.length * 0.85, o.depth * 0.22), o.tip, "detail")
	end
end

-- Cadeia de segmentos (pescoço em S): cada segmento cresce no eixo +Y local, inclinado por tilt (negativo = para a frente)
function VS.chain(S, name, start, segs, color)
	local p = start
	local cfs = {}
	for i, sg in ipairs(segs) do
		local cf = CFrame.new(p) * CFrame.Angles(sg.tilt, 0, 0) * CFrame.new(0, sg.size.Y / 2, 0)
		S:part(name, sg.size, cf, color, "main")
		cfs[i] = cf
		p = (cf * CFrame.new(0, sg.size.Y / 2 - 0.18, 0)).Position
	end
	return cfs, p
end

return VS
