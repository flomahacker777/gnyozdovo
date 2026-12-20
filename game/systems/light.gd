extends RefCounted

static func setup(g):
 var sun=g.sun
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=PanoramaSkyMaterial.new()
 sky.panorama=load("res://clouds.hdr")
 sky.energy_multiplier=.47
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_energy=.56
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.fog_enabled=true
 env.fog_sky_affect=.09
 env.fog_aerial_perspective=.19
 env.fog_height=1.1
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 env.glow_intensity=.21
 env.glow_hdr_threshold=1.18
 env.glow_bloom=.015
 env.glow_strength=.86
 env.fog_density=.0027
 env.fog_light_color=Color("bcc6ca")
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 g.get_world_3d().environment=env
 sun.rotation_degrees=Vector3(-47,-55,0)
 sun.light_energy=.39
 sun.light_angular_distance=2.
 sun.light_color=Color("fff1dc")
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=65
 g.add_child(sun)
