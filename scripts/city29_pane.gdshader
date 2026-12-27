shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One fitted plane per apartment behind the original physical steel sash.
// COLOR encodes household variation, original lamp state and pane width.
uniform float dark : hint_range(0.,1.) = .0;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 incoming;
varying float room_width;

void vertex(){
    vec3 n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 right=vec3(n.z,0.,-n.x);
    vec3 ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
    room_width=max(.7,COLOR.b*3.0);
    incoming=vec3(dot(ray,right)/room_width,ray.y/1.96,-dot(ray,n)/3.06);
}

float rect(vec2 p,vec2 center,vec2 size,float aa){
    vec2 d=abs(p-center)-size;
    return 1.-smoothstep(-aa,aa,max(d.x,d.y));
}

void fragment(){
    vec2 uv=vec2(UV.x,1.-UV.y);
    vec2 seed=fract(COLOR.rr*vec2(41.13,23.71));
    float kind=floor(COLOR.r*5.);
    float power=max(COLOR.g,step(.79,seed.y)*smoothstep(.27,.78,dark));
    vec3 ray=incoming/max(.001,incoming.z);
    vec2 inv=1./max(abs(ray.xy),vec2(.0001));
    vec2 dist=mix(uv,vec2(1.)-uv,step(vec2(.0),ray.xy))*inv;
    float t=min(1.,min(dist.x,dist.y));
    vec3 hit=vec3(uv,0.)+ray*t;
    float aa=clamp(.63*length(fwidth(uv)),.003,.094);
    vec3 plaster=mix(vec3(.445,.387,.292),vec3(.324,.377,.371),seed.x);
    float detail=1.-smoothstep(.017,.074,aa);
    vec3 surface=texture(patina,uv*vec2(.721,1.271)+seed).rgb;
    float wall=step(.9999,t);
    float horizontal=1.-step(min(dist.x,1.),dist.y);
    vec3 room=plaster*(.79+.167*wall+.17*hit.y);
    room=mix(room,vec3(.522,.502,.421),horizontal*step(.5,hit.y));
    room=mix(room,vec3(.149,.124,.096),horizontal*step(hit.y,.5));
    room*=.606+.411*smoothstep(.0,.38,hit.z);
    // Recessed furniture. Tangential views stop at the side wall.
    vec2 back=uv+ray.xy*.805;
    float visible=smoothstep(.788,.818,t);
    if(kind<2.5){
        vec2 c=vec2(mix(.176,.807,seed.y),.335);
        float cupboard=rect(back,c,vec2(.184,.33),aa);
        float seam=rect(back,c,vec2(.008,.318),aa);
        float handle=rect(back,c,vec2(.024,.017),aa);
        room=mix(room,vec3(.147,.109,.078)-.057*seam+.131*handle,visible*cupboard);
    }else{
        float frame=rect(back,vec2(.546,.489),vec2(.201,.128),aa);
        float picture=rect(back,vec2(.546,.489),vec2(.177,.107),aa);
        room=mix(room,vec3(.147,.113,.09)+vec3(.14,.167,.159)*picture,frame*visible);
    }
    vec2 lamp=uv+ray.xy*.437;
    float lx=.386+.191*seed.x;
    float cord=rect(lamp,vec2(lx,.925),vec2(.005,.133),aa);
    float shade=rect(lamp,vec2(lx,.757),vec2(.128-.443*(lamp.y-.728),.044),aa);
    float exposed=smoothstep(.419,.449,t);
    room=mix(room,vec3(.068,.059,.046),cord*exposed);
    room=mix(room,vec3(.479,.343,.177)+vec3(.601,.476,.234)*power,shade*exposed);
    // Drapery sits close to the glass and pulls away at tie height.
    vec2 cloth=uv+ray.xy*.043;
    float gap=mix(.069,.279,seed.x);
    float fall=sin(3.14159*cloth.y);
    float cut=min(cloth.x,1.-cloth.x)-gap+.085*fall;
    float curtains=(1.-smoothstep(-aa,aa,cut))*step(.043,t);
    vec3 textile=mix(vec3(.631,.51,.369),vec3(.274,.332,.315),seed.y);
    float fold=sin(cloth.x*room_width*32.+3.2*fall);
    textile*=.882+detail*(.134*fold+.048*fold*fold);
    room=mix(room,textile,curtains);
    if(kind>3.5){
        float shutter=step(mix(.047,.801,seed.x),uv.y);
        float slat=.892+.104*detail*sin(uv.y*138.);
        room=mix(room,vec3(.221,.238,.217)*slat,shutter);
    }
    float facing=clamp(dot(NORMAL,VIEW),.0,1.);
    float fresnel=.051+.625*pow(1.-facing,3.);
    float grime=dot(surface,vec3(.273,.402,.325));
    float edges=smoothstep(.001,.061,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
    vec3 glass=vec3(.146,.22,.244)*(.37+.376*grime+.188*uv.y);
    vec3 light=mix(vec3(1.,.624,.317),vec3(.804,.865,.814),step(.828,seed.y));
    ALBEDO=mix(room*(.233+.039*grime),glass,fresnel+.241)*(.671+.329*edges);
    EMISSION=room*light*power*(.323+1.017*dark)*(.941-.808*fresnel);
    ROUGHNESS=.157+.067*grime+.073*(1.-edges);
    METALLIC=.176;
}
