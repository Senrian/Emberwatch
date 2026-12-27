shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 pigment : source_color = vec4(.49, .17, .1, 1.);
uniform float rain : hint_range(0., 1.) = 0.;

void fragment() {
    // The shared planks are brown. Retain grain and bare knots, while a
    // real coat of pigment covers most of the underlying wood colour.
    vec3 bare = texture(timber, UV).rgb;
    float worn = texture(wear, UV).r;
    float grain = dot(bare, vec3(.213, .715, .072));
    // The common timber import may omit mipmaps. Keep backlit shutters
    // from sparkling once a pixel covers more than a centimetre of wood.
    float fine = 1. - smoothstep(.006, .049, length(fwidth(UV)));
    grain = mix(.081, grain, fine);
    bare = mix(vec3(.13, .08, .043), bare, fine);
    worn = mix(.655, worn, fine);
    float cover = .853 * smoothstep(.011, .057, grain);
    cover *= 1. - .7 * smoothstep(.709, .873, worn);
    vec3 washed = pigment.rgb * (.146 + 3.17 * grain);
    vec3 painted = mix(bare * .873, washed, cover);
    ALBEDO = painted * pow(COLOR.rgb, vec3(1.81)) * (1. - .153 * rain);
    NORMAL_MAP = texture(pores, UV).rgb;
    NORMAL_MAP_DEPTH = .915 * fine;
    ROUGHNESS = clamp((.27 + worn*.707)*(1. - .427*rain), .21, 1.);
}
