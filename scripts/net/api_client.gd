extends Node
## Decoupled HTTP REST client for LUZOR Platform API.
## Emits clean callbacks without coupling to gameplay or UI scenes.

const DEFAULT_API_BASE := "https://luzor.izyboost.site/api"

var api_base: String = DEFAULT_API_BASE
var auth_token: String = ""


func request_json(method: int, path: String, payload: Dictionary, callback: Callable) -> void:
	var req := HTTPRequest.new()
	req.timeout = 10.0
	add_child(req)
	var url := api_base + path
	var headers := PackedStringArray(["Content-Type: application/json"])
	if auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	var body := "" if payload.is_empty() else JSON.stringify(payload)
	req.request_completed.connect(func(result: int, code: int, _resp_headers: PackedStringArray, resp_body: PackedByteArray):
		req.queue_free()
		var parsed = {}
		if resp_body.size() > 0:
			var raw := resp_body.get_string_from_utf8()
			var j = JSON.parse_string(raw)
			if j is Dictionary or j is Array:
				parsed = j
		var ok := (result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300)
		if callback.is_valid():
			callback.call(ok, code, parsed)
	)
	var err := req.request(url, headers, method, body)
	if err != OK:
		req.queue_free()
		if callback.is_valid():
			callback.call(false, 0, {"detail": "Erreur réseau locale (%d)" % err})
