shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D dust : source_color,repeat_enable,filter_linear_mipmap;
uniform float dark : hint_range(0.,1.) = 0.;
varying vec3 ray;
varying vec3 coord;
varying vec2 wall;
varying flat float seed;
float noise21(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.31);
    return fract((q.x+q.y)*q.z);
}
#include "res://scripts/east29_structures_patina_glass.gdshaderinc"

void vertex(){
    coord=VERTEX;
    vec3 n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 incoming=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
    ray=vec3(dot(vec3(n.z,0.,-n.x),incoming),-incoming.y,-dot(n,incoming));
    seed=noise21(floor(MODEL_MATRIX[3].xz*.683));
    wall=vec2(abs(NORMAL.x)>.65 ? VERTEX.z : VERTEX.x,-VERTEX.y);
}

void fragment(){
    float fresnel=pow(clamp(1.-abs(dot(NORMAL,VIEW)),.0,1.),3.);
    float close=1.-smoothstep(18.,54.,length(VERTEX));
    vec3 street=distant_street(ray,coord,seed,dark);
    float front=FRONT_FACING ? 1. : .262;
    vec2 edge=min(UV,1.-UV);
    float rim=1.-smoothstep(.0,.034,min(edge.x,edge.y));
    float mist=.0;
    float wipe=.0;
    float droplet=.0;
    NORMAL_MAP=vec3(.5,.5,1.);
    if(close>.01){
        vec3 worn=texture(dust,wall*vec2(.347,.227)+seed).rgb;
        float streak=smoothstep(.129,.52,worn.r-worn.b);
        // Road spray gathers beneath the wipe line. The clear central
        // band preserves visibility of the keeper, counter and merchandise.
        float low=1.-smoothstep(.193,.521+.49*worn.g,coord.y);
        float run=smoothstep(.032,.446,worn.g-worn.b);
        droplet=close*clamp((.113+.881*low)*run*(.376+.714*streak),.0,.876);
        wipe=close*(1.-smoothstep(.04,.39,abs(coord.y-.931+.081*worn.b)));
        mist=close*(streak*.598+rim*.313+.184*low)+.21*droplet;
        mist*=1.-.391*wipe;
        NORMAL_MAP=vec3(.5+(.058*worn.r-.029)*droplet,.5-.044*droplet,1.);
    }
    float strength=front*(.369+.559*fresnel)*(1.-.37*mist);
    // Coppery reflection of the shop's own strip lights along the bead.
    float bead=edge.y<.016 ? rim*close : .0;
    float glint=bead*front*(.031+.038*dark);
    ALBEDO=mix(vec3(.134,.211,.208),vec3(.513,.513,.417),mist*.263);
    METALLIC=.339;
    ROUGHNESS=.127+.337*mist;
    EMISSION=strength*street+vec3(.967,.676,.339)*glint;
    ALPHA=clamp(.114+.16*rim+.143*mist+.047*droplet+front*(.181+.481*fresnel)*(1.-.348*dark),.0,.711);
}
