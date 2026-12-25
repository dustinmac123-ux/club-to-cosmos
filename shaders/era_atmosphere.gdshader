shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int era_index = 0;
uniform float intensity : hint_range(0.0, 1.0) = 0.85;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vig = smoothstep(0.38, 0.92, dist);

	if (era_index == 0) {
		// Paleolithic: warm torchlight vignette + subtle cave-ochre grain
		float grain = (hash21(uv * 520.0 + floor(TIME * 8.0)) - 0.5) * 0.045;
		float torch = (1.0 - smoothstep(0.0, 0.65, length(uv - vec2(0.08, 0.72)))) * (0.09 + 0.03 * sin(TIME * 7.5));
		col += vec3(0.14, 0.06, 0.01) * torch * intensity;
		col = mix(col, col * vec3(1.06, 0.96, 0.84), 0.35 * intensity);
		col += vec3(grain) * intensity;
		col *= 1.0 - vig * 0.34 * intensity;
	} else if (era_index == 1) {
		// Bronze & Iron: radiant golden sunlight warmth + subtle desert bloom
		float sun_glow = 1.0 - smoothstep(0.0, 0.75, length(uv - vec2(0.5, 0.16)));
		col += vec3(0.12, 0.09, 0.02) * sun_glow * intensity;
		col = mix(col, col * vec3(1.07, 1.01, 0.88), 0.30 * intensity);
		col *= 1.0 - vig * 0.24 * intensity;
	} else if (era_index == 2) {
		// Arcane Medieval: gothic moonlit indigo tint + stained-glass contrast
		col = mix(col, pow(max(col, vec3(0.0)), vec3(1.06)) * vec3(0.94, 0.92, 1.12), 0.35 * intensity);
		float moon = 1.0 - smoothstep(0.0, 0.55, length(uv - vec2(0.24, 0.16)));
		col += vec3(0.04, 0.04, 0.10) * moon * intensity;
		col *= 1.0 - vig * 0.38 * intensity;
	} else if (era_index == 3) {
		// Industrial Atomic: copper-teal steampunk split grade + smoky vignette
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 shadows = vec3(0.76, 0.94, 0.96);
		vec3 highs = vec3(1.12, 0.94, 0.76);
		vec3 graded = col * mix(shadows, highs, clamp(lum * 1.25, 0.0, 1.0));
		col = mix(col, graded, 0.42 * intensity);
		float grain = (hash21(uv * 480.0 + floor(TIME * 12.0)) - 0.5) * 0.03;
		col += vec3(grain) * intensity;
		col *= 1.0 - vig * 0.34 * intensity;
	} else if (era_index == 4) {
		// Orbital Frontier: crisp cyan hard-sci-fi grade + subtle telemetry scanlines
		float scan = sin(uv.y * 420.0) * 0.018;
		col = mix(col, col * vec3(0.90, 1.03, 1.10), 0.28 * intensity);
		col -= vec3(scan) * intensity;
		col *= 1.0 - vig * 0.26 * intensity;
	} else {
		// Galactic Federation (Star Trek): subtle chromatic warp sheen + luminous scanlines
		float edge_ca = vig * 0.0028 * intensity;
		float r = texture(screen_tex, uv + vec2(edge_ca, 0.0)).r;
		float b = texture(screen_tex, uv - vec2(edge_ca, 0.0)).b;
		col = mix(col, vec3(r, col.g, b), 0.75);
		float scan = sin(uv.y * 360.0 - TIME * 2.5) * 0.015;
		col += vec3(0.02, 0.03, 0.06) * (1.0 - vig) * intensity;
		col -= vec3(scan) * intensity;
		col *= 1.0 - vig * 0.22 * intensity;
	}

	COLOR = vec4(col, 1.0);
}
