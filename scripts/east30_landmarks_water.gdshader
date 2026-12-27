shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;
varying flat float cascade;

// The source UVs are in metres, so the wave spacing and widening rings
// stay centred on the end of the bamboo flume when a plot rotates.
float pool_hash(vec2 uv){
    vec3 p=fract(uv.xyx*vec3(.1059,.1367,.1643));
    p+=dot(p,p.zyx+29.78);
    return fract((p.x+p.y)*p.z);
}
float pool_noise(vec2 p){
    vec2 q=fract(p);
    q=q*q*(3.-2.*q);
    vec2 cell=floor(p);
    return mix(mix(pool_hash(cell),pool_hash(cell+vec2(1.,0.)),q.x),
               mix(pool_hash(cell+vec2(0.,1.)),pool_hash(cell+vec2(1.,1.)),q.x),q.y);
}
void vertex(){
    cascade=round(COLOR.r*16.);
}
void fragment(){
    float t=TIME;
    if(cascade>.5){
        float lane=1.-smoothstep(.27,.494,abs(UV.x-.5));
        float threads=pool_noise(vec2(UV.x*17.,UV.y*4.83-t*6.39));
        float sheen=.47+.53*threads;
        ALBEDO=vec3(.411,.751,.677)*sheen;
        EMISSION=vec3(.219,.243,.182)*sheen;
        ROUGHNESS=.232;
        ALPHA=lane*(.57+.43*threads);
    }else{
        vec2 delta=UV-vec2(-2.177,-4.648);
        float dist=length(delta);
        float height=pool_noise(UV*3.949+vec2(.24,-.28)*t);
        float low=pool_noise(UV*1.392+vec2(-.093,.17)*t);
        float detail=pool_noise(UV*12.616+vec2(.39,.08)*t);
        float ring=cos(dist*31.37-t*7.43)*exp(-dist*1.17);
        float whitewater=(1.-smoothstep(.0,.64,dist))*height;
        vec2 wave=vec2(height-.5,detail-.5)*vec2(.197,.118)+ring*.387*delta/(dist+.06);
        vec2 p=UV+wave*.328;
        vec2 offset=vec2(sin(9.215*p.x+2.173*p.y+t*.78),cos(8.281*p.y-1.347*p.x+t*1.36));
        wave+=offset*.042;
        wave+=vec2(sin(p.y*36.3+5.104*t+p.x*5.121),cos(11.3*p.y+2.217*t-p.x*4.138))*.019;
        wave+=vec2(cos(41.7*p.y-3.87*t+p.x*9.5),sin(p.y*21.4+3.13*t+p.x*12.19))*.017;
        NORMAL_MAP=vec3(.5+.519*wave,1.);
        float film=.117+low*.301+detail*.071;
        float caustic=1.-smoothstep(.003,.076,abs(height-.557+.191*(low-.51)+.061*detail));
        float shore=smoothstep(.64,1.016,length((UV+vec2(.0,1.8))/vec2(6.71,5.688)));
        vec3 colour=mix(vec3(.023,.167,.123),vec3(.182,.436,.334),film+.141*shore);
        colour+=caustic*(1.-shore)*.021+whitewater*.593;
        ALBEDO=colour;
        ROUGHNESS=.186+height*.159;
        SPECULAR=.437;
        EMISSION=colour*.076+vec3(.088*whitewater);
        ALPHA=clamp(.713+low*.211+whitewater,.0,.966);
    }
}
