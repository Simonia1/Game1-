extends RefCounted
class_name HD2DSceneHelper


static func enforce_hd2d_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh:
			for s in range(mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is BaseMaterial3D:
					var m := mat.duplicate() as BaseMaterial3D
					# Smooth mipmapped anisotropic filtering on 3D architecture/props eliminates perspective shimmering
					# while 2D character sprites remain crisp NEAREST pixel art!
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					if m.emission_energy_multiplier <= 0.1 and m.roughness < 0.85:
						m.roughness = max(m.roughness, 0.88)
					var mat_name := m.resource_name.to_lower()
					if "leaf" in mat_name or "bush" in mat_name or "foliage" in mat_name or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						m.alpha_scissor_threshold = 0.45
						m.cull_mode = BaseMaterial3D.CULL_DISABLED
						m.roughness = 0.94
					if "fountainwater" in mat_name:
						m.emission_energy_multiplier = 0.45
						m.albedo_color = Color(0.16, 0.56, 0.74)
					mi.set_surface_override_material(s, m)
	for child in node.get_children():
		enforce_hd2d_materials(child)


static func spawn_glb(parent: Node3D, glb_path: String, pos: Vector3, rot_y_deg: float = 0.0, scale_vec: Vector3 = Vector3.ONE, add_collider_size: Vector3 = Vector3.ZERO) -> Node3D:
	var packed := load(glb_path) as PackedScene
	if packed == null:
		push_warning("Missing GLB: " + glb_path)
		return Node3D.new()
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	inst.scale = scale_vec
	parent.add_child(inst)
	enforce_hd2d_materials(inst)

	if add_collider_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = add_collider_size
		col.shape = box
		col.position = Vector3(0.0, add_collider_size.y * 0.5, 0.0)
		body.add_child(col)
		inst.add_child(body)
	return inst


static func make_matte_texture_mat(tex_path: String, uv_scale: Vector3 = Vector3(1, 1, 1), emission_path: String = "", emission_energy: float = 1.6, use_triplanar: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(tex_path)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = use_triplanar
	mat.uv1_world_triplanar = use_triplanar
	mat.uv1_scale = uv_scale
	mat.roughness = 0.90
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var norm_path := tex_path.replace(".png", "_normal.png")
	if ResourceLoader.exists(norm_path):
		mat.normal_enabled = true
		mat.normal_texture = load(norm_path)
		mat.normal_scale = 0.38
	if emission_path != "" and ResourceLoader.exists(emission_path):
		mat.emission_enabled = true
		mat.emission_texture = load(emission_path)
		mat.emission_energy_multiplier = emission_energy
	return mat


static func add_ground_slab(parent: Node3D, name_str: String, size: Vector3, pos: Vector3, tex_path: String, tile_density: float = 0.45, with_collision: bool = true, emission_path: String = "", emission_energy: float = 1.6) -> Node3D:
	var root: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root.name = name_str
	root.position = pos
	var mi := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mi.mesh = box_mesh
	# World-space triplanar UVs guarantee uniform pixel density & right-side-up textures on ALL 6 faces (zero stretched/flipped walls!)
	var uv_s := Vector3(tile_density, tile_density, tile_density)
	mi.material_override = make_matte_texture_mat(tex_path, uv_s, emission_path, emission_energy, true)
	root.add_child(mi)
	if with_collision:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		root.add_child(col)
	parent.add_child(root)
	return root


static func add_warm_lantern_light(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.72, 0.34), energy: float = 2.6, light_range: float = 9.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	parent.add_child(l)
	return l


static func add_fireflies(parent: Node3D, center: Vector3, extents: Vector3, color: Color = Color(1.0, 0.88, 0.45), count: int = 48) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = center
	p.amount = count
	p.lifetime = 5.5
	p.preprocess = 3.0

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = extents
	pmat.direction = Vector3(0, 1, 0)
	pmat.spread = 180.0
	pmat.initial_velocity_min = 0.12
	pmat.initial_velocity_max = 0.35
	pmat.gravity = Vector3(0, 0.04, 0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.3
	p.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.2
	quad.material = m
	p.draw_pass_1 = quad

	parent.add_child(p)
	return p


static func create_hd2d_environment(parent: Node3D, is_sanctum: bool = false, is_night: bool = true) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	if is_sanctum:
		sky_mat.sky_top_color = Color(0.04, 0.06, 0.14)
		sky_mat.sky_horizon_color = Color(0.11, 0.19, 0.28)
		sky_mat.ground_bottom_color = Color(0.03, 0.04, 0.08)
		sky_mat.ground_horizon_color = Color(0.08, 0.13, 0.20)
	elif not is_night:
		# Crisp overcast autumn valley daylight (classic Octopath highland daylight!)
		sky_mat.sky_top_color = Color(0.38, 0.48, 0.62)
		sky_mat.sky_horizon_color = Color(0.76, 0.72, 0.64)
		sky_mat.ground_bottom_color = Color(0.20, 0.22, 0.18)
		sky_mat.ground_horizon_color = Color(0.48, 0.46, 0.40)
	else:
		# Deep midnight-twilight indigo sky with warm horizon lantern contrast
		sky_mat.sky_top_color = Color(0.06, 0.08, 0.19)
		sky_mat.sky_horizon_color = Color(0.24, 0.19, 0.25)
		sky_mat.ground_bottom_color = Color(0.04, 0.05, 0.09)
		sky_mat.ground_horizon_color = Color(0.14, 0.12, 0.17)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if is_sanctum:
		env.ambient_light_color = Color(0.26, 0.34, 0.50)
		env.ambient_light_energy = 0.62
	elif not is_night:
		# Rich atmospheric Octopath autumn-highland daylight (warm sun + deep shadow contrast, zero washout!)
		env.ambient_light_color = Color(0.62, 0.66, 0.74)
		env.ambient_light_energy = 0.58
	else:
		env.ambient_light_color = Color(0.28, 0.28, 0.42)
		env.ambient_light_energy = 0.64

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.90 if not is_night else 1.06

	env.glow_enabled = true
	env.glow_intensity = 0.26 if (not is_night and not is_sanctum) else 0.68
	env.glow_strength = 0.55 if (not is_night and not is_sanctum) else 0.85
	env.glow_bloom = 0.10 if (not is_night and not is_sanctum) else 0.22
	env.glow_hdr_threshold = 1.05 if (not is_night and not is_sanctum) else 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if is_sanctum:
		env.fog_light_color = Color(0.14, 0.24, 0.34)
		env.fog_density = 0.015
	elif not is_night:
		env.fog_light_color = Color(0.66, 0.68, 0.66)
		env.fog_density = 0.0065
	else:
		env.fog_light_color = Color(0.19, 0.18, 0.28)
		env.fog_density = 0.013
	env.fog_light_energy = 0.9
	env.fog_sky_affect = 0.45

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08 if not is_night else 1.12

	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "TwilightSun"
	if is_sanctum:
		sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
		sun.light_color = Color(0.68, 0.86, 1.0)
		sun.light_energy = 0.95
	elif not is_night:
		sun.rotation_degrees = Vector3(-44.0, -36.0, 0.0)
		sun.light_color = Color(1.0, 0.90, 0.74)
		sun.light_energy = 1.18
	else:
		sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
		sun.light_color = Color(0.74, 0.78, 0.96)
		sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 75.0
	parent.add_child(sun)

	return we


static func add_aligned_stairs(parent: Node3D, pos: Vector3, ascend_dir: String) -> void:
	var glb_rot_y := 0.0
	var ramp_sz := Vector3(3.8, 0.30, 4.2)
	var ramp_rot := Vector3.ZERO
	var ramp_off := Vector3(0.0, 0.56, 0.0)
	match ascend_dir:
		"N":
			glb_rot_y = 0.0
			ramp_sz = Vector3(3.8, 0.30, 4.2)
			ramp_rot = Vector3(deg_to_rad(20.5), 0.0, 0.0)
			ramp_off = Vector3(0.0, 0.56, 0.05)
		"S":
			glb_rot_y = 180.0
			ramp_sz = Vector3(3.8, 0.30, 4.2)
			ramp_rot = Vector3(deg_to_rad(-20.5), 0.0, 0.0)
			ramp_off = Vector3(0.0, 0.56, -0.05)
		"W":
			glb_rot_y = 90.0
			ramp_sz = Vector3(4.2, 0.30, 3.8)
			ramp_rot = Vector3(0.0, 0.0, deg_to_rad(-20.5))
			ramp_off = Vector3(0.05, 0.56, 0.0)
		"E":
			glb_rot_y = -90.0
			ramp_sz = Vector3(4.2, 0.30, 3.8)
			ramp_rot = Vector3(0.0, 0.0, deg_to_rad(20.5))
			ramp_off = Vector3(-0.05, 0.56, 0.0)
	spawn_glb(parent, "res://assets/models/stone_stairs.glb", pos, glb_rot_y, Vector3.ONE)
	var body := StaticBody3D.new()
	body.position = pos + ramp_off
	body.rotation = ramp_rot
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ramp_sz
	col.shape = box
	body.add_child(col)
	parent.add_child(body)


static func add_invisible_wall(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	parent.add_child(body)


static func add_organic_terrain_slab(parent: Node3D, name_str: String, size: Vector3, pos: Vector3, mat: ShaderMaterial, with_col: bool = true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if with_col else Node3D.new()
	root.name = name_str
	root.position = pos
	var mi := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mi.mesh = box_mesh
	mi.material_override = mat
	root.add_child(mi)
	if with_col:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		root.add_child(col)
	parent.add_child(root)
	return root


static func make_terrain_shader_mat(mask_path: String, grass_path: String, dirt_path: String, cobble_path: String, moss_path: String, wmin: Vector2 = Vector2(-180.0, -160.0), wsize: Vector2 = Vector2(360.0, 320.0)) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/hd2d_terrain.gdshader")
	sm.set_shader_parameter("tex_grass", load(grass_path))
	sm.set_shader_parameter("tex_dirt", load(dirt_path))
	sm.set_shader_parameter("tex_cobble", load(cobble_path))
	sm.set_shader_parameter("tex_moss", load(moss_path))
	var ng := grass_path.replace(".png", "_normal.png")
	var nd := dirt_path.replace(".png", "_normal.png")
	var nc := cobble_path.replace(".png", "_normal.png")
	if ResourceLoader.exists(ng):
		sm.set_shader_parameter("norm_grass", load(ng))
	if ResourceLoader.exists(nd):
		sm.set_shader_parameter("norm_dirt", load(nd))
	if ResourceLoader.exists(nc):
		sm.set_shader_parameter("norm_cobble", load(nc))
	sm.set_shader_parameter("terrain_mask", load(mask_path))
	sm.set_shader_parameter("world_min", wmin)
	sm.set_shader_parameter("world_size", wsize)
	return sm


static func add_water_surface(parent: Node3D, size: Vector2, pos: Vector3, flow_dir: Vector2 = Vector2(-1.0, 0.0), wave_amp: float = 0.09, flow_speed: float = 0.85, current_strength: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	# Subdivide proportionally so real 3D physical vertex wave swells roll smoothly across the surface!
	pm.subdivide_width = clampi(int(size.x / 2.4), 8, 128)
	pm.subdivide_depth = clampi(int(size.y / 2.4), 6, 96)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/hd2d_water.gdshader")
	sm.set_shader_parameter("flow_dir", flow_dir.normalized())
	sm.set_shader_parameter("wave_amp", wave_amp)
	sm.set_shader_parameter("flow_speed", flow_speed)
	sm.set_shader_parameter("current_strength", current_strength)
	pm.material = sm
	mi.mesh = pm
	mi.position = pos
	parent.add_child(mi)
	return mi
