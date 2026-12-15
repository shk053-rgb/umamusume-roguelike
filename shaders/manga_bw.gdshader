shader_type canvas_item;
// Black-and-white manga look for big story moments: turns what is behind this
// rect grey with a little screentone, but keeps one accent colour (e.g. Oguri's blue eyes).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 accent : source_color = vec4(0.24, 0.5, 0.95, 1.0);
uniform float tolerance = 0.35;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	g = smoothstep(0.06, 0.94, g);
	float tone = sin(FRAGCOORD.x * 1.6) * sin(FRAGCOORD.y * 1.6);
	g += tone * 0.07 * (1.0 - abs(g - 0.5) * 2.0);
	float sat = max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
	float hue_gap = distance(normalize(c + 0.001), normalize(accent.rgb + 0.001));
	float keep = (1.0 - smoothstep(tolerance * 0.5, tolerance, hue_gap)) * step(0.18, sat);
	COLOR = vec4(mix(vec3(g), c, keep), 1.0);
}
