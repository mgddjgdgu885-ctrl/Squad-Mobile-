extends Node3D
class_name World

# Procedural military city with day/night, shadows, fog, wind-swayed grass and trees.
const P := 60.0
const B := 46.0
const R := 14.0
const N := 8
const OUT := 2
const RIVER := 3
const OFF := Vector3(-240.0, 0.0, -240.0)
const ROAD_TOP := 0.1
const SIDE_TOP := 0.16

var prof: Dictionary = {}
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var hour := 14.0
var hours_per_sec := 0.02
var m := {}
var facades: Array = []
var leaf_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var grass_mesh: ArrayMesh
var water_mi: MeshInstance3D
var terrain_noise: FastNoiseLite
var grass_noise: FastNoiseLite
var terrain_mat: StandardMaterial3D
var leaf_mats: Array = []
var cloud_mi: MeshInstance3D
var cloud_mat: StandardMaterial3D

static func cell_c(ix: int, iy: int) -> Vector3:
	return Vector3((ix + 0.5) * P, 0.0, (iy + 0.5) * P) + OFF

static func inter(kx: int, ky: int) -> Vector3:
	return Vector3(kx * P, ROAD_TOP, ky * P) + OFF

func player_spawn() -> Vector3:
	return inter(4, 5) + Vector3(0, 0.4, 0)

func next_waypoint(from: Vector3) -> Vector3:
	var kx: int = clampi(roundi((from.x - OFF.x) / P), 0, N)
	var ky: int = clampi(roundi((from.z - OFF.z) / P), 0, N)
	var opts: Array = []
	if kx > 0: opts.append(Vector2i(kx - 1, ky))
	if kx < N: opts.append(Vector2i(kx + 1, ky))
	if ky > 0: opts.append(Vector2i(kx, ky - 1))
	if ky < N: opts.append(Vector2i(kx, ky + 1))
	var o: Vector2i = opts[randi() % opts.size()]
	return inter(o.x, o.y) + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))

func random_spawn(away: Vector3, min_dist: float) -> Vector3:
	var best: Vector3 = inter(randi() % (N + 1), randi() % (N + 1))
	for i in 14:
		var p: Vector3 = inter(randi() % (N + 1), randi() % (N + 1))
		best = p
		if Vector2(p.x - away.x, p.z - away.z).length() > min_dist:
			break
	return best + Vector3(randf_range(-3, 3), 0.4, randf_range(-3, 3))

# ------------------------------------------------------------------ batching
class Batch:
	var tools := {}
	var cols: Array = []
	const ICO_V := [Vector3(-1, 1.618, 0), Vector3(1, 1.618, 0), Vector3(-1, -1.618, 0), Vector3(1, -1.618, 0),
		Vector3(0, -1, 1.618), Vector3(0, 1, 1.618), Vector3(0, -1, -1.618), Vector3(0, 1, -1.618),
		Vector3(1.618, 0, -1), Vector3(1.618, 0, 1), Vector3(-1.618, 0, -1), Vector3(-1.618, 0, 1)]
	const ICO_F := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]

	func _st(mat: Material) -> SurfaceTool:
		if not tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(mat)
			tools[mat] = st
		var r: SurfaceTool = tools[mat]
		return r

	func _quad(st: SurfaceTool, bl: Vector3, br: Vector3, upv: Vector3, n: Vector3, uw: float, uh: float) -> void:
		var tl: Vector3 = bl + upv
		var tr: Vector3 = br + upv
		var vs: Array = [bl, tl, tr, bl, tr, br]
		var us: Array = [Vector2(0, uh), Vector2(0, 0), Vector2(uw, 0), Vector2(0, uh), Vector2(uw, 0), Vector2(uw, uh)]
		for i in 6:
			st.set_normal(n)
			st.set_uv(us[i])
			st.add_vertex(vs[i])

	func box(c: Vector3, s: Vector3, mat: Material, b: Basis = Basis.IDENTITY, collide: bool = true, sides_only: bool = false, bottom: bool = false) -> void:
		var st: SurfaceTool = _st(mat)
		var hx: float = s.x * 0.5
		var hy: float = s.y * 0.5
		var hz: float = s.z * 0.5
		var up := Vector3(0, s.y, 0)
		_quad(st, c + b * Vector3(-hx, -hy, hz), c + b * Vector3(hx, -hy, hz), b * up, b * Vector3(0, 0, 1), s.x / 3.0, s.y / 3.2)
		_quad(st, c + b * Vector3(hx, -hy, -hz), c + b * Vector3(-hx, -hy, -hz), b * up, b * Vector3(0, 0, -1), s.x / 3.0, s.y / 3.2)
		_quad(st, c + b * Vector3(hx, -hy, hz), c + b * Vector3(hx, -hy, -hz), b * up, b * Vector3(1, 0, 0), s.z / 3.0, s.y / 3.2)
		_quad(st, c + b * Vector3(-hx, -hy, -hz), c + b * Vector3(-hx, -hy, hz), b * up, b * Vector3(-1, 0, 0), s.z / 3.0, s.y / 3.2)
		if not sides_only:
			_quad(st, c + b * Vector3(-hx, hy, hz), c + b * Vector3(hx, hy, hz), b * Vector3(0, 0, -s.z), b * Vector3(0, 1, 0), s.x / 3.0, s.z / 3.0)
		if bottom:
			_quad(st, c + b * Vector3(-hx, -hy, -hz), c + b * Vector3(hx, -hy, -hz), b * Vector3(0, 0, s.z), b * Vector3(0, -1, 0), s.x / 3.0, s.z / 3.0)
		if collide:
			cols.append([c, s, b])

	func col(c: Vector3, s: Vector3, b: Basis = Basis.IDENTITY) -> void:
		cols.append([c, s, b])

	func _h3(p: Vector3, sd: int) -> float:
		var n: int = (int(p.x * 1000.0) * 73856093) ^ (int(p.y * 1000.0) * 19349663) ^ (int(p.z * 1000.0) * 83492791) ^ (sd * 374761393)
		return float(n & 0xffff) / 65535.0

	func ico(c: Vector3, sc: Vector3, mat: Material, sd: int, jitter: float = 0.35) -> void:
		var st: SurfaceTool = _st(mat)
		var vs: Array = []
		for v in ICO_V:
			var base: Vector3 = v
			var p: Vector3 = base.normalized() * 0.5
			p *= 1.0 + jitter * (_h3(p, sd) - 0.5)
			vs.append(p)
		for i in range(0, ICO_F.size(), 3):
			var a: Vector3 = vs[ICO_F[i]]
			var b2: Vector3 = vs[ICO_F[i + 1]]
			var c2: Vector3 = vs[ICO_F[i + 2]]
			var n: Vector3 = (c2 - a).cross(b2 - a)
			if n.dot(a + b2 + c2) < 0.0:
				var t: Vector3 = b2
				b2 = c2
				c2 = t
				n = -n
			n = Vector3(n.x / sc.x, n.y / sc.y, n.z / sc.z).normalized()
			for q in [a, b2, c2]:
				var pv: Vector3 = q
				st.set_normal(n)
				st.set_uv(Vector2(0.5, clampf(pv.y + 0.5, 0.0, 1.0)))
				st.add_vertex(c + pv * sc)

	func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, uvs: Array = [], ns: Array = []) -> void:
		var v: Array = [a, b, c]
		var u: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		if uvs.size() == 3:
			u = uvs
		var nn: Array = ns
		var n: Vector3 = (c - a).cross(b - a)
		if n.dot(hint) < 0.0:
			v = [a, c, b]
			u = [u[0], u[2], u[1]]
			if nn.size() == 3:
				nn = [nn[0], nn[2], nn[1]]
			n = -n
		n = n.normalized()
		for i in 3:
			if nn.size() == 3:
				var nv: Vector3 = nn[i]
				st.set_normal(nv)
			else:
				st.set_normal(n)
			st.set_uv(u[i])
			st.add_vertex(v[i])

	# pitched (gabled) roof, ridge along Z; c = centre of the base
	func gable(c: Vector3, w: float, d: float, rh: float, mat: Material, over: float = 0.35) -> void:
		var st: SurfaceTool = _st(mat)
		var hw: float = w * 0.5 + over
		var hd: float = d * 0.5 + over
		var pa: Vector3 = c + Vector3(hw, 0, hd)
		var pb: Vector3 = c + Vector3(hw, 0, -hd)
		var pc: Vector3 = c + Vector3(0, rh, -hd)
		var pd: Vector3 = c + Vector3(0, rh, hd)
		var qa: Vector3 = c + Vector3(-hw, 0, hd)
		var qb: Vector3 = c + Vector3(-hw, 0, -hd)
		var sl: float = sqrt(hw * hw + rh * rh) / 3.0
		var ln: float = 2.0 * hd / 3.0
		var ua := Vector2(0, 0)
		var ub := Vector2(ln, 0)
		var uc := Vector2(ln, sl)
		var ud := Vector2(0, sl)
		_tri(st, pa, pb, pc, Vector3(rh, hw, 0), [ua, ub, uc])
		_tri(st, pa, pc, pd, Vector3(rh, hw, 0), [ua, uc, ud])
		_tri(st, qa, qb, pc, Vector3(-rh, hw, 0), [ua, ub, uc])
		_tri(st, qa, pc, pd, Vector3(-rh, hw, 0), [ua, uc, ud])
		var gw: float = 2.0 * hw / 3.0
		_tri(st, qa, pa, pd, Vector3(0, 0, 1), [Vector2(0, 0), Vector2(gw, 0), Vector2(gw * 0.5, rh / 3.0)])
		_tri(st, qb, pb, pc, Vector3(0, 0, -1), [Vector2(0, 0), Vector2(gw, 0), Vector2(gw * 0.5, rh / 3.0)])

	# tapered tube (tree trunks / branches)
	func tube(p0: Vector3, p1: Vector3, r0: float, r1: float, mat: Material, sides: int = 6) -> void:
		var st: SurfaceTool = _st(mat)
		var axis: Vector3 = p1 - p0
		var ln: float = axis.length()
		if ln < 0.01:
			return
		var up: Vector3 = axis / ln
		var side: Vector3 = up.cross(Vector3.RIGHT)
		if side.length() < 0.2:
			side = up.cross(Vector3.FORWARD)
		side = side.normalized()
		var fwd: Vector3 = up.cross(side).normalized()
		for i in sides:
			var a0: float = TAU * i / sides
			var a1: float = TAU * (i + 1) / sides
			var d0: Vector3 = side * cos(a0) + fwd * sin(a0)
			var d1: Vector3 = side * cos(a1) + fwd * sin(a1)
			var b0: Vector3 = p0 + d0 * r0
			var b1: Vector3 = p0 + d1 * r0
			var t0: Vector3 = p1 + d0 * r1
			var t1: Vector3 = p1 + d1 * r1
			var u0: float = float(i) / sides * 2.0
			var u1: float = float(i + 1) / sides * 2.0
			var vv: float = ln / 3.0
			var hint: Vector3 = d0 + d1
			_tri(st, b0, t0, t1, hint, [Vector2(u0, 0), Vector2(u0, vv), Vector2(u1, vv)], [d0, d0, d1])
			_tri(st, b0, t1, b1, hint, [Vector2(u0, 0), Vector2(u1, vv), Vector2(u1, 0)], [d0, d1, d1])

	func commit(parent: Node3D) -> void:
		if tools.is_empty():
			return
		var mesh := ArrayMesh.new()
		for k in tools:
			var st: SurfaceTool = tools[k]
			st.commit(mesh)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		parent.add_child(mi)
		if cols.size() > 0:
			var sb := StaticBody3D.new()
			parent.add_child(sb)
			for cc in cols:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				var sz: Vector3 = cc[1]
				bs.size = sz
				cs.shape = bs
				cs.transform = Transform3D(cc[2], cc[0])
				sb.add_child(cs)

# ------------------------------------------------------------------ materials
func _h(x: int, y: int) -> float:
	var n: int = x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _facade(wall: Color, glass: Color, style: int) -> StandardMaterial3D:
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	var em := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var n: float = 0.9 + 0.1 * _h(x >> 1, y >> 1)
			var c := Color(wall.r * n, wall.g * n, wall.b * n, 1.0)
			var e := Color(0, 0, 0, 1)
			if style == 1 and (y % 8 == 0 or (x + ((y / 8) % 2) * 8) % 16 == 0):
				c = c * 0.8
				c.a = 1.0
			var win: bool = x >= 14 and x < 50 and y >= 18 and y < 52
			if style == 2:
				win = x >= 3 and x < 61 and y >= 3 and y < 61
			if win:
				var g: float = 0.7 + 0.5 * (1.0 - y / 64.0) + 0.1 * _h(x, y)
				c = Color(glass.r * g, glass.g * g, glass.b * g, 1.0)
				e = Color(1.0, 0.85, 0.55, 1.0)
			elif (x == 13 or x == 50 or y == 17 or y == 52) and style != 2:
				c = wall * 0.55
				c.a = 1.0
			img.set_pixel(x, y, c)
			em.set_pixel(x, y, e)
	img.generate_mipmaps()
	em.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.75
	mat.metallic_specular = 0.4
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(em)
	mat.emission_energy_multiplier = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Settings.level == 0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return mat

func _wind_mat(base: Color, tip: Color, strength: float, speed: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://wind.gdshader")
	sm.set_shader_parameter("base_color", base)
	sm.set_shader_parameter("tip_color", tip)
	sm.set_shader_parameter("strength", strength)
	sm.set_shader_parameter("speed", speed)
	return sm

func _make_mats() -> void:
	m["asphalt"] = FX.tex_mat("asphalt", Color(0.09, 0.09, 0.10), Color(0.24, 0.24, 0.25), 0.09, 0.55, 0.14, 2)
	m["side"] = FX.tex_mat("side", Color(0.46, 0.45, 0.42), Color(0.70, 0.69, 0.65), 0.06, 0.9, 0.1, 3)
	m["sand"] = FX.tex_mat("sand", Color(0.62, 0.50, 0.32), Color(0.84, 0.72, 0.50), 0.05, 1.0, 0.10, 4)
	m["grass"] = FX.tex_mat("grassground", Color(0.16, 0.28, 0.09), Color(0.32, 0.42, 0.16), 0.08, 1.0, 0.12, 5)
	m["line"] = FX.mat(Color(0.9, 0.75, 0.2), 0.6)
	m["roof"] = FX.tex_mat("roof", Color(0.22, 0.22, 0.23), Color(0.38, 0.38, 0.38), 0.1, 0.9, 0.08, 6)
	m["tiles"] = FX.tex_mat("tiles", Color(0.38, 0.16, 0.10), Color(0.62, 0.30, 0.18), 0.16, 0.85, 0.16, 7)
	m["trunk"] = FX.bark_mat()
	m["rock"] = FX.tex_mat("rock", Color(0.32, 0.30, 0.27), Color(0.58, 0.55, 0.50), 0.1, 1.0, 0.12, 8)
	m["metal"] = FX.mat(Color(0.25, 0.27, 0.30), 0.4, 0.7)
	m["crate"] = FX.tex_mat("crate", Color(0.28, 0.20, 0.11), Color(0.48, 0.36, 0.20), 0.18, 0.85, 0.1, 9)
	m["concrete"] = FX.stone_mat("conc", Color(0.62, 0.60, 0.56), Color(0.30, 0.29, 0.27), 10)
	m["bed"] = FX.mat(Color(0.20, 0.18, 0.15), 1.0)
	m["mount"] = FX.tex_mat("mount", Color(0.30, 0.27, 0.23), Color(0.55, 0.50, 0.43), 0.05, 1.0, 0.1, 11)
	m["bulb"] = FX.unlit(Color(1.0, 0.92, 0.6))
	m["wood"] = FX.tex_mat("wood", Color(0.28, 0.18, 0.09), Color(0.50, 0.35, 0.18), 0.12, 0.7, 0.08, 12)
	m["floor"] = FX.tex_mat("floor", Color(0.28, 0.20, 0.13), Color(0.46, 0.34, 0.22), 0.1, 0.6, 0.08, 13)
	m["fabric"] = FX.mat(Color(0.50, 0.20, 0.20), 0.95)
	m["ceilight"] = FX.unlit(Color(1.0, 0.95, 0.8))
	m["adobe"] = FX.stone_mat("adobe", Color(0.70, 0.58, 0.40), Color(0.46, 0.37, 0.25), 14)
	m["stonewall"] = FX.stone_mat("wall", Color(0.58, 0.52, 0.42), Color(0.32, 0.28, 0.22), 15)
	facades = [
		_facade(Color(0.72, 0.70, 0.66), Color(0.25, 0.35, 0.45), 0),
		_facade(Color(0.55, 0.30, 0.22), Color(0.20, 0.28, 0.35), 1),
		_facade(Color(0.30, 0.40, 0.50), Color(0.35, 0.50, 0.62), 2),
		m["adobe"],
		_facade(Color(0.30, 0.34, 0.24), Color(0.12, 0.15, 0.15), 0),
	]
	leaf_mats = [
		_wind_mat(Color(0.16, 0.22, 0.09), Color(0.55, 0.60, 0.30), 0.07, 1.2),
		_wind_mat(Color(0.20, 0.26, 0.10), Color(0.62, 0.66, 0.38), 0.07, 1.2),
		_wind_mat(Color(0.12, 0.20, 0.08), Color(0.46, 0.55, 0.26), 0.07, 1.2),
	]
	grass_mat = _wind_mat(Color(0.30, 0.34, 0.12), Color(0.72, 0.70, 0.34), 0.22, 1.6)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.10, 0.28, 0.36, 0.85)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.08
	wm.metallic = 0.3
	m["water"] = wm
	terrain_mat = FX.tex_mat("terrain_detail", Color(0.72, 0.72, 0.72), Color(1.0, 1.0, 1.0), 0.14, 1.0, 0.12, 16)
	terrain_mat.vertex_color_use_as_albedo = true

func _make_grass_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 14:
		var ang: float = r.randf() * TAU
		var rad: float = r.randf() * 0.34
		var b := Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		var h: float = 0.30 + r.randf() * 0.65
		var face: float = r.randf() * TAU
		var wd: float = 0.035 + r.randf() * 0.03
		var side := Vector3(-sin(face), 0, cos(face)) * wd
		var lean := Vector3(cos(face), 0, sin(face)) * (0.06 + r.randf() * 0.16)
		var pts: Array = [b - side, b + side, b + lean + Vector3(0, h, 0)]
		var uvs: Array = [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)]
		for k in 3:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[k])
			st.add_vertex(pts[k])
	grass_mesh = st.commit()

# ------------------------------------------------------------------ environment
func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.56)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_density = float(prof.fog)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	if Settings.level >= 2:
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = bool(prof.shadows)
	sun.directional_shadow_max_distance = float(prof.shadow_dist)
	var splits: int = int(prof.splits)
	if splits <= 1:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	elif splits == 2:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	else:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 0.5
	add_child(sun)
	RenderingServer.directional_shadow_atlas_set_size(int(prof.shadow_size), true)
	_apply_time()

func _apply_time() -> void:
	var day: bool = hour >= 6.0 and hour < 18.0
	var t: float
	if day:
		t = (hour - 6.0) / 12.0
	else:
		t = ((hour - 18.0) if hour >= 18.0 else (hour + 6.0)) / 12.0
	var s: float = sin(t * PI)
	var elev: float = lerpf(8.0, 172.0, t)
	sun.rotation_degrees = Vector3(-elev, 30.0, 0.0)
	var day_f: float = clampf(s * 2.2, 0.0, 1.0) if day else 0.0
	if day:
		sun.light_energy = 0.35 + s * 1.0
		sun.light_color = Color(1.0, 0.55, 0.3).lerp(Color(1.0, 0.96, 0.88), clampf(s * 2.0, 0.0, 1.0))
	else:
		sun.light_energy = 0.12 + s * 0.25
		sun.light_color = Color(0.55, 0.65, 1.0)
	env.ambient_light_color = Color(0.10, 0.12, 0.20).lerp(Color(0.46, 0.50, 0.56), day_f)
	env.ambient_light_energy = lerpf(0.6, 1.0, day_f)
	var fog_c: Color = Color(0.05, 0.06, 0.10).lerp(Color(0.62, 0.70, 0.78), day_f)
	env.fog_light_color = fog_c
	sky_mat.sky_top_color = Color(0.02, 0.03, 0.08).lerp(Color(0.22, 0.45, 0.80), day_f)
	sky_mat.sky_horizon_color = Color(0.05, 0.06, 0.12).lerp(Color(0.70, 0.78, 0.88), day_f)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.04, 0.05, 0.05).lerp(Color(0.25, 0.30, 0.25), day_f)
	var night_f: float = 1.0 - day_f
	if cloud_mat != null:
		var dusk: float = (1.0 - clampf(s * 2.5, 0.0, 1.0)) if day else 0.0
		cloud_mat.albedo_color = Color(1, 1, 1).lerp(Color(1.0, 0.62, 0.42), dusk).lerp(Color(0.2, 0.25, 0.4), night_f)
	for f in facades:
		var fm: StandardMaterial3D = f
		fm.emission_energy_multiplier = night_f * 0.9

func _process(delta: float) -> void:
	hour += hours_per_sec * delta
	if hour >= 24.0:
		hour -= 24.0
	if sun != null:
		_apply_time()
	if cloud_mi != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			cloud_mi.global_position = cam.global_position
		cloud_mat.uv1_offset = Vector3(cloud_mat.uv1_offset.x + delta * 0.003, 0.0, 0.0)

# ------------------------------------------------------------------ build
func build(cb: Callable) -> void:
	prof = Settings.prof()
	rng.seed = 1337
	terrain_noise = FastNoiseLite.new()
	terrain_noise.seed = 7
	terrain_noise.frequency = 0.006
	terrain_noise.fractal_octaves = 4
	grass_noise = FastNoiseLite.new()
	grass_noise.seed = 3
	grass_noise.frequency = 0.02
	_make_mats()
	_make_grass_mesh()
	_setup_environment()
	var span: int = N + 2 * OUT
	var total: int = span * span
	var done := 0
	for iy in range(-OUT, N + OUT):
		for ix in range(-OUT, N + OUT):
			_build_cell(ix, iy)
			done += 1
			if done % 6 == 0:
				cb.call(float(done) / total * 0.85)
				await get_tree().process_frame
	_roads_and_river()
	cb.call(0.92)
	await get_tree().process_frame
	_mountains()
	_walls()
	_far_ground()
	_sky_extras()
	FX.smoke_column(self, cell_c(6, 6) + Vector3(10, SIDE_TOP, -5), 1.3)
	if Settings.level >= 1:
		FX.smoke_column(self, cell_c(3, 5) + Vector3(-8, SIDE_TOP, 6), 1.0)
		FX.smoke_column(self, cell_c(1, 1) + Vector3(5, SIDE_TOP, 0), 0.9)
	cb.call(1.0)
	await get_tree().process_frame

func _build_cell(ix: int, iy: int) -> void:
	var in_city: bool = ix >= 0 and ix < N and iy >= 0 and iy < N
	var c: Vector3 = cell_c(ix, iy)
	var b := Batch.new()
	if iy == RIVER:
		if not in_city:
			var bm: Material = m["sand"] if ix < 0 else m["grass"]
			b.box(c + Vector3(0, -1.6, -(P / 2 - 3.5)), Vector3(P, 3.2, 7.0), bm)
			b.box(c + Vector3(0, -1.6, (P / 2 - 3.5)), Vector3(P, 3.2, 7.0), bm)
		b.commit(self)
		return
	if not in_city:
		_outskirt(b, ix, iy, c)
	else:
		_city_block(b, ix, iy, c)
	b.commit(self)

func _rf(a: float, b: float) -> float:
	return rng.randf_range(a, b)

func _ri(a: int, b: int) -> int:
	return rng.randi_range(a, b)

# ---- outskirts
func _height(x: float, z: float) -> float:
	var dx: float = maxf(maxf(OFF.x - x, x - (OFF.x + N * P)), 0.0)
	var dz: float = maxf(maxf(OFF.z - z, z - (OFF.z + N * P)), 0.0)
	var dcity: float = sqrt(dx * dx + dz * dz)
	var rc: float = (RIVER + 0.5) * P + OFF.z
	var dr: float = maxf(absf(z - rc) - (B * 0.5 + 8.0), 0.0)
	var amp: float = smoothstep(0.0, 45.0, dcity) * smoothstep(0.0, 30.0, dr)
	var h: float = (terrain_noise.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + terrain_noise.get_noise_2d(x * 4.0, z * 4.0) * 0.5
	return h * amp

func _terrain_cell(c: Vector3, desert: bool) -> void:
	var tns: Array = [12, 16, 20, 24]
	var tn: int = tns[Settings.level]
	var step: float = P / tn
	var x0: float = c.x - P * 0.5
	var z0: float = c.z - P * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := PackedFloat32Array()
	heights.resize((tn + 1) * (tn + 1))
	var sand_c := Color(0.70, 0.58, 0.38)
	var grass_c := Color(0.36, 0.45, 0.20)
	var rock_c := Color(0.45, 0.42, 0.38)
	for j in tn + 1:
		for i in tn + 1:
			var x: float = x0 + i * step
			var z: float = z0 + j * step
			var h: float = _height(x, z)
			heights[j * (tn + 1) + i] = h
			var nx: float = _height(x - 1.0, z) - _height(x + 1.0, z)
			var nz: float = _height(x, z - 1.0) - _height(x, z + 1.0)
			var n := Vector3(nx, 2.0, nz).normalized()
			var g: float = grass_noise.get_noise_2d(x * 0.6, z * 0.6) * 0.5 + 0.5
			var gr: float = clampf(g * (0.45 if desert else 1.25), 0.0, 1.0)
			var col: Color = sand_c.lerp(grass_c, gr)
			if n.y < 0.84:
				col = col.lerp(rock_c, clampf((0.84 - n.y) * 4.0, 0.0, 1.0))
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(x, z) * 0.25)
			st.add_vertex(Vector3(x, h, z))
	for j in tn:
		for i in tn:
			var a: int = j * (tn + 1) + i
			var b2: int = a + 1
			var c2: int = a + (tn + 1)
			var d: int = c2 + 1
			st.add_index(a)
			st.add_index(b2)
			st.add_index(d)
			st.add_index(a)
			st.add_index(d)
			st.add_index(c2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = terrain_mat
	add_child(mi)
	var hs := HeightMapShape3D.new()
	hs.map_width = tn + 1
	hs.map_depth = tn + 1
	hs.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3(step, 1.0, step)
	cs.position = Vector3(c.x, 0.0, c.z)
	var sb := StaticBody3D.new()
	sb.add_child(cs)
	add_child(sb)

func _outskirt(b: Batch, ix: int, iy: int, c: Vector3) -> void:
	var desert: bool = ix < 0
	_terrain_cell(c, desert)
	if desert:
		for i in _ri(3, 6):
			var x: float = c.x + _rf(-26, 26)
			var z: float = c.z + _rf(-26, 26)
			_rock(b, Vector3(x, _height(x, z), z), _rf(1.5, 4.5))
		for i in _ri(1, 3):
			var x2: float = c.x + _rf(-26, 26)
			var z2: float = c.z + _rf(-26, 26)
			_bush(b, Vector3(x2, _height(x2, z2), z2), _rf(0.8, 1.3))
		_tree(b, Vector3(c.x + _rf(-20, 20), 0, c.z + _rf(-20, 20)), _rf(0.9, 1.3))
		_grass(c, P / 2 - 2, P / 2 - 2, int(prof.out_tufts), 0.0, 0.9, true)
	else:
		var n: int = int(prof.forest_trees) + _ri(0, 2)
		for i in n:
			_tree(b, Vector3(c.x + _rf(-27, 27), 0, c.z + _rf(-27, 27)), _rf(0.8, 1.5))
		for i in _ri(2, 4):
			var x3: float = c.x + _rf(-27, 27)
			var z3: float = c.z + _rf(-27, 27)
			_bush(b, Vector3(x3, _height(x3, z3), z3), _rf(0.8, 1.4))
		_grass(c, P / 2 - 2, P / 2 - 2, int(prof.out_tufts), 0.0, 0.35, true)
		if _ri(0, 2) == 0:
			var x4: float = c.x + _rf(-20, 20)
			var z4: float = c.z + _rf(-20, 20)
			_rock(b, Vector3(x4, _height(x4, z4), z4), _rf(2.0, 4.0))

func _leaf() -> Material:
	return leaf_mats[_ri(0, leaf_mats.size() - 1)]

# Twisted olive-style tree: curved trunk, branches, wide leaf canopy. p.y is replaced by terrain height.
func _tree(b: Batch, p: Vector3, s: float) -> void:
	var base := Vector3(p.x, p.y if p.y > 0.05 else _height(p.x, p.z), p.z)
	var p1: Vector3 = base + Vector3(_rf(-0.3, 0.3) * s, 1.4 * s, _rf(-0.3, 0.3) * s)
	var p2: Vector3 = p1 + Vector3(_rf(-0.6, 0.6) * s, 1.2 * s, _rf(-0.6, 0.6) * s)
	b.tube(base + Vector3(0, -0.3, 0), p1, 0.32 * s, 0.22 * s, m["trunk"], 7)
	b.tube(p1, p2, 0.22 * s, 0.15 * s, m["trunk"], 6)
	b.col(base + Vector3(0, 1.0 * s, 0), Vector3(0.5 * s, 2.0 * s, 0.5 * s))
	var lm: Material = _leaf()
	var ends: Array = [p2]
	for i in _ri(3, 4):
		var t: float = _rf(0.2, 1.0)
		var st0: Vector3 = p1.lerp(p2, t)
		var ang: float = _rf(0.0, TAU)
		var en: Vector3 = st0 + Vector3(cos(ang) * _rf(1.2, 2.0) * s, _rf(0.6, 1.3) * s, sin(ang) * _rf(1.2, 2.0) * s)
		b.tube(st0, en, 0.11 * s, 0.05 * s, m["trunk"], 5)
		ends.append(en)
	for e in ends:
		var ep: Vector3 = e
		b.ico(ep + Vector3(0, 0.5 * s, 0), Vector3(_rf(1.8, 2.6) * s, _rf(0.9, 1.4) * s, _rf(1.8, 2.6) * s), lm, _ri(0, 9), 0.45)
		b.ico(ep + Vector3(_rf(-0.6, 0.6) * s, 0.9 * s, _rf(-0.6, 0.6) * s), Vector3(1.3 * s, 0.9 * s, 1.3 * s), lm, _ri(0, 9), 0.45)

func _bush(b: Batch, p: Vector3, s: float) -> void:
	var lm: Material = _leaf()
	for i in _ri(2, 4):
		b.ico(p + Vector3(_rf(-0.6, 0.6) * s, 0.35 * s, _rf(-0.6, 0.6) * s), Vector3(_rf(1.1, 1.7) * s, _rf(0.7, 1.1) * s, _rf(1.1, 1.7) * s), lm, _ri(0, 9), 0.5)

func _rock(b: Batch, p: Vector3, s: float) -> void:
	b.ico(p + Vector3(0, s * 0.2, 0), Vector3(s * 1.4, s * 0.9, s * 1.2), m["rock"], _ri(0, 9), 0.55)
	b.col(p + Vector3(0, s * 0.2, 0), Vector3(s * 0.9, s * 0.6, s * 0.8))

func _grass(c: Vector3, hx: float, hz: float, count: int, y: float, dry: float = 0.5, on_terrain: bool = false) -> void:
	if count <= 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = grass_mesh
	mm.instance_count = count
	for i in count:
		var x: float = c.x + _rf(-hx, hx)
		var z: float = c.z + _rf(-hz, hz)
		var py: float = _height(x, z) if on_terrain else y
		var bas := Basis(Vector3.UP, _rf(0.0, TAU)).scaled(Vector3.ONE * _rf(0.7, 1.4))
		mm.set_instance_transform(i, Transform3D(bas, Vector3(x, py, z)))
		var tint: Color
		if rng.randf() < dry:
			tint = Color(_rf(0.9, 1.0), _rf(0.85, 0.95), _rf(0.75, 0.9))
		else:
			tint = Color(_rf(0.5, 0.7), _rf(0.85, 1.0), _rf(0.5, 0.7))
		mm.set_instance_color(i, tint)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = grass_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(prof.grass_dist)
	add_child(mi)

# ---- city
func _zone(ix: int, iy: int) -> String:
	if ix >= 6 and iy >= 5: return "military"
	if ix <= 1: return "desert"
	if (ix * 7 + iy * 3) % 9 == 0: return "park"
	if iy >= 4 and ix >= 2 and ix <= 5: return "downtown"
	return "residential"

func _city_block(b: Batch, ix: int, iy: int, c: Vector3) -> void:
	var z: String = _zone(ix, iy)
	var gm: Material = m["side"]
	if z == "desert": gm = m["sand"]
	elif z == "park": gm = m["grass"]
	b.box(c + Vector3(0, SIDE_TOP - 1.6, 0), Vector3(B, 3.2, B), gm)
	match z:
		"downtown": _lots(b, c, 5, 12, 1.0, false, 2)
		"residential": _lots(b, c, 1, 3, 0.95, true, _ri(0, 1))
		"desert":
			_lots(b, c, 1, 1, 0.6, true, 3)
			for i in 3:
				_rock(b, c + Vector3(_rf(-20, 20), SIDE_TOP, _rf(-20, 20)), _rf(1.2, 3.0))
		"park": _park(b, c)
		"military": _military(b, c)
	_lamps(b, c)
	for i in int(prof.cars):
		_car(b, c)
	for i in 4:
		_cover(b, c)

func _lots(b: Batch, c: Vector3, min_f: int, max_f: int, fill: float, ramps: bool, fac: int) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			if rng.randf() > fill:
				continue
			var p: Vector3 = c + Vector3(sx * 11.5 + _rf(-1, 1), 0, sz * 11.5 + _rf(-1, 1))
			var floors: int = _ri(min_f, max_f)
			var enter: bool = floors == 1 and ramps and rng.randf() < 0.8
			var rp: bool = ramps and floors <= 2 and rng.randf() < 0.5
			_building(b, p, _rf(13, 18), _rf(13, 18), floors, facades[fac], rp, enter, float(sz))

func _building(b: Batch, pos: Vector3, w: float, d: float, floors: int, fac: Material, ramp: bool, enter: bool = false, dd: float = 1.0) -> void:
	var h: float = floors * 3.2
	if enter and floors == 1:
		_hollow(b, pos, w, d, h, fac, dd)
	else:
		b.box(Vector3(pos.x, SIDE_TOP + h * 0.5, pos.z), Vector3(w, h, d), fac, Basis.IDENTITY, true, true)
	b.box(Vector3(pos.x, SIDE_TOP + h + 0.15, pos.z), Vector3(w + 0.3, 0.3, d + 0.3), m["roof"], Basis.IDENTITY, true, false, true)
	if enter and floors == 1:
		b.gable(Vector3(pos.x, SIDE_TOP + h + 0.3, pos.z), w, d, 1.7, m["tiles"])
	elif ramp:
		_ramp(b, pos, w, d, h + 0.3)
	elif floors >= 3:
		b.box(Vector3(pos.x + _rf(-w / 3, w / 3), SIDE_TOP + h + 0.9, pos.z + _rf(-d / 3, d / 3)), Vector3(2, 1.2, 2), m["metal"])

# Enterable single-floor building: hollow walls, door, divider with doorway, furniture, lights.
func _hollow(b: Batch, pos: Vector3, w: float, d: float, h: float, fac: Material, dd: float) -> void:
	var t := 0.3
	var y0: float = SIDE_TOP + h * 0.5
	var dw := 1.3
	var dh := 2.4
	b.box(Vector3(pos.x, y0, pos.z - dd * (d * 0.5 - t * 0.5)), Vector3(w, h, t), fac)
	for sx in [-1, 1]:
		b.box(Vector3(pos.x + sx * (w * 0.5 - t * 0.5), y0, pos.z), Vector3(t, h, d - 2.0 * t), fac)
	var fz: float = pos.z + dd * (d * 0.5 - t * 0.5)
	var seg: float = (w - dw) * 0.5
	for sx in [-1, 1]:
		b.box(Vector3(pos.x + sx * (dw * 0.5 + seg * 0.5), y0, fz), Vector3(seg, h, t), fac)
	b.box(Vector3(pos.x, SIDE_TOP + dh + (h - dh) * 0.5, fz), Vector3(dw, h - dh, t), fac)
	# floor, divider wall with a doorway
	b.box(Vector3(pos.x, SIDE_TOP + 0.015, pos.z), Vector3(w - 2.0 * t, 0.03, d - 2.0 * t), m["floor"], Basis.IDENTITY, false)
	var vz: float = pos.z - dd * (d * 0.5 - d * 0.38)
	var iw: float = w - 2.0 * t
	var seg2: float = (iw - 1.2) * 0.5
	for sx in [-1, 1]:
		b.box(Vector3(pos.x + sx * (0.6 + seg2 * 0.5), y0, vz), Vector3(seg2, h, 0.2), fac)
	b.box(Vector3(pos.x, SIDE_TOP + dh + (h - dh) * 0.5, vz), Vector3(1.2, h - dh, 0.2), fac)
	# ceiling lights (emissive)
	b.box(Vector3(pos.x, SIDE_TOP + h - 0.04, pos.z + dd * d * 0.12), Vector3(0.9, 0.05, 0.9), m["ceilight"], Basis.IDENTITY, false)
	b.box(Vector3(pos.x, SIDE_TOP + h - 0.04, pos.z - dd * d * 0.3), Vector3(0.9, 0.05, 0.9), m["ceilight"], Basis.IDENTITY, false)
	# furniture: table + chairs (front room), bed + shelf (back room), cabinet
	var tz: float = pos.z + dd * d * 0.12
	b.box(Vector3(pos.x + w * 0.18, SIDE_TOP + 0.38, tz), Vector3(1.5, 0.76, 0.8), m["wood"])
	b.box(Vector3(pos.x + w * 0.18 - 0.5, SIDE_TOP + 0.23, tz + 0.75), Vector3(0.45, 0.46, 0.45), m["wood"])
	b.box(Vector3(pos.x + w * 0.18 + 0.5, SIDE_TOP + 0.23, tz - 0.75), Vector3(0.45, 0.46, 0.45), m["wood"])
	var bz: float = pos.z - dd * (d * 0.5 - 1.3)
	b.box(Vector3(pos.x - w * 0.22, SIDE_TOP + 0.28, bz), Vector3(2.0, 0.56, 1.0), m["fabric"])
	b.box(Vector3(pos.x - w * 0.22 - 0.8, SIDE_TOP + 0.62, bz), Vector3(0.4, 0.14, 0.7), m["concrete"], Basis.IDENTITY, false)
	b.box(Vector3(pos.x + w * 0.25, SIDE_TOP + 0.95, pos.z - dd * (d * 0.5 - 0.65)), Vector3(1.4, 1.9, 0.4), m["wood"])
	b.box(Vector3(pos.x - w * 0.35, SIDE_TOP + 0.9, pos.z + dd * (d * 0.5 - 0.7)), Vector3(0.8, 1.8, 0.5), m["wood"])
	# real door
	var dr := Door.new()
	dr.width = dw
	add_child(dr)
	dr.global_position = Vector3(pos.x - dw * 0.5, SIDE_TOP, fz)
	# pickups
	var pk := Pickup.new()
	pk.kind = "ammo" if rng.randf() < 0.55 else "medkit"
	add_child(pk)
	pk.global_position = Vector3(pos.x + w * 0.18, SIDE_TOP + 0.76, tz)
	if rng.randf() < 0.5:
		var pk2 := Pickup.new()
		pk2.kind = "medkit" if pk.kind == "ammo" else "ammo"
		add_child(pk2)
		pk2.global_position = Vector3(pos.x - w * 0.22 + 0.3, SIDE_TOP + 0.56, bz)
	if Settings.level >= 1:
		var ol := OmniLight3D.new()
		ol.omni_range = 9.0
		ol.light_energy = 0.8
		ol.light_color = Color(1.0, 0.92, 0.78)
		add_child(ol)
		ol.global_position = Vector3(pos.x, SIDE_TOP + h - 0.6, pos.z)

func _ramp(b: Batch, pos: Vector3, w: float, d: float, top_h: float) -> void:
	var ang: float = deg_to_rad(28.0)
	var length: float = top_h / sin(ang)
	var bas := Basis(Vector3.RIGHT, -ang)
	var zend: float = pos.z + d * 0.5 - 0.4
	var zmid: float = zend - length * cos(ang) * 0.5
	var x: float = pos.x + w * 0.5 + 1.1
	var top_mid := Vector3(x, SIDE_TOP + top_h * 0.5, zmid)
	var n: Vector3 = bas * Vector3.UP
	b.box(top_mid - n * 0.15, Vector3(2.0, 0.3, length), m["concrete"], bas)

func _park(b: Batch, c: Vector3) -> void:
	_grass(c, B / 2 - 1, B / 2 - 1, int(prof.park_tufts), SIDE_TOP)
	var n: int = mini(_ri(6, 10), int(prof.forest_trees) * 2 + 2)
	for i in n:
		_tree(b, c + Vector3(_rf(-20, 20), SIDE_TOP, _rf(-20, 20)), _rf(0.9, 1.4))
	for i in 2:
		b.box(c + Vector3(_rf(-12, 12), SIDE_TOP + 0.4, _rf(-12, 12)), Vector3(2.0, 0.5, 0.6), m["metal"])

func _military(b: Batch, c: Vector3) -> void:
	for s in [-1, 1]:
		for k in [-1, 1]:
			b.box(Vector3(c.x + k * 14.5, SIDE_TOP + 1.3, c.z + s * 22.5), Vector3(17, 2.6, 0.8), m["concrete"])
			b.box(Vector3(c.x + s * 22.5, SIDE_TOP + 1.3, c.z + k * 14.5), Vector3(0.8, 2.6, 17), m["concrete"])
	_building(b, c + Vector3(0, 0, -6), 28.0, 12.0, 2, facades[4], false)
	_building(b, c + Vector3(-9, 0, 12), 14.0, 8.0, 1, facades[4], false, true, 1.0)
	for i in 3:
		var pk := Pickup.new()
		pk.kind = "ammo" if i < 2 else "medkit"
		add_child(pk)
		pk.global_position = Vector3(c.x + _rf(-14, 14), SIDE_TOP, c.z + _rf(-6, 6))
	_building(b, c + Vector3(16, 0, 16), 4.0, 4.0, 4, facades[4], false)
	b.box(c + Vector3(16, SIDE_TOP + 12.8 + 0.55, 16), Vector3(6.5, 0.4, 6.5), m["roof"])
	for i in _ri(5, 8):
		var s: float = _rf(1.1, 1.7)
		b.box(c + Vector3(_rf(-18, 18), SIDE_TOP + s / 2, _rf(-18, 18)), Vector3(s, s, s), m["crate"], Basis(Vector3.UP, _rf(0, 1.5)))
	for i in 3:
		b.box(c + Vector3(_rf(-16, 16), SIDE_TOP + 0.5, _rf(-16, 16)), Vector3(3, 1, 1.2), m["sand"], Basis(Vector3.UP, _rf(0, 3.1)))

func _lamps(b: Batch, c: Vector3) -> void:
	var n: int = int(prof.lamps)
	for i in n:
		var sx: float = 1.0 if (i % 2 == 0) else -1.0
		var sz: float = 1.0 if i < 2 else -1.0
		if n == 2:
			sz = sx
		var p := Vector3(c.x + sx * 21.5, 0, c.z + sz * 21.5)
		b.box(Vector3(p.x, SIDE_TOP + 2.0, p.z), Vector3(0.14, 4.0, 0.14), m["metal"])
		b.box(Vector3(p.x, SIDE_TOP + 4.1, p.z), Vector3(0.45, 0.25, 0.45), m["bulb"], Basis.IDENTITY, false)

const CAR_COLS := [Color(0.7, 0.7, 0.72), Color(0.15, 0.2, 0.35), Color(0.5, 0.1, 0.1), Color(0.2, 0.25, 0.2), Color(0.8, 0.75, 0.6)]

func _car(b: Batch, c: Vector3) -> void:
	var side: int = _ri(0, 3)
	var along: float = _rf(-17, 17)
	var p: Vector3
	var yaw: float = 0.0
	match side:
		0: p = c + Vector3(25.2, 0, along)
		1: p = c + Vector3(-25.2, 0, along)
		2:
			p = c + Vector3(along, 0, 25.2)
			yaw = PI / 2
		_:
			p = c + Vector3(along, 0, -25.2)
			yaw = PI / 2
	var bas := Basis(Vector3.UP, yaw)
	var col: Color = CAR_COLS[_ri(0, CAR_COLS.size() - 1)]
	b.box(p + Vector3(0, ROAD_TOP + 0.65, 0), Vector3(1.9, 0.7, 4.2), FX.mat(col, 0.25, 0.5), bas)
	b.box(p + bas * Vector3(0, ROAD_TOP + 1.25, 0.2), Vector3(1.7, 0.6, 2.2), FX.mat(Color(0.12, 0.16, 0.2), 0.1, 0.3), bas, false)

func _cover(b: Batch, c: Vector3) -> void:
	var p: Vector3
	if rng.randf() < 0.5:
		p = Vector3(c.x + _rf(-20, 20), 0, c.z + (1.0 if rng.randf() < 0.5 else -1.0) * _rf(19.5, 22))
	else:
		p = Vector3(c.x + (1.0 if rng.randf() < 0.5 else -1.0) * _rf(19.5, 22), 0, c.z + _rf(-20, 20))
	var bas := Basis(Vector3.UP, _rf(0, 3.1))
	if rng.randf() < 0.5:
		b.box(Vector3(p.x, SIDE_TOP + 0.45, p.z), Vector3(3, 0.9, 0.7), m["concrete"], bas)
	else:
		b.box(Vector3(p.x, SIDE_TOP + 0.6, p.z), Vector3(1.2, 1.2, 1.2), m["crate"], bas)

# ---- roads / river
func _roads_and_river() -> void:
	var b := Batch.new()
	var len: float = N * P + R
	var cx: float = OFF.x + N * P * 0.5
	for ky in range(0, N + 1):
		var z: float = ky * P + OFF.z
		b.box(Vector3(cx, ROAD_TOP - 1.6, z), Vector3(len, 3.2, R), m["asphalt"])
		for sx in N:
			b.box(Vector3((sx + 0.5) * P + OFF.x, ROAD_TOP + 0.015, z), Vector3(P - R, 0.03, 0.25), m["line"], Basis.IDENTITY, false)
	for kx in range(0, N + 1):
		for sy in N:
			var x: float = kx * P + OFF.x
			var z: float = (sy + 0.5) * P + OFF.z
			if sy == RIVER:
				_bridge(b, x, z)
				continue
			b.box(Vector3(x, ROAD_TOP - 1.6, z), Vector3(R, 3.2, P), m["asphalt"])
			b.box(Vector3(x, ROAD_TOP + 0.015, z), Vector3(0.25, 0.03, P - R), m["line"], Basis.IDENTITY, false)
	var w: float = (N + 2 * OUT) * P
	var rz: float = (RIVER + 0.5) * P + OFF.z
	b.box(Vector3(cx, -3.2, rz), Vector3(w, 0.4, B), m["bed"])
	b.commit(self)
	water_mi = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.1, B)
	bm.material = m["water"]
	water_mi.mesh = bm
	water_mi.position = Vector3(cx, -1.05, rz)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)

func _bridge(b: Batch, x: float, z: float) -> void:
	b.box(Vector3(x, ROAD_TOP - 0.4, z), Vector3(R, 0.8, B), m["asphalt"])
	for s in [-1, 1]:
		b.box(Vector3(x + s * (R / 2 - 0.15), ROAD_TOP + 0.55, z), Vector3(0.3, 1.1, B), m["concrete"])
		b.box(Vector3(x + s * 4.0, -1.5, z), Vector3(2, 3, 2), m["concrete"])

func _mountains() -> void:
	var b := Batch.new()
	var n := 22
	for i in n:
		var a: float = i * TAU / n + _rf(-0.1, 0.1)
		var r: float = _rf(400, 470)
		var sc := Vector3(_rf(110, 180), _rf(60, 130), _rf(110, 180))
		b.ico(Vector3(cos(a) * r, sc.y * 0.1, sin(a) * r), sc, m["mount"], i % 5, 0.5)
	b.commit(self)

func _far_ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	var fm: StandardMaterial3D = (m["grass"] as StandardMaterial3D).duplicate()
	fm.uv1_scale = Vector3(500, 500, 1)
	pm.material = fm
	mi.mesh = pm
	mi.position = Vector3(0, -0.6, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _sky_extras() -> void:
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.012
	n.fractal_octaves = 5
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var src: Image = n.get_seamless_image(512, 256)
	var img := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		var v: float = y / 256.0
		var fade: float = 1.0 - smoothstep(0.30, 0.48, v)
		for x in 512:
			var a: float = src.get_pixel(x, y).r
			a = clampf((a - 0.45) * 2.6, 0.0, 1.0) * fade
			img.set_pixel(x, y, Color(1, 1, 1, a))
	cloud_mat = StandardMaterial3D.new()
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	cloud_mat.albedo_texture = ImageTexture.create_from_image(img)
	cloud_mat.disable_fog = true
	cloud_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cloud_mi = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 90.0
	sm.height = 180.0
	sm.radial_segments = 24
	sm.rings = 12
	cloud_mi.mesh = sm
	cloud_mi.material_override = cloud_mat
	cloud_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud_mi.extra_cull_margin = 1000.0
	add_child(cloud_mi)

func _walls() -> void:
	var h: float = (N * 0.5 + OUT) * P
	var sb := StaticBody3D.new()
	add_child(sb)
	for i in 4:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var ns: bool = i < 2
		var s: float = 1.0 if i % 2 == 0 else -1.0
		bs.size = Vector3(h * 2 + 4, 50, 2) if ns else Vector3(2, 50, h * 2 + 4)
		cs.shape = bs
		cs.position = Vector3(0, 25, s * h) if ns else Vector3(s * h, 25, 0)
		sb.add_child(cs)
