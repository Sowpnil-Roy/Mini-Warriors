extends Node
## LAN room discovery over UDP.
## Host: announces its room by broadcast every second and answers "who is there?" queries.
## Client: listens for announcements, and also sends queries (broadcast + likely hotspot
## gateway addresses), so it works even on phones that filter broadcast packets.

signal rooms_updated

const HOST_PORT := 7778    # host listens here for queries
const CLIENT_PORT := 7779  # clients listen here for announcements/replies
const MAGIC := "MINIWARRIORS1"

var _host_udp: PacketPeerUDP = null
var _client_udp: PacketPeerUDP = null
var _timer := 0.0
var rooms := {}  # ip -> {name, players, max, in_game, seen}
var room_info_cb: Callable  # returns Dictionary for host announcements

func start_advertising(info_cb: Callable) -> void:
	stop_advertising()
	room_info_cb = info_cb
	_host_udp = PacketPeerUDP.new()
	_host_udp.set_broadcast_enabled(true)
	var err := _host_udp.bind(HOST_PORT)
	if err != OK:
		push_warning("Lobby: cannot bind host discovery port (%d)" % err)
	_timer = 0.0

func stop_advertising() -> void:
	if _host_udp:
		_host_udp.close()
	_host_udp = null

func start_listening() -> void:
	stop_listening()
	rooms.clear()
	_client_udp = PacketPeerUDP.new()
	_client_udp.set_broadcast_enabled(true)
	var err := _client_udp.bind(CLIENT_PORT)
	if err != OK:
		push_warning("Lobby: cannot bind client discovery port (%d)" % err)
	_timer = 0.0

func stop_listening() -> void:
	if _client_udp:
		_client_udp.close()
	_client_udp = null

## All IPv4 LAN addresses of this device (what other players can type to join).
static func local_ipv4() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.count(".") == 3 and not s.begins_with("127.") and not s.begins_with("169.254."):
			out.append(s)
	# Put the most "hotspot-like" addresses first.
	out.sort_custom(func(x, y): return _ip_rank(x) < _ip_rank(y))
	return out

static func _ip_rank(ip: String) -> int:
	if ip.begins_with("192.168."):
		return 0
	if ip.begins_with("10."):
		return 1
	if ip.begins_with("172."):
		return 2
	return 3

func _targets(include_gateways: bool) -> Array:
	var t := ["255.255.255.255"]
	for ip in local_ipv4():
		var parts: PackedStringArray = ip.split(".")
		var b := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
		if not t.has(b):
			t.append(b)
		if include_gateways:
			var g := "%s.%s.%s.1" % [parts[0], parts[1], parts[2]]
			if g != ip and not t.has(g):
				t.append(g)
	# Typical Android hotspot host addresses.
	if include_gateways:
		for g in ["192.168.43.1", "192.168.49.1", "172.20.10.1"]:
			if not t.has(g):
				t.append(g)
	return t

func _announce_packet() -> PackedByteArray:
	var info: Dictionary = room_info_cb.call() if room_info_cb.is_valid() else {}
	info["m"] = MAGIC
	return JSON.stringify(info).to_utf8_buffer()

func _process(delta: float) -> void:
	_timer -= delta
	var tick := _timer <= 0.0
	if tick:
		_timer = 1.0

	if _host_udp:
		# Answer queries.
		while _host_udp.get_available_packet_count() > 0:
			var pkt := _host_udp.get_packet()
			var ip := _host_udp.get_packet_ip()
			var port := _host_udp.get_packet_port()
			if pkt.get_string_from_utf8() == MAGIC + "?" and ip != "":
				_host_udp.set_dest_address(ip, port)
				_host_udp.put_packet(_announce_packet())
		if tick:
			var data := _announce_packet()
			for target in _targets(false):
				_host_udp.set_dest_address(target, CLIENT_PORT)
				_host_udp.put_packet(data)

	if _client_udp:
		while _client_udp.get_available_packet_count() > 0:
			var pkt := _client_udp.get_packet()
			var ip := _client_udp.get_packet_ip()
			var parsed = JSON.parse_string(pkt.get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY and parsed.get("m", "") == MAGIC and ip != "":
				parsed["seen"] = Time.get_ticks_msec()
				rooms[ip] = parsed
				rooms_updated.emit()
		if tick:
			var q := (MAGIC + "?").to_utf8_buffer()
			for target in _targets(true):
				_client_udp.set_dest_address(target, HOST_PORT)
				_client_udp.put_packet(q)
			# Drop rooms not seen recently.
			var now := Time.get_ticks_msec()
			var changed := false
			for ip in rooms.keys():
				if now - int(rooms[ip]["seen"]) > 4000:
					rooms.erase(ip)
					changed = true
			if changed:
				rooms_updated.emit()
