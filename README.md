# Make Zoo

Jogo de zoológico para Roblox. O jogo é feito no Roblox Studio (place "Make Zoo"); esta pasta guarda uma cópia versionada.

## O que tem aqui

- `src/`: todos os scripts do place, exportados do Studio. As pastas seguem a árvore do jogo:
  - `ReplicatedStorage/Zoo/`: módulos compartilhados (Config, Localization, Builders, VoxelSculptor, Sculpts, DecorModels, PartKit, SoundManager)
  - `ServerScriptService/Zoo/`: servidor (`Main.server.luau`, Data, Happiness)
  - `StarterPlayer/StarterPlayerScripts/`: cliente (`ZooClient.client.luau`)
  - Sufixos: `.luau` = ModuleScript, `.server.luau` = Script, `.client.luau` = LocalScript.
- `place/`: o arquivo do place (`.rbxl`), com mapa, modelos e interface. É binário: o git guarda as versões, mas não mostra o que mudou.
- `CLAUDE.md`: regras do projeto.

## Fonte da verdade

O Studio é a fonte da verdade. Os arquivos em `src/` são uma exportação: editar aqui não muda o jogo.
Para atualizar o repositório, exporte de novo do Studio e faça um commit.
