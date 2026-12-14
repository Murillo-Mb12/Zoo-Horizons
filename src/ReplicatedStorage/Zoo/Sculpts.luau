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
	S:mirrorX("Brow", V(es + (A.browW or 0.16), A.browH or 0.14, 0.22), hc * CFrame.new(ex, eyeY + es / 2 + 0.08, front - 0.06), A.brow or A.shade, "main")
	S:mirrorX("Cheek", V(0.06, s.Y * 0.6, s.Z * 0.6), snoutCF * CFrame.new(s.X / 2 + 0.025, -s.Y * 0.05, 0.05), A.cheek or shade(muzzle, 0.1), "detail")
	local e = A.ear
	if not e then return end
	local earCF = A.earSide
		and hc * CFrame.new(h.X / 2 + e.X / 2 - 0.04, h.Y * 0.08, A.earZ or h.Z * 0.1)
		or hc * CFrame.new(h.X / 2 - e.X / 2 + 0.04, h.Y / 2 + e.Y / 2 - 0.06, A.earZ or h.Z * 0.1)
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
	local fr = A.frontRaise or 0 -- peito mais alto que o quadril (braços longos do gorila)
	local yc, yh = L + fr + c.Y / 2 - 0.15, L + hp.Y / 2 - 0.15
	local chest, hips = CFrame.new(0, yc, zc), CFrame.new(0, yh, zh)
	-- Tronco: peito largo + quadril mais estreito, barriga clara, costas e ombros em degraus
	S:part("Body", c, chest, A.primary, "main")
	S:part("Hips", hp, hips, A.primary, "main")
	S:part("Belly", V(math.min(c.X, hp.X) * 0.62, 0.1, T * 0.7), CFrame.new(0, L - 0.19, 0), A.belly or A.secondary, "detail")
	if not A.noBackPlates then
		if not A.noChestPlate then
			VS.addSteppedPlate(S, "BackPlate", chest * CFrame.new(0, c.Y / 2, 0.08), V(c.X * 0.78, 0.12, c.Z * 0.72), { A.shade, shade(A.primary, 0.08) }, 2)
		end
		VS.addSteppedPlate(S, "BackPlate", hips * CFrame.new(0, hp.Y / 2, -0.05), V(hp.X * 0.72, 0.1, hp.Z * 0.66), { A.shade }, 1)
	end
	if not A.noSidePlates then
		S:mirrorX("Shoulder", V(0.1, c.Y * 0.46, c.Z * 0.5), chest * CFrame.new(c.X / 2 + 0.04, c.Y * 0.1, -c.Z * 0.08), A.shade, "detail")
		S:mirrorX("Haunch", V(0.1, hp.Y * 0.46, hp.Z * 0.5), hips * CFrame.new(hp.X / 2 + 0.04, hp.Y * 0.08, hp.Z * 0.05), A.shade, "detail")
	end
	-- Pernas com pata e 3 dedos
	local rw = lw * (A.rearScale or 1.08)
	local fx, rx = c.X / 2 - lw / 2 - 0.06, hp.X / 2 - rw / 2 - 0.06
	for _, l in ipairs({
		{ "LegFL", -fx, zc - c.Z * 0.12, true, lw }, { "LegFR", fx, zc - c.Z * 0.12, true, lw },
		{ "LegBL", -rx, zh + hp.Z * 0.14, false, rw }, { "LegBR", rx, zh + hp.Z * 0.14, false, rw },
	}) do
		local top = l[4] and L + fr or L
		VS.buildClawedLeg(S, {
			name = l[1], top = V(l[2], top, l[3]), width = l[5], front = l[4], hoof = A.hoof, toes = A.toes,
			color = A.legColor or A.primary, thigh = A.thighColor or A.primary, paw = A.paw or A.legColor or A.primary, claw = A.claw,
		})
		-- faixas na canela (listras da zebra), presas à perna
		if A.legBands then
			for _, f in ipairs(A.legBands.at) do
				S:part("Stripe", V(l[5] + 0.06, 0.1, l[5] + 0.06), CFrame.new(l[2], top * f, l[3]), A.legBands.color, "detail")
			end
		end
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
	if A.extra then
		A.extra(S, A, { chest = chest, hips = hips, c = c, hp = hp, yc = yc, yh = yh, zc = zc, zh = zh, hc = hc, p0 = p0, T = T, L = L,
			neckCF = neckCF, nk = nk, neckLen = neckLen })
	end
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

-- ZEBRA ---------------------------------------------------------------------------------------
-- Blueprint (~75): tronco 5 (Body, Hips, Belly + listra dorsal x2; sem placas, as listras vestem o corpo),
-- listras do tronco x6, pernas 4 x (Thigh, Shin, Paw, Hoof) + 8 faixas nas canelas, pescoço 2 + crina x4
-- + listras do pescoço x2, cabeça 15 + topete + listras laterais x6, cauda fina 3 + tufo.
local ZK = RGB(30, 30, 34)
local ZEBRA = {
	chest = V(2.1, 1.7, 1.6), hips = V(2.0, 1.6, 1.5), leg = 1.05, legW = 0.5, rearScale = 1.05,
	head = V(1.15, 1.3, 1.5), snout = V(0.95, 0.7, 0.75), ear = V(0.24, 0.55, 0.14),
	neck = V(0.85, 1.05, 0.5), headLift = 0.55, headFwd = 0.35,
	primary = RGB(250, 250, 248), secondary = RGB(222, 222, 228), shade = RGB(232, 232, 236), belly = RGB(240, 240, 244),
	muzzle = RGB(70, 70, 78), nose = ZK, brow = RGB(60, 60, 66), earInner = RGB(70, 70, 78), claw = ZK, paw = RGB(48, 48, 54),
	hoof = true, toes = 1, noBackPlates = true, noSidePlates = true,
	legBands = { color = ZK, at = { 0.27, 0.43 } },
	tail = { segments = 3, size = V(0.16, 0.16, 0.5), taper = 0.95, start = rad(62), tip = { size = V(0.3, 0.45, 0.3), color = ZK } },
	extraHead = function(S, A, hc)
		local h = A.head
		S:part("Forelock", V(0.22, 0.3, 0.32), hc * CFrame.new(0, h.Y / 2 + 0.12, h.Z * 0.18), ZK, "main")
		for _, y in ipairs({ 0.32, 0.08, -0.16 }) do
			S:mirrorX("Stripe", V(0.04, 0.08, h.Z * 0.55), hc * CFrame.new(h.X / 2 + 0.02, y, h.Z * 0.08), ZK, "detail")
		end
	end,
	extra = function(S, A, k)
		-- listras: faixas finas que abraçam peito e quadril (aparecem nos lados, em cima e embaixo)
		for _, blk in ipairs({ { k.chest, k.c, { -0.32, -0.02, 0.28 } }, { k.hips, k.hp, { -0.25, 0.08, 0.38 } } }) do
			local cf, sz = blk[1], blk[2]
			for i, f in ipairs(blk[3]) do
				S:part("Stripe", V(sz.X + 0.06, sz.Y + 0.04, i % 2 == 0 and 0.16 or 0.22), cf * CFrame.new(0, 0, f * sz.Z), ZK, "detail")
			end
		end
		S:part("DorsalStripe", V(0.24, 0.06, k.c.Z * 0.9), k.chest * CFrame.new(0, k.c.Y / 2 + 0.03, 0), ZK, "detail")
		S:part("DorsalStripe", V(0.24, 0.06, k.hp.Z * 0.9), k.hips * CFrame.new(0, k.hp.Y / 2 + 0.03, 0), ZK, "detail")
		-- crina em degraus e listras do pescoço (giram com o pescoço)
		S:use("Neck")
		for i, t in ipairs({ -0.36, -0.12, 0.12, 0.36 }) do
			S:part("Crest", V(0.2, 0.34 - i * 0.03, k.neckLen * 0.22), k.neckCF * CFrame.new(0, k.nk.Y / 2 + 0.13, t * k.neckLen), ZK, "main")
		end
		for _, t in ipairs({ -0.2, 0.16 }) do
			S:part("Stripe", V(k.nk.X + 0.06, k.nk.Y + 0.06, 0.18), k.neckCF * CFrame.new(0, 0, t * k.neckLen), ZK, "detail")
		end
		S:use("Hip")
	end,
}
Sculpts.Zebra = function() return quadruped("Zebra", ZEBRA) end

-- ONÇA-PINTADA (Jaguar) -----------------------------------------------------------------------
-- Blueprint (~100): base do quadrúpede (placas laterais trocadas por rosetas) + 12 rosetas de 3 placas
-- nas laterais (36) + 4 rosetas nas costas (12) + 4 pintas na cabeça; cauda longa com ponta escura.
local SPOT = RGB(60, 40, 24)
local JAGUAR = {
	chest = V(2.0, 1.55, 1.6), hips = V(1.9, 1.45, 1.5), leg = 0.7, legW = 0.55,
	head = V(1.45, 1.25, 1.25), snout = V(0.9, 0.55, 0.45), ear = V(0.3, 0.28, 0.16),
	neck = V(1.0, 0.95, 0.5), headFwd = 0.3,
	primary = RGB(240, 176, 70), secondary = RGB(252, 236, 200), shade = RGB(222, 156, 58), belly = RGB(252, 236, 200),
	muzzle = RGB(252, 236, 200), nose = RGB(70, 44, 30), brow = RGB(200, 136, 48), earInner = SPOT, claw = RGB(250, 240, 220),
	noSidePlates = true,
	tail = { segments = 4, size = V(0.22, 0.22, 0.6), taper = 0.92, curve = rad(-14), start = rad(45),
		tip = { size = V(0.3, 0.3, 0.36), color = SPOT } },
	extraHead = function(S, A, hc)
		local h = A.head
		for _, o in ipairs({ { -0.3, 0.05 }, { 0.28, 0.12 }, { -0.05, 0.3 }, { 0.12, -0.05 } }) do
			S:part("Spot", V(0.12, 0.05, 0.12), hc * CFrame.new(o[1], h.Y / 2 + 0.115, o[2]), SPOT, "detail")
		end
	end,
	extra = function(S, A, k)
		local rng = Random.new(11)
		local rosette = { { 0, 0 }, { 0.17, 0.1 }, { 0.04, 0.24 } }
		for _, blk in ipairs({ { k.chest, k.c }, { k.hips, k.hp } }) do
			local cf, sz = blk[1], blk[2]
			for _, sx in ipairs({ -1, 1 }) do
				for i = 1, 3 do
					local y = rng:NextNumber(-sz.Y * 0.22, sz.Y * 0.2)
					local z = -sz.Z * 0.36 + (i - 1) * sz.Z * 0.3 + rng:NextNumber(-0.06, 0.06)
					for _, o in ipairs(rosette) do
						S:part("Spot", V(0.06, 0.15, 0.15), cf * CFrame.new(sx * (sz.X / 2 + 0.03), y + o[1], z + o[2]), SPOT, "detail")
					end
				end
			end
		end
		-- rosetas em cima das placas das costas (peito: 2 camadas, quadril: 1)
		for _, r in ipairs({ { k.chest, k.c.Y / 2 + 0.23, { -0.25, 0.2 } }, { k.hips, k.hp.Y / 2 + 0.12, { -0.3, 0.15 } } }) do
			for _, x in ipairs(r[3]) do
				for _, o in ipairs(rosette) do
					S:part("Spot", V(0.15, 0.05, 0.15), r[1] * CFrame.new(x + o[2] * 0.6, r[2], o[1] - 0.05), SPOT, "detail")
				end
			end
		end
	end,
}
Sculpts.Jaguar = function() return quadruped("Jaguar", JAGUAR) end

-- GORILA --------------------------------------------------------------------------------------
-- Blueprint (~65): peito largo e alto sobre braços longos (andar nos nós dos dedos), quadril menor,
-- costas prateadas em 2 degraus, peitorais x2, cabeça com sobrancelha pesada, crista em degraus e
-- orelhas na lateral; 4 pernas com 3 nós dos dedos cada; sem cauda.
local GORILLA = {
	chest = V(2.9, 2.3, 1.9), hips = V(2.3, 1.8, 1.5), leg = 0.8, legW = 0.85, rearScale = 0.92, frontRaise = 0.6,
	head = V(1.6, 1.5, 1.4), snout = V(1.15, 0.7, 0.45), ear = V(0.2, 0.34, 0.16), earSide = true, earZ = 0.1,
	neck = V(1.3, 1.1, 0.4), headLift = -0.25, headFwd = 0.38, eyeSize = 0.18, browW = 0.36, browH = 0.2,
	primary = RGB(52, 50, 56), secondary = RGB(110, 104, 110), shade = RGB(40, 38, 44), belly = RGB(84, 80, 88),
	muzzle = RGB(96, 86, 90), nose = RGB(30, 28, 32), brow = RGB(28, 26, 30), earInner = RGB(96, 86, 90),
	claw = RGB(90, 84, 90), paw = RGB(70, 66, 72),
	extraHead = function(S, A, hc)
		local h = A.head
		VS.addSteppedPlate(S, "Crest", hc * CFrame.new(0, h.Y / 2, h.Z * 0.12), V(h.X * 0.5, 0.14, h.Z * 0.62), { A.shade, A.primary }, 2)
	end,
	extra = function(S, A, k)
		VS.addSteppedPlate(S, "Silverback", k.hips * CFrame.new(0, k.hp.Y / 2 + 0.09, 0), V(k.hp.X * 0.62, 0.1, k.hp.Z * 0.6), { RGB(150, 150, 158), RGB(176, 176, 184) }, 2)
		S:part("Silverback", V(k.c.X * 0.5, 0.08, k.c.Z * 0.3), k.chest * CFrame.new(0, k.c.Y / 2 + 0.2, k.c.Z * 0.3), RGB(150, 150, 158), "main")
		S:mirrorX("Pec", V(k.c.X * 0.3, k.c.Y * 0.34, 0.08), k.chest * CFrame.new(k.c.X * 0.19, k.c.Y * 0.06, -k.c.Z / 2 - 0.04), RGB(70, 66, 74), "detail")
	end,
}
Sculpts.Gorilla = function() return quadruped("Gorilla", GORILLA) end

-- PANDA ---------------------------------------------------------------------------------------
-- Blueprint (~62): base do quadrúpede com pernas, orelhas e faixa dos ombros pretas, manchas dos
-- olhos x2, focinho branco e cauda curta.
local BLACK2 = RGB(34, 34, 38)
local PANDA = {
	chest = V(2.6, 2.1, 1.6), hips = V(2.5, 2.0, 1.6), leg = 0.8, legW = 0.85,
	head = V(1.9, 1.7, 1.6), snout = V(0.95, 0.6, 0.5), ear = V(0.45, 0.42, 0.2), eyeSize = 0.18,
	neck = V(1.3, 1.1, 0.4), headFwd = 0.3,
	primary = RGB(245, 245, 240), secondary = RGB(226, 226, 220), shade = RGB(232, 232, 226), belly = RGB(232, 232, 226),
	muzzle = RGB(250, 250, 246), nose = BLACK2, brow = RGB(225, 225, 220), earColor = BLACK2, earInner = RGB(70, 70, 74),
	legColor = BLACK2, thighColor = BLACK2, paw = RGB(48, 48, 52), claw = RGB(80, 80, 86),
	noChestPlate = true, noSidePlates = true,
	tail = { segments = 2, size = V(0.42, 0.38, 0.3), taper = 0.85, start = rad(50) },
	extraHead = function(S, A, hc)
		local h, s = A.head, A.snout
		local es = A.eyeSize
		local eyeY = -h.Y / 2 + 0.1 + s.Y + es / 2 + 0.07
		S:mirrorX("EyePatch", V(0.5, 0.44, 0.05), hc * CFrame.new(h.X * 0.25, eyeY - 0.04, -h.Z / 2 - 0.025), BLACK2, "detail")
	end,
	extra = function(S, A, k)
		-- faixa preta sobre os ombros, ligando as patas da frente
		S:part("ShoulderBand", V(k.c.X + 0.08, k.c.Y + 0.08, k.c.Z * 0.88), k.chest * CFrame.new(0, 0, 0.02), BLACK2, "main")
	end,
}
Sculpts.Panda = function() return quadruped("Panda", PANDA) end

-- SALAMANDRA DE FOGO --------------------------------------------------------------------------
-- Blueprint (~70): corpo baixo e comprido, pernas curtas com 3 dedos, cabeça achatada com
-- sobrancelhas e babados de fogo x4, pintas brilhantes no dorso x6 e nos flancos x6, cauda achatada
-- em 5 segmentos com crista e ponta em brasa.
local SALA_SPOT, SALA_GLOW = RGB(255, 190, 40), RGB(255, 120, 30)
local SALAMANDER = {
	chest = V(1.35, 0.75, 1.55), hips = V(1.3, 0.72, 1.55), leg = 0.42, legW = 0.38, rearScale = 1.0,
	head = V(1.15, 0.7, 1.1), snout = V(0.95, 0.32, 0.42), eyeSize = 0.18, eyeSpread = 0.3, snoutLift = 0.06, jawH = 0.14,
	neck = V(0.85, 0.55, 0.3), headLift = -0.28, headFwd = 0.42,
	primary = RGB(30, 30, 36), secondary = RGB(255, 150, 40), shade = RGB(44, 44, 52), belly = RGB(255, 150, 40),
	muzzle = RGB(44, 44, 50), nose = RGB(20, 20, 24), brow = RGB(255, 170, 40), claw = SALA_SPOT,
	noBackPlates = true, noSidePlates = true,
	tail = { segments = 5, size = V(0.62, 0.34, 0.65), taper = 0.82, lenTaper = 0.95, start = rad(10), curve = rad(-2),
		tip = { size = V(0.22, 0.16, 0.4), color = SALA_GLOW, style = "neon" } },
	extraHead = function(S, A, hc)
		local h = A.head
		-- babados de fogo atrás das bochechas, em 2 degraus
		S:mirrorX("Frill", V(0.08, 0.34, 0.3), hc * CFrame.new(h.X / 2 + 0.04, 0.02, h.Z * 0.22), SALA_GLOW, "detail")
		S:mirrorX("Frill", V(0.06, 0.22, 0.22), hc * CFrame.new(h.X / 2 + 0.1, 0.06, h.Z * 0.3), SALA_SPOT, "neon")
	end,
	extra = function(S, A, k)
		for _, o in ipairs({ { k.chest, k.c, -0.25, -0.25 }, { k.chest, k.c, 0.22, 0.2 }, { k.hips, k.hp, -0.2, -0.2 }, { k.hips, k.hp, 0.25, 0.25 } }) do
			S:part("GlowSpot", V(0.34, 0.06, 0.4), o[1] * CFrame.new(o[3] * o[2].X, o[2].Y / 2 + 0.02, o[4] * o[2].Z), SALA_SPOT, "neon")
		end
		S:part("GlowSpot", V(0.28, 0.06, 0.3), k.chest * CFrame.new(0, k.c.Y / 2 + 0.02, 0.05), SALA_GLOW, "neon")
		S:part("GlowSpot", V(0.28, 0.06, 0.3), k.hips * CFrame.new(0.02, k.hp.Y / 2 + 0.02, -0.02), SALA_GLOW, "neon")
		for _, o in ipairs({ { k.chest, k.c, 0 }, { k.hips, k.hp, -0.1 }, { k.hips, k.hp, 0.3 } }) do
			S:mirrorX("SideSpot", V(0.05, 0.2, 0.32), o[1] * CFrame.new(o[2].X / 2 + 0.025, 0.04, o[3] * o[2].Z), SALA_SPOT, "neon")
		end
	end,
}
Sculpts.Salamander = function() return quadruped("Salamander", SALAMANDER) end

-- TARTARUGA DE LAVA ---------------------------------------------------------------------------
-- Blueprint (~70): corpo baixo (sem placas, fica sob o casco), 4 pernas com garras, cabeça com
-- sobrancelhas e sem orelhas, cauda curta. Casco voxel em degraus: aba + 3 domos (4), fendas de lava
-- brilhantes entre os degraus (10), escudos no topo (4) e respiros laterais na aba (4).
local SHELL = { RGB(56, 48, 46), RGB(68, 58, 54), RGB(82, 70, 64), RGB(96, 82, 74) }
local LAVA = RGB(255, 110, 30)
local TURTLE = {
	chest = V(2.1, 0.95, 1.5), hips = V(2.0, 0.9, 1.5), leg = 0.52, legW = 0.6,
	head = V(1.0, 0.85, 1.05), snout = V(0.75, 0.38, 0.4), eyeSize = 0.18, jawH = 0.16,
	neck = V(0.7, 0.6, 0.5), headLift = -0.3, headFwd = 0.5,
	primary = RGB(116, 94, 82), secondary = RGB(150, 120, 100), shade = RGB(92, 76, 66), belly = RGB(170, 140, 110),
	muzzle = RGB(132, 106, 90), nose = RGB(40, 30, 28), brow = RGB(80, 64, 58), claw = RGB(60, 50, 46),
	noBackPlates = true, noSidePlates = true,
	tail = { segments = 2, size = V(0.36, 0.28, 0.35), taper = 0.75, start = rad(30) },
	extra = function(S, A, k)
		local W, D = math.max(k.c.X, k.hp.X), k.T
		local top = k.L - 0.15 + math.max(k.c.Y, k.hp.Y)
		local base = CFrame.new(0, top, 0)
		-- aba + 3 domos em degraus
		S:part("ShellRim", V(W + 0.6, 0.35, D + 0.6), base * CFrame.new(0, -0.12, 0), SHELL[1], "main")
		local layers = { { W, 0.45, D }, { W - 0.6, 0.4, D - 0.7 }, { W - 1.2, 0.32, D - 1.4 } }
		local y = 0.05
		for i, l in ipairs(layers) do
			S:part("Shell", V(l[1], l[2], l[3]), base * CFrame.new(0, y + l[2] / 2, 0), SHELL[i + 1], "main")
			y += l[2]
			-- fendas de lava em volta do degrau de cima (no topo deste)
			local nx = layers[i + 1]
			if nx then
				local gx, gz = nx[1] / 2 + 0.14, nx[3] / 2 + 0.14
				S:mirrorX("LavaCrack", V(0.1, 0.06, nx[3] + 0.1), base * CFrame.new(gx, y + 0.02, 0), LAVA, "neon")
				S:part("LavaCrack", V(nx[1] + 0.38, 0.06, 0.1), base * CFrame.new(0, y + 0.02, gz), LAVA, "neon")
				S:part("LavaCrack", V(nx[1] + 0.38, 0.06, 0.1), base * CFrame.new(0, y + 0.02, -gz), LAVA, "neon")
			end
		end
		-- escudos em cima, separados por uma cruz de lava
		local cw, cd = layers[3][1], layers[3][3]
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				S:part("Scute", V(cw * 0.42, 0.1, cd * 0.42), base * CFrame.new(sx * cw * 0.25, y + 0.04, sz * cd * 0.25), SHELL[4], "main")
			end
		end
		S:part("LavaCrack", V(0.1, 0.06, cd * 0.9), base * CFrame.new(0, y + 0.02, 0), LAVA, "neon")
		S:part("LavaCrack", V(cw * 0.9, 0.06, 0.1), base * CFrame.new(0, y + 0.02, 0), LAVA, "neon")
		-- respiros de lava na lateral da aba
		for _, z in ipairs({ -0.5, 0.5 }) do
			S:mirrorX("LavaVent", V(0.06, 0.14, 0.42), base * CFrame.new((W + 0.6) / 2 + 0.03, -0.12, z * D * 0.5), LAVA, "neon")
		end
	end,
}
Sculpts.LavaTurtle = function() return quadruped("LavaTurtle", TURTLE) end

return Sculpts
