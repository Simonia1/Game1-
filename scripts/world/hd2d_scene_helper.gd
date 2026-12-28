extends RefCounted
class_name HD2DSceneHelper


static func enforce_hd2d_materials(node: Node) -> void:
	var night_mode: bool = GameManager.is_night or GameManager.current_zone == "sewer" or GameManager.current_zone == "sanctum"
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh:
			for s in range(mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is BaseMaterial3D:
					var m := mat.duplicate() as BaseMaterial3D
					# TRUE OCTOPATH HD-2D: Crisp NEAREST pixel-art texels up close + anisotropic mipmaps at horizon (zero shimmering!)
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
					var mat_name := m.resource_name.to_lower()

					# 0. Multicolor Gothic Stained-Glass Rose Windows & Lancets (keep jewel texture alive!)
					if "stainedglass" in mat_name or "rose" in mat_name:
						m.roughness = 0.22
						m.metallic = 0.14
						if not night_mode:
							m.albedo_color = Color(0.86, 0.84, 0.80)
							m.emission_enabled = true
							m.emission_texture = m.albedo_texture
							m.emission = Color(1.0, 0.92, 0.78)
							m.emission_energy_multiplier = 0.35
						else:
							m.albedo_color = Color(1.0, 0.96, 0.90)
							m.emission_enabled = true
							m.emission_texture = m.albedo_texture
							m.emission = Color(1.0, 0.90, 0.72)
							m.emission_energy_multiplier = 2.15
						mi.set_surface_override_material(s, m)
						continue

					# 0b. Hand-Pixeled Octopath Architectural Facades (preserve crisp artwork & glowing warm window emission mask!)
					if "facade" in mat_name:
						m.roughness = 0.72
						m.metallic_specular = 0.36
						m.albedo_color = Color(0.84, 0.80, 0.74)
						if m.emission_texture != null:
							m.emission_enabled = true
							m.emission = Color(1.0, 0.84, 0.52)
							m.emission_energy_multiplier = 1.15 if not night_mode else 2.25
						mi.set_surface_override_material(s, m)
						continue

					# 1. Realistic Day vs Night Windows & Lantern Glass ONLY (never tint wooden/iron posts!)
					var is_lamp_or_win: bool = (
						("window" in mat_name or "lampglass" in mat_name or "lanternglass" in mat_name or "glass" in mat_name or "glow" in mat_name or (m.emission_enabled and m.emission_energy_multiplier > 0.5))
						and not ("post" in mat_name or "pole" in mat_name or "wood" in mat_name or "iron" in mat_name or "potion" in mat_name or "water" in mat_name or "fire" in mat_name or "flame" in mat_name or "crystal" in mat_name)
					)
					if is_lamp_or_win:
						if "windowglass" in mat_name:
							# Quaternius CC0 recessed mullioned window glass with warm cozy candlelit interior glow!
							m.albedo_color = Color(0.96, 0.78, 0.42)
							m.roughness = 0.22
							m.metallic = 0.14
							m.emission_enabled = true
							m.emission = Color(1.0, 0.74, 0.30)
							m.emission_energy_multiplier = 0.85 if not night_mode else 2.20
						elif not night_mode and ("window" in mat_name):
							# Octopath II warm sunlit leaded glass with subtle cozy interior glow!
							m.albedo_color = Color(0.54, 0.42, 0.28)
							m.roughness = 0.22
							m.metallic = 0.28
							m.emission_enabled = true
							m.emission = Color(1.0, 0.72, 0.34)
							m.emission_energy_multiplier = 0.38
						elif not night_mode:
							# Practical street & bridge lanterns glow softly warm amber even in golden afternoon (Canalbrine style!)
							m.albedo_color = Color(1.0, 0.82, 0.48)
							m.emission_enabled = true
							m.emission = Color(1.0, 0.70, 0.30)
							m.emission_energy_multiplier = 1.45
						else:
							m.albedo_color = Color(1.0, 0.78, 0.42)
							m.emission_enabled = true
							m.emission = Color(1.0, 0.62, 0.22)
							m.emission_energy_multiplier = 2.05
					# 2. Deep weathered reflective fountain water (Octopath ink-teal!)
					elif "fountainwater" in mat_name or "water" in mat_name:
						m.albedo_color = Color(0.03, 0.14, 0.19)
						m.roughness = 0.14
						m.metallic = 0.10
						m.emission_enabled = night_mode
						m.emission = Color(0.14, 0.44, 0.56)
						m.emission_energy_multiplier = 0.42 if night_mode else 0.0
					# 3. Wind-swaying living foliage & crisp CC0 climbing ivy vines!
					elif "vine" in mat_name or "leaf" in mat_name or "bush" in mat_name or "foliage" in mat_name or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						if "vine" in mat_name:
							m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
							m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
							m.alpha_scissor_threshold = 0.45
							m.cull_mode = BaseMaterial3D.CULL_DISABLED
							m.roughness = 0.92
							m.albedo_color = m.albedo_color * Color(0.92, 0.94, 0.88)
							mi.set_surface_override_material(s, m)
							continue
						if m.albedo_texture != null:
							var wmat := ShaderMaterial.new()
							wmat.shader = load("res://shaders/hd2d_foliage_wind.gdshader")
							wmat.set_shader_parameter("albedo_tex", m.albedo_texture)
							wmat.set_shader_parameter("tint_color", m.albedo_color * Color(0.76, 0.78, 0.68))
							wmat.set_shader_parameter("wind_strength", 0.10 if "bush" in mat_name else 0.16)
							mi.set_surface_override_material(s, wmat)
							continue
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						m.alpha_scissor_threshold = 0.45
						m.cull_mode = BaseMaterial3D.CULL_DISABLED
						m.roughness = 0.94
						m.albedo_color = m.albedo_color * Color(0.76, 0.78, 0.68)
					# 4. Preserve genuine CC0 Quaternius & Kenney hand-crafted palettes cleanly (zero muddy darkening!)
					elif mat_name.begins_with("mi_") or "colormap" in mat_name or "cobblestone" in mat_name or "planks" in mat_name or "barrel" in mat_name or "details" in mat_name or "roof" == mat_name or "fence" == mat_name:
						m.roughness = max(m.roughness, 0.78)
						m.albedo_color = m.albedo_color * Color(0.96, 0.95, 0.92)
					# 5. Antique weathered patina for remaining custom landmarks
					else:
						if m.emission_energy_multiplier <= 0.1:
							if "stone" in mat_name or "brick" in mat_name or "flagstone" in mat_name or "cobble" in mat_name or "limestone" in mat_name:
								m.roughness = 0.68
								m.metallic_specular = 0.42
							else:
								m.roughness = max(m.roughness, 0.88)
						if "redbrick" in mat_name or "brick" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.80, 0.66, 0.56)
						elif "terracotta" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.92, 0.72, 0.56)
						elif "awning" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.76, 0.70, 0.62)
						elif "copper" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.68, 0.78, 0.72)
							m.roughness = 0.58
						elif "cream" in mat_name or "plaster" in mat_name or "ochre" in mat_name or "limestone" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.76, 0.70, 0.60)
						elif "slate" in mat_name or "roof" in mat_name:
							m.albedo_color = m.albedo_color * Color(0.74, 0.72, 0.68)
						else:
							m.albedo_color = m.albedo_color * Color(0.78, 0.74, 0.68)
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
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = use_triplanar
	mat.uv1_world_triplanar = use_triplanar
	mat.uv1_scale = uv_scale
	mat.albedo_color = Color(0.76, 0.71, 0.63)
	mat.roughness = 0.64
	mat.metallic_specular = 0.40
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var norm_path := tex_path.replace(".png", "_normal.png")
	if ResourceLoader.exists(norm_path):
		mat.normal_enabled = true
		mat.normal_texture = load(norm_path)
		mat.normal_scale = 0.62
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
	l.light_volumetric_fog_energy = 1.45
	l.omni_range = light_range
	l.omni_attenuation = 1.35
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
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/hd2d_sky.gdshader")
	if is_sanctum:
		sky_mat.set_shader_parameter("sky_mode", 2)
	elif not is_night:
		sky_mat.set_shader_parameter("sky_mode", 0)
	else:
		sky_mat.set_shader_parameter("sky_mode", 1)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	# TRUE OCTOPATH TRAVELER II CHIAROSCURO: Deep cool-slate shadow fill vs rich golden raking sunlight!
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if is_sanctum:
		env.ambient_light_color = Color(0.18, 0.26, 0.42)
		env.ambient_light_energy = 0.36
	elif not is_night:
		# Clean sunlit sky bounce so human-crafted CC0 architecture reads crisp & vivid (zero muddy black!)
		env.ambient_light_color = Color(0.40, 0.46, 0.58)
		env.ambient_light_energy = 0.45
	else:
		env.ambient_light_color = Color(0.16, 0.20, 0.36)
		env.ambient_light_energy = 0.38

	# Modern AgX filmic tonemapper calibrated for crisp sunlit HD-2D clarity
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.06 if not is_night else 1.16

	# Crisp Miniature-Diorama SSAO (grounds every stair, archway, shutter, crate & pixel sprite!)
	env.ssao_enabled = true
	env.ssao_radius = 1.65
	env.ssao_intensity = 2.40
	env.ssao_power = 1.85
	env.ssao_detail = 0.72
	env.ssao_horizon = 0.08
	env.ssao_light_affect = 0.36

	# Screen-Space Indirect Lighting
	env.ssil_enabled = true
	env.ssil_radius = 4.2
	env.ssil_intensity = 0.85
	env.ssil_sharpness = 0.90

	# Clean Daylight Air (subtle atmospheric depth without muddying crisp pixel art!)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 92.0
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_gi_inject = 1.05
	if is_sanctum:
		env.volumetric_fog_density = 0.022
		env.volumetric_fog_albedo = Color(0.28, 0.48, 0.62)
		env.volumetric_fog_emission = Color(0.03, 0.07, 0.11)
	elif not is_night:
		env.volumetric_fog_density = 0.0014
		env.volumetric_fog_albedo = Color(0.92, 0.95, 0.98)
		env.volumetric_fog_emission = Color(0.01, 0.01, 0.012)
	else:
		env.volumetric_fog_density = 0.016
		env.volumetric_fog_albedo = Color(0.32, 0.38, 0.58)
		env.volumetric_fog_emission = Color(0.02, 0.02, 0.05)

	# Restrained HD-2D Bloom (crisp pixel edges in daylight!)
	env.glow_enabled = true
	env.glow_intensity = 0.26 if (not is_night and not is_sanctum) else 0.72
	env.glow_strength = 0.74 if (not is_night and not is_sanctum) else 0.92
	env.glow_bloom = 0.10 if (not is_night and not is_sanctum) else 0.24
	env.glow_hdr_threshold = 0.96 if (not is_night and not is_sanctum) else 0.82
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if is_sanctum:
		env.fog_light_color = Color(0.11, 0.20, 0.30)
		env.fog_density = 0.014
	elif not is_night:
		env.fog_light_color = Color(0.68, 0.78, 0.90)
		env.fog_density = 0.0014
	else:
		env.fog_light_color = Color(0.12, 0.13, 0.22)
		env.fog_density = 0.012
	env.fog_light_energy = 0.94
	env.fog_sky_affect = 0.04 if not is_night else 0.48

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10 if not is_night else 1.14

	we.environment = env
	parent.add_child(we)

	# Lightweight ReflectionProbe so daytime leaded glass, fountains, copper roofs & river reflect real sky!
	var rp := ReflectionProbe.new()
	rp.name = "DioramaReflectionProbe"
	rp.position = Vector3(0.0, 12.0, 0.0)
	rp.size = Vector3(260.0, 60.0, 240.0)
	rp.intensity = 0.75
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	parent.add_child(rp)

	# Crisp Sunlit Diagonal Daylight Sun / Crisp Indigo Moonlight
	var sun := DirectionalLight3D.new()
	sun.name = "TwilightSun"
	if is_sanctum:
		sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
		sun.light_color = Color(0.66, 0.86, 1.0)
		sun.light_energy = 1.32
		sun.light_volumetric_fog_energy = 1.6
	elif not is_night:
		sun.rotation_degrees = Vector3(-34.0, -48.0, 0.0)
		sun.light_color = Color(1.0, 0.93, 0.80)
		sun.light_energy = 2.48
		sun.light_volumetric_fog_energy = 2.25
	else:
		sun.rotation_degrees = Vector3(-32.0, -44.0, 0.0)
		sun.light_color = Color(0.56, 0.68, 1.0)
		sun.light_energy = 0.96
		sun.light_volumetric_fog_energy = 1.50
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.shadow_blur = 0.65
	sun.directional_shadow_max_distance = 135.0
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


static func add_chimney_smoke(parent: Node3D, pos: Vector3, scale_mult: float = 1.0, tint: Color = Color(0.90, 0.88, 0.84, 0.44)) -> GPUParticles3D:
	"""Soft rising 3D billowing chimney smoke / steam plume for living miniature diorama towns."""
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 4.6
	p.preprocess = 3.5

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.18 * scale_mult
	pmat.direction = Vector3(0.35, 1.0, -0.15)
	pmat.spread = 14.0
	pmat.initial_velocity_min = 0.45 * scale_mult
	pmat.initial_velocity_max = 0.85 * scale_mult
	pmat.gravity = Vector3(0.18, 0.12, 0.0)
	pmat.scale_min = 0.65 * scale_mult
	pmat.scale_max = 1.55 * scale_mult
	var grad := Gradient.new()
	grad.set_color(0, Color(tint.r, tint.g, tint.b, 0.0))
	grad.add_point(0.18, tint)
	grad.add_point(0.68, Color(tint.r, tint.g, tint.b, tint.a * 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(tint.r, tint.g, tint.b, 0.0))
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	pmat.color_ramp = gtex
	p.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.85 * scale_mult, 0.85 * scale_mult)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/textures/particle_smoke_puff.png")
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.draw_pass_1 = quad

	parent.add_child(p)
	return p


static func add_ground_decal(parent: Node3D, pos: Vector3, size_xz: float, tex_path: String, rot_y_deg: float = 0.0, alpha: float = 0.82) -> Decal:
	"""Projects a native Godot 4 deferred Decal (moss, fallen leaves, dirt wear) onto 3D ground/plazas."""
	var d := Decal.new()
	d.position = pos
	d.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	d.size = Vector3(size_xz, 1.8, size_xz)
	d.texture_albedo = load(tex_path)
	d.albedo_mix = alpha
	d.upper_fade = 0.35
	d.lower_fade = 0.35
	parent.add_child(d)
	return d


static func add_sunbeam_shaft(parent: Node3D, pos: Vector3, height: float = 13.0, width: float = 3.2, col: Color = Color(1.0, 0.90, 0.68, 1.0)) -> MeshInstance3D:
	"""Soft feathered-edge diagonal golden god-ray light shaft (zero hard cylinder edges!)."""
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = width * 0.55
	cyl.bottom_radius = width * 1.15
	cyl.height = height
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/hd2d_sunbeam.gdshader")
	sm.set_shader_parameter("ray_color", col)
	sm.set_shader_parameter("intensity", 0.085)
	cyl.material = sm
	mi.mesh = cyl
	mi.position = pos + Vector3(0.0, height * 0.48 + 0.4, 0.0)
	mi.rotation_degrees = Vector3(14.0, 0.0, -26.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_lantern_string(parent: Node3D, p_start: Vector3, p_end: Vector3, num_bulbs: int = 7, sag: float = 0.95) -> Node3D:
	"""Octopath Traveler II Canalbrine-style overhead catenary festoon lantern string draped between buildings/lamps!"""
	var root := Node3D.new()
	root.name = "FestoonLanternString"
	parent.add_child(root)

	var wire_mat := StandardMaterial3D.new()
	wire_mat.albedo_color = Color(0.10, 0.09, 0.08)
	wire_mat.roughness = 0.92

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.88, 0.56)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.76, 0.34)
	bulb_mat.emission_energy_multiplier = 2.4

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.16, 0.14, 0.12)
	cap_mat.roughness = 0.75

	var steps := num_bulbs + 1
	var prev_pt := p_start
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var pt := p_start.lerp(p_end, t)
		pt.y -= sin(t * PI) * sag
		# Thin dark iron cable segment
		var seg_vec := pt - prev_pt
		var seg_len := seg_vec.length()
		if seg_len > 0.02:
			var wire := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.022
			cm.bottom_radius = 0.022
			cm.height = seg_len
			cm.radial_segments = 5
			cm.material = wire_mat
			wire.mesh = cm
			wire.position = (prev_pt + pt) * 0.5
			var up_dir := seg_vec.normalized()
			var right := up_dir.cross(Vector3.UP)
			if right.length() < 0.01:
				right = Vector3.RIGHT
			else:
				right = right.normalized()
			var fwd := right.cross(up_dir).normalized()
			wire.basis = Basis(right, up_dir, fwd)
			wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(wire)
		# Hanging miniature warm amber lantern bulb at interior nodes
		if i < steps:
			var bulb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12
			sm.height = 0.24
			sm.radial_segments = 8
			sm.rings = 5
			sm.material = bulb_mat
			bulb.mesh = sm
			bulb.position = pt + Vector3(0.0, -0.18, 0.0)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(bulb)

			var cap := MeshInstance3D.new()
			var capm := CylinderMesh.new()
			capm.top_radius = 0.05
			capm.bottom_radius = 0.13
			capm.height = 0.10
			capm.radial_segments = 6
			capm.material = cap_mat
			cap.mesh = capm
			cap.position = pt + Vector3(0.0, -0.06, 0.0)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(cap)
		prev_pt = pt

	# One central warm glow pool beneath the festoon string
	var mid := p_start.lerp(p_end, 0.5) + Vector3(0.0, -sag - 0.6, 0.0)
	add_warm_lantern_light(root, mid, Color(1.0, 0.78, 0.42), 2.2 if not GameManager.is_night else 3.6, 11.5)
	return root
