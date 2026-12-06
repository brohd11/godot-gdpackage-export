@tool
class_name GDPackageExportScript
extends Node
## Base for a config's pre_script / post_script: `extends GDPackageExportScript`. A global so a
## workspace's toolchain (this lib alone) resolves it; exports keep the name via class_rename_ignore.
## _configure runs before pre_export / post_export; override it to pull more from ExportData.

const ExportData = preload("res://addons/_lib/gdpackage/export/src/export/export_data.gd")

var export_path:String

func _configure(export_data:ExportData) -> void:
	export_path = export_data.full_export_path

func pre_export() -> void:
	pass

func post_export() -> void:
	pass
