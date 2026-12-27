shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float dark : hint_range(0.,1.) = .0;
varying flat float seed;

float mist_hash(vec2 cell){
    vec3 p=fract(cell.xyx*vec3(.1239,.1113,.1433));
    p+=dot(p,p.zyx+24.638);
    return fract((p.x+p.y)*p.z);
}
float fog_noise(vec2 p){
    vec2 q=fract(p);
    q=q*q*(3.-2.*q);
    vec2 cell=floor(p);
    return mix(mix(mist_hash(cell),mist_hash(cell+vec2(1.,0.)),q.x),
               mix(mist_hash(cell+vec2(0.,1.)),mist_hash(cell+vec2(1.,1.)),q.x),q.y);
}
void vertex(){seed=round(COLOR.r*16.);}
void fragment(){
    float t=TIME;
    vec2 uv=UV;
    uv.y+=.073*sin(3.291*seed+TIME*.33+uv.x*3.117);
    float haze=1.-smoothstep(.163,.95,uv.y);
    float softness=smoothstep(.0,.154,uv.y)*(1.-smoothstep(.213,.495,abs(uv.x-.5)));
    vec2 p=vec2(uv.x*3.618+.217*sin(uv.y*3.67+t*.886+seed),uv.y*2.818);
    p+=vec2(seed*16.717+t*.248,-t*(.361+.021*seed));
    float drift=fog_noise(p);
    float blur=fog_noise(p*2.107+drift+vec2(.0,t*.219));
    float plume=smoothstep(.21,.841,.761*drift+.356*blur);
    float fade=smoothstep(.43,1.87,length(VERTEX))*(1.-smoothstep(38.,68.,length(VERTEX)));
    ALBEDO=mix(vec3(.836,.908,.859),vec3(.257,.312,.351),dark);
    ALPHA=clamp(.194*plume*softness*haze*fade,.0,.316);
}
