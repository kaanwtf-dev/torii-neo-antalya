// 8.4: recolours an NPC outfit atlas per person (NpcLook). COLOR = body-part mask from NpcLook._kind():
// r legs, g torso, b arms, a head; all zero = skin (face, hands, neck), at this person's tone. Everything else becomes a clean flat palette colour with a little of the atlas shading left in.
shader_type spatial;
uniform sampler2D tex : source_color, filter_nearest_mipmap;
uniform vec3 skin : source_color = vec3(.55, .36, .2);
uniform vec3 c_legs : source_color = vec3(.3);
uniform vec3 c_body : source_color = vec3(.5);
uniform vec3 c_arms : source_color = vec3(.5);
uniform vec3 c_hair : source_color = vec3(.1);
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec3 t = texture(tex, UV).rgb;
	vec3 g = pow(t, vec3(1.0 / 2.2));                 // judge colours in sRGB
	float l = dot(g, vec3(.3, .59, .11));
	float sk = clamp(1.0 - (COLOR.r + COLOR.g + COLOR.b + COLOR.a), 0.0, 1.0);   // NpcLook marks skin by place
	vec4 w = COLOR;
	vec3 cloth = c_legs * w.r + c_body * w.g + c_arms * w.b + c_hair * w.a;
	vec3 shade = cloth * clamp(.74 + l * .5, .78, 1.06);
	// 9.7.1: the face's own dark marks (eyes, brows, mouth line) stay readable: the darkest texels of the skin go deep brown
	vec3 sk_c = skin * clamp(.86 + (l - .55) * .5, .7, 1.04);
	sk_c = mix(sk_c, skin * vec3(.22, .17, .15), smoothstep(.40, .2, l) * .9);
	ALBEDO = mix(shade, sk_c, sk) * tint.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = .2;
}
