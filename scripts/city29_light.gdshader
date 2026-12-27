shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float dark : hint_range(0.,1.) = .0;
uniform int layer = 0;
uniform float health : hint_range(0.,1.) = 1.;
uniform float alarm : hint_range(0.,1.) = 0.;
void fragment(){
    vec3 tint=pow(COLOR.rgb,vec3(1.82));
    float glow=.824+.132*cos(UV.y*7.48+UV.x*2.);
    float energy=.319+2.59*dark;
    if(layer==1){
        glow=.8+.18*cos(9.4*UV.x)*cos(6.27*UV.y);
        energy=.042+.604*dark;
    }else if(layer==2){
        energy=.417+dark*1.29;
    }else if(layer==3){
        tint=mix(tint,vec3(1.,.107,.035),alarm);
        float pulse=.5+.5*sin(TIME*6.381);
        energy=.571+dark*1.45+alarm*pulse*2.051;
    }else if(layer==4){
        // Twelve phosphor bars show local command-centre integrity.
        float column=UV.x*12.;
        float active=step(floor(column)+.5,health*12.);
        tint=mix(vec3(1.,.108,.023),vec3(.131,.894,.53),smoothstep(.15,.82,health));
        tint*=mix(.067,1.,active)*step(.145,fract(column));
        energy=.881+1.197*dark;
    }
    ALBEDO=tint*.52;
    EMISSION=tint*glow*energy;
    ROUGHNESS=.414;
}
