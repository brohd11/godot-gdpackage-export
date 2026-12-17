@tool
extends EditorScript
## AppInstall, what ci/install_cli.gd runs for gather-deps: require text and manifest entries mapped to
## specs, and an install into an app project in place, its own files untouched. Installs go through
## the install lib's fake fetcher, so nothing touches the network.

const AppInstall = preload("res://addons/_lib/gdpackage/export/src/release/app_install.gd")
const InstallerTest = preload("res://addons/_lib/gdpackage/install/_export_ignore/test/installer_test.gd")
const ROOT = "user://pe_app_install_tests"

static var _failures:Array[String] = []
static var _passed:int = 0


static func run_tests() -> Dictionary:
	_failures = []
	_passed = 0
	_remove(ProjectSettings.globalize_path(ROOT))
	_test_specs_from_text()
	_test_specs_from_manifest()
	_test_install()
	_remove(ProjectSettings.globalize_path(ROOT))
	var output:Array[String] = ["app_install: %d passed, %d failed" % [_passed, _failures.size()]]
	for failure in _failures:
		output.append("  FAIL  " + failure)
	return {"result": _failures.size(), "output": output}


func _run() -> void: # EditorScript entry, for running this from the editor
	print("\n".join(run_tests().output))


static func _test_specs_from_text() -> void:
	var specs = AppInstall.specs_from_text("brohd11/a@v1.0.0\n\n  # a comment\nbrohd11/b/release@v2:*-linux.zip  # trailing\n")
	_check("text: one spec a line, blanks and comments dropped", specs, ["brohd11/a@v1.0.0", "brohd11/b/release@v2:*-linux.zip"])


static func _test_specs_from_manifest() -> void:
	var text = """project_root: "."

github.com/o/archive:
    path: addons/_lib/archive
    version: "0.2.3"
    tag: "v0.2.3"
    url: https://github.com/o/archive/archive/refs/tags/v0.2.3.zip

clone_one:
    version: "0.4.8"
    tag: "main"
    kind: clone
    url: https://www.github.com/o/clone-one.git
    path: addons/_lib/clone_one

github.com/o/ext:
    path: addons/ext
    tag: "v1.0.0"
    url: https://github.com/o/ext/releases/download/v1.0.0/ext-linux.zip

untagged:
    url: https://github.com/o/untagged/archive/refs/tags/v3.zip

codeberg:
    url: https://codeberg.org/o/cb/archive/v0.1.0.zip

versionless_clone:
    kind: clone
    tag: main
    url: https://github.com/o/vc.git

nowhere:
    url: "not a url"
"""
	var mapped = AppInstall.specs_from_manifest(text)
	_check("manifest: each entry pinned to a tag", mapped.specs, [
		"github.com/o/archive@v0.2.3",
		"github.com/o/clone-one@0.4.8",
		"github.com/o/ext/release@v1.0.0:ext-linux.zip",
		"github.com/o/untagged@v3",
		"codeberg.org/o/cb@v0.1.0",
	])
	_check("manifest: a clone without a version and a url without a repo are errors naming them",
		mapped.errors.map(func(e): return e.get_slice(":", 0)), ["versionless_clone", "nowhere"])


static func _test_install() -> void:
	var project = ProjectSettings.globalize_path(ROOT.path_join("app"))
	_write(project.path_join("project.godot"), "config_version=5\n")
	_write(project.path_join("app/main.gd"), "extends Node\n")
	_write(project.path_join("addons/_lib/keep/package.cfg"), '[package]\nversion="1"\n')
	var f = InstallerTest.FakeFetcher.new(ProjectSettings.globalize_path(ROOT.path_join("stage")))
	f.add("o/lib", "v1.0.0", {
		"package.cfg": '[package]\nversion="1.0.0"\npath="addons/_lib/lib"\nrequire=["o/dep@v0.2.0"]\n',
		"lib.gd": "", "lib.gd.uid": "uid://abc",
		"_export_ignore/test/run_headless.gd": ""})
	f.add("o/dep", "v0.2.0", {"package.cfg": '[package]\nversion="0.2.0"\npath="addons/_lib/dep"\n'})
	f.add("o/dep", "v0.3.0", {"package.cfg": '[package]\nversion="0.3.0"\npath="addons/_lib/dep"\n'})

	var report = AppInstall.install(project, ["o/lib@v1.0.0"], {}, f)
	_check("install: no errors", report.errors, [])
	_check("install: the spec and its declared require, at their paths",
		report.installed.map(func(i): return [i.repo_id, i.path]),
		[["github.com/o/lib", "res://addons/_lib/lib"], ["github.com/o/dep", "res://addons/_lib/dep"]])
	_check("install: .uid files and _export_ignore come along",
		[FileAccess.file_exists(project.path_join("addons/_lib/lib/lib.gd.uid")),
		FileAccess.file_exists(project.path_join("addons/_lib/lib/_export_ignore/test/run_headless.gd"))], [true, true])
	_check("install: the app's own files are untouched",
		[FileAccess.get_file_as_string(project.path_join("project.godot")), FileAccess.file_exists(project.path_join("app/main.gd")),
		FileAccess.file_exists(project.path_join("addons/_lib/keep/package.cfg"))], ["config_version=5\n", true, true])
	_check("install: nothing recorded in a manifest", FileAccess.file_exists(project.path_join("addon_manifest.yml")), false)

	report = AppInstall.install(project, ["o/dep@v0.3.0", "o/lib@v1.0.0"], {"force": true}, f)
	_check("install: a later root's older require doesn't move a dep down",
		str(FileAccess.get_file_as_string(project.path_join("addons/_lib/dep/package.cfg"))).contains('version="0.3.0"'), true)

	_remove(project.path_join("addons/_lib/dep"))
	report = AppInstall.install(project, ["o/lib@v1.0.0"], {"deps": false, "force": true}, f)
	_check("install: deps off installs the spec alone, without the install-its-requires note",
		[report.installed.map(func(i): return i.repo_id), report.notes], [["github.com/o/lib"], []])

	report = AppInstall.install(project, ["o/lib@v1.0.0", "o/missing@v1"], {"force": true}, f)
	_check("install: a failing spec doesn't stop the others",
		[report.installed.size() > 0, report.errors.size()], [true, 1])
	_check("install: a dir without project.godot is refused",
		AppInstall.install(project.path_join("app"), ["o/lib@v1.0.0"], {}, f).errors.size(), 1)
	_check("install: a relative project is refused", AppInstall.install("app", ["o/lib@v1.0.0"], {}, f).errors.size(), 1)
	_check("install: no specs is an error", AppInstall.install(project, [], {}, f).errors, ["nothing to install"])
	var text = AppInstall.format({"installed": [{"repo_id": "r", "tag": "v1", "path": "res://p"}], "skipped": ["s"],
		"notes": [], "warnings": ["w"], "errors": ["e"]})
	_check("format: installs, skips, then warnings and errors", text, "installed r v1 -> res://p\ns\nwarning: w\nerror: e")


static func _write(path:String, text:String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _remove(dir:String) -> void:
	InstallerTest.Fs.remove_dir(dir)


static func _check(label:String, got, want) -> void:
	if str(got) == str(want):
		_passed += 1
	else:
		_failures.append("%s: got %s, want %s" % [label, got, want])
