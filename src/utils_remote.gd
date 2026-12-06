## The export lib's preload hub for other libraries: only what the exporter and toolchain use, so a
## build of this lib bundles no GUI code. gdpackage keeps its own, wider hub for the editor UI.
const UFile = preload("uid://bqfy5cvhth0m1") #! resolve UtilR.Files.UFile
const GetFiles = preload("uid://2kt1rv8kqr3u") #! resolve UtilR.Files.GetFiles
const UString = preload("uid://dce8d0wuh35gs") #! resolve UtilR.Strings.UString
const URegex = preload("uid://d0rbf4as6kpns") #! resolve UtilR.Strings.URegex
const UClassDetail = preload("uid://0a4i0eyxcij7") #! resolve UtilR.Objects.UClassDetail
const ErrorCapture = preload("uid://bvohu6hrwgoai") #! resolve UtilR.Objects.ErrorCapture

const UEditor = preload("uid://csg0d63aj8d0h") #! resolve UtilE.UEditor

const DepScanner = preload("uid://dbn0kmkxa7caq") #! resolve DepMap.Scanner
const GDScriptOptimizer = preload("res://addons/_lib/gdscript_optimizer/src/optimizer.gd")
