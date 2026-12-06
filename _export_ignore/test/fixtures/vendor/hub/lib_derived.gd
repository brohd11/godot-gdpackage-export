extends "res://addons/_lib/gdpackage/export/_export_ignore/test/fixtures/vendor/hub/lib_base.gd"


static func ping() -> int:
	return KeptHub.ping() + Leaf.VALUE
