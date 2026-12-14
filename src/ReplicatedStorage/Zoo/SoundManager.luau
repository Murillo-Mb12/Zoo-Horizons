-- SoundManager: todos os sons do jogo em um lugar só (usado pelo cliente).
-- Dois grupos com volume próprio: efeitos (SFX) e música. O botão de mudo zera o grupo,
-- então até sons que já estão tocando silenciam na hora.

local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local SoundManager = {}

-- Fontes: bibliotecas licenciadas no Roblox (APM Music, Pro Sound Effects, Roblox) sempre que possível
SoundManager.SOUNDS = {
	Click = { id = 88442833509532, volume = 0.35 },      -- ui-simple-button-click
	Place = { id = 132948338000932, volume = 0.45 },     -- bubble pop (posicionar)
	Remove = { id = 12222200, volume = 0.35 },           -- swoosh.wav (Roblox)
	Adopt = { id = 9039611645, volume = 0.5 },           -- harp sting (APM)
	RareAdopt = { id = 1844584698, volume = 0.55 },      -- "Winner" (APM), extra para Epic+
	Coin = { id = 9113849492, volume = 0.18 },           -- coins jingle (Pro Sound Effects)
	-- Erik Satie, Gymnopédie nº 1 (1888, domínio público), piano solo; gravação APM Music licenciada para jogos Roblox
	Music = { id = 9045766377, volume = 0.3, music = true, looped = true },
}

local groups, sounds = {}, {}
local sfxOn, musicOn = true, true
local sfxVolume, musicVolume = 1, 1 -- 0 a 1, ajustados pelos sliders dos Ajustes
local lastPlay = {}
local initialized = false

function SoundManager.Init()
	if initialized then return end
	initialized = true
	for _, name in ipairs({ "SFX", "Music" }) do
		local g = Instance.new("SoundGroup")
		g.Name = "Zoo" .. name
		g.Volume = 1
		g.Parent = SoundService
		groups[name] = g
	end
	for name, def in pairs(SoundManager.SOUNDS) do
		local s = Instance.new("Sound")
		s.Name = "Zoo_" .. name
		s.SoundId = "rbxassetid://" .. def.id
		s.Volume = def.volume
		s.Looped = def.looped == true
		s.SoundGroup = def.music and groups.Music or groups.SFX
		s.Parent = SoundService
		sounds[name] = s
	end
	sounds.Music:Play()
end

function SoundManager.GetSounds()
	return sounds
end

-- Toca um efeito. minGap evita o mesmo som disparar mil vezes (pintar caminhos, por exemplo).
function SoundManager.Play(name, minGap, pitchVariance)
	local base = sounds[name]
	if not base or not sfxOn then return end
	local now = os.clock()
	if minGap and now - (lastPlay[name] or 0) < minGap then return end
	lastPlay[name] = now
	local s = base:Clone()
	s.PlaybackSpeed = 1 + (pitchVariance and (math.random() * 2 - 1) * pitchVariance or 0)
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, math.max(base.TimeLength, 1) / s.PlaybackSpeed + 0.5)
end

local function applyGroups()
	if groups.SFX then groups.SFX.Volume = sfxOn and sfxVolume or 0 end
	if groups.Music then groups.Music.Volume = musicOn and musicVolume or 0 end
end

function SoundManager.SetSfxVolume(v)
	sfxVolume = math.clamp(tonumber(v) or 1, 0, 1)
	applyGroups()
end

function SoundManager.SetMusicVolume(v)
	musicVolume = math.clamp(tonumber(v) or 1, 0, 1)
	applyGroups()
end

function SoundManager.GetSfxVolume() return sfxVolume end
function SoundManager.GetMusicVolume() return musicVolume end

function SoundManager.SetSfx(on)
	sfxOn = on
	applyGroups()
end

function SoundManager.SetMusic(on)
	musicOn = on
	applyGroups()
	local m = sounds.Music
	if m then
		-- sempre pausa/retoma, mesmo se a música ainda estiver carregando (senão ela começa depois, muda)
		if on then m:Resume() else m:Pause() end
	end
end

function SoundManager.IsSfxOn() return sfxOn end
function SoundManager.IsMusicOn() return musicOn end

return SoundManager
