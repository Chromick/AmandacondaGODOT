shader_type spatial;
render_mode unshaded, blend_mix, cull_back;

// Hadouken projectile: green, faceted/pixelated, emissive so the project
// environment glow picks up a halo. The quantized normal gives a low-poly /
// pixel look without needing a texture.
uniform vec3 glow_color : source_color = vec3(0.12, 1.0, 0.32);
uniform float facets = 6.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	n = floor(n * facets) / facets;
	float h = hash(n * 19.0 + 0.37);
	vec3 col = glow_color * (0.72 + 0.42 * h);
	col *= 0.72 + 0.5 * (n.y * 0.5 + 0.5);
	ALBEDO = col;
	EMISSION = col * 2.4;
	ALPHA = 1.0;
}