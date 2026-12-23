# CombatSystems tests

The test project mounts the core, Jest packages and specs in a separate place. The normal game build excludes this directory. The test layout mirrors the runtime folders so white-box specs can exercise implementations under `Internal`.

## Setup

Start in the core checkout with Python 3.11 or later and the pinned Rojo and Wally tools.

```powershell
aftman install
python -m modulith setup
Push-Location tests
wally install
Pop-Location
```

## Check the architecture

```powershell
python -m unittest discover -s modulith/tests
python -m modulith verify --tests
```

The first command exercises the checker and file moves using temporary projects. The second resolves the actual core and test imports and compares component lists with the dependency graph.

## Run Jest

```powershell
python -m modulith build --tests
```

Open `.modulith/build/CombatSystemsTests.rbxl` in Studio. In the server Command Bar run the following expression and inspect Output.

```lua
require(game.ReplicatedStorage.runner).run()
```

For the unmodified Rojo workflow, `rojo build tests/CombatSystemsTests.project.json -o tests/build.rbxlx` produces the standalone test place. To test the combined installation, add the same `--include` arguments used for the game to the Modulith build command.

## Runtime checks

Use a local server with clients to verify behavior that depends on Roblox replication, timing and physics. Test delayed character loading, resetting while seated, repeated equip and unequip, vehicle spawning and dismounting, stationary turrets, projectiles and starting a second raid. Supply the corresponding models, tags and map objects. The fixture has an empty tagged vehicle catalog.
