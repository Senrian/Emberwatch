shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int finish=0;

void fragment() {
    vec3 raw=texture(grain,UV).rgb;
    float detail=1.-smoothstep(.005,.074,length(fwidth(UV)));
    float grey=dot(raw,vec3(.233,.609,.158));
    vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(1.934));
    if(finish==0){
        // Galvanised steel and old enamel. Deep ochre survives on the
        // areas where the factory finish has worn down to the steel.
        float bare=smoothstep(.22,.47,raw.r-raw.b)*detail;
        float luminance=mix(.374,grey,detail);
        vec3 paint=tint*(.596+.883*luminance);
        ALBEDO=mix(paint,raw*vec3(.44,.397,.32),bare*.49);
        ROUGHNESS=clamp(.663-.273*luminance+.234*bare,.24,.95);
        METALLIC=.336-.17*bare;
    }else if(finish==1){
        ALBEDO=tint*mix(vec3(.667,.537,.423),raw*1.82,detail);
        ROUGHNESS=.792;
    }else if(finish==2){
        ALBEDO=tint*mix(vec3(.518),raw*1.856,detail);
        ROUGHNESS=.931;
    }else{
        float thread=.954+.039*cos(237.*UV.x)*sin(172.*UV.y)*detail;
        ALBEDO=tint*thread*(.676+.541*grey);
        ROUGHNESS=.878;
    }
}
