# Source code

Counter-Strike 1.6 for Mac is built on two open source projects, with changes for macOS:

| Project | Upstream | Base commit | Changes |
|---|---|---|---|
| Xash3D FWGS (engine) | https://github.com/FWGS/xash3d-fwgs | `4c052bc0d8252d0ed3a62f01d799e2d5809837e7` | `patches/xash3d-fwgs.patch` |
| CS16Client (game client) | https://github.com/FWGS/cs16-client | `ba5549fe32ce0fd94630a582401fc5b2c76f3f23` | `patches/cs16-client.patch` |
| ReGameDLL_CS (submodule of CS16Client) | | `29594522d2426af66cf18f9e5a0f4b3aee21bd95` | `patches/cs16-client-ReGameDLL_CS.patch` |
| mainui_cpp (menus, submodule of CS16Client) | | `a5bb833cffe7673a0f1417a5f0ac730a275d8948` | `patches/cs16-client-mainui_cpp.patch` |
| YaPB (bots, submodule of CS16Client) | | `6ed2ef55eab321bdfe0cc995742903b952a95d15` | `patches/cs16-client-yapb.patch` |

The same changes as full source, on the `mac` branch of each fork:

- https://github.com/v4lstspolicija/xash3d-fwgs/tree/mac
- https://github.com/v4lstspolicija/cs16-client/tree/mac (its submodules point to the forks below)
- https://github.com/v4lstspolicija/mainui_cpp/tree/mac
- https://github.com/v4lstspolicija/ReGameDLL_CS/tree/mac
- https://github.com/v4lstspolicija/yapb/tree/mac

Or clone each original project at its base commit (with submodules) and apply its patch with
`git apply`.

Also here:

- `installer/`: the setup window shown on first start (`cs16_setup.m`) and the icon tool (`imgtool.swift`)
- `steam-broker/`: Steam login for Steam-only servers (`steam_broker.c`) and the server list
  builder without fake servers (`server_list.c`, `steam-list.py`). The Steam Web API key is read
  from a file at run time; none is included.
- `make-dist.sh`, `make-installer.sh`: build the app and the .dmg
- `lang/`: the game's own texts in 10 languages and the scripts that build them (see `lang/README.md`)
- `art/mac.png`: the picture shown in the setup window and in the game's Options > Extras

Not included: Valve's game files (you need your own copy) and the setup music.

The engine and client are under their projects' own licenses (Xash3D FWGS: GPL v3).
