import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from modulith.build import build
from modulith.editor import generate
from modulith.move import check, move
from modulith.project import Project
from modulith.verify import Analysis


def put(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content + "\n", encoding="utf-8")
    return path


def project(root):
    put(root / "modulith.toml", 'project = "test.project.json"\nregistries = ["ReplicatedStorage/App"]')
    put(
        root / "test.project.json",
        json.dumps(
            {
                "name": root.name,
                "globIgnorePaths": ["**/interface.toml", "**/module.toml"],
                "tree": {"$className": "DataModel", "$path": "src"},
            }
        ),
    )
    return root / "src/ReplicatedStorage/App"


class ModulithTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.app = project(self.root)
        self.a = self.app / "A"
        self.b = self.app / "B"
        put(self.a / "module.toml", 'name = "a"')
        put(self.b / "module.toml", 'name = "b"')
        put(
            self.b / "Public.lua",
            "local service = require(script.Parent.Internal.Service)\nreturn { run = service.run }",
        )
        put(self.b / "Internal/Service.lua", "return {}")
        put(self.b / "Events/interface.toml", 'name = "events"')
        put(self.b / "Events/Events.lua", "return {}")
        self.source = put(self.a / "Facade.lua", "return {}")

    def inspect(self):
        current = Project()
        current.include(self.root)
        analysis = Analysis(current)
        analysis.inspect()
        return analysis

    def assertError(self, message):
        self.assertIn(message, "\n".join(self.inspect().errors))

    def test_cannot_export_an_entire_private_module(self):
        for source in (
            "return require(script.Parent.Internal.Service)",
            "local private = require(script.Parent.Internal.Service)\nreturn private",
            "local a = require(script.Parent.Internal.Service)\nlocal b = a\nreturn { secret = b }",
            "local module = {}\nmodule.secret = require(script.Parent.Internal.Service)\nreturn module",
            "local service = require(script.Parent.Internal.Service)\nlocal api = { inner = { service } }\nreturn api",
        ):
            with self.subTest(source=source):
                put(self.b / "Public.lua", source)
                self.assertError("select public members")

    def test_internal_subdirectories_cannot_be_exposed_implicitly(self):
        put(self.b / "Events/Internal/Other.lua", "return {}")
        put(self.source, "return require(script.Parent.Parent.B.Events.Internal.Other)")
        self.assertError("is internal to b")
        put(self.b / "Internal/interface.toml", 'name = "open"')
        with self.assertRaisesRegex(ValueError, "Internal cannot be a named interface"):
            self.inspect()

    def test_component_imports_cannot_wait_or_spawn(self):
        for source in ("task.spawn(function() end)", "task.wait()", 'workspace:WaitForChild("Map")'):
            with self.subTest(source=source):
                put(self.source, source + "\nreturn {}")
                self.assertError("component hook")

    def test_signals_must_be_declared_in_events_even_when_aliased(self):
        put(self.b / "Signal.lua", "return {}")
        put(self.source, "local Factory = require(script.Parent.Parent.B.Signal)\nreturn Factory.new()")
        self.assertError("Events package")
        put(self.source, "-- PUBLIC EVENTS\nreturn {}")
        self.assertError("Events package")
        put(self.source, 'return "-- PUBLIC EVENTS"')
        check([self.root], False)

    def test_indexed_calls_and_one_shot_subscriptions(self):
        put(self.source, 'local handlers = {}\nhandlers["callback"]()\nhandlers[script.Name]()\nreturn {}')
        check([self.root], False)
        for subscription in ("game.Event:Once(handler)", "cleaner:add(game.Event:Connect(handler))"):
            put(self.source, subscription + "\nreturn {}")
            self.assertError("register subscriptions")

    def test_scoped_aliases_type_imports_and_bracket_access(self):
        put(
            self.source,
            """local R = game:GetService("ReplicatedStorage")
local folder = R.App["B"]
local loader = require
-- require(folder.Private)
local message = "require(folder.Fake)"
type T = typeof(require(folder.Public))
local events = loader(
    folder.Events.Events
)
return events""",
        )
        analysis = check([self.root], False)
        self.assertEqual(analysis.dependencies["a"], {"b", "b :: events"})
        refs = analysis.sources[("ReplicatedStorage", "App", "A", "Facade")].imports
        self.assertEqual([x.type_only for x in refs], [True, False])

    def test_private_api_is_hidden_even_for_type_imports(self):
        put(self.source, "type Private = typeof(require(script.Parent.Parent.B.Internal.Service))\nreturn {}")
        self.assertError("is internal to b")

    def test_only_declared_interfaces_are_accepted(self):
        put(self.a / "module.toml", 'name = "a"\nallowedDependencies = ["b"]')
        put(self.source, "return require(script.Parent.Parent.B.Events.Events)")
        self.assertError("does not allow b :: events")
        put(self.a / "module.toml", 'name = "a"\nallowedDependencies = ["b :: events"]')
        check([self.root], False)
        put(self.a / "module.toml", 'name = "a"\nallowedDependencies = ["b :: missing"]')
        self.assertError("unknown named interface")

    def test_root_can_only_consume_public_contracts(self):
        put(self.app / "Entry.lua", "return require(script.Parent.B.Internal.Service)")
        self.assertError("internal to b")
        put(self.app / "Entry.lua", "return {}")
        put(self.source, "return require(script.Parent.Parent.Entry)")
        self.assertError("cannot depend on the root")

    def test_nearest_module_and_runtime_boundaries(self):
        put(self.b / "Sub/module.toml", 'name = "b.sub"')
        put(self.b / "Sub/Service.lua", "return {}")
        put(self.source, "return require(script.Parent.Parent.B.Sub.Service)")
        self.assertEqual(check([self.root], False).modules["a"], {"b.sub"})
        server = self.root / "src/ServerScriptService/Server"
        put(server / "module.toml", 'name = "server"')
        put(server / "Api.lua", "return {}")
        put(self.source, 'return require(game:GetService("ServerScriptService").Server.Api)')
        self.assertError("shared cannot import server")

    def test_different_files_can_form_a_module_cycle(self):
        put(self.source, "return require(script.Parent.Parent.B.Public)")
        put(self.b / "More.lua", "return require(script.Parent.Parent.A.Facade)")
        analysis = self.inspect()
        self.assertIn("module cycle: a -> b -> a", analysis.errors)
        self.assertFalse(any("require cycle" in error for error in analysis.errors))

    def test_requires_cannot_cycle_inside_a_module(self):
        put(self.b / "Internal/Service.lua", "return require(script.Parent.Parent.Public)")
        self.assertError("require cycle")

    def test_dynamic_exceptions_are_local_and_must_be_used(self):
        put(self.source, "return function(item) return require(item) end")
        self.assertError("unresolved dynamic require(item)")
        with (self.root / "modulith.toml").open("a") as out:
            out.write('[dynamic]\n"ReplicatedStorage/App/A/Facade.lua" = ["item"]\n')
        check([self.root], False)
        put(self.source, "return {}")
        self.assertError("unused dynamic exception")

    def test_rejects_missing_modules_and_unscoped_subscriptions(self):
        put(self.source, "game.Event:Connect(function() end)\nreturn require(script.Parent.Missing)")
        errors = self.inspect().errors
        self.assertTrue(any("register subscriptions" in error for error in errors))
        self.assertTrue(any("not a ModuleScript" in error for error in errors))

    def test_regular_event_handlers_do_not_register_components(self):
        put(
            self.source, "local module = {}\nfunction module.onCharacter(character, cleaner) end\nreturn module"
        )
        analysis = check([self.root], False)
        self.assertFalse(any(analysis.components.values()))

    def test_component_hooks_take_no_arguments(self):
        for hook in ("init", "start", "destroy"):
            with self.subTest(hook=hook):
                put(self.source, f"local module = {{}}\nfunction module.{hook}(cleaner) end\nreturn module")
                self.assertError(f"module.{hook}() takes no arguments")

    def test_registration_order_and_stale_manifests(self):
        put(
            self.a / "Internal/Observer.lua",
            """local module = {}
local api = require(script.Parent.Parent.Parent.B.Public)
function module.init() end
return module""",
        )
        put(self.b / "Internal/Service.lua", "local module = {}\nfunction module.start() end\nreturn module")
        analysis = check([self.root], False)
        [manifest] = analysis.registries.values()
        self.assertLess(manifest.index("B.Internal.Service"), manifest.index("A.Internal.Observer"))
        analysis.verify_registries()
        self.assertIn("stale", analysis.errors[0])
        put(self.app / "Components.lua", manifest.rstrip())
        again = check([self.root], False)
        again.verify_registries()
        self.assertEqual(again.errors, [])

    def test_parse_errors_do_not_pass_verification(self):
        put(self.source, "local x = !")
        with self.assertRaisesRegex(ValueError, "Parse errors"):
            check([self.root], False)

    def test_editor_rebases_core_and_accepts_explicit_overrides(self):
        overlay = self.root / "extra"
        app = project(overlay)
        put(app / "B/Public.lua", "return 2")
        with self.assertRaisesRegex(ValueError, "duplicate script"):
            generate([self.root, overlay], overlay)
        with (overlay / "modulith.toml").open("a") as out:
            out.write('overrides = ["ReplicatedStorage/App/B/Public.lua"]\n')
        generate([self.root, overlay], overlay)
        contents = (overlay / "sourcemap.json").read_text()
        self.assertIn("../src/ReplicatedStorage/App/B/Internal/Service.lua", contents)
        self.assertIn('"src/ReplicatedStorage/App/B/Public.lua"', contents)

    def test_preview_and_apply_module_move_with_mocks_and_metadata(self):
        put(
            self.source,
            """local scripts = game:GetService("ReplicatedStorage")
jest.mock(scripts.App.B.Public, function() return {} end)
local api = require(script.Parent.Parent.B.Public)
return api""",
        )
        put(self.b / "Internal/Service.lua", "local module = {}\nfunction module.init() end\nreturn module")
        cfg = put(self.b / "Internal/Service.meta.json", "{}")
        old, new = "src/ReplicatedStorage/App/B", "src/ReplicatedStorage/App/Feature"
        move([self.root], old, new)
        self.assertTrue(self.b.is_dir())
        self.assertIn("App.B.Public", self.source.read_text())
        move([self.root], old, new, apply=True)
        self.assertFalse(cfg.exists())
        self.assertTrue((self.app / "Feature/Internal/Service.meta.json").exists())
        self.assertIn("Feature.Public", self.source.read_text())
        self.assertIn("Feature.Internal.Service", (self.app / "Components.lua").read_text())
        self.assertNotIn(".B.", self.source.read_text())

    def test_rewrites_both_directions_including_types_and_preserves_comments(self):
        put(self.b / "Internal/Extra.lua", "return {}")
        put(
            self.b / "Internal/Service.lua",
            """-- require(script.Parent.Extra)
type T = typeof(require(script.Parent.Extra))
return require(script.Parent.Extra)""",
        )
        old = "src/ReplicatedStorage/App/B/Internal/Service.lua"
        target = "src/ReplicatedStorage/App/B/Internal/Nested/API.lua"
        move([self.root], old, target, apply=True)
        self.assertEqual((self.root / target).read_text().count("script.Parent.Parent.Extra"), 2)
        self.assertIn("-- require(script.Parent.Extra)", (self.root / target).read_text())
        self.assertIn("Internal.Nested.API", (self.b / "Public.lua").read_text())

    def test_cross_boundary_move_fails_without_writes(self):
        put(self.source, "return require(script.Parent.Parent.B.Public)")
        with self.assertRaisesRegex(ValueError, "internal to b"):
            move(
                [self.root],
                "src/ReplicatedStorage/App/B/Public.lua",
                "src/ReplicatedStorage/App/B/Internal/Hidden.lua",
                apply=True,
            )
        self.assertTrue((self.b / "Public.lua").exists())
        self.assertIn("B.Public", self.source.read_text())

    def test_failed_apply_restores_the_original_project(self):
        put(self.source, "return require(script.Parent.Parent.B.Public)")
        old, new = "src/ReplicatedStorage/App/B", "src/ReplicatedStorage/App/Moved"
        original = self.source.read_bytes()
        attempts = 0

        def verify(roots, tests):
            nonlocal attempts
            attempts += 1
            if attempts == 3:
                raise ValueError("simulated write conflict")
            return check(roots, tests)

        with (
            patch("modulith.move.check", side_effect=verify),
            self.assertRaisesRegex(ValueError, "simulated write conflict"),
        ):
            move([self.root], old, new, apply=True)
        self.assertEqual(self.source.read_bytes(), original)
        self.assertTrue(self.b.exists())
        self.assertFalse((self.root / new).exists())

    def test_move_keeps_child_lookups_and_timeout_arguments(self):
        put(
            self.source,
            """local app = script.Parent.Parent
return function()
    local feature = app:WaitForChild("B", 5)
    local api = require(feature:FindFirstChild("Public"))
    local events = require(app:WaitForChild("B"):WaitForChild("Events", 10).Events)
    local direct = require(script.Parent.Parent:WaitForChild("B").Public)
    return api, events, direct
end""",
        )
        move([self.root], "src/ReplicatedStorage/App/B", "src/ReplicatedStorage/App/Renamed", apply=True)
        move(
            [self.root],
            "src/ReplicatedStorage/App/Renamed/Public.lua",
            "src/ReplicatedStorage/App/Renamed/New.lua",
            apply=True,
        )
        code = self.source.read_text()
        self.assertIn('app:WaitForChild("Renamed", 5)', code)
        self.assertIn('feature:FindFirstChild("New")', code)
        self.assertIn('app:WaitForChild("Renamed"):WaitForChild("Events", 10).Events', code)
        self.assertIn('script.Parent.Parent:WaitForChild("Renamed").New', code)

    def test_move_preserves_root_and_local_aliases(self):
        put(
            self.source,
            """local app = game:GetService("ReplicatedStorage").App
local feature = app.B
local nested = feature.Public
local a = require(nested)
local b = require(app.B.Public)
return { run = a.run }""",
        )
        move([self.root], "src/ReplicatedStorage/App/B", "src/ReplicatedStorage/App/Renamed", apply=True)
        code = self.source.read_text()
        self.assertIn("local feature = app.Renamed", code)
        self.assertIn("local nested = feature.Public", code)
        self.assertIn("local a = require(nested)", code)
        self.assertIn("local b = require(app.Renamed.Public)", code)

    def test_move_escapes_luau_keywords_in_paths_and_component_lists(self):
        put(self.b / "Internal/Service.lua", "local module = {}\nfunction module.init() end\nreturn module")
        move(
            [self.root],
            "src/ReplicatedStorage/App/B/Internal/Service.lua",
            "src/ReplicatedStorage/App/B/Internal/end.lua",
            apply=True,
        )
        self.assertIn('Internal["end"]', (self.app / "Components.lua").read_text())
        self.assertIn('Internal["end"]', (self.b / "Public.lua").read_text())

    def test_build_merges_new_assets_and_an_explicit_override_without_touching_sources(self):
        overlay = self.root / "extension"
        app = project(overlay)
        track = put(app / "B/Public.lua", "return 42")
        put(app / "Extra.lua", "return true")
        with (overlay / "modulith.toml").open("a") as out:
            out.write('overrides = ["ReplicatedStorage/App/B/Public.lua"]\n')
        original = (self.b / "Public.lua").read_bytes()
        output = build([self.root, overlay], False, self.root / "out.rbxlx")
        payload = output.read_text(encoding="utf-8")
        self.assertIn("return 42", payload)
        self.assertIn("return true", payload)
        self.assertNotIn("allowedDependencies", payload)
        self.assertEqual((self.b / "Public.lua").read_bytes(), original)
        self.assertEqual(track.read_text(), "return 42\n")

    def test_unexpected_asset_conflicts_do_not_replace_the_previous_build(self):
        overlay = self.root / "extension"
        app = project(overlay)
        put(app / "B/Public.lua", "return 42")
        output = put(self.root / "existing.rbxl", "prior build")
        with self.assertRaisesRegex(ValueError, "Conflicting source files"):
            build([self.root, overlay], False, output)
        self.assertEqual(output.read_text(), "prior build\n")
        with self.assertRaisesRegex(ValueError, "outside src"):
            build([self.root], False, self.app / "out.rbxl")

    def test_move_refuses_unrelated_paths(self):
        with self.assertRaises(ValueError):
            move([self.root], "src/ReplicatedStorage/App/B", "../outside", apply=True)
        self.assertTrue(self.b.exists())


if __name__ == "__main__":
    unittest.main()
