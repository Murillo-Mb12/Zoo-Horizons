-- PartKit: peças reutilizáveis no estilo do zoológico (skill zoo-art-direction).
-- Olhos em 3 camadas, focinhos chanfrados, troncos afunilados, copas em camadas e bordas de pedra.
-- Todas as funções aceitam `weld`: se vier uma Part (a Root de um animal), as peças ficam
-- soltas e soldadas a ela; sem `weld`, ficam ancoradas (decoração e mapa).

local PartKit = {}
local RGB = Color3.fromRGB
local V = Vector3.new
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

PartKit.CHARCOAL = RGB(35, 40, 48)
PartKit.PUPIL = RGB(12, 12, 16)
PartKit.WHITE = RGB(255, 255, 255)
PartKit.STONES = { RGB(150, 146, 140), RGB(132, 128, 124), RGB(168, 162, 154), RGB(118, 116, 112) }

function PartKit.Part(parent, className, props, weld)
	local p = Instance.new(className or "Part")
	if props.Shape then p.Shape = props.Shape end
	p.Anchored = weld == nil
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = weld == nil
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Shape" then p[k] = v end
	end
	if weld then
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = weld
		w.Part1 = p
		w.Parent = p
	end
	p.Parent = parent
	return p
end

-- Elipsoide (SpecialMesh Sphere): silhuetas arredondadas de qualquer proporção
function PartKit.Ellipsoid(parent, size, cf, color, weld, name)
	local p = PartKit.Part(parent, "Part", { Name = name or "Round", Size = size, CFrame = cf, Color = color }, weld)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Cilindro com o eixo no Y local de cf
function PartKit.Cylinder(parent, length, diameter, cf, color, weld, name)
	return PartKit.Part(parent, "Part", { Name = name or "Cylinder", Shape = Enum.PartType.Cylinder, Size = V(length, diameter, diameter), CFrame = cf * UPRIGHT, Color = color }, weld)
end

-- Variação de cor (+/- amount em cada canal RGB)
function PartKit.Vary(color, rng, amount)
	amount = amount or 12
	local function c(v)
		return math.clamp(math.floor(v * 255 + 0.5) + rng:NextInteger(-amount, amount), 0, 255)
	end
	return RGB(c(color.R), c(color.G), c(color.B))
end

-- Ponto e normal na superfície de um elipsoide (tamanho `size`, centrado em cf), dado x e y locais.
-- Retorna uma CFrame no ponto da frente (-Z) com o -Z apontando para fora da superfície.
function PartKit.SurfaceFront(cf, size, x, y)
	local a, b, c = size.X / 2, size.Y / 2, size.Z / 2
	local k = 1 - (x / a) ^ 2 - (y / b) ^ 2
	local z = -c * math.sqrt(math.max(k, 0.02))
	local localPoint = V(x, y, z)
	local normal = V(x / (a * a), y / (b * b), z / (c * c)).Unit
	local worldPoint = cf * localPoint
	local worldNormal = cf:VectorToWorldSpace(normal)
	return CFrame.lookAt(worldPoint, worldPoint + worldNormal)
end

-- Ponto na lateral (+X ou -X) de um elipsoide, para manchas e listras
function PartKit.SurfaceSide(cf, size, side, y, z)
	local a, b, c = size.X / 2, size.Y / 2, size.Z / 2
	local k = 1 - (y / b) ^ 2 - (z / c) ^ 2
	local x = side * a * math.sqrt(math.max(k, 0.02))
	local normal = V(x / (a * a), y / (b * b), z / (c * c)).Unit
	local worldPoint = cf * V(x, y, z)
	return CFrame.lookAt(worldPoint, worldPoint + cf:VectorToWorldSpace(normal))
end

-- Olho em 3 camadas: aro escuro + pupila + brilho branco 0.05 studs à frente.
-- cf = centro do olho na superfície do rosto, -Z para fora. d = largura do olho.
function PartKit.Eye(parent, cf, d, weld, rimColor)
	PartKit.Ellipsoid(parent, V(d, d * 1.18, 0.1), cf, rimColor or PartKit.CHARCOAL, weld, "EyeRim")
	PartKit.Ellipsoid(parent, V(d * 0.64, d * 0.8, 0.1), cf * CFrame.new(0, -d * 0.04, -0.04), PartKit.PUPIL, weld, "Pupil")
	PartKit.Ellipsoid(parent, V(d * 0.26, d * 0.26, 0.06), cf * CFrame.new(d * 0.14, d * 0.2, -0.09), PartKit.WHITE, weld, "EyeShine")
end

-- Focinho chanfrado: bloco central + cunha em cima (chanfro superior) + cunha invertida embaixo (queixo).
-- cf = centro do focinho, frente = -Z.
function PartKit.Muzzle(parent, cf, size, color, weld, noseColor, mouthColor)
	local hMid, hTop, hBot = size.Y * 0.5, size.Y * 0.3, size.Y * 0.2
	local yMid = -size.Y / 2 + hBot + hMid / 2
	PartKit.Part(parent, "Part", { Name = "Muzzle", Size = V(size.X, hMid, size.Z), CFrame = cf * CFrame.new(0, yMid, 0), Color = color }, weld)
	PartKit.Part(parent, "WedgePart", { Name = "MuzzleTop", Size = V(size.X, hTop, size.Z), CFrame = cf * CFrame.new(0, yMid + hMid / 2 + hTop / 2, 0), Color = color }, weld)
	PartKit.Part(parent, "WedgePart", { Name = "MuzzleChin", Size = V(size.X, hBot, size.Z), CFrame = cf * CFrame.new(0, -size.Y / 2 + hBot / 2, 0) * CFrame.Angles(0, 0, math.pi), Color = color }, weld)
	if noseColor then
		PartKit.Ellipsoid(parent, V(size.X * 0.44, size.Y * 0.28, size.Z * 0.3), cf * CFrame.new(0, yMid + hMid * 0.32, -size.Z / 2 - 0.02), noseColor, weld, "Nose")
	end
	if mouthColor then
		PartKit.Part(parent, "Part", { Name = "Mouth", Size = V(size.X * 0.36, 0.07, 0.05), CFrame = cf * CFrame.new(0, yMid - hMid * 0.32, -size.Z / 2 - 0.02), Color = mouthColor }, weld)
	end
end

-- Menor Y (mundo) de uma peça, considerando a rotação
local function minY(p)
	local h = p.Size / 2
	local low = math.huge
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				low = math.min(low, (p.CFrame * V(sx * h.X, sy * h.Y, sz * h.Z)).Y)
			end
		end
	end
	return low
end
PartKit.MinY = minY

-- Tronco afunilado (cilindros) com raízes em cunha no Y do chão. Retorna a CFrame do topo.
function PartKit.Trunk(parent, cf, height, baseD, topD, color, rootColor, rng, segments, roots)
	segments = segments or 3
	local segH = height / segments
	for i = 1, segments do
		local t = (i - 0.5) / segments
		local d = baseD + (topD - baseD) * t
		-- o primeiro segmento começa exatamente no chão; os outros se sobrepõem 0.1 ao de baixo
		local centerY = (i - 0.5) * segH + (i == 1 and 0.05 or -0.05)
		local seg = PartKit.Cylinder(parent, segH + 0.1, d, cf * CFrame.new(0, centerY, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), PartKit.Vary(color, rng, 6), nil, "Trunk")
		if i == 1 then seg.CanCollide = true end
	end
	roots = roots or 4
	local rh, rl, rw = baseD * 0.7, baseD * 0.85, baseD * 0.38
	for i = 1, roots do
		local a = (i / roots) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		PartKit.Part(parent, "WedgePart", {
			Name = "Root", Size = V(rw, rh, rl),
			CFrame = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, rh / 2, baseD * 0.4 + rl / 2 - 0.05) * CFrame.Angles(0, math.pi, 0),
			Color = rootColor or color,
		})
	end
	return cf * CFrame.new(0, height, 0)
end

-- Copa em camadas: `count` blocos girados (CFrame.Angles) e sobrepostos dentro de um elipsoide.
-- Os de baixo são mais largos e afastados; os de cima, menores e centrais. Cor varia +/-12.
-- flat < 1 achata os blocos (acácia). floorY impede que algum bloco atravesse o chão.
function PartKit.Canopy(parent, centerCF, radius, count, baseColor, rng, minSize, maxSize, flat, floorY)
	flat = flat or 1
	local parts = {}
	for i = 1, count do
		local layer = count > 1 and (i - 1) / (count - 1) or 0.5
		local a = i * 2.39996 + rng:NextNumber(-0.25, 0.25)
		local rr = (1 - layer * 0.65) * rng:NextNumber(0.45, 0.9)
		local off = V(math.cos(a) * radius.X * rr, (layer - 0.45) * radius.Y * 1.4, math.sin(a) * radius.Z * rr)
		local s = rng:NextNumber(minSize, maxSize) * (1 - layer * 0.3)
		local cf = centerCF * CFrame.new(off) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), rng:NextNumber(-0.3, 0.3))
		local p = PartKit.Part(parent, "Part", { Name = "Leaves", Size = V(s, s * rng:NextNumber(0.68, 0.92) * flat, s), CFrame = cf, Color = PartKit.Vary(baseColor, rng, 12) })
		if floorY then
			local low = minY(p)
			if low < floorY then p.CFrame += V(0, floorY - low, 0) end
		end
		table.insert(parts, p)
	end
	return parts
end

-- Borda de pedras quadradas variadas em círculo (lagos). Base das pedras no Y de cf.
function PartKit.StoneBorder(parent, cf, radius, count, rng)
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local w = rng:NextNumber(0.75, 1.15)
		local h, d = rng:NextNumber(0.4, 0.8), w * rng:NextNumber(0.85, 1.1)
		local r = radius + rng:NextNumber(-0.15, 0.15)
		PartKit.Part(parent, "Part", {
			Name = "Stone", Size = V(w, h, d),
			CFrame = cf * CFrame.new(math.cos(a) * r, h / 2, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2 + rng:NextNumber(-0.35, 0.35), 0),
			Color = PartKit.Vary(PartKit.STONES[rng:NextInteger(1, #PartKit.STONES)], rng, 8),
			Material = Enum.Material.Plastic, TopSurface = Enum.SurfaceType.Studs,
		})
	end
end

-- Estilo voxel-studs (skill zoo-art-direction) --------------------------------
PartKit.GREENS = { RGB(62, 142, 54), RGB(78, 160, 62), RGB(54, 128, 50), RGB(96, 176, 72), RGB(70, 150, 58) }

-- Bloco ancorado: Plastic com studs em cima
function PartKit.Voxel(parent, name, size, cf, color)
	return PartKit.Part(parent, "Part", { Name = name, Size = size, CFrame = cf, Color = color, Material = Enum.Material.Plastic, TopSurface = Enum.SurfaceType.Studs })
end

-- Tronco fino em degraus (cada bloco mais fino que o de baixo) e raízes em blocos baixos.
-- O primeiro degrau começa em Y = 0 de cf. Retorna a CFrame do topo.
function PartKit.StepTrunk(parent, cf, height, baseW, topW, steps, color, rootColor, rng)
	local stepH = height / steps
	for i = 1, steps do
		local w = baseW + (topW - baseW) * (i - 1) / math.max(1, steps - 1)
		local overlap = i > 1 and 0.05 or 0
		local seg = PartKit.Voxel(parent, "Trunk", V(w, stepH + overlap, w), cf * CFrame.new(0, (i - 1) * stepH + stepH / 2 - overlap / 2, 0), PartKit.Vary(color, rng, 6))
		if i == 1 then seg.CanCollide = true end
	end
	for i = 1, 4 do
		local a = i * math.pi / 2 + rng:NextNumber(-0.25, 0.25)
		local len, h = baseW * rng:NextNumber(0.55, 0.8), baseW * 0.32
		PartKit.Voxel(parent, "Root", V(baseW * 0.42, h, len), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, h / 2, baseW / 2 + len / 2 - 0.1), rootColor or color)
	end
	return cf * CFrame.new(0, height, 0)
end

-- Copa voxel: `count` blocos menores sobrepostos, só com giro no eixo Y (os studs ficam
-- sempre para cima), em tons variados de verde. Os de baixo são mais largos.
function PartKit.BlockCanopy(parent, centerCF, radius, count, palette, rng, minSize, maxSize, flat, floorY)
	flat = flat or 1
	local parts = {}
	for i = 1, count do
		local layer = count > 1 and (i - 1) / (count - 1) or 0.5
		local a = i * 2.39996 + rng:NextNumber(-0.25, 0.25)
		local rr = (1 - layer * 0.6) * rng:NextNumber(0.45, 0.95)
		local off = V(math.cos(a) * radius.X * rr, (layer - 0.45) * radius.Y * 1.4, math.sin(a) * radius.Z * rr)
		local s = rng:NextNumber(minSize, maxSize) * (1 - layer * 0.25)
		local size = V(s, s * rng:NextNumber(0.55, 0.75) * flat, s * rng:NextNumber(0.85, 1.1))
		local cf = centerCF * CFrame.new(off) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
		local p = PartKit.Voxel(parent, "Leaves", size, cf, PartKit.Vary(palette[rng:NextInteger(1, #palette)], rng, 10))
		if floorY then
			local low = minY(p)
			if low < floorY then p.CFrame += V(0, floorY - low, 0) end
		end
		table.insert(parts, p)
	end
	return parts
end

return PartKit
