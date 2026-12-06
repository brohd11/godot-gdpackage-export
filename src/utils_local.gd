#! namespace GDPackageExport class Utils
extends RefCounted

const PluginExporterStatic = preload("res://addons/_lib/gdpackage/export/src/export/plugin_exporter_static.gd")
const PluginInit = preload("res://addons/_lib/gdpackage/export/src/export/plugin_init.gd")
const ExportData = preload("res://addons/_lib/gdpackage/export/src/export/export_data.gd")
const ExportObj = preload("res://addons/_lib/gdpackage/export/src/export/export_obj.gd")
const FileParser = preload("res://addons/_lib/gdpackage/export/src/export/file_parser.gd")
const ExportFileUtils = preload("res://addons/_lib/gdpackage/export/src/export/plugin_exporter_file_utils.gd")
const DependencyTags = preload("res://addons/_lib/gdpackage/export/src/export/dependency_tags.gd")
const TagRegistry = preload("res://addons/_lib/gdpackage/export/src/export/tag_registry.gd")
const Reporter = preload("res://addons/_lib/gdpackage/export/src/export/reporter.gd")
const ExternalDeps = preload("res://addons/_lib/gdpackage/export/src/export/external_deps.gd")

const ParseBase = preload("res://addons/_lib/gdpackage/export/src/export/parse/parse_base.gd")
const ParseGD = preload("res://addons/_lib/gdpackage/export/src/export/parse/parse_gd.gd")
const ParseTSCN = preload("res://addons/_lib/gdpackage/export/src/export/parse/parse_tscn.gd")
const ParseCS = preload("res://addons/_lib/gdpackage/export/src/export/parse/parse_cs.gd")
const ParseTres = preload("res://addons/_lib/gdpackage/export/src/export/parse/parse_tres.gd")

const ExportIgnore = preload("uid://c4pt5djyuf8c") #! resolve GDPackageSpec.ExportIgnore

