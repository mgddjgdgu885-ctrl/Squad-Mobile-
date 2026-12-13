class_name FX

static var _mats := {}

static func mat(c: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [c.to_html(true), rough, metal]
	if _mats.has(key):
		var cached: StandardMaterial3D = _mats[key]
		return cached
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if Settings.level == 0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mats[key] = m
	return m

static func unlit(c: Color) -> StandardMaterial3D:
	var key := "U_%s" % c.to_html(true)
	if _mats.has(key):
		var cached: StandardMaterial3D = _mats[key]
		return cached
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func burst(parent: Node, pos: Vector3, color: Color, amount: int, speed: float, size: float, life: float, grav: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -9.8 * grav, 0.0)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = unlit(color)
	p.mesh = sm
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

static func impact(parent: Node, pos: Vector3, normal: Vector3) -> void:
	burst(parent, pos + normal * 0.03, Color(0.7, 0.68, 0.62), 6, 2.2, 0.07, 0.45, 0.6)

static func blood(parent: Node, pos: Vector3) -> void:
	burst(parent, pos, Color(0.5, 0.08, 0.06), 6, 2.5, 0.06, 0.4, 1.5)

static func explosion(parent: Node, pos: Vector3) -> void:
	burst(parent, pos + Vector3.UP * 0.3, Color(1.0, 0.55, 0.15), 28, 7.0, 0.7, 0.55, 0.0)
	burst(parent, pos + Vector3.UP * 0.6, Color(0.25, 0.25, 0.25, 0.85), 22, 3.0, 1.4, 1.8, -0.05)
	burst(parent, pos, Color(0.25, 0.2, 0.15), 18, 9.0, 0.18, 1.0, 1.2)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 6.0
	l.omni_range = 18.0
	parent.add_child(l)
	l.global_position = pos + Vector3.UP
	parent.get_tree().create_timer(0.15).timeout.connect(l.queue_free)

static func tracer(parent: Node, a: Vector3, b: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var d: float = a.distance_to(b)
	if d < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, d)
	bm.material = unlit(Color(1.0, 0.85, 0.5))
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var up := Vector3.UP
	if absf((b - a).normalized().dot(Vector3.UP)) > 0.95:
		up = Vector3.RIGHT
	mi.global_position = (a + b) * 0.5
	mi.look_at(b, up)
	parent.get_tree().create_timer(0.05).timeout.connect(mi.queue_free)

static func camo(c1: Color, c2: Color, c3: Color, sd: int) -> StandardMaterial3D:
	var key := "C_%s_%s_%s_%d" % [c1.to_html(false), c2.to_html(false), c3.to_html(false), sd]
	if _mats.has(key):
		var cached: StandardMaterial3D = _mats[key]
		return cached
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = 0.07
	for y in 64:
		for x in 64:
			var v: float = n.get_noise_2d(x, y)
			var c: Color = c1
			if v > 0.22:
				c = c3
			elif v > -0.12:
				c = c2
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(3, 3, 1)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Settings.level == 0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mats[key] = m
	return m

# ---------------------------------------------------------------- procedural textures
static func tex_mat(key: String, c1: Color, c2: Color, freq: float, rough: float, speck: float = 0.08, sd: int = 1) -> StandardMaterial3D:
	var k := "T_" + key
	if _mats.has(k):
		var cached: StandardMaterial3D = _mats[k]
		return cached
	var n := FastNoiseLite.new()
	n.seed = sd
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3
	var src: Image = n.get_seamless_image(128, 128)
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 31 + 7
	for y in 128:
		for x in 128:
			var v: float = src.get_pixel(x, y).r
			var c: Color = c1.lerp(c2, v)
			var f: float = 1.0 - speck + rng.randf() * speck * 2.0
			img.set_pixel(x, y, Color(c.r * f, c.g * f, c.b * f, 1.0))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Settings.level == 0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mats[k] = m
	return m

static func stone_mat(key: String, base: Color, mortar: Color, sd: int = 3) -> StandardMaterial3D:
	var k := "S_" + key
	if _mats.has(k):
		var cached: StandardMaterial3D = _mats[k]
		return cached
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = 0.12
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for row in 8:
		var x := 0
		var blocks: Array = []
		while x < 128:
			var wd: int = rng.randi_range(22, 46)
			if 128 - (x + wd) < 18:
				wd = 128 - x
			blocks.append([x, wd])
			x += wd
		for blk in blocks:
			var bx: int = blk[0]
			var bw: int = blk[1]
			var tone: float = rng.randf_range(0.78, 1.12)
			for yy in 16:
				for xx in bw:
					var px: int = bx + xx
					var py: int = row * 16 + yy
					var c: Color
					if xx < 2 or yy < 2:
						c = mortar
					else:
						var nv: float = n.get_noise_2d(px, py) * 0.18
						var f: float = tone + nv
						c = Color(base.r * f, base.g * f, base.b * f, 1.0)
					img.set_pixel(px, py, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Settings.level == 0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mats[k] = m
	return m

static func bark_mat() -> StandardMaterial3D:
	if _mats.has("BARK"):
		var cached: StandardMaterial3D = _mats["BARK"]
		return cached
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.08
	n.fractal_octaves = 3
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var v: float = n.get_noise_2d(x * 3.0, y * 0.35) * 0.5 + 0.5
			var c: Color = Color(0.17, 0.13, 0.10).lerp(Color(0.42, 0.36, 0.30), v)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 1.0
	_mats["BARK"] = m
	return m

static func smoke_column(parent: Node, pos: Vector3, sc: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0.7, 0.25, 0.2)
	p.scale_amount_min = 2.0 * sc
	p.scale_amount_max = 4.0 * sc
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.12, 0.12, 0.12, 0.0), Color(0.16, 0.16, 0.16, 0.65), Color(0.4, 0.4, 0.4, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	p.color_ramp = ramp
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	sm.material = mat
	p.mesh = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
