extends SceneTree
# Automated 2-instance headless LAN ENet handshake test (from godot-multiplayer Step 8)

func _initialize() -> void:
	set_multiplayer(SceneMultiplayer.new())
	await process_frame
	var args := OS.get_cmdline_user_args()
	var nm := root.get_node_or_null("NetworkManager")
	if nm == null:
		push_error("NetworkManager autoload missing")
		quit(1)
		return
	if "--host" in args:
		var ok: bool = nm.host_lan_game()
		print("HOST_STARTED=", ok)
		if not ok:
			quit(1)
			return
		nm.lobby_updated.connect(func(p_dict: Dictionary, _cfg: Dictionary):
			print("HOST_LOBBY_PLAYERS=", p_dict.size())
			if p_dict.size() >= 2:
				print("LAN_HOST_HANDSHAKE_OK")
				quit(0)
		)
		create_timer(10.0).timeout.connect(func():
			push_error("HOST_TIMEOUT")
			quit(1)
		)
	elif "--join" in args:
		nm.connected_to_lobby.connect(func():
			print("CLIENT_CONNECTED_TO_LOBBY")
		)
		nm.lobby_updated.connect(func(p_dict: Dictionary, _cfg: Dictionary):
			print("CLIENT_LOBBY_PLAYERS=", p_dict.size())
			if p_dict.size() >= 2:
				print("LAN_CLIENT_HANDSHAKE_OK")
				quit(0)
		)
		nm.connection_error.connect(func(reason: String):
			push_error("CLIENT_ERR: " + reason)
			quit(1)
		)
		var ok: bool = nm.join_lan_game("127.0.0.1", 47777)
		print("CLIENT_JOIN_CALLED=", ok)
		create_timer(9.0).timeout.connect(func():
			push_error("CLIENT_TIMEOUT")
			quit(1)
		)
	else:
		quit(0)
