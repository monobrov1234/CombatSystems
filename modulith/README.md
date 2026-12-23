# Modulith

## Module boundaries

The nearest `module.toml` owns each file. Nested modules declare their own dependencies. Files outside all modules form the application root, which can import public contracts. Modules cannot import the application root.

- Files directly under a module root are public. Expose selected functions and types through a facade or a standalone contract. Internal code calls its own services directly.
- Subdirectories are private by default. An `interface.toml` publishes a named interface. `Internal` always stays private.
- Declare signals in `Events`. Publish the folder as a named interface when other modules need those signals.
- Client and server modules can import shared modules and modules on their own side. Shared modules can import only shared modules.
- Module dependencies and individual `require` calls must be acyclic. Type imports follow the same rules.

### allowedDependencies

| Entry in `module.toml` | Access |
| --- | --- |
| `"moduleName"` | Public files at the module root |
| `"moduleName :: interfaceName"` | Only the named interface |
| `"moduleName :: *"` | Public root and all named interfaces |
| `allowedDependencies = []` | No dependencies on other modules |
| Field omitted | All public contracts allowed by the runtime boundary |

## Lifecycle

The application runs once per server and once per client. All hooks are optional and take no arguments. Dependencies initialize before consumers. Every component finishes initialization before any component starts.

| Hook | Purpose |
| --- | --- |
| `module.init()` | Initialize state, register handlers and connect permanent subscriptions directly. |
| `module.start()` | Begin work after all listeners are ready. |
| `module.destroy()` | Finalize work that must complete when the application closes. |

`ApplicationService.run()` rejects duplicate components before initialization. A failed hook stops startup and invokes the available `destroy()` hooks for components reached during initialization. Permanent subscriptions stay connected for the session.

`ApplicationService.shutdown()` calls the declared `destroy()` hooks once in reverse initialization order. A second `run()` is rejected even after shutdown or a failed startup.

## ConnectionCleaner

Use a cleaner for subscriptions tied to a player, character, equipped tool or other temporary activity.

| Method | Behavior |
| --- | --- |
| `ConnectionCleaner.new()` | Create a local cleaner for a shorter activity such as equipping a tool. |
| `cleaner:add(connection)` | Track and return an event connection from Roblox, a project signal or FastCast. |
| `cleaner:disconnect(connection)` | Disconnect one tracked subscription. |
| `cleaner:disconnectAll()` | Disconnect subscriptions in registration order. The cleaner can be reused. |
| `cleaner:destroy()` | Close the cleaner permanently. Later additions are disconnected immediately. |

Only event connections belong in the cleaner. Cancel pending tasks and release state on dismount, unequip or character removal. Disconnecting an event does not stop a handler that already started.

## Player and character observers

Use `onSpawn` to refresh character references while keeping subscriptions across respawns. The `observe` methods supply a cleaner for each player or character. Player connections close on departure, character connections on removal or replacement.

| Runtime | Method | Callback arguments |
| --- | --- | --- |
| Client | `CharacterFacade.onSpawn(added, ready?)` | Call `added(character)` for the current character and every new spawn. Call `ready()` once after the first call to `added` finishes. |
| Client | `CharacterFacade.observe(added, removed?)` | `added(character, characterCleaner)` and `removed()` |
| Client | `CharacterFacade.unobserve(added)` | Stop the observer and release its current character. |
| Server | `PlayerFacade.observePlayers(callback)` | `player, playerCleaner` |
| Server | `PlayerFacade.observeCharacters(callback)` | `player, character, characterCleaner` |

Server callbacks may return a function to release per-player or per-character state.
