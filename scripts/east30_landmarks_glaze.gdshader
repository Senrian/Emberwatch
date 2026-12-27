shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Pigment beneath a smooth feldspar glaze. The polar UVs come from the
// wheel, so the bands stay concentric even on a vase with a flaring neck.
varying flat float technique;

float random_cell(vec2 p){
    vec3 k=fract(vec3(p.xyx)*vec3(.1067,.1137,.1471));
    k+=dot(k,k.zxy+17.417);
    return fract((k.x+k.y)*k.z);
}
float stipple(vec2 p){
    vec2 id=floor(p);
    vec2 q=fract(p);
    q=q*q*(3.-2.*q);
    return mix(mix(random_cell(id),random_cell(id+vec2(1.,0.)),q.x),
               mix(random_cell(id+vec2(0.,1.)),random_cell(id+vec2(1.,1.)),q.x),q.y);
}
float ink_line(float delta,float width,float aa){
    return 1.-smoothstep(max(.0,width-aa),width+aa,abs(delta));
}
float blade(vec2 p,vec2 direction,float breadth,float aa){
    float t=clamp(dot(p,direction)/dot(direction,direction),.0,1.);
    float offset=length(p-t*direction);
    float envelope=pow(max(.0,sin(3.14159*t)),.739);
    float a=ink_line(offset,envelope*breadth,aa);
    return a*(.91-.45*ink_line(offset,.004,aa));
}
float lotus(vec2 p,float aa){
    // Eight hooked petals and eight painted veins around the seed disk.
    float a=atan(p.y,p.x+.000001);
    float r=length(p);
    float petal=.5+.5*cos(8.*a);
    float extent=.135+.083*pow(petal,.61);
    float outline=ink_line(r-extent,.012,aa);
    float inside=1.-smoothstep(extent-aa,extent+aa,r);
    float vein=ink_line(petal-.995,.037,aa*1.287);
    float result=max(outline,inside*(.17+.43*vein));
    extent=.094+.035*(1.-petal);
    result=max(result,ink_line(r-extent,.009,aa));
    result+=.68*ink_line(r,.057,aa);
    return min(1.,result);
}
float branch(vec2 p,float aa){
    float winding=.218*sin(6.283185*p.x);
    float ink=ink_line(p.y-winding,.011,aa);
    vec2 q=p-vec2(.234,.216);
    ink=max(ink,blade(q,vec2(.171,.136),.049,aa));
    ink=max(ink,blade(q,vec2(.157,-.102),.052,aa));
    q=p+vec2(.26,.22);
    ink=max(ink,blade(q,vec2(-.147,-.17),.048,aa));
    ink=max(ink,blade(q,vec2(-.182,.069),.068,aa));
    return max(ink,lotus(p,aa));
}

float river(vec2 p,float aa){
    // Three brush-wash mountain silhouettes, two cloud gaps and low reeds.
    float hue=.0;
    for(int i=0;i<3;i++){
        float seed=float(i);
        float folded=.5+.5*sin(p.x*6.28318+seed*3.2);
        float ridge=.251-.196*seed+.18*folded-.11*abs(cos(12.566*p.x+seed));
        ridge+=.051*sin(31.416*p.x-3.*seed)+.027*sin(69.115*p.x+seed);
        float fade=1.-smoothstep(ridge-aa,ridge+aa,p.y);
        hue=mix(hue,.264+.224*seed,fade*smoothstep(-.269,-.176,p.y));
        hue=max(hue,ink_line(p.y-ridge,.007,aa)*(.417+.153*seed));
    }
    float ripples=ink_line(fract((p.y+.009*sin(25.13*p.x))*25.)-.5,.085,.031+aa*19.);
    float pool=1.-smoothstep(-.32,-.189,p.y);
    hue+=ripples*pool*step(.06,sin(11.*floor(p.y*25.)+p.x*18.849))* .53;
    vec2 sun=vec2(fract(p.x-.206)-.5,p.y-.37);
    return max(hue,.744*ink_line(length(sun),.058,aa));
}
float river_scroll(vec2 uv,float aa){
    // A single continuous river scene spanning sixteen ceramic panels.
    // The near bank, the roofs, ripples and birds all share the same horizon.
    vec2 p=vec2(uv.x*4.218,uv.y);
    float field=.0;
    float x=p.x;
    float y=p.y;
    vec2 sun=p-vec2(1.187,.811);
    field=.664*ink_line(length(sun),.061,aa);
    float haze=stipple(p*vec2(7.11,51.21));
    for(int i=0;i<4;i++){
        float depth=float(i);
        float k=x+depth*.917;
        float h=.583-.091*depth+.23*abs(x/2.109-1.);
        h+=.097*sin(k*6.132)+.081*sin(k*11.17)+.038*sin(k*27.81);
        h+=.103*stipple(vec2(k*26.17,depth+6.11))+.029*stipple(vec2(k*168.1,depth+11.83));
        float edge=1.-smoothstep(h-aa,h+aa,y);
        float wash=.224+.174*depth+.127*haze;
        wash*=.621+.163*stipple(p*vec2(92.1,7.73))+smoothstep(.0,.067,.078-h+y)*.422;
        field=mix(field,wash,edge);
        field=max(field,(.247+.193*depth)*ink_line(y-h,.0038,aa));
        float mist=.351+.068*(3.-depth)-.019*sin(x*5.831+depth);
        field*=.44+.56*smoothstep(.01,.059,abs(y-mist)+haze*.022);
    }
    float bank=.319+.069*cos(2.984*x+.19)+.023*sin(x*9.313);
    float ripples=.237*ink_line(fract((y+.0017*sin(x*15.11))*53.14)-.5,.097,aa*23.);
    ripples*=smoothstep(.25,.79,stipple(vec2(x*7.2,floor(53.14*y))));
    field=mix(ripples+.048,field,smoothstep(bank-aa,bank+aa,y));
    field=max(field,.91*ink_line(bank-y,.0029,aa));
    // Narrow ferry and reflection.
    vec2 boat=p-vec2(2.63,.142);
    float hull=.078*boat.x*boat.x+.073*pow(abs(boat.x)*3.07,6.);
    field=max(field,.862*ink_line(boat.y-hull,.018,aa)*step(abs(boat.x),.296));
    float shelter=length((boat-vec2(-.041,.009))*vec2(.57,1.));
    field=max(field,.61*ink_line(shelter,.076,aa)*step(.014,boat.y));
    field=max(field,.896*ink_line(boat.y-boat.x*.468-.133,.004,aa)*step(abs(boat.x+.237),.161));
    field=max(field,.34*ink_line(boat.y+.034+.002*sin(boat.x*52.),.005,aa)*step(abs(boat.x),.273));
    // Curved tiled roofs of a five-storey pagoda in the foothills.
    vec2 pagoda=p-vec2(.617,.379);
    for(int j=0;j<5;j++){
        float t=float(j);
        float dy=pagoda.y-t*.079;
        float halfspan=.146-.016*t;
        float u=abs(pagoda.x)/halfspan;
        float eave=.081-.027*sin(u*2.91);
        float wall=step(u,.447)*step(abs(dy-.025),.039);
        float roof=ink_line(dy-eave,.024-.013*u,aa)*step(u,1.);
        field=max(field,.937*max(wall,roof));
        field-=.571*ink_line(u,.074,aa)*step(abs(dy-.021),.017);
    }
    field=max(field,.918*ink_line(pagoda.x,.005,aa)*step(abs(pagoda.y-.413),.067));
    for(int j=0;j<5;j++){
        float t=float(j);
        vec2 bird=p-vec2(2.43+.163*t,.786+.042*sin(t*2.14)+.019*t);
        float spread=.041+.017*sin(t*3.62);
        float wing=.032*sin(abs(bird.x)*1.843/spread);
        field=max(field,.791*ink_line(bird.y-wing,.0039,aa)*step(abs(bird.x),spread));
    }
    return clamp(field,.018,.995);
}
void vertex(){
    technique=round(COLOR.r*16.);
}
void fragment(){
    float mode=technique;
    float sheet=step(4.51,mode);
    vec2 uv=UV;
    float aa=clamp(.387*length(fwidth(UV)),.00073,.035);
    float grain=stipple(uv*vec2(241.,83.));
    float bleed=stipple(uv*vec2(71.,33.));
    uv+=vec2(.0014,.004)*(bleed-.5);
    float y=uv.y;
    float ink=.0;
    vec3 body=vec3(.813,.855,.856);
    vec3 blue=vec3(.018,.079,.245);
    vec2 p=vec2(fract(uv.x*6.+.5)-.5,(y-.46)*1.537);
    float soft=aa*2.342;
    if(mode<.5)p.y=(y-.462)*2.743;
    if(mode>5.5){
        ink=river_scroll(uv,aa*1.727);
        blue=vec3(.013,.046,.137);
    }else if(sheet>.5){
        p=vec2(fract(uv.x+.5)-.5,uv.y-.5);
        ink=branch(p,soft)*.937;
        ink=max(ink,ink_line(abs(p.y)-.392,.006,soft));
        ink=max(ink,ink_line(abs(p.y)-.412,.003,soft));
    }else{
        // Foot line, nested neck rings, repeating lotus-petal border.
        float edge=min(abs(y-.076),abs(y-.93));
        ink=max(ink,ink_line(edge,.006,aa));
        ink=max(ink,.832*ink_line(edge-.018,.003,aa));
        float scale=fract(uv.x*22.);
        float crest=.127+.082*pow(max(.0,sin(scale*3.14159)),.613);
        ink=max(ink,ink_line(y-crest,.006,aa));
        ink=max(ink,ink_line(y-crest+.021,.004,aa));
        ink=max(ink,ink_line(y-.748,.009,aa));
        ink=max(ink,.88*ink_line(y-.793-.019*cos(uv.x*100.531),.006,aa));
        ink=max(ink,ink_line(y-.837,.004,aa));
        if(abs(y-.465)<.254){
            if(mode<.5 || mode>3.5){
                ink=max(ink,branch(p,soft));
                if(mode<.5){
                    // Drooping tassels and pointed leaves on the shoulder.
                    vec2 leaf=vec2(fract(uv.x*17.+.5)-.5,(y-.634)*4.472);
                    float taper=.289*max(.0,sin((leaf.y+.391)*3.91));
                    float tendril=ink_line(abs(leaf.x)-taper,.031,soft*1.74);
                    tendril=max(tendril,.596*ink_line(leaf.x,.026,soft*1.74));
                    ink=max(ink,.801*tendril*step(abs(leaf.y),.387));
                    vec2 curl=(vec2(fract(p.x+.015)-.5,p.y+.316));
                    ink=max(ink,.834*lotus(curl*1.736,soft*1.43));
                    ink=max(ink,.784*ink_line(p.y+.561+.056*cos(6.283*p.x),.014,soft));
                }
            }else if(mode<1.5){
                ink=max(ink,river(vec2(uv.x*3.,p.y*1.416),soft));
            }else if(mode<2.5){
                body=vec3(.247,.483,.431);
                blue=vec3(.087,.243,.196);
                ink=max(ink,.619*lotus(p,soft));
            }else{
                ink=max(ink,.473*ink_line(length(p)-.221,.013,soft));
                ink=max(ink,.811*branch(p*1.53,soft));
            }
        }
        if(mode>1.5 && mode<2.5){
            body=vec3(.247,.483,.431);
            blue=vec3(.087,.243,.196);
        }
        if(mode>3.5){
            blue=vec3(.791,.694,.46);
            body=vec3(.026,.089,.187);
        }
    }
    float lod=1.-smoothstep(.017,.047,aa);
    float coverage=clamp(ink*(.714+.419*bleed+.147*grain),.0,1.);
    vec3 color=mix(body,blue,coverage);
    color=mix(mix(body,blue,.16),color,lod);
    color*=.96+.047*grain;
    float flecks=smoothstep(.941,.982,grain)*lod;
    color=mix(color,vec3(.137,.095,.054),flecks*.429);
    ALBEDO=color;
    ROUGHNESS=.223+.047*bleed+.053*coverage;
    METALLIC=.015;
    CLEARCOAT=.438;
    CLEARCOAT_ROUGHNESS=.257;
    EMISSION=color*.09;
}
