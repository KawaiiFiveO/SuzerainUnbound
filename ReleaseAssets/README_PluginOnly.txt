Suzerain Unbound v{{VERSION}}
by OneHalf

This plugin includes:
Discord RPC C#, used under the MIT license.
Newtonsoft.Json, used under the MIT license.

Instructions:
Drop the whole SuzerainUnbound folder directly into your existing Suzerain/BepInEx/plugins folder.

Asset mods:
Place asset mods in BepInEx/plugins/SuzerainUnbound/AssetMods. See the readme inside it for details. The loader is off by default.

SUZERAIN BUILD 215 - PLEASE READ:
BepInEx cannot download the Unity base libraries for this version of Suzerain. To fix this, open Suzerain/BepInEx/config/BepInEx.cfg and edit UnityBaseLibrariesSource under [IL2CPP] to:
  UnityBaseLibrariesSource = https://unity.bepinex.dev/libraries/6000.3.26.zip
If BepInEx.cfg does not exist, launch the game to create it, then close the game.

UPGRADING FROM v1.7.1 OR EARLIER - PLEASE READ:
As of v1.8.0, DLLs are located in BepInEx/plugins/SuzerainUnbound. If an older install exists, delete these from BepInEx/plugins (NOT from the new SuzerainUnbound folder):
  SuzerainUnbound.dll
  DiscordRPC.dll
  Newtonsoft.Json.dll
Your config file and settings are not affected and will carry over.

More info:
https://onehalf.dev/SuzerainUnbound
https://github.com/KawaiiFiveO/SuzerainUnbound
https://www.nexusmods.com/suzerain/mods/9