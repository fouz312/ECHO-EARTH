extends Node3D
## Starry sky, glow and moonlight. Reusable on any night-time world.

const SKY_SHADER := """
shader_type sky;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float cloud = sin(d.x * 3.0 + sin(d.y * 5.0)) * sin(d.z * 4.0 + d.y * 2.0);
	vec3 color = vec3(0.008, 0.015, 0.04);
	color += vec3(0.02, 0.09, 0.13) * max(cloud, 0.0);
	color += vec3(0.07, 0.02, 0.13) * max(-cloud, 0.0);
	float star = hash(floor(d * 180.0));
	color += vec3(step(0.996, star)) * (star - 0.996) * 250.0;
	COLOR = color;
}
"""


func _ready() -> void:
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var sky_material := ShaderMaterial.new()
	sky_material.shader = shader
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("6677bb")
	environment.ambient_light_energy = 0.9
	environment.glow_enabled = true
	environment.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-45, 35, 0)
	moon.light_color = Color("cfe4ff")
	moon.shadow_enabled = true
	add_child(moon)
