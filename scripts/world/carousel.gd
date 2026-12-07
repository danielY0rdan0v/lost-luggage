class_name Carousel
extends StaticBody3D
## Reclaim carousel in the arrivals hall: an oval loop fed from a hole in the
## wall. Bags ride it (animated, not simulated) until their passenger takes
## them. Local +Z points away from the feed wall.

const STRAIGHT := 4.0
const R := 1.0
const SPEED := 0.55
const TOP := 0.44
const FEED_TIME := 2.6
const MAX_BAGS := 14

var destination := 0
## Each entry: {node, size, d (distance on loop), feed (0..1 or -1), owner}
var bags: Array[Dictionary] = []
var running := true

var _feed_from := Vector3.ZERO
var _join_d := 0.0
var _total := 0.0
var _screen: Label3D
var _slats: Array[MeshInstance3D] = []
var _slat_d: Array[float] = []
var _screen_t := 0.0


func setup(dest: int, feed_wall_local_z: float, number: int) -> void:
	destination = dest
	add_to_group("carousels")
	_total = 2 * STRAIGHT + 2 * PI * R
	_join_d = 2 * STRAIGHT + PI * R + PI * R / 2
	var steel := MatKit.pbr(Color(0.75, 0.77, 0.79), 0.28, 1.0, 0.04, 0.4, 3.0)
	var slat := MatKit.pbr(Color(0.08, 0.08, 0.085), 0.6, 0.3, 0.2, 0.6, 8.0)
	var bumper := MatKit.pbr(Color(0.03, 0.03, 0.035), 0.5)
	var accent := MatKit.emissive(Destinations.color(dest), 0.8)
	# Centre island, skirt and bumper rail, built from short segments.
	MeshKit.add(self, MeshKit.rounded_box(Vector3(2 * R - 0.9, 0.55, STRAIGHT + 2 * R - 0.9), 0.25, 4), steel, Vector3(0, 0.3, 0))
	var n := 64
	for i in n:
		var d0 := _total * i / n
		var d1 := _total * (i + 1) / n
		var p := path_point(d0)
		var q := path_point(d1)
		var mid := (p + q) * 0.5
		var tangent := q - p
		var yaw := atan2(tangent.x, tangent.z)
		var outward := outward_at((d0 + d1) / 2)
		var seg := tangent.length() + 0.02
		MeshKit.add(self, MeshKit.box(Vector3(0.06, 0.42, seg)), steel, mid + outward * 0.5 + Vector3(0, 0.21, 0), Vector3(0, rad_to_deg(yaw), 0))
		MeshKit.add(self, MeshKit.box(Vector3(0.1, 0.07, seg)), bumper, mid + outward * 0.53 + Vector3(0, 0.46, 0), Vector3(0, rad_to_deg(yaw), 0))
		MeshKit.add(self, MeshKit.box(Vector3(0.02, 0.03, seg)), accent, mid + outward * 0.535 + Vector3(0, 0.36, 0), Vector3(0, rad_to_deg(yaw), 0))
	# Moving slats.
	var slat_n := int(_total / 0.32)
	for i in slat_n:
		var mi := MeshKit.add(self, MeshKit.box(Vector3(0.95, 0.03, 0.3)), slat, Vector3.ZERO)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slats.append(mi)
		_slat_d.append(_total * i / slat_n)
	_place_slats()
	# Collision so nobody walks through it.
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2 * R + 1.1, 0.5, STRAIGHT + 2 * R + 1.1)
	cs.shape = bs
	cs.position.y = 0.25
	add_child(cs)

	# Feed belt sloping down from the wall hole to the loop.
	_feed_from = Vector3(0, 1.25, feed_wall_local_z + 0.35)
	var join := path_point(_join_d) + Vector3(0, TOP, 0)
	var feed_mid := (_feed_from + join) / 2 + Vector3(0, -0.05, 0)
	var feed_len := _feed_from.distance_to(join)
	var pitch := rad_to_deg(atan2(_feed_from.y - join.y, join.z - _feed_from.z))
	var feed := Node3D.new()
	feed.position = feed_mid
	feed.rotation_degrees.x = pitch
	add_child(feed)
	MeshKit.add(feed, MeshKit.box(Vector3(1.2, 0.14, feed_len)), steel, Vector3(0, -0.07, 0))
	MeshKit.add(feed, MeshKit.box(Vector3(1.0, 0.03, feed_len)), slat, Vector3(0, 0.01, 0))
	for side in [-1.0, 1.0]:
		MeshKit.add(feed, MeshKit.box(Vector3(0.06, 0.18, feed_len)), steel, Vector3(side * 0.6, 0.06, 0))
	var feed_leg_z := (_feed_from.z + join.z) / 2
	for x in [-0.5, 0.5]:
		MeshKit.add(self, MeshKit.cylinder(0.04, feed_mid.y, 10), steel, Vector3(x, feed_mid.y / 2 - 0.1, feed_leg_z))
	var feed_col := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(1.3, 1.2, feed_len)
	feed_col.shape = fb
	feed_col.position = Vector3(0, 0.6, feed_leg_z)
	add_child(feed_col)

	# Overhead screen hanging above the loop.
	var scr := Node3D.new()
	scr.position = Vector3(0, 3.6, -STRAIGHT / 2 - R + 0.3)
	add_child(scr)
	MeshKit.add(scr, MeshKit.rounded_box(Vector3(2.2, 0.85, 0.12), 0.02, 2), MatKit.pbr(Color(0.03, 0.03, 0.03), 0.3), Vector3.ZERO)
	for face in [1.0, -1.0]:
		MeshKit.add(scr, MeshKit.box(Vector3(2.1, 0.75, 0.01)), MatKit.emissive(Color(0.04, 0.1, 0.26), 1.0), Vector3(0, 0, face * 0.065))
		MeshKit.add(scr, MeshKit.box(Vector3(2.1, 0.16, 0.012)), MatKit.emissive(Destinations.color(dest), 1.4), Vector3(0, 0.29, face * 0.066))
	_screen = Label3D.new()
	_screen.font_size = 52
	_screen.pixel_size = 0.0042
	_screen.outline_size = 0
	_screen.position = Vector3(0, -0.05, 0.075)
	scr.add_child(_screen)
	var back := Label3D.new()
	back.font_size = 120
	back.pixel_size = 0.0042
	back.outline_size = 0
	back.text = str(number)
	back.position = Vector3(0, 0, -0.075)
	back.rotation_degrees.y = 180
	scr.add_child(back)
	for x in [-0.8, 0.8]:
		MeshKit.add(self, MeshKit.cylinder(0.015, 7.0 - 4.0, 8), MatKit.pbr(Color(0.6, 0.6, 0.6), 0.3, 1.0), Vector3(x, 5.5, scr.position.z))
	set_meta("number", number)
	_update_screen()


## A bag comes in through the wall.
func receive(visual: Node3D, size: Vector3) -> void:
	add_child(visual)
	visual.position = _feed_from
	visual.rotation = Vector3(0, randf_range(-0.3, 0.3), 0)
	bags.append({"node": visual, "size": size, "d": _join_d, "feed": 0.0, "owner": null, "yaw": randf_range(-0.6, 0.6)})
	if bags.size() > MAX_BAGS:
		# Nobody came: the oldest unowned bag goes to the lost-and-found office.
		for i in bags.size():
			if bags[i]["owner"] == null and bags[i]["feed"] < 0.0:
				(bags[i]["node"] as Node3D).queue_free()
				bags.remove_at(i)
				break
	_update_screen()


func unowned_bag() -> Dictionary:
	for b in bags:
		if b["owner"] == null:
			return b
	return {}


func take(entry: Dictionary) -> Node3D:
	var node: Node3D = entry["node"]
	bags.erase(entry)
	remove_child(node)
	_update_screen()
	return node


## Global spot beside the loop where a passenger stands to grab bag `entry`.
func grab_spot(entry: Dictionary) -> Vector3:
	var d: float = entry["d"]
	return to_global(path_point(d) + outward_at(d) * 1.05)


## A random place to wait beside the loop (never on the feed side).
func wait_spot() -> Vector3:
	var d := randf_range(0.4, 2 * STRAIGHT + PI * R - 0.4)
	return to_global(path_point(d) + outward_at(d) * randf_range(1.1, 1.6))


func path_point(d: float) -> Vector3:
	d = fposmod(d, _total)
	if d < STRAIGHT:
		return Vector3(R, 0, -STRAIGHT / 2 + d)
	elif d < STRAIGHT + PI * R:
		var a := (d - STRAIGHT) / R
		return Vector3(R * cos(a), 0, STRAIGHT / 2 + R * sin(a))
	elif d < 2 * STRAIGHT + PI * R:
		return Vector3(-R, 0, STRAIGHT / 2 - (d - STRAIGHT - PI * R))
	var b := PI + (d - 2 * STRAIGHT - PI * R) / R
	return Vector3(R * cos(b), 0, -STRAIGHT / 2 + R * sin(b))


func outward_at(d: float) -> Vector3:
	var p := path_point(d)
	var c := Vector3(0, 0, clampf(p.z, -STRAIGHT / 2, STRAIGHT / 2))
	var o := p - c
	return o.normalized() if o.length() > 0.001 else Vector3.RIGHT


func _process(delta: float) -> void:
	if not running:
		return
	for b in bags:
		var node: Node3D = b["node"]
		var size: Vector3 = b["size"]
		if b["feed"] >= 0.0:
			b["feed"] = b["feed"] + delta / FEED_TIME
			var join := path_point(_join_d) + Vector3(0, TOP + size.y / 2, 0)
			var from := _feed_from + Vector3(0, size.y / 2, 0)
			node.position = from.lerp(join, minf(b["feed"], 1.0))
			if b["feed"] >= 1.0:
				b["feed"] = -1.0
			continue
		b["d"] = fposmod(b["d"] + SPEED * delta, _total)
		var d: float = b["d"]
		var p := path_point(d)
		var ahead := path_point(d + 0.05)
		node.position = p + Vector3(0, TOP + size.y / 2, 0)
		node.rotation.y = atan2(ahead.x - p.x, ahead.z - p.z) + PI / 2 + float(b["yaw"])
	for i in _slats.size():
		_slat_d[i] = fposmod(_slat_d[i] + SPEED * delta, _total)
	_place_slats()
	_screen_t -= delta
	if _screen_t <= 0.0:
		_screen_t = 1.0
		_update_screen()


func _place_slats() -> void:
	for i in _slats.size():
		var d := _slat_d[i]
		var p := path_point(d)
		var q := path_point(d + 0.05)
		_slats[i].position = p + Vector3(0, TOP - 0.015, 0)
		_slats[i].rotation.y = atan2(q.x - p.x, q.z - p.z)


func _update_screen() -> void:
	if _screen == null:
		return
	var status := "Bags arriving" if bags.size() > 0 else "Waiting for bags"
	_screen.text = "BELT %d  ·  %s %s\n%s\n%s" % [int(get_meta("number", 1)), Destinations.flight(destination), Destinations.code(destination), Destinations.city(destination).to_upper(), status]
