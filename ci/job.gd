#! namespace GDPackageExport class Job
@tool
extends RefCounted
## The toolchain's job entry: what a release or test workspace's autorun (ReleaseRunner) loads.
## Its path under the toolchain's install path is the one contract between the two, so the rest of
## the lib can move freely between releases.

const PluginExporterStatic = preload("res://addons/_lib/gdpackage/export/src/export/plugin_exporter_static.gd")
const ExportFileUtils = preload("res://addons/_lib/gdpackage/export/src/export/plugin_exporter_file_utils.gd")
const TestJob = preload("res://addons/_lib/gdpackage/export/src/release/test_job.gd")


## Exports `config` (res://): {ok, full_export_path, exports: [{dir, install_path, verify_boot?}]}.
static func run_export(config:String) -> Dictionary:
	var ok = FileAccess.file_exists(config) and PluginExporterStatic.export_plugin(config) == true
	var data = ExportFileUtils.get_export_data(config)
	var full = ""
	var exports = []
	if data:
		full = ExportFileUtils.get_full_export_path(data.export_root, data.plugin_folder, config)
		for e in data.exports:
			var folder = ExportFileUtils.get_export_folder(e, config)
			var package = full.path_join(ExportFileUtils.get_export_name(e, data.plugin_folder, config))
			var row = {"dir": package.path_join(folder), "install_path": "res://" + folder.trim_suffix("/")}
			# Per-export override of options.verify_boot, e.g. a command-only build with a cfg but no plugin script.
			if e is Dictionary and e.has("verify_boot"):
				row["verify_boot"] = e.verify_boot
			exports.append(row)
	return {"ok": ok, "full_export_path": full, "exports": exports}


## Runs every suite under `dir` (res://): TestRunner's report, {suites, failed, invalid}.
static func run_tests(dir:String) -> Dictionary:
	return await TestJob.run(dir)
