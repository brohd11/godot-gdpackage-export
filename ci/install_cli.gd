extends SceneTree
## Headless dependency install into an app project, the entry the gather-deps action runs:
##     godot --headless --path <toolchain project> --script res://addons/_lib/gdpackage/export/ci/install_cli.gd -- \
##         --project <abs app dir> [<spec>...] [--require-file <file>] [--manifest <file>] [--deps|--no-deps] [--force]
## Specs (given or read from --require-file, one per line) install with their declared requires;
## --manifest installs each addon_manifest.yml entry at its recorded tag, without them. --deps and
## --no-deps turn that default around. The app project is only written at install paths. Exits 0
## when everything installed, printing AppInstall's report as one OUTPUT_PREFIX line of JSON.

const AppInstall = preload("res://addons/_lib/gdpackage/export/src/release/app_install.gd")

const OUTPUT_PREFIX = "PE_INSTALL_OUTPUT "
const USAGE = "usage: install_cli.gd -- --project <abs dir> [<spec>...] [--require-file <file>] [--manifest <file>] [--deps|--no-deps] [--force]"


func _init() -> void:
	var project = ""
	var specs:Array[String] = []
	var require_file = ""
	var manifest = ""
	var deps = null
	var force = false
	var args = OS.get_cmdline_user_args()
	var i = 0
	while i < args.size():
		var arg = args[i]
		i += 1
		match arg:
			"--deps": deps = true
			"--no-deps": deps = false
			"--force": force = true
			"--project", "--require-file", "--manifest":
				if i >= args.size():
					_usage()
					return
				var value = args[i].strip_edges().replace("\\", "/")
				i += 1
				match arg:
					"--project": project = value
					"--require-file": require_file = value
					"--manifest": manifest = value
			_:
				if arg.begins_with("--"):
					_usage()
					return
				specs.append(arg)
	if project == "":
		_usage()
		return

	var report = {"installed": [], "skipped": [], "notes": [], "warnings": [], "errors": []}
	if require_file != "":
		if not FileAccess.file_exists(require_file):
			report.errors.append("no require file at %s" % require_file)
		else:
			specs.append_array(AppInstall.specs_from_text(FileAccess.get_file_as_string(require_file)))
	if manifest != "":
		if not specs.is_empty() or require_file != "":
			printerr("install_cli: --manifest can't be mixed with require specs")
			_usage()
			return
		if not FileAccess.file_exists(manifest):
			report.errors.append("no manifest at %s" % manifest)
		else:
			var mapped = AppInstall.specs_from_manifest(FileAccess.get_file_as_string(manifest))
			report.errors.append_array(mapped.errors)
			specs.assign(mapped.specs)
	# An unmappable manifest entry fails the run, but the rest still install.
	if not specs.is_empty() or report.errors.is_empty():
		var opts = {"deps": deps if deps != null else manifest == "", "force": force}
		var res = AppInstall.install(project, specs, opts)
		for key in report:
			report[key].append_array(res[key])

	var text = AppInstall.format(report)
	if text != "":
		print(text)
	print(OUTPUT_PREFIX + JSON.stringify(report))
	quit(0 if report.errors.is_empty() else 1)


func _usage() -> void:
	printerr(USAGE)
	quit(2)
