extends Node
## Unified Pilot Account Manager (Web + PC + Android) with offline fallback.

signal auth_state_changed(is_logged_in: bool, user: Dictionary)
signal auth_error(message: String)
signal remote_config_loaded(config: Dictionary)

const SESSION_PATH := "user://luzor_session.cfg"

var is_logged_in: bool = false
var current_user: Dictionary = {}
var public_config: Dictionary = {}


func _ready() -> void:
	_load_saved_session()
	fetch_public_config()


func login(email: String, password: String) -> void:
	ApiClient.request_json(HTTPClient.METHOD_POST, "/auth/login", {"email": email.strip_edges(), "password": password}, func(ok: bool, _code: int, data):
		if ok and data is Dictionary and data.has("access_token"):
			ApiClient.auth_token = str(data["access_token"])
			current_user = data.get("user", {})
			is_logged_in = true
			_apply_user_to_gamestate()
			_save_session()
			emit_signal("auth_state_changed", true, current_user)
		else:
			var msg := str(data.get("detail", "Connexion impossible")) if data is Dictionary else "Connexion impossible"
			emit_signal("auth_error", msg)
	)


func sync_profile() -> void:
	if not is_logged_in or ApiClient.auth_token == "":
		return
	var payload := {
		"equipped_car_id": GameState.equipped_car_id,
		"best_times": GameState.best_times,
	}
	ApiClient.request_json(HTTPClient.METHOD_POST, "/profile/sync", payload, func(ok: bool, _code: int, data):
		if ok and data is Dictionary and data.has("user"):
			current_user = data["user"]
			_apply_user_to_gamestate()
			emit_signal("auth_state_changed", true, current_user)
	)


func fetch_public_config() -> void:
	ApiClient.request_json(HTTPClient.METHOD_GET, "/config/public", {}, func(ok: bool, _code: int, data):
		if ok and data is Dictionary:
			public_config = data
			emit_signal("remote_config_loaded", public_config)
	)


func logout() -> void:
	ApiClient.auth_token = ""
	is_logged_in = false
	current_user = {}
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(SESSION_PATH)
	emit_signal("auth_state_changed", false, {})


func _apply_user_to_gamestate() -> void:
	if current_user.has("username") and str(current_user["username"]) != "":
		GameState.player_name = str(current_user["username"])
	if current_user.has("best_times") and current_user["best_times"] is Dictionary:
		for tid in current_user["best_times"].keys():
			var srv_t := float(current_user["best_times"][tid])
			if not GameState.best_times.has(tid) or srv_t < float(GameState.best_times[tid]):
				GameState.best_times[tid] = srv_t
	GameState.save_profile()


func _save_session() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("auth", "token", ApiClient.auth_token)
	cfg.set_value("auth", "user", current_user)
	cfg.save(SESSION_PATH)


func _load_saved_session() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) != OK:
		return
	var tok := str(cfg.get_value("auth", "token", ""))
	var usr = cfg.get_value("auth", "user", {})
	if tok != "" and usr is Dictionary:
		ApiClient.auth_token = tok
		current_user = usr
		is_logged_in = true
		emit_signal("auth_state_changed", true, current_user)
