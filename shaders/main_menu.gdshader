shader_type canvas_item;

// Film moiré noir post-process for the Dick Noire main menu.
// Apply to a TextureRect / ColorRect covering the menu backdrop.

uniform float contrast : hint_range(0.0, 3.0) = 1.6;
uniform float brightness : hint_range(-1.0, 1.0) = -0.05;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.12;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.7;
uniform float moire_scale : hint_range(1.0, 200.0) = 60.0;
uniform float moire_strength : hint_range(0.0, 1.0) = 0.08;
uniform vec3 tint_shadow : source_color = vec3(0.02, 0.02, 0.05);
uniform vec3 tint_highlight : source_color = vec3(0.95, 0.93, 0.88);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);

	// Luminance
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));

	// Contrast / brightness
	lum = (lum - 0.5) * contrast + 0.5 + brightness;
	lum = clamp(lum, 0.0, 1.0);

	// Map to noir tint range (deep shadow -> paper highlight)
	vec3 noir = mix(tint_shadow, tint_highlight, lum);

	// Moiré interference fringe (shimmering hidden-truth motif)
	float m1 = sin(UV.x * moire_scale + UV.y * moire_scale * 0.7) * 0.5 + 0.5;
	float m2 = sin(UV.y * moire_scale * 1.3 - UV.x * moire_scale * 0.4) * 0.5 + 0.5;
	float moire = m1 * m2;
	noir = mix(noir, noir * (0.85 + 0.15 * moire), moire_strength);

	// Film grain
	float grain = hash(UV * 1000.0 + vec2(TIME * 12.0)) - 0.5;
	noir += grain * grain_amount;

	// Vignette (crime-scene spotlight)
	vec2 c = UV - 0.5;
	float vig = 1.0 - smoothstep(0.25, 0.85, length(c) * 1.5);
	noir *= mix(1.0, vig, vignette_strength);

	COLOR = vec4(clamp(noir, 0.0, 1.0), col.a);
}
