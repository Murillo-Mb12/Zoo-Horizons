-- Sculpts: animais em alta densidade voxel (skill zoo-art-direction / zoo-voxel-sculptor).
-- Cada escultura começa pelo Blueprint de peças por grupo (mínimo 30). Frente = -Z, pés em Y = 0.
local VS = require(script.Parent:WaitForChild("VoxelSculptor"))
local V = Vector3.new
local RGB = Color3.fromRGB
local DARK = VS.DARK
local shade = VS.shade
local rad = math.rad

local Sculpts = {}

-- Cabeça de quadrúpede (15 peças): crânio, placa do alto, focinho, mandíbula, nariz,
-- olhos sob sobrancelhas salientes, bochechas e orelhas em 2 partes (externa + interna)
local function quadHead(S, A, hc)
	local h, s = A.head, A.snout
	S:part("Head", h, hc, A.primary, "main")
	VS.addSteppedPlate(S, "HeadPlate", hc * CFrame.new(0, h.Y / 2, h.Z * 0.08), V(h.X * 0.62, 0.1, h.Z * 0.55), { A.shade }, 1)
	local front = -h.Z / 2
	local lift = A.snoutLift or 0.1
	local muzzle = A.muzzle or A.secondary
	local snoutCF = hc * CFrame.new(0, -h.Y / 2 + lift + s.Y / 2, front - s.Z / 2 + 0.12)
	S:part("Snout", s, snoutCF, muzzle, "main")
	local jawH = A.jawH or 0.2
	S:part("Jaw", V(s.X * 0.82, jawH, s.Z * 0.82), snoutCF * CFrame.new(0, -s.Y / 2 - jawH / 2 + 0.04, 0.05), shade(muzzle, -0.12), "main")
	S:part("Nose", V(A.noseW or math.max(0.22, s.X * 0.36), 0.16, 0.12), snoutCF * CFrame.new(0, s.Y / 2 - 0.09, -s.Z / 2 - 0.05), A.nose or DARK, "detail")
	local snoutTop = -h.Y / 2 + lift + s.Y
	local es = A.eyeSize or 0.2
	local eyeY = snoutTop + es / 2 + 0.07
	local ex = h.X * (A.eyeSpread or 0.25)
	S:mirrorX("Eye", V(es, es, 0.06), hc * CFrame.new(ex, eyeY, front - 0.03), DARK, "detail")
	S:mirrorX("Brow", V(es + 0.16, 0.14, 0.22), hc * CFrame.new(ex, eyeY + es / 2 + 0.08, front - 0.06), A.brow or A.shade, "main")
	S:mirrorX("Cheek", V(0.06, s.Y * 0.6, s.Z * 0.6), snoutCF * CFrame.new(s.X / 2 + 0.025, -s.Y * 0.05, 0.05), A.cheek or shade(muzzle, 0.1), "detail")
	local e = A.ear
	local earCF = hc * CFrame.new(h.X / 2 - e.X / 2 + 0.04, h.Y / 2 + e.Y / 2 - 0.06, A.earZ or h.Z * 0.1)
	S:mirrorX("Ear", e, earCF, A.earColor or A.primary, "main")
	S:mirrorX("EarInner", V(e.X * 0.55, e.Y * 0.6, 0.05), earCF * CFrame.new(0, -e.Y * 0.08, -e.Z / 2 - 0.02), A.earInner or A.secondary, "detail")
end

-- Quadrúpede (blueprint base, ~55 peças):
--   Tronco 10: Body (peito), Hips, Belly, BackPlate x3, Shoulder x2, Haunch x2
--   Pescoço 2: NeckSeg (bloco inclinado peito -> cabeça), Throat
--   Cabeça 15: quadHead
--   Pernas 24: 4 x (Thigh, Shin, Paw, Claw x3)
--   Cauda 3-5: segmentos + tufo
local function quadruped(name, A)
	local S = VS.newRig(name)
	local c, hp, L, lw = A.chest, A.hips, A.leg, A.legW
	local T = c.Z + hp.Z - 0.3
	local zc, zh = -T / 2 + c.Z / 2, T / 2 - hp.Z / 2
	local yc, yh = L + c.Y / 2 - 0.15, L + hp.Y / 2 - 0.15
	local chest, hips = CFrame.new(0, yc, zc), CFrame.new(0, yh, zh)
	-- Tronco: peito largo + quadril mais estreito, barriga clara, costas e ombros em degraus
	S:part("Body", c, chest, A.primary, "main")
	S:part("Hips", hp, hips, A.primary, "main")
	S:part("Belly", V(math.min(c.X, hp.X) * 0.62, 0.1, T * 0.7), CFrame.new(0, L - 0.19, 0), A.belly or A.secondary, "detail")
	VS.addSteppedPlate(S, "BackPlate", chest * CFrame.new(0, c.Y / 2, 0.08), V(c.X * 0.78, 0.12, c.Z * 0.72), { A.shade, shade(A.primary, 0.08) }, 2)
	VS.addSteppedPlate(S, "BackPlate", hips * CFrame.new(0, hp.Y / 2, -0.05), V(hp.X * 0.72, 0.1, hp.Z * 0.66), { A.shade }, 1)
	S:mirrorX("Shoulder", V(0.1, c.Y * 0.46, c.Z * 0.5), chest * CFrame.new(c.X / 2 + 0.04, c.Y * 0.1, -c.Z * 0.08), A.shade, "detail")
	S:mirrorX("Haunch", V(0.1, hp.Y * 0.46, hp.Z * 0.5), hips * CFrame.new(hp.X / 2 + 0.04, hp.Y * 0.08, hp.Z * 0.05), A.shade, "detail")
	-- Pernas com pata e 3 dedos
	local rw = lw * (A.rearScale or 1.08)
	local fx, rx = c.X / 2 - lw / 2 - 0.06, hp.X / 2 - rw / 2 - 0.06
	for _, l in ipairs({
		{ "LegFL", -fx, zc - c.Z * 0.12, true, lw }, { "LegFR", fx, zc - c.Z * 0.12, true, lw },
		{ "LegBL", -rx, zh + hp.Z * 0.14, false, rw }, { "LegBR", rx, zh + hp.Z * 0.14, false, rw },
	}) do
		VS.buildClawedLeg(S, {
			name = l[1], top = V(l[2], L, l[3]), width = l[5], front = l[4],
			color = A.legColor or A.primary, thigh = A.thighColor or A.primary, paw = A.paw or A.legColor or A.primary, claw = A.claw,
		})
	end
	-- Pescoço: bloco inclinado ligando o alto do peito à nuca
	local h = A.head
	local hc = CFrame.new(0, yc + c.Y / 2 + h.Y * 0.18 + (A.headLift or 0), zc - c.Z / 2 - h.Z * (A.headFwd or 0.28))
	local p0 = Vector3.new(0, yc + c.Y * 0.2, zc - c.Z / 2 + 0.3)
	local p1 = (hc * CFrame.new(0, -h.Y * 0.2, h.Z * 0.25)).Position
	local nk = A.neck
	local neckLen = (p1 - p0).Magnitude + nk.Z
	S:group("Neck", CFrame.new(p0), "Hip", "neck")
	local neckCF = CFrame.lookAt((p0 + p1) / 2, p1)
	S:part("NeckSeg", V(nk.X, nk.Y, neckLen), neckCF, A.primary, "main")
	S:part("Throat", V(nk.X * 0.66, 0.08, neckLen * 0.75), neckCF * CFrame.new(0, -nk.Y / 2 - 0.03, 0), A.belly or A.secondary, "detail")
	-- Cabeça (gira e acena sobre o pescoço)
	S:group("Head", hc, "Neck", "head")
	quadHead(S, A, hc)
	if A.extraHead then A.extraHead(S, A, hc) end
	-- Cauda em segmentos
	S:use("Hip")
	local tl = A.tail
	if tl then
		VS.buildSegmentedTail(S, {
			base = CFrame.new(0, yh + hp.Y * (tl.y or 0.22), zh + hp.Z / 2 - 0.12) * CFrame.Angles(tl.start or rad(35), 0, 0),
			segments = tl.segments, size = tl.size, taper = tl.taper, lenTaper = tl.lenTaper, curve = tl.curve,
			color = tl.color or A.primary, tip = tl.tip,
		})
	end
	S:use("Hip")
	if A.extra then A.extra(S, A, { chest = chest, hips = hips, c = c, hp = hp, yc = yc, yh = yh, zc = zc, zh = zh, hc = hc, p0 = p0 }) end
	return S
end

-- LEÃO ---------------------------------------------------------------------------------------
-- Blueprint (~74): base do quadrúpede 56 + juba em 3 camadas 18 (15 em volta da cabeça e bochechas,
-- 3 nos ombros). Cauda: 4 segmentos + tufo escuro.
local MANE = { RGB(146, 74, 30), RGB(176, 96, 40), RGB(206, 124, 52) }
local LION = {
	chest = V(2.5, 1.9, 1.7), hips = V(2.2, 1.65, 1.5), leg = 0.85, legW = 0.62,
	head = V(1.5, 1.4, 1.3), snout = V(0.95, 0.55, 0.5), ear = V(0.34, 0.4, 0.18), earZ = -0.29,
	neck = V(1.05, 1.0, 0.5), headLift = 0.05,
	primary = RGB(232, 176, 90), secondary = RGB(250, 226, 172), shade = RGB(204, 146, 66),
	belly = RGB(246, 212, 150), nose = RGB(90, 50, 36), brow = RGB(176, 110, 46),
	earInner = RGB(150, 84, 40), claw = RGB(250, 236, 205),
	tail = { segments = 4, size = V(0.26, 0.26, 0.6), taper = 0.9, curve = rad(-16), start = rad(40),
		tip = { size = V(0.44, 0.44, 0.46), color = MANE[1] } },
	extraHead = function(S, A, hc)
		local h = A.head
		-- camada 1 (escura, atrás): anel em volta da cabeça + capa da nuca
		S:part("Mane", V(h.X + 0.9, 0.45, 0.8), hc * CFrame.new(0, h.Y / 2 + 0.12, h.Z * 0.15), MANE[1], "main")
		S:part("Mane", V(h.X + 0.5, 0.45, 0.8), hc * CFrame.new(0, -h.Y / 2 - 0.12, h.Z * 0.15), MANE[1], "main")
		S:mirrorX("Mane", V(0.45, h.Y + 0.4, 0.8), hc * CFrame.new(h.X / 2 + 0.2, 0, h.Z * 0.15), MANE[1], "main")
		S:part("Mane", V(h.X + 0.6, h.Y + 0.5, 0.4), hc * CFrame.new(0, 0, h.Z / 2 + 0.1), MANE[1], "main")
		-- camada 2 (média): menor e mais à frente
		S:part("Mane", V(h.X + 0.45, 0.3, 0.4), hc * CFrame.new(0, h.Y / 2 + 0.05, -h.Z * 0.22), MANE[2], "main")
		S:mirrorX("Mane", V(0.3, h.Y + 0.1, 0.4), hc * CFrame.new(h.X / 2 + 0.11, -0.05, -h.Z * 0.22), MANE[2], "main")
		S:part("Mane", V(h.X * 0.85, 0.28, 0.4), hc * CFrame.new(0, -h.Y / 2 - 0.08, -h.Z * 0.2), MANE[2], "main")
		-- camada 3 (clara): tufos nas bochechas e na testa
		S:mirrorX("ManeTuft", V(0.2, 0.55, 0.26), hc * CFrame.new(h.X / 2 + 0.05, -h.Y * 0.18, -h.Z / 2 + 0.1), MANE[3], "main")
		S:part("ManeTuft", V(h.X * 0.42, 0.16, 0.26), hc * CFrame.new(0, h.Y / 2 + 0.03, -h.Z / 2 + 0.16), MANE[3], "main")
	end,
	extra = function(S, A, k)
		-- juba que desce pelos ombros (fica no corpo; não gira com a cabeça)
		S:part("ManeRuff", V(k.c.X * 0.86, 0.6, 0.9), k.chest * CFrame.new(0, k.c.Y / 2 + 0.15, -k.c.Z / 2 + 0.4), MANE[1], "main")
		S:mirrorX("ManeRuff", V(0.3, 0.95, 0.8), k.chest * CFrame.new(k.c.X / 2 + 0.06, k.c.Y * 0.2, -k.c.Z / 2 + 0.42), MANE[2], "main")
	end,
}
Sculpts.Lion = function() return quadruped("Lion", LION) end

-- MAGMA DRAGON -------------------------------------------------------------------------------
--[=[ Blueprint (~100)
	Tronco 14: Body (peito), Hips, BellyPlate x3, BackPlate x3, LavaVein x2, DorsalSpike x4
	Pescoço 7: NeckSeg x3 (curva em S), NeckPlate x2, NeckSpike x2
	Cabeça 22: Head, HeadPlate, Snout, SnoutBridge (Wedge), Jaw, JawPlate, Nostril x2, Fang x2, Eye x2,
	           Brow x2, Horn x6 (3 degraus por lado, para trás), CheekSpike x2
	Asas 24: por asa Arm, Elbow, Forearm, Claw, Finger x2, Membrane x3 (a última em Wedge), MembraneInner x3
	Pernas 24: 4 x (Thigh, Shin, Paw, Claw x3)
	Cauda 9: TailSeg x4, Spike x4, TailTip (Wedge)
]=]
Sculpts.MagmaDragon = function()
	local S = VS.newRig("MagmaDragon")
	local P, SH = RGB(150, 34, 28), RGB(96, 20, 18)
	local BELLY, HORN, HORN_TIP = RGB(255, 140, 40), RGB(60, 40, 36), RGB(255, 200, 120)
	local CLAW, FANG, LAVA = RGB(240, 220, 190), RGB(250, 245, 230), RGB(255, 110, 30)
	local L, lw = 1.1, 0.85
	local c, hp = V(3.0, 2.2, 2.2), V(2.7, 2.0, 2.2)
	local zc, zh, yc, yh = -0.95, 0.95, L + c.Y / 2 - 0.15, L + hp.Y / 2 - 0.15
	local chest, hips = CFrame.new(0, yc, zc), CFrame.new(0, yh, zh)
	-- Tronco
	S:part("Body", c, chest, P, "main")
	S:part("Hips", hp, hips, P, "main")
	S:part("BellyPlate", V(c.X * 0.62, c.Y * 0.6, 0.1), chest * CFrame.new(0, -c.Y * 0.12, -c.Z / 2 - 0.04), BELLY, "main")
	S:part("BellyPlate", V(c.X * 0.6, 0.1, c.Z * 0.8), chest * CFrame.new(0, -c.Y / 2 - 0.04, 0), BELLY, "detail")
	S:part("BellyPlate", V(hp.X * 0.58, 0.1, hp.Z * 0.75), hips * CFrame.new(0, -hp.Y / 2 - 0.04, 0), BELLY, "detail")
	VS.addSteppedPlate(S, "BackPlate", chest * CFrame.new(0, c.Y / 2, 0.1), V(c.X * 0.74, 0.14, c.Z * 0.7), { SH, shade(P, -0.15) }, 2)
	VS.addSteppedPlate(S, "BackPlate", hips * CFrame.new(0, hp.Y / 2, 0), V(hp.X * 0.7, 0.12, hp.Z * 0.7), { SH }, 1)
	S:mirrorX("LavaVein", V(0.06, 0.22, c.Z * 0.6), chest * CFrame.new(c.X / 2 + 0.025, -c.Y * 0.05, 0.1) * CFrame.Angles(rad(12), 0, 0), LAVA, "neon")
	for i, z in ipairs({ -1.5, -0.6, 0.35, 1.25 }) do
		local hgt = 0.9 - i * 0.1
		local top = z < 0 and (yc + c.Y / 2) or (yh + hp.Y / 2)
		S:part("DorsalSpike", V(0.36, hgt, 0.5), CFrame.new(0, top + hgt / 2 - 0.05, z), BELLY, "detail")
	end
	-- Pernas com garras
	local rw = lw * 1.12
	for _, l in ipairs({
		{ "LegFL", -(c.X / 2 - lw / 2 - 0.06), zc - c.Z * 0.12, true, lw }, { "LegFR", c.X / 2 - lw / 2 - 0.06, zc - c.Z * 0.12, true, lw },
		{ "LegBL", -(hp.X / 2 - rw / 2 - 0.06), zh + hp.Z * 0.14, false, rw }, { "LegBR", hp.X / 2 - rw / 2 - 0.06, zh + hp.Z * 0.14, false, rw },
	}) do
		VS.buildClawedLeg(S, { name = l[1], top = V(l[2], L, l[3]), width = l[5], front = l[4], color = shade(P, -0.06), thigh = P, paw = SH, claw = CLAW })
	end
	-- Asas de dragão (osso + membrana em degraus)
	for _, sx in ipairs({ -1, 1 }) do
		VS.buildArticulatedWing(S, {
			side = sx, shoulder = V(sx * (c.X / 2 - 0.35), yc + c.Y / 2 - 0.15, zc + 0.15),
			elev = rad(38), sweep = rad(28), arm = 1.8, forearm = 2.2, chord = 2.3, bone = 0.32,
			droop = rad(44), droopStep = rad(7),
			boneColor = SH, joint = P, membrane = shade(P, -0.05), inner = BELLY, claw = CLAW,
		})
	end
	-- Pescoço em S (3 segmentos)
	local e0 = V(0, yc + c.Y * 0.32, zc - c.Z / 2 + 0.3)
	S:group("Neck", CFrame.new(e0), "Hip", "neck")
	local segs = {
		{ size = V(1.2, 0.95, 1.2), tilt = rad(-50) },
		{ size = V(1.05, 0.9, 1.05), tilt = rad(-12) },
		{ size = V(0.95, 0.85, 0.95), tilt = rad(-45) },
	}
	local cfs, neckEnd = VS.chain(S, "NeckSeg", e0, segs, P)
	for i = 1, 2 do
		local sz = segs[i].size
		S:part("NeckPlate", V(sz.X * 0.6, sz.Y * 0.8, 0.08), cfs[i] * CFrame.new(0, 0, -sz.Z / 2 - 0.035), BELLY, "detail")
		local sz2 = segs[i + 1].size
		S:part("NeckSpike", V(0.24, 0.34, 0.36), cfs[i + 1] * CFrame.new(0, 0, sz2.Z / 2 + 0.14), BELLY, "detail")
	end
	-- Cabeça de dragão
	local hc = CFrame.new(0, neckEnd.Y + 0.1, neckEnd.Z - 0.5)
	S:group("Head", hc, "Neck", "head")
	local h = V(1.5, 1.15, 1.4)
	S:part("Head", h, hc, P, "main")
	VS.addSteppedPlate(S, "HeadPlate", hc * CFrame.new(0, h.Y / 2, 0.15), V(0.9, 0.1, 0.8), { SH }, 1)
	S:part("Snout", V(0.95, 0.5, 1.1), hc * CFrame.new(0, -0.15, -1.13), P, "main")
	S:wedge("SnoutBridge", V(0.8, 0.3, 0.6), hc * CFrame.new(0, 0.25, -1.0), shade(P, -0.1), "main")
	S:part("Jaw", V(0.8, 0.28, 1.0), hc * CFrame.new(0, -0.54, -1.08), SH, "main")
	S:part("JawPlate", V(0.6, 0.06, 0.8), hc * CFrame.new(0, -0.7, -1.05), BELLY, "detail")
	S:mirrorX("Nostril", V(0.14, 0.1, 0.08), hc * CFrame.new(0.24, 0.02, -1.71), DARK, "detail")
	S:mirrorX("Fang", V(0.1, 0.22, 0.1), hc * CFrame.new(0.43, -0.48, -1.45), FANG, "detail")
	S:mirrorX("Eye", V(0.22, 0.16, 0.06), hc * CFrame.new(0.55, 0.18, -0.73), DARK, "detail")
	S:mirrorX("Brow", V(0.44, 0.16, 0.3), hc * CFrame.new(0.52, 0.34, -0.78), SH, "main")
	-- chifres em 3 degraus, inclinados para trás e um pouco para fora
	local horn = hc * CFrame.new(0.48, 0.55, 0.05) * CFrame.Angles(0, rad(15), 0) * CFrame.Angles(rad(-35), 0, 0)
	local h1 = horn * CFrame.new(0, 0, 0.3)
	S:mirrorX("Horn", V(0.34, 0.34, 0.6), h1, HORN, "main")
	local h2 = h1 * CFrame.new(0, 0, 0.27) * CFrame.Angles(rad(15), 0, 0) * CFrame.new(0, 0, 0.25)
	S:mirrorX("Horn", V(0.26, 0.26, 0.5), h2, HORN, "detail")
	local h3 = h2 * CFrame.new(0, 0, 0.22) * CFrame.Angles(rad(15), 0, 0) * CFrame.new(0, 0, 0.2)
	S:mirrorX("HornTip", V(0.18, 0.18, 0.42), h3, HORN_TIP, "detail")
	S:mirrorX("CheekSpike", V(0.12, 0.2, 0.5), hc * CFrame.new(0.78, -0.25, 0.25) * CFrame.Angles(0, rad(20), 0), HORN, "detail")
	-- Cauda longa com espinhos e ponta em lança
	S:use("Hip")
	VS.buildSegmentedTail(S, {
		base = CFrame.new(0, yh + 0.25, zh + hp.Z / 2 - 0.15) * CFrame.Angles(rad(30), 0, 0),
		segments = 4, size = V(0.95, 0.8, 1.05), taper = 0.8, lenTaper = 0.94, curve = rad(-6), color = P,
		spikes = { color = BELLY, h = 0.45 },
		tip = { size = V(0.6, 0.35, 0.65), color = BELLY, class = "WedgePart", rot = CFrame.Angles(0, math.pi, 0) },
	})
	S:use("Hip")
	return S
end

-- CAPIVARA ------------------------------------------------------------------------------------
-- Blueprint (~60): base do quadrúpede (cauda curta de 2 segmentos) + tufos de pelo em degraus
-- nas costas (3 camadas) e nos flancos (2).
local CAPY = {
	chest = V(2.5, 1.55, 1.6), hips = V(2.6, 1.7, 1.7), leg = 0.55, legW = 0.6, rearScale = 1.05,
	head = V(1.6, 1.3, 1.5), snout = V(1.3, 0.72, 0.55), ear = V(0.3, 0.26, 0.16),
	neck = V(1.25, 0.95, 0.5), headLift = -0.1,
	primary = RGB(170, 112, 66), secondary = RGB(206, 152, 100), shade = RGB(140, 90, 52),
	muzzle = RGB(132, 86, 52), nose = RGB(48, 32, 24), noseW = 0.34, earInner = RGB(110, 70, 42), claw = RGB(80, 54, 34),
	cheek = RGB(186, 128, 80), brow = RGB(150, 98, 58),
	tail = { segments = 2, size = V(0.42, 0.36, 0.3), taper = 0.8, start = rad(55) },
	extra = function(S, A, k)
		VS.addSteppedPlate(S, "FurTuft", k.hips * CFrame.new(0, k.hp.Y / 2 + 0.1, 0.1), V(k.hp.X * 0.5, 0.1, k.hp.Z * 0.5), { RGB(156, 102, 60), RGB(180, 120, 72), RGB(196, 136, 84) }, 3)
		S:mirrorX("FurSide", V(0.08, k.c.Y * 0.3, k.c.Z * 0.4), k.chest * CFrame.new(k.c.X / 2 + 0.12, -k.c.Y * 0.18, k.c.Z * 0.1), RGB(156, 102, 60), "detail")
	end,
}
Sculpts.Capybara = function() return quadruped("Capybara", CAPY) end

-- URSO-POLAR ----------------------------------------------------------------------------------
-- Blueprint (~62): base do quadrúpede (cabeça baixa e à frente, cauda curta) + corcova dos
-- ombros em 2 degraus + placas de pelo frio nos flancos (4).
local POLAR = {
	chest = V(3, 2.25, 2), hips = V(2.8, 2.05, 1.9), leg = 0.95, legW = 0.85,
	head = V(1.75, 1.55, 1.6), snout = V(1.05, 0.68, 0.72), ear = V(0.4, 0.34, 0.2),
	neck = V(1.4, 1.25, 0.5), headLift = -0.2, headFwd = 0.42,
	primary = RGB(242, 245, 250), secondary = RGB(226, 233, 242), shade = RGB(212, 222, 236),
	muzzle = RGB(232, 238, 246), nose = RGB(35, 40, 48), earInner = RGB(190, 200, 215), claw = RGB(70, 74, 84),
	brow = RGB(214, 224, 238),
	tail = { segments = 2, size = V(0.5, 0.45, 0.35), taper = 0.8, start = rad(45) },
	extra = function(S, A, k)
		VS.addSteppedPlate(S, "Hump", k.chest * CFrame.new(0, k.c.Y / 2 + 0.1, 0.2), V(k.c.X * 0.5, 0.14, k.c.Z * 0.4), { RGB(232, 238, 248), RGB(250, 252, 255) }, 2)
		S:mirrorX("FurPlate", V(0.06, k.c.Y * 0.3, k.c.Z * 0.3), k.chest * CFrame.new(k.c.X / 2 + 0.11, -k.c.Y * 0.2, -k.c.Z * 0.2), RGB(214, 226, 240), "detail")
		S:mirrorX("FurPlate", V(0.06, k.hp.Y * 0.24, k.hp.Z * 0.3), k.hips * CFrame.new(k.hp.X / 2 + 0.11, k.hp.Y * 0.22, k.hp.Z * 0.15), RGB(230, 238, 248), "detail")
	end,
}
Sculpts.PolarBear = function() return quadruped("PolarBear", POLAR) end

-- TUCANO --------------------------------------------------------------------------------------
--[=[ Blueprint (~44)
	Corpo 5: Body, ChestPlate x2 (degraus amarelos), Vent, BackPlate
	Pernas 12: 2 x (Thigh, Shank, Toe x4)
	Pescoço 1: NeckSeg
	Cabeça 14: Head, Throat, EyePatch x2, Eye x2, Brow x2, Beak x4 (verde, laranja, vermelho, ponta escura), BeakStripe, LowerBeak
	Asas 8: 2 x (Feather x3 em degraus + Tip)
	Cauda 4: TailFeather x3 em degraus + UnderTail
]=]
Sculpts.Toucan = function()
	local S = VS.newRig("Toucan")
	local P, SH = RGB(32, 32, 38), RGB(58, 58, 66)
	local YEL, YEL2, RED, BLUE, EYEB = RGB(255, 236, 160), RGB(255, 214, 90), RGB(230, 70, 50), RGB(90, 110, 170), RGB(80, 170, 230)
	local b = V(1.2, 1.3, 1.5)
	local body = CFrame.new(0, 1.1, 0.1)
	S:part("Body", b, body, P, "main")
	VS.addSteppedPlate(S, "ChestPlate", body * CFrame.new(0, b.Y * 0.12, -b.Z / 2) * CFrame.Angles(rad(-90), 0, 0), V(b.X * 0.74, 0.1, b.Y * 0.5), { YEL, YEL2 }, 2)
	S:part("Vent", V(b.X * 0.5, b.Y * 0.18, 0.06), body * CFrame.new(0, -b.Y * 0.32, -b.Z / 2 - 0.03), RED, "detail")
	VS.addSteppedPlate(S, "BackPlate", body * CFrame.new(0, b.Y / 2, 0.15), V(b.X * 0.7, 0.08, b.Z * 0.6), { SH }, 1)
	for _, sx in ipairs({ -1, 1 }) do
		VS.buildBirdLeg(S, { name = sx < 0 and "LegL" or "LegR", top = V(sx * 0.3, 0.55, 0.15), thigh = V(0.34, 0.3, 0.36), thighColor = P, color = BLUE })
		S:use("Hip")
		VS.buildFoldedWing(S, { side = sx, shoulder = V(sx * b.X / 2, 1.55, 0.05), length = 0.95, depth = 1.2, tilt = rad(4),
			colors = { shade(P, 0.08), shade(P, 0.16), shade(P, 0.24) }, tip = SH })
		S:use("Hip")
	end
	S:group("Neck", CFrame.new(0, 1.6, -0.35), "Hip", "neck")
	S:part("NeckSeg", V(0.85, 0.5, 0.8), CFrame.new(0, 1.75, -0.4), P, "main")
	local hc = CFrame.new(0, 2.15, -0.42)
	S:group("Head", hc, "Neck", "head")
	local h = V(1.05, 1, 1.05)
	local front = -h.Z / 2
	S:part("Head", h, hc, P, "main")
	S:part("Throat", V(h.X * 0.8, h.Y * 0.38, 0.08), hc * CFrame.new(0, -h.Y * 0.28, front - 0.04), YEL, "detail")
	S:mirrorX("EyePatch", V(0.36, 0.34, 0.05), hc * CFrame.new(h.X * 0.3, h.Y * 0.14, front - 0.025), EYEB, "detail")
	S:mirrorX("Eye", V(0.18, 0.18, 0.06), hc * CFrame.new(h.X * 0.3, h.Y * 0.14, front - 0.075), DARK, "detail")
	S:mirrorX("Brow", V(0.36, 0.1, 0.16), hc * CFrame.new(h.X * 0.3, h.Y * 0.14 + 0.25, front - 0.06), SH, "main")
	-- bico em 4 faixas de cor, afinando e descendo de leve
	local z, y = front + 0.08, -h.Y * 0.06
	local bands = {
		{ V(0.56, 0.5, 0.55), RGB(120, 190, 70) }, { V(0.5, 0.44, 0.5), RGB(250, 150, 40) },
		{ V(0.42, 0.36, 0.42), RGB(225, 60, 45) }, { V(0.32, 0.28, 0.14), DARK },
	}
	for i, band in ipairs(bands) do
		local size = band[1]
		z -= size.Z / 2
		S:part(i == 4 and "BeakTip" or "Beak", size, hc * CFrame.new(0, y, z), band[2], i == 4 and "detail" or "main")
		z -= size.Z / 2
		y -= 0.04
	end
	S:part("BeakStripe", V(0.4, 0.06, 0.55), hc * CFrame.new(0, -h.Y * 0.06 + 0.28, front + 0.08 - 0.3), YEL2, "detail")
	S:part("LowerBeak", V(0.38, 0.06, 1.2), hc * CFrame.new(0, -h.Y * 0.06 - 0.25, front + 0.08 - 0.66), RGB(200, 60, 40), "detail")
	S:use("Hip")
	S:group("Tail", body * CFrame.new(0, -b.Y * 0.12, b.Z / 2), "Hip", "tail")
	for i = 1, 3 do
		local w, l = 0.7 - (i - 1) * 0.15, 0.85 - (i - 1) * 0.08
		S:part("TailFeather", V(w, 0.12, l), body * CFrame.new(0, -b.Y * 0.12 - (i - 1) * 0.1, b.Z / 2 + l / 2 - 0.1 + (i - 1) * 0.12), shade(P, (i - 1) * 0.08), i == 1 and "main" or "detail")
	end
	S:part("UnderTail", V(0.5, 0.06, 0.5), body * CFrame.new(0, -b.Y * 0.12 - 0.32, b.Z / 2 + 0.2), RED, "detail")
	S:use("Hip")
	return S
end

-- PINGUIM -------------------------------------------------------------------------------------
--[=[ Blueprint (~40)
	Corpo 6: Body, Belly x2 (degraus brancos), BackPlate, ShoulderPlate x2
	Pés 10: 2 x (Shank, Web, Toe x3)
	Pescoço 1: Collar
	Cabeça 13: Head, Face, Eye x2, Brow x2, Cheek x2, EarPatch x2 (amarelas), Beak, BeakMid, BeakTip
	Nadadeiras 8: 2 x (Feather x3 em degraus + Tip)
	Cauda 2: TailFeather x2
]=]
Sculpts.Penguin = function()
	local S = VS.newRig("Penguin")
	local P = RGB(40, 46, 66)
	local SH = shade(P, 0.12)
	local W, W2, ORANGE, YEL = RGB(250, 250, 250), RGB(236, 236, 242), RGB(255, 165, 40), RGB(255, 200, 60)
	local b = V(1.5, 1.7, 1.3)
	local body = CFrame.new(0, 1.1, 0)
	S:part("Body", b, body, P, "main")
	VS.addSteppedPlate(S, "Belly", body * CFrame.new(0, -b.Y * 0.06, -b.Z / 2) * CFrame.Angles(rad(-90), 0, 0), V(b.X * 0.72, 0.1, b.Y * 0.78), { W, W2 }, 2, 0.72, "detail")
	VS.addSteppedPlate(S, "BackPlate", body * CFrame.new(0, b.Y / 2, 0.1), V(b.X * 0.7, 0.08, b.Z * 0.6), { SH }, 1)
	S:mirrorX("ShoulderPlate", V(0.08, 0.4, 0.6), body * CFrame.new(b.X / 2 + 0.03, b.Y * 0.36, 0.05), SH, "detail")
	for _, sx in ipairs({ -1, 1 }) do
		VS.buildBirdLeg(S, { name = sx < 0 and "LegL" or "LegR", top = V(sx * 0.36, 0.32, -0.05), width = 0.24, color = ORANGE, toeColor = ORANGE, web = true })
		S:use("Hip")
		VS.buildFoldedWing(S, { side = sx, shoulder = V(sx * b.X / 2, 1.75, 0.05), length = 1.15, depth = 0.75, tilt = rad(10),
			colors = { P, SH, shade(P, 0.22) }, tip = W2 })
		S:use("Hip")
	end
	S:group("Neck", CFrame.new(0, 1.9, 0), "Hip", "neck")
	S:part("Collar", V(1.35, 0.25, 1.15), CFrame.new(0, 1.95, 0), P, "main")
	local hc = CFrame.new(0, 2.4, -0.05)
	S:group("Head", hc, "Neck", "head")
	local h = V(1.3, 1.1, 1.15)
	local front = -h.Z / 2
	S:part("Head", h, hc, P, "main")
	S:part("Face", V(h.X * 0.74, h.Y * 0.62, 0.08), hc * CFrame.new(0, -h.Y * 0.08, front - 0.04), W, "detail")
	S:mirrorX("Eye", V(0.18, 0.18, 0.06), hc * CFrame.new(0.26, 0.04, front - 0.11), DARK, "detail")
	S:mirrorX("Brow", V(0.28, 0.08, 0.08), hc * CFrame.new(0.26, 0.2, front - 0.115), SH, "detail")
	S:mirrorX("Cheek", V(0.18, 0.1, 0.05), hc * CFrame.new(0.38, -0.2, front - 0.105), RGB(255, 172, 180), "detail")
	S:mirrorX("EarPatch", V(0.06, 0.36, 0.4), hc * CFrame.new(h.X / 2 + 0.025, 0.02, 0.05), YEL, "detail")
	S:part("Beak", V(0.44, 0.24, 0.34), hc * CFrame.new(0, -0.18, front - 0.2), ORANGE, "main")
	S:part("BeakMid", V(0.34, 0.2, 0.2), hc * CFrame.new(0, -0.2, front - 0.45), shade(ORANGE, -0.12), "detail")
	S:part("BeakTip", V(0.24, 0.14, 0.1), hc * CFrame.new(0, -0.22, front - 0.6), DARK, "detail")
	S:use("Hip")
	S:group("Tail", CFrame.new(0, 0.5, b.Z / 2), "Hip", "tail")
	S:part("TailFeather", V(0.55, 0.14, 0.4), CFrame.new(0, 0.45, b.Z / 2 + 0.15), P, "main")
	S:part("TailFeather", V(0.4, 0.1, 0.3), CFrame.new(0, 0.36, b.Z / 2 + 0.36), SH, "detail")
	S:use("Hip")
	return S
end

-- FÊNIX ---------------------------------------------------------------------------------------
--[=[ Blueprint (~59)
	Corpo 5: Body, ChestPlate x2, BackPlate, BellyPlate
	Pernas 12: 2 x (Thigh, Shank, Toe x4)
	Pescoço 3: NeckSeg x2 (curva em S), NeckRuff
	Cabeça 14: Head, Brow x2, Eye x2, Beak x3 (degraus), BeakTip (gancho), Cheek x2, Crest x3 (neon)
	Asas 18: 2 x (Arm, Elbow, Forearm, Feather x3, FeatherTip x3 neon)
	Cauda 7: TailBase, TailFeather x3, TailFlame x3 (neon)
]=]
Sculpts.Phoenix = function()
	local S = VS.newRig("Phoenix")
	local P, SH = RGB(230, 70, 30), RGB(180, 40, 24)
	local GOLD, CHEST, FLAME, LEG = RGB(255, 200, 60), RGB(255, 190, 50), RGB(255, 120, 30), RGB(200, 140, 40)
	local b = V(1.4, 1.3, 1.7)
	local body = CFrame.new(0, 1.4, 0.1)
	S:part("Body", b, body, P, "main")
	VS.addSteppedPlate(S, "ChestPlate", body * CFrame.new(0, b.Y * 0.05, -b.Z / 2) * CFrame.Angles(rad(-90), 0, 0), V(b.X * 0.72, 0.1, b.Y * 0.7), { CHEST, GOLD }, 2)
	VS.addSteppedPlate(S, "BackPlate", body * CFrame.new(0, b.Y / 2, 0.15), V(b.X * 0.7, 0.08, b.Z * 0.6), { SH }, 1)
	S:part("BellyPlate", V(b.X * 0.6, 0.08, b.Z * 0.6), body * CFrame.new(0, -b.Y / 2 - 0.03, -0.1), GOLD, "detail")
	for _, sx in ipairs({ -1, 1 }) do
		VS.buildBirdLeg(S, { name = sx < 0 and "LegL" or "LegR", top = V(sx * 0.35, 0.85, 0.15), thigh = V(0.42, 0.4, 0.45), thighColor = P, color = LEG, toeColor = GOLD })
		S:use("Hip")
		VS.buildArticulatedWing(S, {
			side = sx, shoulder = V(sx * (b.X / 2 - 0.1), 1.85, -0.15), elev = rad(30), sweep = rad(40),
			arm = 0.75, forearm = 1.0, chord = 1.0, bone = 0.24, boneColor = P, joint = SH,
			feathers = true, featherColors = { P, shade(P, 0.08), SH }, tip = FLAME, droop = rad(10), droopStep = rad(6),
		})
		S:use("Hip")
	end
	-- pescoço em S e cabeça com crista de fogo
	local e0 = V(0, 1.9, -0.55)
	S:group("Neck", CFrame.new(e0), "Hip", "neck")
	local cfs, neckEnd = VS.chain(S, "NeckSeg", e0, {
		{ size = V(0.75, 0.6, 0.75), tilt = rad(-25) },
		{ size = V(0.65, 0.55, 0.65), tilt = rad(12) },
	}, P)
	S:part("NeckRuff", V(0.6, 0.45, 0.08), cfs[1] * CFrame.new(0, 0, -0.41), GOLD, "detail")
	local hc = CFrame.new(0, neckEnd.Y + 0.3, neckEnd.Z - 0.2)
	S:group("Head", hc, "Neck", "head")
	local h = V(1.0, 0.9, 1.0)
	local front = -h.Z / 2
	S:part("Head", h, hc, P, "main")
	S:mirrorX("Brow", V(0.32, 0.12, 0.2), hc * CFrame.new(0.27, 0.27, front - 0.05), SH, "main")
	S:mirrorX("Eye", V(0.18, 0.18, 0.06), hc * CFrame.new(0.27, 0.1, front - 0.03), DARK, "detail")
	S:part("Beak", V(0.5, 0.36, 0.32), hc * CFrame.new(0, -0.12, front - 0.12), GOLD, "main")
	S:part("Beak", V(0.38, 0.28, 0.3), hc * CFrame.new(0, -0.15, front - 0.4), RGB(240, 170, 40), "main")
	S:part("Beak", V(0.26, 0.2, 0.24), hc * CFrame.new(0, -0.19, front - 0.64), RGB(220, 140, 30), "detail")
	S:part("BeakTip", V(0.2, 0.22, 0.12), hc * CFrame.new(0, -0.27, front - 0.78), RGB(110, 60, 24), "detail")
	S:mirrorX("Cheek", V(0.06, 0.22, 0.3), hc * CFrame.new(h.X / 2 + 0.025, -0.12, -0.2), GOLD, "detail")
	for i = 1, 3 do
		S:part("Crest", V(0.16, 0.45 + i * 0.12, 0.26), hc * CFrame.new(0, h.Y / 2 + 0.15 + i * 0.04, -0.25 + i * 0.2) * CFrame.Angles(rad(28), 0, 0), i == 2 and GOLD or FLAME, "neon")
	end
	-- cauda de penas longas com pontas de fogo
	S:use("Hip")
	local tb = body * CFrame.new(0, -0.1, b.Z / 2)
	S:group("Tail", tb, "Hip", "tail")
	S:part("TailBase", V(0.7, 0.4, 0.4), tb * CFrame.new(0, 0, 0.1), SH, "main")
	for i, yaw in ipairs({ -20, 0, 20 }) do
		local f = tb * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(12), 0, 0)
		S:part("TailFeather", V(0.3, 0.1, 1.5), f * CFrame.new(0, 0, 0.85), i == 2 and GOLD or P, "main")
		S:part("TailFlame", V(0.36, 0.12, 0.55), f * CFrame.new(0, 0, 1.8), i == 2 and FLAME or GOLD, "neon")
	end
	S:use("Hip")
	return S
end

return Sculpts
