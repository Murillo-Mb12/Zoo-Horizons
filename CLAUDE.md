# Make Zoo

Roblox zoo game built in Roblox Studio (place "Make Zoo"). The game lives in Studio; edit it through the Roblox Studio MCP.

## Workflow Rules

4. NO Visitor NPCs: Remove any visitor NPC systems. Income must tick passively and directly from placed animals/habitats.
5. Future-Proof Data: Assign a unique `GUID` (`HttpService:GenerateGUID(false)`) and `OwnerUserId` attribute/data field to every adopted animal so future Events and Trading systems plug in easily later (do NOT build trading or event UI yet).
6. Grand Voxel-Stud Scale: Build landmark architecture, multi-tiered perimeter cliffs, and tall layered trees so the zoo feels expansive and lively while strictly respecting `zoo-art-direction`.
7. Localization (EN/PT/ES): English (`en`) is the default language. All new UI text must go through a centralized `Localization` module supporting `en`, `pt`, and `es`.
8. Low Graphics Support: Any new particle emitters, lighting effects, or non-essential animations must respect the player's `LowGraphicsMode` setting.
9. Postpone Events: Do NOT build seasonal/live event systems yet; reserve them for pre-launch polish. Exception (approved): the dynamic weather cycle with weather mutations (Rain, Thunderstorm, Starlight Night, Meteor Shower) is allowed; seasonal and holiday events stay postponed.
