// Shared profiles. City windows see roofs and shop fronts. Village
// glass samples the coast or a forested ridge instead of a tower block.
uniform float reflection_region : hint_range(0.,2.)=.0;

float ridge_field(float x,float seed_value){
    float f=fract(x);
    float band=f*f*(3.-2.*f);
    float a=floor(x);
    return mix(noise21(vec2(a,seed_value)),noise21(vec2(a+1.,seed_value)),band);
}

vec3 rural_horizon(vec2 reflected_uv,float phase,float dusk,float blur){
    float x=reflected_uv.x+4.67*phase;
    float h=reflected_uv.y;
    float marine=step(1.5,reflection_region);
    float high=ridge_field(x*3.456,phase+.938);
    float valley=ridge_field(x*7.816,phase+.412);
    float peak=.071+.398*high+.083*valley;
    float crest=peak-.283*marine;
    float edge=.006+.236*blur;
    float ridge=1.-smoothstep(crest-edge,crest+edge,h);
    float altitude=smoothstep(.00,.767,h);
    float haze=smoothstep(.00,.31,h);
    vec3 sky=mix(vec3(.581,.653,.686),vec3(.177,.384,.576),altitude);
    vec3 stone=mix(vec3(.29,.389,.427),vec3(.116,.191,.217),haze);
    float snow=smoothstep(.34,.417,h+.067*valley)*(1.-marine);
    stone=mix(stone,vec3(.591,.647,.661),snow);
    stone+=.041*valley;
    vec3 result=mix(sky,stone,ridge);
    // Irregular tree line viewed through a softened, silvered pane.
    float planted=x*42.8;
    float height=noise21(vec2(floor(planted),phase));
    float canopy=(1.-abs(fract(planted)-.5)*1.9)*(.042+.052*height);
    float hill=.042+.089*valley+.063*high+canopy;
    hill-=marine*.163;
    float woods=1.-smoothstep(hill-edge,hill+edge,h);
    vec3 forest=mix(vec3(.044,.087,.063),vec3(.148,.201,.139),height);
    forest*=.687+.466*smoothstep(-.117,.219,h);
    result=mix(result,forest,.854*woods);
    if(marine>.5){
        float sea=1.-smoothstep(-.022,.017,h);
        float ripple=.5+.5*sin(416.*h+.27*sin(83.*x));
        float gleam=(1.-smoothstep(.001,.023,blur))*ripple*valley;
        vec3 water=mix(vec3(.031,.137,.151),vec3(.124,.322,.379),smoothstep(-.234,.0,h));
        result=mix(result,water+gleam*vec3(.082,.099,.101),.847*sea);
    }
    float foot=1.-smoothstep(-.173,.011,h);
    result=mix(result,vec3(.102,.109,.093),foot*.69);
    return result*(1.-.893*dusk)+vec3(.003,.008,.017)*dusk;
}

// A low-cost reflection layer for static storefronts and curtain walls.
// Project the view onto a distant plane, so the lit interior can remain
// steady while the reflected street drifts with the observer.
vec3 distant_street(vec3 sight,vec3 point,float phase,float dusk){
    vec3 s=normalize(sight);
    vec2 projection=vec2(s.x,-s.y)/max(.43,abs(s.z)+.42*abs(s.x));
    projection+=vec2(point.x+point.z,point.y)*.021;
    float blur=clamp(.4*length(fwidth(projection)),.002,.084);
    if(reflection_region>.5){return rural_horizon(projection,phase,dusk,blur);}
    float x=projection.x*4.318+phase*31.;
    float code=noise21(vec2(floor(x),phase+.993));
    float height=.035+.291*code+.148*step(.833,code);
    float sills=floor(projection.y*52.);
    float rooms=x*8.;
    vec2 q=fract(vec2(rooms,sills+projection.y*52.));
    float tower=1.-smoothstep(height-blur,height+blur,projection.y);
    float sun=smoothstep(.021,.649,projection.y);
    vec3 sky=mix(vec3(.542,.644,.669),vec3(.233,.441,.627),sun);
    float panel=max(1.-smoothstep(.341,.489,abs(q.x-.5)),.0)*max(.0,1.-smoothstep(.224,.493,abs(q.y-.5)));
    panel*=1.-smoothstep(.013,.083,blur);
    vec3 skyline=mix(vec3(.092,.123,.123),vec3(.269,.331,.354),code)*(.639+.358*panel);
    float lit=step(.839,noise21(vec2(floor(rooms),sills)));
    vec3 building_colour=skyline*(1.-.81*dusk)+vec3(.71,.434,.189)*panel*lit*dusk*.412;
    vec3 reflected=mix(sky*(1.-.891*dusk),building_colour,tower);
    float ground=1.-smoothstep(-.118,.033,projection.y);

    reflected=mix(reflected,vec3(.095,.104,.098)*(1.-.808*dusk),ground);
    // A nearer reflected verge has its own parallax. Only street-level
    // glass needs it. No scene capture, screen copy or secondary camera.
    float near_factor=(1.-smoothstep(324.,2116.,dot(sight,sight)))*(1.-smoothstep(7.,17.,point.y));
    if(near_factor>.04){
        vec2 verge=projection+vec2(point.x+point.z,point.y)*.041;
        float horizon=verge.y;
        if(horizon>-.16 && horizon<.742){
            float fade=near_factor*smoothstep(-.151,.014,horizon)*(1.-smoothstep(.569,.74,horizon));
            float lane=verge.x*1.624+phase*9.76;
            float key=noise21(vec2(floor(lane),phase));
            float pivot=fract(lane)-.392-.209*key;
            float drift=.066*(key-.43);
            vec2 dp=vec2(pivot*.615+drift*horizon,horizon-(.256+.182*key));
            float detail=1.-smoothstep(.004,.018,blur);
            float leaves=noise21(floor(verge*89.12));
            float clusters=noise21(floor(verge*26.913));
            float irregular=.061*(clusters-.5)+.043*(leaves-.5)*detail;
            float radius=.11+.089*key+irregular;
            float canopy=1.-smoothstep(radius-.031-blur,radius+.021+blur,length(dp*vec2(1.,1.21)));
            float stem=1.-smoothstep(.004,.009+blur,abs(dp.x));
            float branch=1.-smoothstep(.002,.006+blur,abs(abs(dp.x)-max(.0,dp.y+.154)*.469));
            float trunk_mask=max(stem,branch)*(1.-smoothstep(-.04,.011,dp.y));
            vec3 leaf_colour=mix(vec3(.037,.052,.036),vec3(.151,.202,.094),clusters);
            leaf_colour*=.841+.326*leaves;
            vec3 shade=mix(vec3(.04,.036,.022),leaf_colour,canopy);
            reflected=mix(reflected,shade*(1.-.849*dusk),max(trunk_mask,canopy)*fade*.816);
            // A short warm stripe across the pavement at a neighbour's sill.
            float store=1.-smoothstep(.014,.026+blur,abs(horizon-.077));
            store*=1.-smoothstep(.32,.39,abs(fract(lane*1.731)-.5));
            reflected+=store*vec3(.249,.128,.054)*fade*dusk*(1.-.71*trunk_mask);
        }
    }
    return reflected;
}
