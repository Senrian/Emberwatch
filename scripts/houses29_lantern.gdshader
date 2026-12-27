shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night : hint_range(0,1)=0.0;
uniform float rain : hint_range(0,1)=0.0;
uniform int layer=0;
varying float household;
void vertex(){
    // Stable across angle and camera moves. Lanterns dim at different times.
    vec2 door=MODEL_MATRIX[3].xz;
    household=fract(sin(dot(door,vec2(.187,1.084)))*13.2);
    if(layer==5){
        float waist=sin(UV.x*3.14159)*sin(UV.y*3.14159);
        VERTEX.z+=waist*(.026+.048*rain)*sin(1.427*TIME+UV.x*2.478+UV.y*3.36);
    }else if(layer==4){
        float breeze=sin(1.86*TIME+household*17.2+UV.x*2.68+UV.y*3.43);
        float flapping=UV.y*UV.y*(.016+.036*rain);
        VERTEX.z+=flapping*(1.+breeze);
        VERTEX.x+=flapping*.59*sin(1.24*TIME+UV.y*2.);
    }
}
void fragment(){
    float dusk=smoothstep(.02+household*.19,.72+household*.16,night+rain*.1);
    float lamp=.992+.004*sin(TIME*3.82+household*7.2)+.004*sin(TIME*6.2+household*3.);
    vec3 tint=pow(COLOR.rgb,vec3(1.72));
    float nap=.954+.045*sin(UV.x*222.)*cos(UV.y*106.);
    float backlight=.8+.2*cos(UV.x*8.1+household*4.2)*cos(UV.y*4.7);
    ROUGHNESS=.86;
    if(layer==0){
        // Plank wall at the back of the recess. The shelves and curtains in
        // front of it are real meshes, not a painted view from the exterior.
        ALBEDO=tint*.253;
        EMISSION=tint*(.129+dusk*.99)*backlight*lamp;
    }else if(layer==1){
        ALBEDO=tint*.53*nap;
        EMISSION=tint*(.033+dusk*.39)*backlight;
    }else if(layer==2){
        ALBEDO=tint*.5;
        EMISSION=tint*(.224+dusk*3.2)*lamp;
        ROUGHNESS=.34;
    }else if(layer==5){
        vec2 f=abs(fract(UV*vec2(6.,8.)+.5)-vec2(.5));
        float hem=smoothstep(.0,.052,min(f.x,f.y));
        float stain=.837+.076*sin(15.*UV.x-11.*UV.y)*cos(17.*UV.y+31.*UV.x);
        float twill=.967+.033*cos(UV.x*721.)*sin(UV.y*947.);
        ALBEDO=tint*twill*stain*(.683+.317*hem)*(1.-rain*.152);
        ROUGHNESS=.838;
    }else if(layer==4){
        float linen=.92+.059*cos(UV.x*115.)*sin(UV.y*117.);
        ALBEDO=tint*linen*(.884-.189*rain);
        ROUGHNESS=.922;
    }else{
        ALBEDO=tint*.47*nap;
        EMISSION=tint*(.047+dusk*.63)*backlight;
    }
}
