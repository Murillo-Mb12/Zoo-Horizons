-- Constrói recintos, animais e pessoas. Estilo blocos: studs no chão/cercas, bichos simples estilo "pet".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zoo = ReplicatedStorage:WaitForChild("Zoo")
local Config = require(Zoo:WaitForChild("Config"))
local DecorModels = require(Zoo:WaitForChild("DecorModels"))
local PartKit = require(Zoo:WaitForChild("PartKit"))

local Builders = {}
Builders.FLOOR_TOP = Config.FLOOR_TOP

local RGB = Color3.fromRGB
local V = Vector3.new
local BLACK = RGB(25, 25, 30)

local BIOME_STYLE = {
	Savanna = { floor = RGB(240, 200, 104), rim = RGB(206, 150, 72), post = RGB(168, 110, 60), rail = RGB(196, 136, 78), cap = RGB(255, 205, 60) },
	Forest = { floor = RGB(70, 160, 70), rim = RGB(48, 118, 52), post = RGB(128, 84, 48), rail = RGB(156, 106, 62), cap = RGB(240, 90, 70) },
	Jungle = { floor = RGB(60, 140, 70), rim = RGB(40, 100, 50), post = RGB(110, 80, 46), rail = RGB(140, 100, 58), cap = RGB(250, 200, 60) },
	Volcanic = { floor = RGB(76, 60, 58), rim = RGB(200, 80, 40), post = RGB(50, 44, 44), rail = RGB(90, 70, 66), cap = RGB(255, 120, 40) },
	Polar = { floor = RGB(236, 246, 255), rim = RGB(150, 200, 236), post = RGB(110, 170, 225), rail = RGB(170, 215, 245), cap = RGB(255, 255, 255) },
}

local function block(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

local function smooth(parent, props)
	local p = block(parent, props)
	if props.Material == nil then p.Material = Enum.Material.SmoothPlastic end
	p.TopSurface = Enum.SurfaceType.Smooth
	return p
end

-- Modelo com Root ancorada; as outras peças ficam soldadas (mover a Root move tudo)
local function rig(name)
	local model = Instance.new("Model")
	model.Name = name
	local root = smooth(model, {
		Name = "Root", Size = V(1, 0.2, 1), Transparency = 1,
		CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CFrame.new(),
	})
	model.PrimaryPart = root
	local function add(name, size, cf, color)
		local p = smooth(model, {
			Name = name, Size = size, CFrame = cf, Color = color, Anchored = false,
			CanCollide = false, CanQuery = false, CanTouch = false, Massless = true,
		})
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end
	return model, add
end

-- CFrame no chão do terreno, no centro do recinto; largura e profundidade em studs
function Builders.EnclosureCFrame(plot, enc)
	local base = plot.Base
	local lx, lz = Config.RectToLocal(enc.x, enc.z, enc.w, enc.d)
	return base.CFrame * CFrame.new(lx, base.Size.Y / 2, lz), enc.w * Config.CELL, enc.d * Config.CELL
end

function Builders.Decor(itemId, cf)
	return DecorModels.Build(itemId, cf)
end

-- Pessoas ---------------------------------------------------------------
function Builders.Person(shirt, pants, skin, hatColor, hairColor)
	local model, add = rig("Person")
	for _, sx in ipairs({ -1, 1 }) do
		add("Leg", V(0.8, 1.8, 0.85), CFrame.new(sx * 0.45, 1.15, 0), pants)
		add("Shoe", V(0.9, 0.4, 1.1), CFrame.new(sx * 0.45, 0.2, -0.1), RGB(60, 50, 45))
		add("Arm", V(0.65, 1.5, 0.75), CFrame.new(sx * 1.3, 3.15, 0), shirt)
		add("Hand", V(0.55, 0.45, 0.6), CFrame.new(sx * 1.3, 2.2, 0), skin)
		add("Eye", V(0.18, 0.24, 0.05), CFrame.new(sx * 0.26, 4.65, -0.62), BLACK)
	end
	add("Torso", V(2, 1.9, 1), CFrame.new(0, 3, 0), shirt)
	add("Head", V(1.2, 1.2, 1.2), CFrame.new(0, 4.55, 0), skin)
	add("Smile", V(0.5, 0.1, 0.05), CFrame.new(0, 4.3, -0.62), BLACK)
	if hairColor then
		add("Hair", V(1.32, 0.4, 1.32), CFrame.new(0, 5.25, 0.02), hairColor)
		add("HairBack", V(1.32, 1, 0.35), CFrame.new(0, 4.75, 0.5), hairColor)
	end
	if hatColor then
		add("HatBrim", V(1.9, 0.15, 1.9), CFrame.new(0, 5.25, 0), hatColor)
		add("HatTop", V(1.3, 0.6, 1.3), CFrame.new(0, 5.6, 0), hatColor)
	end
	return model, model:FindFirstChild("Head")
end

-- Animais (skill zoo-art-direction: estilo voxel-studs) ---------------------------
-- Só blocos (nada de bolas, cilindros ou SpecialMesh). Corpo, cabeça e costas em Plastic
-- com studs no topo; detalhes pequenos (olhos, nariz, garras, listras) em SmoothPlastic.
-- Placas finas (0.05 a 0.12) em tons próximos dão textura. Rosto: olhos quadrados 0.16
-- sem brilho, focinho em bloco saliente com nariz quadrado escuro, bochecha ou sobrancelha.
-- Frente = -Z; os pés encostam em Y = 0.
local DARK = RGB(28, 28, 32)
-- Animais de alta densidade (skill zoo-voxel-sculptor): ver ReplicatedStorage.Zoo.Sculpts
local Sculpts = require(script.Parent:WaitForChild("Sculpts"))

local function shade(c, f)
	if f >= 0 then return c:Lerp(Color3.new(1, 1, 1), f) end
	return c:Lerp(Color3.new(0, 0, 0), -f)
end

local function newRig(name)
	local model = Instance.new("Model")
	model.Name = name
	local root = smooth(model, {
		Name = "Root", Size = V(1, 0.2, 1), Transparency = 1,
		CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CFrame.new(),
	})
	model.PrimaryPart = root
	-- Articulações para a animação no cliente: Root (ancorada, o servidor move) -> Hip (Weld "HipJoint":
	-- pulo, inclinação e balanço) -> HeadPivot (Weld "NeckJoint": olhar para os lados).
	local function pivotPart(pivotName, cf)
		local p = Instance.new("Part")
		p.Name = pivotName
		p.Size = V(0.2, 0.2, 0.2)
		p.Transparency = 1
		p.CFrame = cf
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Parent = model
		return p
	end
	local hip = pivotPart("Hip", CFrame.new())
	local hipJoint = Instance.new("Weld")
	hipJoint.Name = "HipJoint"
	hipJoint.Part0 = root
	hipJoint.Part1 = hip
	hipJoint.C0 = CFrame.new()
	hipJoint.Parent = hip
	local headPivot = nil
	local group = hip
	-- main = bloco principal (Plastic com studs); senão detalhe liso
	local function P(partName, size, cf, color, main)
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = main and Enum.Material.Plastic or Enum.Material.SmoothPlastic
		p.TopSurface = main and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = group
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		return p
	end
	-- as próximas peças passam a ser da cabeça (giram com o pescoço)
	local function setHead(headCF)
		if not headPivot then
			headPivot = pivotPart("HeadPivot", headCF)
			local neck = Instance.new("Weld")
			neck.Name = "NeckJoint"
			neck.Part0 = hip
			neck.Part1 = headPivot
			neck.C0 = headCF
			neck.C1 = CFrame.new()
			neck.Parent = headPivot
		end
		group = headPivot
	end
	local function setBody()
		group = hip
	end
	return model, P, setHead, setBody
end

local function legPositions(A)
	local b, lw = A.body, A.legW
	local lx, lz = b.X / 2 - lw / 2 - 0.05, b.Z / 2 - lw / 2 - 0.1
	local list = {}
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			table.insert(list, V(sx * lx, 0, sz * lz))
		end
	end
	return list
end

-- Quadrúpede compacto: tronco, pernas curtas e grossas, cabeça encostada na frente
local function quadruped(P, A)
	local b, legH, lw = A.body, A.leg, A.legW
	local bodyY = legH + b.Y / 2 - 0.1
	local body = CFrame.new(0, bodyY, 0)
	P("Body", b, body, A.primary, true)
	if not A.noPatches then
		-- pelo em degraus nas costas (2 placas em tons próximos)
		P("BackPatch", V(b.X * 0.76, 0.1, b.Z * 0.72), body * CFrame.new(0, b.Y / 2 + 0.05, 0.05), shade(A.primary, -0.07), true)
		P("BackPatch", V(b.X * 0.46, 0.08, b.Z * 0.42), body * CFrame.new(0, b.Y / 2 + 0.14, 0.15), shade(A.primary, 0.06), true)
		for _, sx in ipairs({ -1, 1 }) do
			P("SidePatch", V(0.06, b.Y * 0.42, b.Z * 0.34), body * CFrame.new(sx * (b.X / 2 + 0.03), b.Y * 0.08, b.Z * 0.12), shade(A.primary, -0.05), false)
		end
	end
	if A.chest then
		P("Chest", V(b.X * 0.6, b.Y * 0.5, 0.08), body * CFrame.new(0, -b.Y * 0.12, -b.Z / 2 - 0.04), A.chest, false)
	end
	for _, pos in ipairs(legPositions(A)) do
		P("Leg", V(lw, legH, lw), CFrame.new(pos.X, legH / 2, pos.Z), A.legColor or A.primary, true)
		if A.hoof then
			P("Hoof", V(lw + 0.04, 0.22, lw + 0.04), CFrame.new(pos.X, 0.11, pos.Z), A.hoof, false)
		else
			P("Claws", V(lw + 0.04, 0.12, 0.1), CFrame.new(pos.X, 0.06, pos.Z - lw / 2 - 0.05), A.paw or A.secondary, false)
		end
	end
	local h = A.head
	local headCF = CFrame.new(0, bodyY + b.Y * 0.28 + (A.headLift or 0), -b.Z / 2 - h.Z / 2 + 0.35)
	return body, headCF
end

-- Cabeça com a assinatura do "Animal Rescue"
local function head(P, A, headCF)
	local h, m = A.head, A.muzzle
	P("Head", h, headCF, A.primary, true)
	if not A.noPatches then
		P("HeadPatch", V(h.X * 0.6, 0.08, h.Z * 0.55), headCF * CFrame.new(0, h.Y / 2 + 0.04, 0.1), shade(A.primary, -0.06), true)
	end
	local front = -h.Z / 2
	local muzzleCF = headCF * CFrame.new(0, -h.Y / 2 + m.Y / 2 + 0.05, front - m.Z / 2 + 0.1)
	P("Muzzle", m, muzzleCF, A.muzzleColor, true)
	P("Nose", V(math.max(0.2, m.X * 0.3), 0.16, 0.12), muzzleCF * CFrame.new(0, m.Y / 2 - 0.08, -m.Z / 2 - 0.04), A.nose or DARK, false)
	local muzzleTop = -h.Y / 2 + m.Y + 0.05
	local eyeY = math.max(h.Y * 0.14, muzzleTop + 0.14)
	for _, sx in ipairs({ -1, 1 }) do
		local ex = sx * h.X * (A.eyeSpread or 0.24)
		P("Eye", V(A.eyeW or 0.16, 0.16, 0.06), headCF * CFrame.new(ex, eyeY, front - 0.03), A.eye or DARK, false)
		if A.brow then
			P("Brow", V(0.3, 0.07, 0.06), headCF * CFrame.new(ex, eyeY + 0.2, front - 0.03), A.brow, false)
		end
		if A.cheek then
			P("Cheek", V(0.24, 0.14, 0.05), headCF * CFrame.new(sx * (m.X / 2 + 0.16), muzzleTop - 0.12, front - 0.025), A.cheek, false)
		end
		if A.ear then
			local e = A.ear
			local x, y, z = sx * (h.X / 2 - e.X / 2 + 0.06), h.Y / 2 + e.Y / 2 - 0.05, A.earZ or h.Z * 0.12
			P("Ear", e, headCF * CFrame.new(x, y, z), A.earColor or A.primary, true)
			P("EarInner", V(e.X * 0.55, e.Y * 0.55, 0.05), headCF * CFrame.new(x, y - e.Y * 0.1, z - e.Z / 2 - 0.025), A.earInner or A.secondary, false)
		end
	end
end

-- Cauda curta em degraus
local function tail(P, A, body)
	if not A.tail then return end
	local b = A.body
	local t1 = body * CFrame.new(0, b.Y * 0.25, b.Z / 2 + 0.15)
	P("Tail", V(0.36, 0.36, 0.4), t1, A.primary, true)
	if A.tail == "long" then
		P("Tail", V(0.28, 0.28, 0.55), t1 * CFrame.new(0, -0.12, 0.42), A.primary, true)
		P("Tail", V(0.24, 0.5, 0.24), t1 * CFrame.new(0, -0.42, 0.6), A.primary, true)
		P("TailTip", V(0.34, 0.32, 0.34), t1 * CFrame.new(0, -0.8, 0.6), A.tailTip or shade(A.primary, -0.3), true)
	end
end

local function penguin(P, A, setHead, setBody)
	local b, h = V(1.5, 1.7, 1.3), V(1.3, 1.1, 1.15)
	local feetH = 0.18
	local bodyY = feetH + b.Y / 2
	local body = CFrame.new(0, bodyY, 0)
	P("Body", b, body, A.primary, true)
	P("BackPatch", V(b.X * 0.7, 0.08, b.Z * 0.6), body * CFrame.new(0, b.Y / 2 + 0.04, 0.1), shade(A.primary, 0.1), true)
	P("Belly", V(b.X * 0.72, b.Y * 0.78, 0.1), body * CFrame.new(0, -b.Y * 0.06, -b.Z / 2 - 0.05), A.secondary, false)
	P("BellyInner", V(b.X * 0.48, b.Y * 0.5, 0.05), body * CFrame.new(0, -b.Y * 0.1, -b.Z / 2 - 0.125), shade(A.secondary, -0.05), false)
	for _, sx in ipairs({ -1, 1 }) do
		P("Flipper", V(0.12, b.Y * 0.62, b.Z * 0.55), body * CFrame.new(sx * (b.X / 2 + 0.06), b.Y * 0.02, 0.05), shade(A.primary, 0.08), false)
		P("FlipperTip", V(0.06, b.Y * 0.3, b.Z * 0.3), body * CFrame.new(sx * (b.X / 2 + 0.15), -b.Y * 0.08, 0.1), shade(A.primary, 0.18), false)
		P("Foot", V(0.48, feetH, 0.62), CFrame.new(sx * 0.36, feetH / 2, -0.2), A.accent, true)
	end
	local headCF = CFrame.new(0, bodyY + b.Y / 2 + h.Y / 2 - 0.2, -0.05)
	setHead(headCF)
	P("Head", h, headCF, A.primary, true)
	local faceZ = -h.Z / 2 - 0.04
	P("Face", V(h.X * 0.74, h.Y * 0.62, 0.08), headCF * CFrame.new(0, -h.Y * 0.08, faceZ), A.secondary, false)
	for _, sx in ipairs({ -1, 1 }) do
		P("Eye", V(0.16, 0.16, 0.06), headCF * CFrame.new(sx * 0.26, 0.04, faceZ - 0.07), DARK, false)
		P("Cheek", V(0.18, 0.1, 0.05), headCF * CFrame.new(sx * 0.36, -0.2, faceZ - 0.065), RGB(255, 172, 180), false)
	end
	P("Beak", V(0.42, 0.24, 0.34), headCF * CFrame.new(0, -0.18, faceZ - 0.2), A.accent, true)
	P("BeakTip", V(0.3, 0.18, 0.18), headCF * CFrame.new(0, -0.2, faceZ - 0.45), shade(A.accent, -0.15), false)
	setBody()
	P("Tail", V(0.5, 0.2, 0.3), body * CFrame.new(0, -b.Y / 2 + 0.25, b.Z / 2 + 0.12), A.primary, true)
	return math.max(b.X, b.Z) / 2 + 0.6
end

local function toucan(P, A, setHead, setBody)
	local legH = 0.45
	local b, h = V(1.2, 1.3, 1.5), V(1.1, 1, 1.05)
	local bodyY = legH + b.Y / 2 - 0.05
	local body = CFrame.new(0, bodyY, 0.1)
	P("Body", b, body, A.primary, true)
	P("BackPatch", V(b.X * 0.7, 0.08, b.Z * 0.6), body * CFrame.new(0, b.Y / 2 + 0.04, 0.1), shade(A.primary, 0.12), true)
	P("Chest", V(b.X * 0.7, b.Y * 0.48, 0.08), body * CFrame.new(0, b.Y * 0.14, -b.Z / 2 - 0.04), A.secondary, false)
	P("Vent", V(b.X * 0.5, b.Y * 0.2, 0.06), body * CFrame.new(0, -b.Y * 0.3, -b.Z / 2 - 0.03), RGB(230, 70, 50), false)
	for _, sx in ipairs({ -1, 1 }) do
		P("Wing", V(0.08, b.Y * 0.7, b.Z * 0.75), body * CFrame.new(sx * (b.X / 2 + 0.04), 0, 0.12), shade(A.primary, 0.1), false)
		P("WingTip", V(0.06, b.Y * 0.4, b.Z * 0.4), body * CFrame.new(sx * (b.X / 2 + 0.11), -0.1, 0.3), shade(A.primary, 0.22), false)
		P("Leg", V(0.18, legH, 0.18), CFrame.new(sx * 0.3, legH / 2, 0.1), RGB(90, 110, 170), true)
		P("Toes", V(0.34, 0.08, 0.4), CFrame.new(sx * 0.3, 0.04, 0), RGB(90, 110, 170), false)
	end
	local headCF = CFrame.new(0, bodyY + b.Y / 2 + h.Y / 2 - 0.25, -b.Z / 2 + 0.55)
	setHead(headCF)
	P("Head", h, headCF, A.primary, true)
	local front = -h.Z / 2
	P("Throat", V(h.X * 0.8, h.Y * 0.38, 0.08), headCF * CFrame.new(0, -h.Y * 0.28, front - 0.04), A.secondary, false)
	for _, sx in ipairs({ -1, 1 }) do
		P("EyePatch", V(0.34, 0.32, 0.05), headCF * CFrame.new(sx * h.X * 0.3, h.Y * 0.14, front - 0.025), RGB(80, 170, 230), false)
		P("Eye", V(0.16, 0.16, 0.06), headCF * CFrame.new(sx * h.X * 0.3, h.Y * 0.14, front - 0.08), DARK, false)
	end
	-- bico em faixas de blocos coloridos, afinando e descendo de leve
	local z = front + 0.08
	local bands = {
		{ V(0.56, 0.5, 0.55), RGB(120, 190, 70) },
		{ V(0.5, 0.44, 0.5), RGB(250, 150, 40) },
		{ V(0.42, 0.36, 0.42), RGB(225, 60, 45) },
	}
	local y = -h.Y * 0.06
	for i, band in ipairs(bands) do
		local size = band[1]
		z -= size.Z / 2
		P("Beak", size, headCF * CFrame.new(0, y, z), band[2], true)
		z -= size.Z / 2
		y -= 0.04
	end
	P("BeakStripe", V(0.4, 0.06, 0.5), headCF * CFrame.new(0, -h.Y * 0.06 + 0.28, front + 0.08 - 0.275), RGB(255, 214, 60), false)
	P("BeakTip", V(0.34, 0.3, 0.06), headCF * CFrame.new(0, y + 0.04, z - 0.03), DARK, false)
	setBody()
	P("Tail", V(0.7, 0.18, 0.8), body * CFrame.new(0, -b.Y * 0.1, b.Z / 2 + 0.38), A.primary, true)
	P("UnderTail", V(0.5, 0.06, 0.5), body * CFrame.new(0, -b.Y * 0.1 - 0.12, b.Z / 2 + 0.3), RGB(230, 70, 50), false)
	return b.Z / 2 + 0.1 + 1.5
end

local ART
ART = {
	Capybara = {
		body = V(2.6, 1.6, 3), head = V(1.7, 1.4, 1.5), leg = 0.5, legW = 0.62,
		primary = RGB(170, 112, 66), secondary = RGB(206, 152, 100),
		muzzle = V(1.3, 0.8, 0.55), muzzleColor = RGB(132, 86, 52), nose = RGB(48, 32, 24),
		ear = V(0.32, 0.28, 0.18), earInner = RGB(120, 78, 48), paw = RGB(110, 72, 44),
		cheek = RGB(196, 136, 88), tail = "stub", chest = RGB(196, 140, 92),
	},
	Lion = {
		body = V(2.4, 1.8, 3), head = V(1.6, 1.5, 1.4), leg = 0.75, legW = 0.66,
		primary = RGB(232, 176, 90), secondary = RGB(250, 226, 172),
		muzzle = V(1, 0.7, 0.5), muzzleColor = RGB(250, 226, 172), nose = RGB(90, 50, 36),
		ear = V(0.34, 0.32, 0.18), earZ = -0.2, brow = RGB(150, 76, 30),
		tail = "long", tailTip = RGB(150, 76, 30), chest = RGB(246, 212, 150),
		extraHead = function(P, A, body, headCF)
			local h = A.head
			-- juba em degraus: 3 camadas, cada uma menor e mais clara, mais à frente
			P("Mane", V(h.X + 1.1, h.Y + 1, 0.5), headCF * CFrame.new(0, 0.05, h.Z * 0.2), RGB(160, 84, 34), true)
			P("Mane", V(h.X + 0.6, h.Y + 0.55, 0.12), headCF * CFrame.new(0, 0.03, -0.03), RGB(188, 104, 42), true)
			P("Mane", V(h.X + 0.25, h.Y + 0.2, 0.1), headCF * CFrame.new(0, 0.02, -0.14), RGB(206, 124, 52), true)
			P("ManeTop", V(h.X * 0.7, 0.1, h.Z * 0.5), headCF * CFrame.new(0, h.Y / 2 + 0.05, 0.15), RGB(188, 104, 42), true)
		end,
	},
	PolarBear = {
		body = V(3, 2.2, 3.4), head = V(1.9, 1.7, 1.7), leg = 0.85, legW = 0.85,
		primary = RGB(242, 245, 250), secondary = RGB(200, 216, 232),
		muzzle = V(1.1, 0.8, 0.65), muzzleColor = RGB(226, 233, 242), nose = RGB(35, 40, 48), eye = RGB(35, 40, 48),
		ear = V(0.4, 0.36, 0.2), tail = "stub", cheek = RGB(214, 226, 240),
		extra = function(P, A, body, headCF)
			local b = A.body
			-- placas de gelo/pelo em tons frios
			P("IcePlate", V(b.X * 0.3, 0.06, b.Z * 0.25), body * CFrame.new(-b.X * 0.18, b.Y / 2 + 0.13, -b.Z * 0.18), RGB(226, 236, 248), true)
			P("IcePlate", V(b.X * 0.25, 0.06, b.Z * 0.22), body * CFrame.new(b.X * 0.2, b.Y / 2 + 0.13, b.Z * 0.28), RGB(250, 252, 255), true)
			for _, sx in ipairs({ -1, 1 }) do
				P("FurPlate", V(0.06, b.Y * 0.3, b.Z * 0.25), body * CFrame.new(sx * (b.X / 2 + 0.06), -b.Y * 0.15, -b.Z * 0.25), RGB(214, 226, 240), false)
				P("FurPlate", V(0.05, b.Y * 0.22, b.Z * 0.2), body * CFrame.new(sx * (b.X / 2 + 0.1), b.Y * 0.25, b.Z * 0.3), RGB(230, 238, 248), false)
			end
		end,
	},
	Zebra = {
		body = V(2.1, 1.7, 3), head = V(1.3, 1.45, 1.6), leg = 1, legW = 0.55, headLift = 0.45,
		primary = RGB(250, 250, 248), secondary = RGB(222, 222, 228), accent = RGB(30, 30, 34),
		muzzle = V(1, 0.72, 0.7), muzzleColor = RGB(70, 70, 78), nose = RGB(30, 30, 34),
		ear = V(0.26, 0.55, 0.14), earInner = RGB(70, 70, 78), hoof = RGB(40, 40, 46),
		tail = "long", tailTip = RGB(30, 30, 34), noPatches = true,
		extra = function(P, A, body, headCF, setHead, setBody)
			local b, h, k = A.body, A.head, A.accent
			for i, z in ipairs({ -1.05, -0.55, -0.05, 0.45, 0.95 }) do
				local w = i % 2 == 0 and 0.18 or 0.24
				P("Stripe", V(b.X * 0.92, 0.06, w), body * CFrame.new(0, b.Y / 2 + 0.03, z), k, false)
				for _, sx in ipairs({ -1, 1 }) do
					P("Stripe", V(0.06, b.Y * (0.72 - (i % 2) * 0.12), w), body * CFrame.new(sx * (b.X / 2 + 0.03), b.Y * 0.1, z), k, false)
				end
			end
			for _, pos in ipairs(legPositions(A)) do
				for _, y in ipairs({ A.leg * 0.45, A.leg * 0.75 }) do
					P("Stripe", V(A.legW + 0.06, 0.1, A.legW + 0.06), CFrame.new(pos.X, y, pos.Z), k, false)
				end
			end
			setHead(headCF)
			for _, sx in ipairs({ -1, 1 }) do
				for _, y in ipairs({ 0.3, 0 }) do
					P("Stripe", V(0.05, 0.1, h.Z * 0.55), headCF * CFrame.new(sx * (h.X / 2 + 0.025), y, h.Z * 0.12), k, false)
				end
			end
			P("Stripe", V(h.X * 0.5, 0.08, 0.05), headCF * CFrame.new(0, h.Y * 0.4, -h.Z / 2 - 0.025), k, false)
			-- crina em degraus do alto da cabeça até o dorso
			local crest = {
				{ V(0.22, 0.4, 0.36), headCF * CFrame.new(0, h.Y / 2 + 0.15, h.Z * 0.2) },
				{ V(0.22, 0.34, 0.4), headCF * CFrame.new(0, h.Y / 2 + 0.07, h.Z / 2 + 0.1) },
				{ V(0.22, 0.3, 0.45), body * CFrame.new(0, b.Y / 2 + 0.13, -b.Z / 2 + 0.35) },
				{ V(0.22, 0.22, 0.45), body * CFrame.new(0, b.Y / 2 + 0.09, -b.Z / 2 + 0.8) },
			}
			for i, c in ipairs(crest) do
				if i <= 2 then setHead(headCF) else setBody() end
				P("Crest", c[1], c[2], k, true)
			end
			setBody()
		end,
	},
	Jaguar = {
		body = V(2, 1.6, 3), head = V(1.5, 1.35, 1.35), leg = 0.65, legW = 0.58,
		primary = RGB(240, 176, 70), secondary = RGB(252, 236, 200), accent = RGB(60, 40, 24),
		muzzle = V(0.95, 0.62, 0.48), muzzleColor = RGB(252, 236, 200), nose = RGB(70, 44, 30),
		ear = V(0.3, 0.28, 0.16), tail = "long", tailTip = RGB(60, 40, 24),
		chest = RGB(252, 236, 200), brow = RGB(200, 140, 50), noPatches = true,
		extra = function(P, A, body, headCF)
			local b, k = A.body, A.accent
			local rng = Random.new(7)
			-- rosetas: grupinhos de 3 placas nas costas e nas laterais
			for _ = 1, 7 do
				local x, z = rng:NextNumber(-b.X * 0.32, b.X * 0.32), rng:NextNumber(-b.Z * 0.38, b.Z * 0.38)
				for _, o in ipairs({ V(0, 0, 0), V(0.2, 0, 0.08), V(0.06, 0, 0.22) }) do
					P("Spot", V(0.16, 0.06, 0.16), body * CFrame.new(x + o.X, b.Y / 2 + 0.03, z + o.Z), k, false)
				end
			end
			for _, sx in ipairs({ -1, 1 }) do
				for _ = 1, 5 do
					local y, z = rng:NextNumber(-b.Y * 0.2, b.Y * 0.3), rng:NextNumber(-b.Z * 0.38, b.Z * 0.38)
					for _, o in ipairs({ V(0, 0, 0), V(0, 0.18, 0.1), V(0, 0.04, 0.24) }) do
						P("Spot", V(0.06, 0.16, 0.16), body * CFrame.new(sx * (b.X / 2 + 0.03), y + o.Y, z + o.Z), k, false)
					end
				end
			end
		end,
	},
	Penguin = { kind = "penguin", primary = RGB(40, 46, 66), secondary = RGB(250, 250, 250), accent = RGB(255, 165, 40) },
	Toucan = { kind = "bird", primary = RGB(32, 32, 38), secondary = RGB(255, 236, 160) },
}
-- Sprint 1: Jungle e Volcanic (só blocos; detalhes em placas finas, brilho de lava em Neon) --------
local BLACK2 = RGB(34, 34, 38)
ART.Gorilla = {
	body = V(2.8, 2.4, 2.6), head = V(1.8, 1.7, 1.6), leg = 1.1, legW = 0.9, headLift = 0.2,
	primary = RGB(52, 50, 56), secondary = RGB(110, 104, 110),
	muzzle = V(1.2, 0.8, 0.5), muzzleColor = RGB(96, 86, 90), nose = RGB(30, 28, 32),
	ear = V(0.3, 0.4, 0.18), earInner = RGB(96, 86, 90), brow = RGB(30, 28, 32), chest = RGB(84, 80, 88),
	extra = function(P, A, body)
		local b = A.body
		P("Silverback", V(b.X * 0.7, 0.1, b.Z * 0.45), body * CFrame.new(0, b.Y / 2 + 0.17, b.Z * 0.18), RGB(170, 170, 178), true)
	end,
}
ART.Panda = {
	body = V(2.6, 2.2, 2.8), head = V(2, 1.8, 1.7), leg = 0.8, legW = 0.85,
	primary = RGB(245, 245, 240), secondary = RGB(220, 220, 215), legColor = BLACK2,
	muzzle = V(1, 0.7, 0.5), muzzleColor = RGB(250, 250, 246), nose = BLACK2,
	ear = V(0.45, 0.42, 0.2), earColor = BLACK2, earInner = RGB(70, 70, 74), tail = "stub", noPatches = true,
	extraHead = function(P, A, body, headCF)
		local h, m = A.head, A.muzzle
		local eyeY = math.max(h.Y * 0.14, -h.Y / 2 + m.Y + 0.05 + 0.14)
		for _, sx in ipairs({ -1, 1 }) do
			P("EyePatch", V(0.46, 0.4, 0.05), headCF * CFrame.new(sx * h.X * 0.24, eyeY - 0.04, -h.Z / 2 - 0.025), BLACK2, false)
		end
	end,
	extra = function(P, A, body)
		local b = A.body
		P("ShoulderBand", V(b.X + 0.1, b.Y * 0.55, 0.8), body * CFrame.new(0, 0.05, -b.Z * 0.2), BLACK2, true)
	end,
}
ART.Salamander = {
	body = V(1.4, 0.8, 3.2), head = V(1.2, 0.8, 1.2), leg = 0.35, legW = 0.45,
	primary = RGB(30, 30, 36), secondary = RGB(255, 190, 40),
	muzzle = V(0.9, 0.45, 0.4), muzzleColor = RGB(44, 44, 50), nose = RGB(20, 20, 24), eyeSpread = 0.3,
	noPatches = true,
	extra = function(P, A, body)
		local b = A.body
		-- cauda rente ao chão, em degraus
		P("Tail", V(0.55, 0.4, 1.2), body * CFrame.new(0, -0.1, b.Z / 2 + 0.55), A.primary, true)
		P("Tail", V(0.38, 0.3, 1), body * CFrame.new(0, -0.15, b.Z / 2 + 1.6), A.primary, true)
		P("TailTip", V(0.26, 0.24, 0.5), body * CFrame.new(0, -0.18, b.Z / 2 + 2.3), RGB(255, 190, 40), false)
		for i, o in ipairs({ { -0.3, -1.1 }, { 0.25, -0.5 }, { -0.2, 0.1 }, { 0.3, 0.7 }, { -0.25, 1.2 } }) do
			P("Spot", V(0.42, 0.06, 0.5), body * CFrame.new(o[1], b.Y / 2 + 0.03, o[2]), RGB(255, 190, 40), false)
		end
	end,
}
ART.LavaTurtle = {
	body = V(2.4, 1.2, 2.8), head = V(1.1, 1, 1.2), leg = 0.5, legW = 0.7,
	primary = RGB(110, 90, 80), secondary = RGB(150, 120, 100),
	muzzle = V(0.8, 0.5, 0.4), muzzleColor = RGB(130, 105, 90), nose = RGB(40, 30, 28), tail = "stub", noPatches = true,
	extra = function(P, A, body)
		local b = A.body
		P("Shell", V(b.X + 0.4, 1, b.Z + 0.4), body * CFrame.new(0, b.Y / 2 + 0.4, 0.1), RGB(60, 52, 50), true)
		P("Shell", V(b.X - 0.4, 0.6, b.Z - 0.6), body * CFrame.new(0, b.Y / 2 + 1.2, 0.1), RGB(76, 64, 60), true)
		for _, o in ipairs({ { -0.5, 0, b.Z * 0.6 }, { 0.5, 0, b.Z * 0.6 }, { 0, 0, b.Z * 0.35 } }) do
			local lava = P("Lava", V(0.22, 0.06, o[3]), body * CFrame.new(o[1], b.Y / 2 + 1.53, 0.1), RGB(255, 110, 30), false)
			lava.Material = Enum.Material.Neon
		end
	end,
}
ART.MagmaDragon = {
	body = V(3.4, 2.4, 4.2), head = V(2, 1.7, 2.2), leg = 1.1, legW = 1, headLift = 0.3,
	primary = RGB(140, 30, 26), secondary = RGB(255, 140, 40),
	muzzle = V(1.4, 0.9, 1), muzzleColor = RGB(118, 26, 24), nose = RGB(30, 10, 10), brow = RGB(60, 10, 10),
	tail = "long", tailTip = RGB(255, 120, 30), chest = RGB(255, 140, 40), noPatches = true,
	extra = function(P, A, body, headCF, setHead, setBody)
		local b, h = A.body, A.head
		setHead(headCF)
		for _, sx in ipairs({ -1, 1 }) do
			P("Horn", V(0.35, 1, 0.35), headCF * CFrame.new(sx * h.X * 0.3, h.Y / 2 + 0.5, h.Z * 0.2), RGB(60, 40, 36), true)
			P("HornTip", V(0.22, 0.4, 0.22), headCF * CFrame.new(sx * h.X * 0.3, h.Y / 2 + 1.2, h.Z * 0.25), RGB(255, 200, 120), false)
		end
		setBody()
		for _, sx in ipairs({ -1, 1 }) do
			local wing = body * CFrame.new(sx * (b.X / 2 + 0.3), b.Y / 2 + 0.6, 0) * CFrame.Angles(0, 0, sx * math.rad(-35))
			P("Wing", V(0.2, 2.4, 3.2), wing, RGB(110, 24, 22), true)
			local m = P("WingGlow", V(0.08, 1.6, 2.4), wing * CFrame.new(sx * 0.14, 0.1, 0), RGB(255, 110, 30), false)
			m.Material = Enum.Material.Neon
		end
		for i, z in ipairs({ -1.4, -0.5, 0.4, 1.3 }) do
			P("Spike", V(0.5, 0.6 - i * 0.06, 0.6), body * CFrame.new(0, b.Y / 2 + 0.3, z), RGB(255, 140, 40), true)
		end
	end,
}
ART.Phoenix = { kind = "phoenix", primary = RGB(230, 70, 30), secondary = RGB(255, 190, 50) }

local function phoenix(P, A, setHead, setBody)
	local legH = 0.5
	local b, h = V(1.4, 1.4, 1.6), V(1.1, 1, 1.1)
	local bodyY = legH + b.Y / 2 - 0.05
	local body = CFrame.new(0, bodyY, 0.1)
	local GOLD, FLAME = RGB(255, 200, 60), RGB(255, 120, 30)
	P("Body", b, body, A.primary, true)
	P("Chest", V(b.X * 0.7, b.Y * 0.55, 0.08), body * CFrame.new(0, b.Y * 0.08, -b.Z / 2 - 0.04), A.secondary, false)
	for _, sx in ipairs({ -1, 1 }) do
		local wing = body * CFrame.new(sx * (b.X / 2 + 0.06), 0.25, 0.15) * CFrame.Angles(0, 0, sx * math.rad(-25))
		P("Wing", V(0.12, b.Y * 0.9, b.Z * 0.85), wing, A.primary, false)
		local tip = P("WingTip", V(0.08, b.Y * 0.5, b.Z * 0.5), wing * CFrame.new(sx * 0.08, b.Y * 0.45, 0.1), GOLD, false)
		tip.Material = Enum.Material.Neon
		P("Leg", V(0.2, legH, 0.2), CFrame.new(sx * 0.32, legH / 2, 0.1), RGB(200, 140, 40), true)
		P("Toes", V(0.36, 0.08, 0.42), CFrame.new(sx * 0.32, 0.04, 0), RGB(200, 140, 40), false)
	end
	local headCF = CFrame.new(0, bodyY + b.Y / 2 + h.Y / 2 - 0.25, -b.Z / 2 + 0.55)
	setHead(headCF)
	P("Head", h, headCF, A.primary, true)
	local front = -h.Z / 2
	for _, sx in ipairs({ -1, 1 }) do
		P("Eye", V(0.16, 0.16, 0.06), headCF * CFrame.new(sx * h.X * 0.28, h.Y * 0.12, front - 0.03), RGB(28, 28, 32), false)
	end
	P("Beak", V(0.46, 0.34, 0.5), headCF * CFrame.new(0, -h.Y * 0.12, front - 0.2), GOLD, true)
	P("BeakTip", V(0.32, 0.22, 0.2), headCF * CFrame.new(0, -h.Y * 0.18, front - 0.55), RGB(220, 150, 40), false)
	for i = 1, 3 do
		local c = P("Crest", V(0.18, 0.4 + i * 0.12, 0.3), headCF * CFrame.new(0, h.Y / 2 + 0.2 + i * 0.06, -0.3 + i * 0.25) * CFrame.Angles(math.rad(-20), 0, 0), i == 2 and GOLD or FLAME, false)
		c.Material = Enum.Material.Neon
	end
	setBody()
	for i, o in ipairs({ { -0.35, -20 }, { 0, -10 }, { 0.35, -20 } }) do
		local f = P("TailFeather", V(0.3, 0.12, 1.6), body * CFrame.new(o[1], -0.1, b.Z / 2 + 0.75) * CFrame.Angles(math.rad(o[2]), 0, 0), i == 2 and GOLD or FLAME, false)
		f.Material = Enum.Material.Neon
	end
	return b.Z / 2 + 1.8
end

Builders.ART = ART

-- Variantes: raridade (escala, contorno, brilhos) e mutação (Giant, Golden, Frost, Rainbow).
-- A silhueta em blocos e os studs nunca mudam; só cores, escala e efeitos.
local CollectionService = game:GetService("CollectionService")
local KEEP_COLOR = { Eye = true, Nose = true, Nostril = true, BeakTip = true, Root = true, Hip = true, HeadPivot = true }
local GOLD_DARK, GOLD_LIGHT = RGB(150, 98, 18), RGB(255, 222, 96)
local ICE = RGB(170, 220, 255)

local function sparkles(root, color, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparkles"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Rate = rate or 5
	e.Speed = NumberRange.new(1, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = root
	return e
end

function Builders.ApplyVariant(model, rarity, mutation)
	local R = Config.Rarities[rarity] or Config.Rarities.Common
	local M = Config.Mutations[mutation] or Config.Mutations.Normal
	rarity, mutation = R.name, M.name
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Mutation", mutation)
	local root = model.PrimaryPart

	-- cores (olhos, nariz e ponta do bico continuam escuros)
	if mutation ~= "Normal" and mutation ~= "Giant" then
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and not KEEP_COLOR[p.Name] then
				local c = p.Color
				local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
				if mutation == "Golden" then
					p.Color = GOLD_DARK:Lerp(GOLD_LIGHT, math.clamp(lum * 1.15, 0, 1))
					if p.Material == Enum.Material.Plastic then p.Reflectance = 0.08 end
				elseif mutation == "Frost" then
					p.Color = c:Lerp(ICE, 0.55)
				elseif mutation == "Rainbow" then
					local off = ((p.Position.Y * 0.07) + (p.Position.Z * 0.05)) % 1
					p:SetAttribute("Lum", lum)
					p:SetAttribute("HueOff", off)
					p.Color = Color3.fromHSV(off, 0.62, 0.55 + lum * 0.45)
				end
			end
		end
	end

	-- escala (o pivô é a Root, no chão: os pés continuam em Y = 0)
	local scale = R.scale * M.scale
	if scale ~= 1 then
		model:ScaleTo(scale)
		model:SetAttribute("Radius", (model:GetAttribute("Radius") or 1.5) * scale)
	end

	-- efeitos
	if R.highlight then
		local h = Instance.new("Highlight")
		h.Name = "RarityGlow"
		h.FillColor = R.color
		h.OutlineColor = R.color
		h.FillTransparency = 0.85
		h.OutlineTransparency = 0.35
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
	end
	if R.sparkles then
		sparkles(root, R.color, rarity == "Mythic" and 8 or 5)
	end
	if mutation == "Frost" then
		local light = Instance.new("PointLight")
		light.Color = ICE
		light.Range = 10
		light.Brightness = 1.4
		light.Parent = root
		local snow = sparkles(root, RGB(235, 248, 255), 6)
		snow.Name = "Snow"
		snow.Acceleration = Vector3.new(0, -2, 0)
	elseif mutation == "Golden" then
		local light = Instance.new("PointLight")
		light.Color = RGB(255, 210, 110)
		light.Range = 7
		light.Brightness = 0.8
		light.Parent = root
	elseif mutation == "Rainbow" then
		CollectionService:AddTag(model, "RainbowAnimal")
		local e = sparkles(root, RGB(255, 255, 255), 10)
		e.Name = "RainbowSparkles"
		e.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, RGB(255, 80, 80)), ColorSequenceKeypoint.new(0.25, RGB(255, 220, 60)),
			ColorSequenceKeypoint.new(0.5, RGB(90, 230, 120)), ColorSequenceKeypoint.new(0.75, RGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, RGB(220, 90, 255)),
		})
	end
	return model
end

-- Mutações de clima: placas finas, blocos neon e partículas presos ao quadril (pulam junto).
-- Tudo em blocos (skill zoo-art-direction); as partículas somem no modo gráfico leve.
local function weatherPart(model, name, size, cf, color, neon, transparency)
	local hip = model:FindFirstChild("Hip") or model.PrimaryPart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	local w = Instance.new("WeldConstraint")
	w.Part0 = hip
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

local function weatherEmitter(parent, name, color, rate, speed, size, accel)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.15, 1)
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Rate = rate
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = accel or Vector3.zero
	e.Parent = parent
	return e
end

function Builders.ApplyWeatherMutation(model, id)
	local body = model:FindFirstChild("Body")
	if not body or model:FindFirstChild("Weather_" .. id) then return end
	local tag = Instance.new("Folder")
	tag.Name = "Weather_" .. id
	tag.Parent = model
	local cf, s = body.CFrame, body.Size
	local top = cf * CFrame.new(0, s.Y / 2, 0)
	local k = s.X / 2.4 -- escala dos detalhes pelo tamanho do corpo
	if id == "Soaked" then
		-- poças de água em placas finas nas costas e gotas caindo
		weatherPart(model, "WaterPlate", Vector3.new(s.X * 0.7, 0.08, s.Z * 0.55), top * CFrame.new(0, 0.3, -s.Z * 0.08), Color3.fromRGB(90, 170, 245), false, 0.3)
		weatherPart(model, "WaterPlate", Vector3.new(s.X * 0.4, 0.06, s.Z * 0.3), top * CFrame.new(s.X * 0.1, 0.37, s.Z * 0.15), Color3.fromRGB(150, 210, 255), false, 0.25)
		local drip = weatherPart(model, "Drip", Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 0.2, 0), Color3.new(1, 1, 1), false, 1)
		weatherEmitter(drip, "Drops", Color3.fromRGB(120, 190, 255), 6, 1, 0.25 * k, Vector3.new(0, -12, 0))
	elseif id == "Electrified" then
		-- raios em zigue-zague de blocos neon nas laterais
		for _, sx in ipairs({ -1, 1 }) do
			local side = cf * CFrame.new(sx * (s.X / 2 + 0.05), 0, 0)
			for i, o in ipairs({ { -0.35, 0.3 }, { 0, -0.05 }, { 0.35, 0.25 } }) do
				weatherPart(model, "Bolt", Vector3.new(0.08, 0.5 * k, 0.16 * k), side * CFrame.new(0, o[2] * s.Y, o[1] * s.Z) * CFrame.Angles(math.rad(i % 2 == 0 and 35 or -35), 0, 0), Color3.fromRGB(255, 225, 60), true)
			end
		end
		local core = weatherPart(model, "Spark", Vector3.new(0.2, 0.2, 0.2), cf, Color3.new(1, 1, 1), false, 1)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 225, 80)
		light.Range = 8
		light.Brightness = 1.2
		light.Parent = core
		weatherEmitter(core, "Sparks", Color3.fromRGB(255, 240, 120), 8, 5, 0.3 * k)
	elseif id == "Starlight" then
		-- três estrelas de blocos neon (cruz) flutuando acima das costas
		for i, o in ipairs({ { -0.3, 0.9, 0 }, { 0.3, 1.2, 0.2 }, { 0, 1.5, -0.3 } }) do
			local c = top * CFrame.new(o[1] * s.X, o[2] * k, o[3] * s.Z) * CFrame.Angles(0, i, 0)
			weatherPart(model, "Star", Vector3.new(0.45 * k, 0.12 * k, 0.12 * k), c, Color3.fromRGB(255, 240, 160), true)
			weatherPart(model, "Star", Vector3.new(0.12 * k, 0.45 * k, 0.12 * k), c, Color3.fromRGB(255, 240, 160), true)
		end
		local glow = weatherPart(model, "Glow", Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 1.2 * k, 0), Color3.new(1, 1, 1), false, 1)
		weatherEmitter(glow, "Twinkle", Color3.fromRGB(255, 245, 190), 5, 1, 0.35 * k)
	elseif id == "Cosmic" then
		-- placas de "galáxia" roxas com pontinhos neon e poeira estelar
		weatherPart(model, "CosmicPlate", Vector3.new(s.X * 0.8, 0.08, s.Z * 0.7), top * CFrame.new(0, 0.3, 0), Color3.fromRGB(70, 30, 120), false)
		for i = 1, 5 do
			local a = i * 1.3
			weatherPart(model, "CosmicDot", Vector3.new(0.14, 0.06, 0.14) * k, top * CFrame.new(math.cos(a) * s.X * 0.3, 0.37, math.sin(a) * s.Z * 0.28), i % 2 == 0 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 140, 255), true)
		end
		local dust = weatherPart(model, "Dust", Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 0.4, 0), Color3.new(1, 1, 1), false, 1)
		weatherEmitter(dust, "Stardust", Color3.fromRGB(190, 120, 255), 7, 1.5, 0.3 * k)
	end
	local list = model:GetAttribute("WeatherMutations")
	model:SetAttribute("WeatherMutations", list and (list .. "," .. id) or id)
end

-- quantas juntas o modelo tem: o cliente só começa a animar quando todas chegaram
local function markJoints(model)
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Weld") and d.Name:sub(-5) == "Joint" then n += 1 end
	end
	model:SetAttribute("JointCount", n)
end

function Builders.Animal(speciesId, rarity, mutation)
	local sculpt = Sculpts[speciesId]
	if sculpt then
		local model = sculpt().model
		local _, size = model:GetBoundingBox()
		model:SetAttribute("Radius", math.max(size.X, size.Z) * 0.4)
		markJoints(model)
		Builders.ApplyVariant(model, rarity, mutation)
		return model
	end
	local A = ART[speciesId]
	local model, P, setHead, setBody = newRig(speciesId)
	local radius
	if A.kind == "penguin" then
		radius = penguin(P, A, setHead, setBody)
	elseif A.kind == "bird" then
		radius = toucan(P, A, setHead, setBody)
	elseif A.kind == "phoenix" then
		radius = phoenix(P, A, setHead, setBody)
	else
		local body, headCF = quadruped(P, A)
		setHead(headCF)
		head(P, A, headCF)
		if A.extraHead then A.extraHead(P, A, body, headCF) end
		setBody()
		tail(P, A, body)
		if A.extra then A.extra(P, A, body, headCF, setHead, setBody) end
		setBody()
		radius = math.max(A.body.X / 2, A.body.Z / 2 + A.head.Z - 0.35 + A.muzzle.Z)
	end
	model:SetAttribute("Radius", radius)
	markJoints(model)
	Builders.ApplyVariant(model, rarity, mutation)
	return model
end

-- Recinto ---------------------------------------------------------------
local function foodColors(enc)
	local first = enc.animals[1]
	if first and first.species == "Penguin" then return { RGB(170, 195, 220), RGB(140, 170, 200) } end
	if first and Config.Species[first.species].predator then return { RGB(220, 80, 80), RGB(245, 235, 220) } end
	return { RGB(230, 200, 90), RGB(130, 190, 70) }
end

function Builders.Enclosure(plot, enc, ownerUserId)
	local cf, W, D = Builders.EnclosureCFrame(plot, enc)
	local st = BIOME_STYLE[enc.biome]
	local hx, hz = W / 2 - 0.2, D / 2 - 0.2
	local top = Builders.FLOOR_TOP

	local model = Instance.new("Model")
	model.Name = enc.id
	model:SetAttribute("EnclosureId", enc.id)
	model:SetAttribute("OwnerUserId", ownerUserId)

	local floor = block(model, { Name = "Floor", Size = V(W - 0.4, top, D - 0.4), CFrame = cf * CFrame.new(0, top / 2, 0), Color = st.floor })
	model.PrimaryPart = floor

	for _, sg in ipairs({ -1, 1 }) do
		block(model, { Name = "Rim", Size = V(W - 0.4, 0.4, 0.6), CFrame = cf * CFrame.new(0, top + 0.2, sg * (hz - 0.4)), Color = st.rim })
		block(model, { Name = "Rim", Size = V(0.6, 0.4, D - 1.6), CFrame = cf * CFrame.new(sg * (hx - 0.4), top + 0.2, 0), Color = st.rim })
	end

	local function post(x, z)
		block(model, { Name = "Post", Size = V(0.7, 3.2, 0.7), CFrame = cf * CFrame.new(x, top + 1.6, z), Color = st.post })
		block(model, { Name = "Cap", Size = V(1, 0.35, 1), CFrame = cf * CFrame.new(x, top + 3.37, z), Color = st.cap })
	end
	local nx, nz = math.max(2, math.floor(W / 4)), math.max(2, math.floor(D / 4))
	for i = 0, nx do
		local t = -hx + 2 * hx * i / nx
		post(t, -hz)
		post(t, hz)
	end
	for i = 1, nz - 1 do
		local t = -hz + 2 * hz * i / nz
		post(-hx, t)
		post(hx, t)
	end
	for _, y in ipairs({ top + 1.1, top + 2.4 }) do
		for _, sg in ipairs({ -1, 1 }) do
			block(model, { Name = "Rail", Size = V(W - 0.4, 0.35, 0.3), CFrame = cf * CFrame.new(0, y, sg * hz), Color = st.rail })
			block(model, { Name = "Rail", Size = V(0.3, 0.35, D - 0.4), CFrame = cf * CFrame.new(sg * hx, y, 0), Color = st.rail })
		end
	end

	-- Comedouro (canto frente-direita)
	local feeder = cf * CFrame.new(hx - 1.9, top, hz - 1.6)
	block(model, { Name = "Feeder", Size = V(2.4, 0.9, 1.4), CFrame = feeder * CFrame.new(0, 0.45, 0), Color = RGB(200, 90, 60) })
	local food = Instance.new("Model")
	food.Name = "Food"
	local colors = foodColors(enc)
	for k = -1, 1 do
		smooth(food, { Name = "Bit", Size = V(0.6, 0.4, 0.6), CFrame = feeder * CFrame.new(k * 0.6, 1.05, (k % 2) * 0.15) * CFrame.Angles(0, k * 0.6, 0), Color = colors[(k % 2) + 1], CanQuery = false })
	end
	food.Parent = model

	if enc.keeper then
		local keeper = Builders.Person(RGB(214, 186, 120), RGB(80, 110, 70), RGB(236, 196, 156), RGB(90, 130, 70), RGB(110, 70, 40))
		keeper.Name = "Keeper"
		keeper:PivotTo(cf * CFrame.new(-hx + 1, 0.1, hz + 1.4) * CFrame.Angles(0, math.pi, 0))
		keeper.Parent = model
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign"
	-- tamanho em studs (skill zoo-world-scale §2): encolhe com a distância e some longe
	bb.Size = UDim2.new(5.6, 0, 1.05, 0)
	bb.StudsOffsetWorldSpace = V(0, 6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 45
	bb.Parent = floor
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = RGB(255, 248, 230)
	label.TextColor3 = RGB(54, 44, 32)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = Config.Biomes[enc.biome].name
	label.Parent = bb
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke", label)
	stroke.Color = st.rim
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding", label)
	pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)

	local animals = Instance.new("Folder")
	animals.Name = "Animals"
	animals.Parent = model
	return model
end

return Builders
