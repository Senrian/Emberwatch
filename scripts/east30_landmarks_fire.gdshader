shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Three offset wisps of flame sit behind the mouth of the arch.
// Keep all noise in kiln-local space so the fire survives origin shifts.
uniform float heat : hint_range(0.,1.)=.63;
varying flat float layer;

float coal_hash(vec2 cell){
    vec3 p=fract(cell.xyx*vec3(.1019,.1113,.1643));
    p+=dot(p,p.zyx+28.15);
    return fract((p.x+p.y)*p.z);
}
float turbulence(vec2 p){
    vec2 q=fract(p);
    q=q*q*(3.-2.*q);
    vec2 cell=floor(p);
    return mix(mix(coal_hash(cell),coal_hash(cell+vec2(1.,0.)),q.x),
               mix(coal_hash(cell+vec2(0.,1.)),coal_hash(cell+vec2(1.,1.)),q.x),q.y);
}
void vertex(){layer=round(COLOR.r*16.);}
void fragment(){
    vec2 p=UV;
    float x=p.x-.5;
    float t=TIME*(1.31+.739*heat+.082*layer);
    float vent=1.-smoothstep(.371,.498,abs(x));
    float depth=.742+.166*layer;
    float fuel=.119+.811*heat;
    float y=p.y/(fuel*max(.127,depth));
    vec2 coord=vec2(p.x*7.4+layer*13.138,y*2.724-t);
    float drift=turbulence(coord*.561+.227*layer);
    coord.x+=(drift-.5)*1.379+.263*sin(2.17*t+7.*x);
    float tongue=turbulence(coord);
    float flicker=turbulence(coord*2.782-vec2(.01,t*1.351));
    float fine=turbulence(coord*6.613+vec2(.0,t*.223));
    float shape=.784*tongue+.393*drift+.192*flicker+.081*fine;
    float plume=(shape-y*.914-.246-abs(x)*.414)*vent;
    float orange=smoothstep(.018,.237,plume);
    float yellow=smoothstep(.203,.502,plume);
    float core=smoothstep(.434,.812,plume);
    float ash=(1.-smoothstep(.0,.13,p.y))*vent;
    vec2 sparks=vec2(x*34.+.73*sin(p.y*7.+t),p.y*11.17-t*3.1);
    float source=coal_hash(floor(sparks));
    float spark=(1.-smoothstep(.03,.148,length(fract(sparks)-.5)))*step(.962,source)*vent;
    float fade=1.-smoothstep(.83,.987,p.y);
    float amount=clamp(max(orange+ash*.774,spark*.854)*fade,.0,.947);
    vec3 col=mix(vec3(1.531,.068,.007),vec3(3.427,1.035,.074),yellow);
    col=mix(col,vec3(4.177,2.91,.79),core);
    col+=spark*vec3(2.17,.914,.146);
    ALBEDO=col*(.758+.581*heat);
    ALPHA=amount*(.176+.824*smoothstep(.0,.297,heat));
}
