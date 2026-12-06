extends Node
## Modular Content & Pack Manager (manifest-based, integrity-verified, platform-aware).
## Keeps initial Web/Mobile/PC boot fast and enables on-demand HD textures, cars & tracks.

signal manifest_loaded(packs: Array)
signal pack_download_progress(pack_id: String, received_bytes: int, total_bytes: int)
signal pack_installed(pack_id: String, ok: bool, message: String)
signal network_tier_changed(tier: String, kbps: float)

const PACKS_DIR := "user://packs/"
const MANIFEST_CACHE := "user://packs/manifest_cache.json"
const DEFAULT_MANIFEST_URL := "https://luzor.izyboost.site/api/content/manifest.json"
const PING_URL := "https://luzor.izyboost.site/health"

var manifest_url: String = DEFAULT_MANIFEST_URL
var packs: Array = []
var installed_packs: Dictionary = {} # pack_id -> {"version": String, "sha256": String, "path": String}
var network_tier: String = "MEDIUM" # "SLOW", "MEDIUM", "FAST"
var measured_kbps: float = 0.0
var is_downloading: bool = false
var active_pack_id: String = ""

var _http_manifest: HTTPRequest
var _http_ping: HTTPRequest
var _http_pack: HTTPRequest
var _ping_started_ms: int = 0
var _last_tier_change_ms: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PACKS_DIR)
	_load_installed_index()

	_http_manifest = HTTPRequest.new()
	_http_manifest.timeout = 10.0
	add_child(_http_manifest)
	_http_manifest.request_completed.connect(_on_manifest_completed)

	_http_ping = HTTPRequest.new()
	_http_ping.timeout = 6.0
	add_child(_http_ping)
	_http_ping.request_completed.connect(_on_ping_completed)

	_http_pack = HTTPRequest.new()
	_http_pack.timeout = 120.0
	add_child(_http_pack)
	_http_pack.request_completed.connect(_on_pack_completed)


func get_platform_tag() -> String:
	if OS.has_feature("web"):
		return "web"
	if OS.has_feature("android"):
		return "android"
	return "pc"


func measure_network_speed() -> void:
	if _http_ping == null or _http_ping.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_ping_started_ms = Time.get_ticks_msec()
	_http_ping.request(PING_URL)


func fetch_manifest(url: String = "") -> void:
	if url != "":
		manifest_url = url
	if _http_manifest.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var err := _http_manifest.request(manifest_url)
	if err != OK:
		_load_cached_manifest()


func get_pack_info(pack_id: String) -> Dictionary:
	for p in packs:
		if str(p.get("id", "")) == pack_id:
			return p
	return {}


func is_pack_installed(pack_id: String, min_version: String = "") -> bool:
	if not installed_packs.has(pack_id):
		return false
	var rec: Dictionary = installed_packs[pack_id]
	var local_path: String = str(rec.get("path", ""))
	if local_path == "" or not FileAccess.file_exists(local_path):
		return false
	if min_version != "" and str(rec.get("version", "")) != min_version:
		return false
	return true


func download_and_mount_pack(pack_id: String) -> bool:
	if is_downloading:
		return false
	var info := get_pack_info(pack_id)
	if info.is_empty():
		emit_signal("pack_installed", pack_id, false, "Pack introuvable dans le manifeste")
		return false
	var platforms: Array = info.get("platforms", ["pc", "web", "android"])
	if not platforms.has(get_platform_tag()):
		emit_signal("pack_installed", pack_id, false, "Pack non compatible avec cette plateforme")
		return false

	var ver := str(info.get("version", "1.0.0"))
	var target_path := PACKS_DIR + "%s_%s.pck" % [pack_id, ver]
	if is_pack_installed(pack_id, ver):
		var mounted := ProjectSettings.load_resource_pack(target_path, true)
		emit_signal("pack_installed", pack_id, mounted, "Pack déjà en cache")
		return mounted

	var url := str(info.get("url", ""))
	if url == "":
		emit_signal("pack_installed", pack_id, false, "URL du pack manquante")
		return false

	is_downloading = true
	active_pack_id = pack_id
	_http_pack.download_file = target_path
	var err := _http_pack.request(url)
	if err != OK:
		is_downloading = false
		active_pack_id = ""
		emit_signal("pack_installed", pack_id, false, "Erreur requête HTTP (%d)" % err)
		return false
	return true


func _process(_delta: float) -> void:
	if is_downloading and active_pack_id != "":
		var body_size := _http_pack.get_body_size()
		var downloaded := _http_pack.get_downloaded_bytes()
		if body_size > 0:
			emit_signal("pack_download_progress", active_pack_id, downloaded, body_size)


func _on_ping_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var elapsed_ms := maxi(1, Time.get_ticks_msec() - _ping_started_ms)
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 400:
		_apply_network_tier("SLOW", 0.0)
		return
	var bytes := maxi(64, body.size())
	var kbps := (float(bytes) * 8.0) / float(elapsed_ms) # bytes/ms * 8 = kbps
	# Factor latency penalty into effective tier
	var new_tier := "MEDIUM"
	if elapsed_ms <= 160 and kbps >= 400.0:
		new_tier = "FAST"
	elif elapsed_ms >= 650 or kbps < 80.0:
		new_tier = "SLOW"
	_apply_network_tier(new_tier, kbps)


func _apply_network_tier(new_tier: String, kbps: float) -> void:
	measured_kbps = kbps
	var now := Time.get_ticks_msec()
	if new_tier != network_tier and (now - _last_tier_change_ms >= 4000 or _last_tier_change_ms == 0):
		network_tier = new_tier
		_last_tier_change_ms = now
		emit_signal("network_tier_changed", network_tier, measured_kbps)


func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_load_cached_manifest()
		return
	var text := body.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary and parsed.has("packs") and parsed["packs"] is Array:
		packs = parsed["packs"]
		var f := FileAccess.open(MANIFEST_CACHE, FileAccess.WRITE)
		if f:
			f.store_string(text)
		emit_signal("manifest_loaded", packs)
	else:
		_load_cached_manifest()


func _load_cached_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_CACHE):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_CACHE))
	if parsed is Dictionary and parsed.has("packs") and parsed["packs"] is Array:
		packs = parsed["packs"]
		emit_signal("manifest_loaded", packs)


func _on_pack_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var pid := active_pack_id
	is_downloading = false
	active_pack_id = ""
	var info := get_pack_info(pid)
	var ver := str(info.get("version", "1.0.0"))
	var target_path := PACKS_DIR + "%s_%s.pck" % [pid, ver]

	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not FileAccess.file_exists(target_path):
		emit_signal("pack_installed", pid, false, "Téléchargement échoué (code %d)" % response_code)
		return

	var expected_sha := str(info.get("sha256", "")).to_lower().strip_edges()
	if expected_sha != "":
		var actual_sha := FileAccess.get_sha256(target_path).to_lower()
		if actual_sha != expected_sha:
			DirAccess.remove_absolute(target_path)
			emit_signal("pack_installed", pid, false, "Échec vérification d'intégrité SHA-256")
			return

	var mounted := ProjectSettings.load_resource_pack(target_path, true)
	if mounted:
		installed_packs[pid] = {
			"version": ver,
			"sha256": expected_sha,
			"path": target_path,
		}
		_save_installed_index()
		emit_signal("pack_installed", pid, true, "Pack %s v%s monté" % [pid, ver])
	else:
		emit_signal("pack_installed", pid, false, "Impossible de monter le pack PCK")


func _load_installed_index() -> void:
	var idx_path := PACKS_DIR + "installed.json"
	if not FileAccess.file_exists(idx_path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(idx_path))
	if parsed is Dictionary:
		installed_packs = parsed


func _save_installed_index() -> void:
	var idx_path := PACKS_DIR + "installed.json"
	var f := FileAccess.open(idx_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(installed_packs, "\t"))
