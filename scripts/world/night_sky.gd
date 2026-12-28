extends Node3D
## Sky with nebula, stars and a ringed gas giant, plus fog and film-like colour.

const SKY_SHADER := """
shader_type sky;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float clouds(vec3 p) {
	float total = 0.0;
	float strength = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * strength;
		p *= 2.1;
		strength *= 0.5;
	}
	return total;
}

void sky() {
	vec3 d = EYEDIR;
	float a = clouds(d * 3.0);
	float b = clouds(d * 5.0 + vec3(7.0));
	vec3 color = vec3(0.004, 0.008, 0.02);
	color += vec3(0.03, 0.22, 0.30) * pow(a, 3.0);
	color += vec3(0.28, 0.07, 0.36) * pow(b, 4.0);
	float star = hash(floor(d * 220.0));
	color += vec3(step(0.995, star)) * (star - 0.995) * 260.0;

	// The gas giant and its rings.
	vec3 centre = normalize(vec3(0.55, 0.25, -0.8));
	vec3 right = normalize(cross(centre, vec3(0.25, 1.0, 0.0)));
	vec3 up = cross(right, centre);
	float radius = 0.13;
	if (dot(d, centre) > 0.0) {
		vec2 p = vec2(dot(d, right), dot(d, up)) / radius;
		float r = length(p);
		if (r < 1.0) {
			vec3 normal = vec3(p, sqrt(1.0 - r * r));
			float light = max(dot(normal, normalize(vec3(-0.6, 0.4, 0.5))), 0.0);
			float band = clouds(vec3(p.y * 6.0, p.x * 0.6, 1.0));
			vec3 surface = mix(vec3(0.08, 0.16, 0.35), vec3(0.75, 0.6, 0.5), band);
			color = surface * (light * 1.2 + 0.03);
		}
		color += vec3(0.1, 0.4, 0.7) * smoothstep(0.12, 0.0, abs(r - 1.0)) * 0.5;
		float ring = length(vec2(p.x, p.y * 3.8));
		if (ring > 1.35 && ring < 2.1 && (r > 1.0 || p.y < 0.0)) {
			float stripe = noise(vec3(ring * 22.0, 0.0, 0.0));
			color = mix(color, vec3(0.65, 0.58, 0.55), stripe * 0.7);
		}
	}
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
	environment.ambient_light_color = Color("5a6c99")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.95
	environment.glow_enabled = true
	environment.glow_bloom = 0.08
	environment.fog_enabled = true
	environment.fog_light_color = Color("1b2a4a")
	environment.fog_density = 0.0025
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-35, -40, 0)
	moon.light_color = Color("d6e6ff")
	moon.light_energy = 1.4
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
