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

Client and server run independently. All hooks are optional. Dependencies initialize before consumers, and every component finishes initialization before any component starts.

| Hook | Purpose |
| --- | --- |
| `module.init(scope)` | Initialize state and register listeners. |
| `module.start(scope)` | Begin work that depends on initialized components. Receives the same scope as `init`. |
| `module.destroy()` | Clear component state before its scope closes. |

`ApplicationService.shutdown()` stops components in reverse initialization order. Repeated calls are safe. If initialization or startup fails, the application cleans up every component whose initialization began.

## Scope

| Method | Behavior |
| --- | --- |
| `scope.listen(event, handler, priority?)` | Subscribe until the scope closes. Accepts a Roblox signal, a project signal, or an adapter. |
| `scope.add(resource)` | Register a connection, thread, or cleanup function. A closed scope releases it immediately. |
| `scope.child(owner?)` | Return a child scope that closes with its parent or when the optional owner is destroyed. The owner survives scope cleanup. |
| `scope.own(instance)` | Return a child scope that destroys the instance on cleanup. Destroying the instance also closes the child scope. |
| `scope.spawn(callback)` | Start a task immediately. Closing the scope cancels suspended work. |
| `scope.delay(seconds, callback)` | Schedule a single call. Closing the scope cancels the pending task. |
| `scope.every(seconds, callback)` | Repeat at a positive interval, starting after the first interval. |
| `scope.destroy()` | Release resources in reverse registration order. Repeated calls are safe. |

Project signals run higher priorities first. Returning `true` stops further delivery of that event. An adapter accepts a handler and returns a cleanup function.

## Player and character observers

Observers cover existing and future players or characters. Player scopes close when the player leaves. Character scopes close on removal or replacement. Closing the subscribing scope closes all its child scopes.

| Runtime | Method | Callback arguments |
| --- | --- | --- |
| Client | `CharacterFacade.observe(scope, callback)` | `character, characterScope` |
| Server | `PlayerFacade.observePlayers(scope, callback)` | `player, playerScope` |
| Server | `PlayerFacade.observeCharacters(scope, callback)` | `player, character, characterScope` |
