#! namespace GDPackageExport class AppInstall
@tool
extends RefCounted
## Fills an app's dependency folders in place: what CI's gather-deps step runs (ci/install_cli.gd)
## for a project that isn't a package, so has no cfg to build from. Two sources:
## - require specs, each installed with GDPackageInstall.Installer, its declared requires too,
##   resolved as a build resolves them. A dependency is only ever moved up, so with several roots
##   each lands at the highest tag any of them needs;
## - an addon_manifest.yml, each entry at the tag it records. Nothing is resolved: the manifest
##   already lists the dependencies. A clone entry, which records a branch, installs the tag of its
##   recorded version instead, so CI builds from tags only.
## Only install paths are written, and nothing is recorded in the project's manifest.

const Installer = preload("uid://bcpq1kq0r03cn") #! resolve GDPackageInstall.Installer
const Manifest = preload("uid://dqcxfom2ijt25") #! resolve GDPackageSpec.Manifest
const RequireSpec = preload("uid://c8ab6cubarjx8") #! resolve GDPackageSpec.Require

const RELEASE_DOWNLOAD = "/releases/download/"
## Where a source archive url names its tag: github's refs/tags form, then codeberg's plain one.
const ARCHIVE_MARKERS = ["/archive/refs/tags/", "/archive/"]
const ARCHIVE_EXTS = [".zip", ".tar.gz", ".tgz"]


## Specs from require text: one per line, blank lines and # comments skipped.
static func specs_from_text(text:String) -> Array[String]:
	var out:Array[String] = []
	for line in text.split("\n"):
		var spec = line.get_slice("#", 0).strip_edges()
		if spec != "":
			out.append(spec)
	return out


## {specs, errors} from addon_manifest.yml text: an entry that can't be pinned to a tag is an error
## naming it, and the rest still map.
static func specs_from_manifest(text:String) -> Dictionary:
	var specs:Array[String] = []
	var errors:Array[String] = []
	var lines = text.split("\n")
	for entry in Manifest.entries(text):
		var fields = _fields(lines, entry.start, entry.end)
		fields["key"] = entry.key
		var mapped = spec_for_entry(fields)
		if mapped.has("error"):
			errors.append(mapped.error)
		else:
			specs.append(mapped.spec)
	return {"specs": specs, "errors": errors}


## {spec} for one manifest entry ({key, url, kind, tag, version}), or {error}:
## - a release asset url is `repo/release@<tag>:<asset>`;
## - a clone (kind: clone) is `repo@<version>`, its branch dropped;
## - anything else is `repo@<tag>`, the tag read from the url when the entry has none.
static func spec_for_entry(e:Dictionary) -> Dictionary:
	var key = str(e.get("key", ""))
	var url = str(e.get("url", ""))
	var repo_id = RequireSpec.repo_id_from_url(url)
	if repo_id == "":
		return {"error": "%s: url \"%s\" names no repo" % [key, url]}
	if str(e.get("kind", "")) == Manifest.KIND_CLONE:
		var version = str(e.get("version", ""))
		if version == "":
			return {"error": "%s: a clone with no version: to install a tag of; CI installs tags only" % key}
		return {"spec": "%s@%s" % [repo_id, version]}
	var at = url.find(RELEASE_DOWNLOAD)
	if at >= 0:
		var rest = url.substr(at + RELEASE_DOWNLOAD.length()).split("/", false)
		if rest.size() != 2:
			return {"error": "%s: can't read a tag and asset from %s" % [key, url]}
		return {"spec": "%s/release@%s:%s" % [repo_id, rest[0].uri_decode(), rest[1].uri_decode()]}
	var tag = str(e.get("tag", ""))
	if tag == "":
		tag = _archive_tag(url)
	if tag == "":
		return {"error": "%s: no tag: and none in its url %s" % [key, url]}
	return {"spec": "%s@%s" % [repo_id, tag]}


## Installs `specs` into the project at `project` (absolute). opts: deps (install declared requires),
## force (reinstall an installed version). Returns {installed, skipped, notes, warnings, errors},
## merged over every spec; one failing spec doesn't stop the rest. With deps off the installer's
## "it requires ..." notes are dropped: leaving them out was asked for. `fetcher` is for tests.
static func install(project:String, specs:Array, opts:Dictionary = {}, fetcher = null) -> Dictionary:
	var report = {"installed": [], "skipped": [], "notes": [], "warnings": [], "errors": []}
	project = project.replace("\\", "/").rstrip("/")
	if not project.is_absolute_path() or not FileAccess.file_exists(project.path_join("project.godot")):
		report.errors.append("%s is not a Godot project (no project.godot); pass it as an absolute path" % project)
		return report
	if specs.is_empty():
		report.errors.append("nothing to install")
		return report
	var deps = opts.get("deps", true)
	var installer = Installer.new(fetcher, project)
	for spec in specs:
		var res = installer.install(spec, {"require": deps, "manifest": false, "force": opts.get("force", false)})
		for key in report:
			if key != "notes" or deps:
				report[key].append_array(res.get(key, []))
	return report


## The report as lines for a log, errors last.
static func format(report:Dictionary) -> String:
	var lines:Array[String] = []
	for i in report.installed:
		lines.append("installed %s %s -> %s" % [i.repo_id, i.tag, i.path])
	for line in report.skipped + report.notes:
		lines.append(line)
	for w in report.warnings:
		lines.append("warning: " + w)
	for e in report.errors:
		lines.append("error: " + e)
	return "\n".join(lines)


## An entry's `key: value` fields, unquoted, from its indented lines.
static func _fields(lines:PackedStringArray, start:int, end:int) -> Dictionary:
	var out = {}
	for i in range(start + 1, end):
		var line = lines[i].strip_edges()
		var colon = line.find(":")
		if line == "" or line.begins_with("#") or colon <= 0:
			continue
		var value = line.substr(colon + 1).strip_edges()
		if value.length() >= 2 and value[0] in ["\"", "'"] and value[value.length() - 1] == value[0]:
			value = value.substr(1, value.length() - 2)
		out[line.substr(0, colon).strip_edges()] = value
	return out


## The tag a source archive url names, or "".
static func _archive_tag(url:String) -> String:
	for marker in ARCHIVE_MARKERS:
		var at = url.find(marker)
		if at < 0:
			continue
		var name = url.substr(at + marker.length())
		for ext in ARCHIVE_EXTS:
			if name.ends_with(ext):
				name = name.trim_suffix(ext)
				return name.uri_decode() if name != "" and not "/" in name else ""
	return ""
