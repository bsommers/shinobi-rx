extends RefCounted
class_name AssetGate
## TC-06: refuse start when installed library assets are missing or unlockable.
## Lock + installed files live at the repo root (sibling of game/), not under res://.

static func project_root() -> String:
	return root_for(OS.has_feature("template"), ProjectSettings.globalize_path("res://"), OS.get_executable_path())


## Editor/headless: res:// is .../shinobi-rx/game/, repo root one level up.
## Exported build: the lock and library ship next to the executable (tools/package_linux.sh).
static func root_for(is_export: bool, res_global: String, exe_path: String) -> String:
	if is_export:
		return exe_path.get_base_dir()
	return res_global.get_base_dir().get_base_dir()


static func check(required_asset_id: String = "shinobi.neo.reference") -> Dictionary:
	var root := project_root()
	var lock_path := root.path_join("assets.lock.json")
	if not FileAccess.file_exists(lock_path):
		return {"ok": false, "reason": "assets.lock.json missing — run factory library.install"}
	# bible.json is a locked file for character assets (see assets.lock.json).
	var bible := root.path_join("assets/library").path_join(required_asset_id).path_join("bible.json")
	if not FileAccess.file_exists(bible):
		return {
			"ok": false,
			"reason": "%s missing under assets/library — library.verify would fail" % required_asset_id
		}
	return {"ok": true, "reason": ""}


static func assert_or_quit(tree: SceneTree) -> bool:
	var r := check()
	if r.ok:
		return true
	push_error("AssetGate: " + str(r.reason))
	tree.quit(2)
	return false
