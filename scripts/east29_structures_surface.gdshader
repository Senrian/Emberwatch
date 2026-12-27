shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Fired porcelain, aluminium, stucco and glass share one opaque surface.
// The native ArrayMesh contains an eight-bit finish index in COLOR.a.
uniform sampler2D masonry : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D brickwork : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D stucco : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D steel : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float dark : hint_range(.0,1.) = .0;
varying flat float finish_id;
varying flat float building;
varying flat float choice;
varying vec3 ray;
varying vec3 coord;
varying vec2 edge_uv;
varying vec3 weather;

float noise21(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    a+=dot(a,a.yzx+33.31);
    return fract((a.x+a.y)*a.z);
}
float rect_mask(vec2 v,vec2 half_extent,float edge){
    vec2 delta=abs(v)-half_extent;
    return 1.-smoothstep(-edge,edge,max(delta.x,delta.y));
}

// The 50 mm painted lines share a single depth with the timber.
// Analytic coverage keeps diagonal lines and curves continuous at eye level.
vec3 court_paint(vec2 world,vec3 timber){
    vec2 p=abs(world);
    vec2 ring=vec2(12.425-p.x,p.y);
    float r=length(ring);
    float aa=clamp(.34*length(fwidth(world)),.003,.173);
    float line=min(abs(p.x-14.),abs(p.y-7.5));
    line=min(line,min(p.x,abs(length(p)-1.8)));
    float lane=max(8.21-p.x,p.y-2.445);
    line=min(line,abs(lane));
    float three=ring.x<1.382 ? abs(p.y-6.607) : abs(r-6.75);
    float restricted=ring.x<.0 ? abs(p.y-1.25)+max(.0,-.38-ring.x) : abs(r-1.25);
    line=min(line,min(three,restricted));
    vec2 alley=vec2(p.x-8.21,p.y);
    float semicircle=abs(length(alley)-1.792);
    if(alley.x>.0 && semicircle<.23){
        float dashed=fract(atan(p.y,alley.x)*3.1830989);
        semicircle=max(semicircle,(dashed-.52)*.498);
    }
    line=min(line,semicircle);
    float interval=ring.x-.171;
    float tick=abs(fract(interval/.929+.5)-.5)*.929;
    if(interval>.632 && interval<1.19){tick-=.118;}
    if(interval>-.097 && interval<2.88){line=min(line,max(tick,abs(p.y-2.549)-.087));}
    float width=max(.026,min(.049,aa*.817));
    float coverage=(1.-smoothstep(width-aa,width+aa,line))*clamp(.04/width,.72,1.);
    vec3 base=mix(timber,vec3(.352,.067,.04)*(.71+.592*timber.g),1.-smoothstep(-aa,aa,lane));
    return mix(base,vec3(.899,.832,.704),coverage);
}

#include "res://scripts/east29_structures_patina_glass.gdshaderinc"

void vertex(){
    choice=INSTANCE_CUSTOM.x;
    finish_id=floor(COLOR.a*32.+.5);
    building=noise21(floor(MODEL_MATRIX[3].xz*.683));
    vec3 n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 right=vec3(n.z,0.,-n.x);
    vec3 incoming=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
    ray=vec3(dot(right,incoming),-incoming.y,-dot(n,incoming));
    coord=VERTEX;
    float code=round(COLOR.a*255.)-floor(finish_id*255./32.+.5);
    edge_uv=vec2(step(.5,code)-step(2.5,code),step(1.5,code));
    if(finish_id>31.5){edge_uv=UV;}
    vec2 planar=abs(NORMAL.y)>.72 ? VERTEX.xz : vec2(abs(NORMAL.x)>.716 ? VERTEX.z : VERTEX.x,-VERTEX.y);
    weather=vec3(planar,abs(NORMAL.y));
}

void fragment(){
    int mode=int(finish_id);
    vec3 tint=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.026));
    float dist=length(VERTEX);
    float detail=1.-smoothstep(44.,141.,dist);
    float variation=.817+.173*building;
    vec2 relief=vec2(0.);
    vec3 rgb=tint*variation;
    vec3 glow=vec3(.0);
    float rough=.764;
    float metal=.0;
    float occlusion=1.;
    if(mode==18){
        // Laminated vehicle glass is opaque in the shared street mesh.
        // A separate transparent material renders walk-through shop windows.
        vec2 uv=UV;
        vec2 border=.5-abs(uv-.5);
        float inside=min(border.x,border.y);
        float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
        float rubber=1.-smoothstep(.002,.033,inside);
        vec3 glass=tint*.367;
        if(dist<77.){
            vec2 parallax=ray.xy/max(.481,ray.z);
            vec2 rear=uv+parallax*.223;
            float rest_x=abs(abs(rear.x-.5)-.283);
            float back=rect_mask(vec2(rest_x,rear.y-.777),vec2(.148,.286),.061);
            float rest=rect_mask(vec2(rest_x,rear.y-.389),vec2(.102,.096),.041);
            float dash=smoothstep(.761,.881,uv.y+parallax.y*.044);
            vec3 interior=mix(vec3(.037,.062,.068),vec3(.013,.015,.018),max(max(back,rest),dash));
            vec3 reflected=distant_street(ray+vec3(.0,-.197,.0),coord,building,dark);
            float streak=texture(steel,weather.xy*vec2(1.136,.441)).g;
            float fog=clamp(.379-.637*streak,.0,.28)*(.347+rubber);
            glass=mix(interior,reflected,.184+.426*fresnel);
            glass+=vec3(.009,.031,.034);
            glass=mix(glass,vec3(.256,.243,.227),fog);
        }
        rgb=mix(glass,vec3(.024,.023,.021),rubber);
        rough=.192+.361*rubber;
        metal=.413-.348*rubber;
    }else if(mode==7 || mode==8 || mode==9 || mode==17 || mode==21){
        // Large walls retain a window rhythm in the skyline. The nearby
        // projection follows the viewer into the same unit behind a sash.
        vec2 id=floor(UV);
        vec2 cell=fract(UV);
        vec2 q=cell-.5;
        float aa=clamp(.62*length(fwidth(UV)),.003,.178);
        float home=noise21(id+floor(building*26.)+vec2(52.,19.));
        float occupied=step(.886-.209*dark,home);
        float tenant=noise21(id.yx+floor(building*34.)+vec2(17.,8.));
        bool office=mode==9;
        bool loggia=mode==21;
        vec2 size=mode==8 ? vec2(.331,.313) : (office ? vec2(.481,.455) : vec2(.494));
        float glass=rect_mask(q,size,aa);
        vec2 uv=q/(2.*size)+.5;
        vec2 center=abs(uv-.5);
        float vertical=1.-smoothstep(.007,.011+aa,center.x);
        float horizontal=1.-smoothstep(.008,.011+aa,abs(uv.y-.283));
        float trim=office ? .0 : max(vertical,horizontal);
        vec3 colour=office ? mix(vec3(.109,.192,.249),tint*.937,.618) : vec3(.105,.149,.157);
        colour*=.627+.295*home+.16*uv.y;
        vec3 light=mix(vec3(1.,.584,.211),vec3(.755,.854,.773),step(.565,noise21(id+9.7)));
        if(office){light=vec3(.623,.731,.764);}
        float energy=.104+1.128*dark;
        float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
        vec3 interior=vec3(.917);
        if(dist<182. && glass>.036){
            vec2 direction=ray.xy/max(.017,ray.z);
            vec2 wall_dist=mix(uv,1.-uv,step(vec2(.0),direction))/max(abs(direction),vec2(.001));
            float depth=min(1.,min(wall_dist.x,wall_dist.y));
            vec2 wall=uv+direction*depth;
            float top=step(wall.y,.004);
            float floor_hit=step(.996,wall.y);
            float sill=1.-smoothstep(.002,.094,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
            interior=vec3(.586,.533,.466)*(.684+.49*depth+.267*top-.408*floor_hit);
            vec2 front=uv+direction*.068;
            float gathered=mix(.05,.313,noise21(id+building));
            float fabric=1.-smoothstep(gathered-aa,gathered+aa,min(front.x,1.-front.x)+.057*sin(front.y*3.142));
            float ripple=cos(59.13*front.x+2.17*sin(3.142*front.y));
            vec3 linen=mix(vec3(.518,.336,.223),vec3(.489,.542,.536),noise21(id+6.17));
            vec2 rear=uv+direction*.704;
            float cupboard_x=mix(.231,.797,step(.859,tenant));
            float cabinet=rect_mask(rear-vec2(cupboard_x,.795),vec2(.145,.291),aa);
            cabinet*=step(.704,depth)*step(.712,tenant);
            interior=mix(interior,vec3(.143,.114,.093),cabinet);
            // Keep furnishings at fixed depths behind the glass. The rear
            // wall, pendant and bookcase therefore move by different amounts.
            float near_room=1.-smoothstep(18.,47.,dist);
            if(!office && near_room>.021){
                float back_wall=smoothstep(.961,1.,depth);
                vec2 art=wall-vec2(.327+.336*tenant,.423);
                float outer=rect_mask(art,vec2(.138,.101),aa);
                float inner=rect_mask(art,vec2(.119,.079),aa);
                float land=smoothstep(-.018,.031,art.y+.46*abs(art.x));
                vec3 paper=mix(vec3(.329,.443,.491),vec3(.129,.21,.163),land);
                vec3 frame=mix(vec3(.097,.074,.052),paper,inner);
                float patch=outer*back_wall*near_room*step(.229,home)*(1.-cabinet);
                interior=mix(interior,frame,patch);
                float level=fract((rear.y-.187)*5.73);
                float panel=smoothstep(.016,.141,level)*(1.-smoothstep(.819,.951,level));
                vec3 shelf=mix(vec3(.201,.113,.057),vec3(.063,.048,.039),panel);
                interior=mix(interior,shelf,cabinet*near_room);
                vec2 pendant=uv+direction*.46-vec2(.49,.224);
                float cable=rect_mask(pendant+vec2(.0,.116),vec2(.004,.111),aa);
                interior*=1.-.729*cable*near_room*step(.46,depth);
                float ceiling=smoothstep(.0,.19,wall.y);
                interior*=mix(1.,.786+.214*ceiling+.147*top,near_room);
                interior*=mix(1.,.74+.319*depth,near_room);
            }
            float bulb=rect_mask(uv+direction*.46-vec2(.49,.224),vec2(.093,.04),aa)*step(.46,depth);
            interior+=vec3(.923,.75,.41)*bulb*occupied;
            if((office && home<.29) || home<.148){
                float pulled=.247+.421*tenant;
                float blind=1.-smoothstep(pulled-aa,pulled+aa,front.y);
                float slat=.863+.204*sin(121.*front.y)*detail;
                slat-=.263*(1.-smoothstep(.004,.019+aa,abs(front.y-pulled)));
                interior=mix(interior,vec3(.515,.556,.527)*slat,blind);
            }else{
                float folds=.876+.161*ripple*detail;
                float edge=1.-smoothstep(.0,.015+aa,abs(min(front.x,1.-front.x)-gathered));
                interior=mix(interior,linen*folds*(1.-.217*edge),fabric);
            }
            colour=mix(colour,interior*.204,.326+.114*tenant+.139*near_room);
            // Soft reflected skyline follows the view, recessed details
            // remain fixed in each individual room.
            vec3 reflected=distant_street(ray,coord,building,dark);
            float deposit=sill;
            float haze=texture(steel,weather.xy*vec2(.348,.124)+building).b;
            float smudge=clamp(.119+.113*deposit-.256*haze,.0,.247);
            colour=mix(colour,reflected,.336+fresnel*.428);
            colour=mix(colour,vec3(.176,.194,.185),smudge);
            colour*=1.-.251*deposit;
            if(office){
                float post=rect_mask(uv+direction*.41-vec2(.731,.5),vec2(.031,.492),aa);
                float pane=rect_mask(uv+direction*.34-vec2(.397,.672),vec2(.246,.213),aa);
                colour*=1.-.162*post*step(.41,depth)-.136*pane*step(.34,depth);
                float strip=rect_mask(uv+direction*.47-vec2(.513,.189),vec2(.279,.021),aa);
                colour+=vec3(.183,.19,.198)*strip*step(.47,depth)*occupied;
            }
            relief+=vec2(.023,-.025)*smudge;
        }
        colour=mix(colour,vec3(.119,.198,.227),.538*fresnel);
        colour*=.731+.334*tenant;
        if(office){
            float spandrel=smoothstep(.239-aa,.254+aa,center.y);
            colour=mix(colour,mix(vec3(.064,.123,.161),tint*.649,.593)*(.713+.297*tenant),spandrel*.781);
            energy*=1.-.751*spandrel;
        }
        if(office){
            float altitude=smoothstep(5.,95.,coord.y);
            vec3 reflected=mix(vec3(.072,.115,.131),vec3(.239,.348,.469),altitude);
            colour=mix(colour,reflected*(.417+.462*tint),.061+.171*altitude);
            colour+=altitude*vec3(.035,.051,.06)*(1.-dark);
            colour*=mix(vec3(.861,1.014,.973),vec3(1.034,.961,.937),building);
        }
        if(loggia){
            // Recessed glazed balconies with an opaque sill, sliding
            // panels, upper vents and the occasional drawn curtain.
            float frame=1.-smoothstep(.003,.008+aa,abs(fract(uv.x*4.+.5)-.5)*.25);
            float rail=1.-smoothstep(.009,.014+aa,abs(uv.y-.68));
            float top=1.-smoothstep(.007,.01+aa,abs(uv.y-.144));
            trim=max(frame,max(rail,top));
            colour=mix(colour,tint*.671,.357);
            float bottom=smoothstep(.679-aa,.687+aa,uv.y);
            vec3 lower=mix(tint*.573,vec3(.217,.218,.199),step(.764,tenant));
            colour=mix(colour,lower,bottom*.876);
            float curtain=smoothstep(.599,.712,home);
            float gathered=.828+.136*detail*sin(91.*uv.x+tenant*71.);
            vec3 fabric=mix(vec3(.333,.257,.213),vec3(.288,.342,.383),tenant);
            colour=mix(colour,fabric*gathered,(1.-bottom)*curtain*.599);
            energy*=1.-.897*bottom;
        }
        colour=mix(colour,vec3(.065,.074,.068),trim*.91);
        float mix_far=smoothstep(.067,.337,aa*2.);
        vec3 solid=office ? vec3(.113,.146,.157) : rgb;
        if(mode==8){
            float bevel=rect_mask(q,size+vec2(.024),aa)-glass;
            float sill=rect_mask(q-vec2(.0,size.y+.024),vec2(size.x+.031,.025),aa);
            solid*=.956-.251*bevel-.174*sill;
            solid*=.868+.106*smoothstep(.018,.186,cell.y);
            if(detail>.04){
                vec2 wall_uv=UV*vec2(1.679,1.327);
                vec3 plaster=texture(stucco,wall_uv).rgb;
                float run=texture(stucco,wall_uv*vec2(2.93,.229)).r;
                float runoff=rect_mask(q-vec2(.0,size.y+.176),vec2(size.x+.019,.142),aa);
                solid*=mix(1.,.733+.278*plaster.g+.127*run,detail);
                solid*=1.-detail*.247*runoff*(1.-run);
                relief=(plaster.rg-vec2(.393))*.147*detail*(1.-glass);
            }
            solid*=mix(vec3(.928,.933,.967),vec3(1.068,1.,.928),building);
        }
        float coverage=mix(glass,mode==8 ? .427 : .864,mix_far*.877);
        rgb=mix(solid,colour,coverage);
        glow=coverage*occupied*energy*light*interior*(.947-.828*trim)*(.816-.574*fresnel);
        if(mode==17){glow*=.35;}
        rough=mix(.859,office ? .287 : .361,coverage);
        metal=(office ? .366 : .23)*coverage;
    }else if(mode==10 || mode==11 || mode==12){
        rgb=tint*.669;
        float intensity=mode==10 ? .602+dark*1.597 : (.097+dark*.972);
        if(mode==12){intensity=.273+1.714*smoothstep(.211,.961,sin(TIME*3.24+building*6.283));}
        glow=tint*intensity;
        rough=.416;
    }else if(mode==32){
        // Folded aluminium sign skin. Vertical grooves and low-contrast
        // joins locate panel seams without interrupting the business name.
        vec2 plate=weather.xy;
        float coverage=1.-smoothstep(.012,.064,length(fwidth(plate)));
        float seam=1.-smoothstep(.002,.014,abs(fract(plate.x*.746+.514)-.5));
        float reed=sin(plate.x*114.776);
        float dirt=texture(stucco,plate*.291).g;
        rgb=tint*(.776+.394*dirt+.045*reed*coverage-.394*seam*coverage);
        float strip=1.-smoothstep(.0,.179,edge_uv.y);
        rgb*=1.-.191*strip;
        if(dist<37.){
            float local_age=(1.-smoothstep(17.,37.,dist))*(.367+.584*building);
            vec2 run_uv=plate*vec2(2.141,.201)+vec2(building,17.83);
            vec3 washed=texture(steel,run_uv).rgb;
            float rain=smoothstep(.047,.441,washed.r-washed.g);
            float lip=1.-smoothstep(.012,.108,min(edge_uv.y,1.-edge_uv.y));
            float bloom=local_age*(lip+.617*seam*coverage)*rain;
            rgb*=1.-local_age*(.241*rain*strip+.16*lip);
            rgb=mix(rgb,vec3(.306,.198,.111),bloom*.214);
        }
        relief=vec2(.083*reed*coverage,.021*(dirt-.416));
        rough=.429;
        metal=.247;
    }else if(mode==28 || mode==29 || mode==31){
        // Small-town enamel, painted fairings and awnings. Each instance
        // can carry its own colour in a single shared batch.
        vec3 paint=vec3(.035,.233,.276);
        if(choice>.5){paint=vec3(.515,.123,.045);}
        if(choice>1.5){paint=vec3(.102,.21,.382);}
        if(choice>2.5){paint=vec3(.62,.399,.058);}
        if(choice>3.5){paint=vec3(.07,.241,.127);}
        if(choice>4.5){paint=vec3(.457,.396,.313);}
        if(mode==31){paint=mix(vec3(.71,.72,.63),paint,.174);}
        rgb=paint*(vec3(.219)+tint*.783);
        rough=mode==29 ? .754 : .287;
        metal=mode==29 ? .0 : .226;
        if(detail>.05){
            vec3 weathering=texture(stucco,UV*.558).rgb;
            rgb*=.937+.117*weathering;
            relief=(weathering.rg-.461)*.053*detail;
        }
    }else if(mode==30){
        vec2 weave=UV*vec2(51.,63.);
        vec2 wave=sin(weave*6.2831853);
        float edge=1.-smoothstep(.13,.716,length(fwidth(weave)));
        float row=mod(floor(weave.x)+floor(weave.y),2.);
        float fibre=mix(wave.x,wave.y,row);
        rgb=tint*(.86+.31*fibre*edge);
        rough=.682;
        relief=wave*.277*edge;
    }else if(mode==25){
        float a=6.2831853*UV.x;
        float t=UV.y;
        vec3 v=vec3(cos(a)*cos(t),sin(t),sin(a)*cos(t));
        float channel=min(abs(v.x),abs(v.y));
        channel=min(channel,abs(abs(v.z)-.681+.229*v.x*v.x));
        float edge=clamp(.45*fwidth(channel),.002,.151);
        float seams=1.-smoothstep(.028-edge,.028+edge,channel);
        rgb=mix(tint,vec3(.02,.014,.01),seams);
        rough=.66;
        relief=vec2(.037,-.031)*sin(UV.yx*vec2(223.,316.));
    }else if(mode==19){
        // Shallow water in the forecourt pools.
        vec2 patch=coord.xz;
        vec2 ripple=sin(patch*vec2(11.71,17.1)+TIME*vec2(.74,-.981));
        ripple+=cos(patch.yx*vec2(4.671,8.936)+TIME*vec2(1.21,.478));
        relief=ripple*.073*detail;
        rgb=tint*(.578+.069*detail*dot(ripple,vec2(.4,.6)));
        metal=.648;
        rough=.154;
    }else if(mode==15){
        rgb=tint;
        rough=.964;
    }else{
        vec2 fw=max(fwidth(UV),vec2(.001));
        float grime=.568;
        vec3 grain=vec3(.417);
        if(detail>.01){
            grain=texture(stucco,UV*.673).rgb;
            grime=mix(.511,dot(grain,vec3(.21,.66,.13)),detail);
        }
        if(mode==22 || mode==26){
            // A sprung maple court with staggered strips and a waxed top.
            vec2 stripe=coord.xz*vec2(.612,7.834);
            stripe.x+=noise21(vec2(floor(stripe.y),3.133));
            vec2 board=fract(stripe);
            float tone=noise21(floor(stripe));
            float joint=max(1.-smoothstep(.0,.014,min(board.x,1.-board.x)),
                1.-smoothstep(.0,.064,min(board.y,1.-board.y)));
            float fade=1.-smoothstep(.021,.171,length(fw));
            vec3 fibre=texture(wood,coord.xz*vec2(.431,1.411)).rgb;
            rgb*=vec3(.828,.776,.716)+.941*fibre;
            rgb*=(.873+.254*tone-.294*joint*fade);
            rough=.337+.113*tone;
            relief=(fibre.rg-vec2(.22))*.079*fade;
        }else if(mode==24){
            // Satin 60 cm floor tiles aligned continuously across rooms.
            vec2 tile=coord.xz/.6;
            vec2 edge=.5-abs(fract(tile)-.5);
            float seam=1.-smoothstep(.002,.012,min(edge.x,edge.y));
            float fade=1.-smoothstep(.016,.061,length(fw));
            rgb*=.854+.166*grime-.378*seam*fade+.061*noise21(floor(tile));
            rough=.437+.166*seam*fade;
            relief=sign(fract(tile)-.5)*seam*fade*.087;
        }else if(mode==23){
            // Glazed earthenware. The fine texture modulates reflections,
            // never the architectural tile grid used on the kitchen wall.
            float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
            rgb*=.931+.132*grime;
            rgb+=vec3(.06,.051,.042)*fresnel;
            rough=.221+.062*grime;
            relief=(grain.rg-vec2(.428))*.041*detail;
        }else if(mode==20){
            // Rib cross-section and flange shadows on freight doors.
            float groove=fract(UV.x*3.302+.076)-.5;
            float rib=1.-smoothstep(.148,.331,abs(groove));
            float bank=sign(groove)*smoothstep(.132,.182,abs(groove))*(1.-smoothstep(.277,.34,abs(groove)));
            float fade=1.-smoothstep(.024,.114,length(fw));
            float rust=.0;
            if(detail>.024){rust=texture(steel,UV*vec2(.963,.294)).r*detail;}
            rgb*=.634+.161*grime+fade*(.293*rib-.058*bank);
            rgb=mix(rgb,vec3(.154,.083,.053),smoothstep(.254,.491,rust)*.661);
            relief=vec2(bank*.714*fade,.067*(grime-.53));
            rough=.506+.153*rust;
            metal=.362;
        }else if(mode==0){
            float wear=.0;
            if(detail>.037){wear=texture(steel,UV).r*.661-.134;}
            rgb*=.777+.268*grime+wear*.296;
            relief=vec2(.051,-.06)*(grime-.431)*detail;
            rough=.459+wear*.192;
            metal=.337;
        }else if(mode==1 || mode==3){
            rgb*=.611+.432*grime;
            if(mode==3){rgb*=.737+.441*grime;}
            relief=(grain.rg-vec2(.462))*.123*detail;
            rough=.894;
        }else if(mode==2 || mode==14){
            vec2 grid=UV*(mode==2 ? vec2(4.23,8.46) : vec2(4.338,12.34));
            if(mode==14){grid.x+=.5*mod(floor(grid.y),2.);}
            vec2 f=fract(grid);
            vec2 edges=min(f,1.-f);
            float joint=1.-smoothstep(.007,.052,min(edges.x,edges.y*.58));
            float tile=noise21(floor(grid)+4.9);
            float fade=1.-smoothstep(.014,.093,length(fw));
            rgb*=.738+.284*grime+fade*(.093*(tile-.5)-.302*joint);
            relief=sign(f-vec2(.5))*vec2(1.,-1.)*fade*.189*(1.-smoothstep(vec2(.008),vec2(.041),edges));
            rough=mode==2 ? .386+.171*joint : .793;
            metal=mode==2 ? .062 : .0;
            if(mode==14 && detail>.02){
                vec3 bricks=texture(brickwork,weather.xy*vec2(.297,.311)).rgb;
                vec3 baked=bricks*vec3(1.093,.937,.78)+tint*.211;
                rgb=mix(rgb,baked,.816*detail);
                relief+=vec2(dFdx(bricks.g),dFdy(bricks.g))*.641;
            }
        }else if(mode==5){
            // Interlocking courses of aged clay tiles. The upper course
            // overlaps the next; variations stay minute enough to preserve
            // the alignment set out by the battens and ridge caps.
            vec2 roof=UV*vec2(4.6296,3.527);
            float row=floor(roof.y);
            float bank=noise21(vec2(row,building));
            roof.x+=.059*(bank-.5);
            vec2 patch=fract(roof);
            float ridge=cos(6.28318*patch.x);
            float lip=fract(roof.y+.017*ridge);
            float grain_tile=noise21(floor(roof)+vec2(18.738,building));
            float fade=1.-smoothstep(.028,.153,length(fw));
            float seam=1.-smoothstep(.012,.059,min(lip,1.-lip));
            float under=smoothstep(.83,.941,lip)*(1.-smoothstep(.95,1.,lip));
            float edge=1.-smoothstep(.019,.089,min(patch.x,1.-patch.x));
            float dust=smoothstep(.0,.263,lip);
            float uneven=.818+.26*grain_tile+.096*bank;
            float ridges=1.+.184*ridge-.461*seam-.226*under-.127*edge+.066*dust;
            rgb*=vec3(.781,.746,.685)*(.82+.317*grime);
            rgb*=mix(1.,ridges*uneven,fade);
            relief=fade*vec2(-.396*sin(6.28318*patch.x),.338*under-.191*(1.-dust));
            rough=.577+.164*seam+.072*grain_tile;
        }else if(mode==6 || mode==16){
            float threads=1.-smoothstep(.001,.016,length(fw));
            vec2 weave=sin(UV*vec2(389.,457.));
            rgb*=.878+.22*grime+.044*threads*weave.x*weave.y;
            relief=weave*.061*threads;
            rough=.862;
        }else if(mode==13){
            if(detail>.02){
                vec3 fibre=texture(wood,UV).rgb;
                rgb*=mix(vec3(.843),vec3(.419,.431,.453)+fibre*2.416,detail);
                relief=(fibre.rg-vec2(.19))*.217*detail;
            }
            rough=.711;
        }else{
            rgb*=.798+.287*grime;
        }
        if(mode==26 || mode==27){rgb=court_paint(coord.xz,rgb);}
        // Staining is strongest at the damp plinth, never at room height.
        if(mode==1 || mode==2 || mode==3 || mode==14){
            float streak=grime;
            if(detail>.022){streak=texture(stucco,UV*vec2(1.936,.163)).g;}
            float stain=1.-smoothstep(.027,.365+.352*streak,coord.y);
            rgb*=1.-stain*clamp(.461-.326*grime,.0,.48);
            rgb*=.921+.083*streak;
            rgb*=mix(vec3(.988,1.,1.024),vec3(1.041,.984,.938),building);
            if(mode==2 || mode==3){rgb*=.982+.051*grain.rgb;}
        }
    }
    if((mode<=3 || mode==5 || mode==6 || mode==8 || mode==13 || mode==14 ||
        mode==20 || mode==28 || mode==29 || mode==31 || mode==32) && dist<90.){
        // The corner order is stored in the low bits of the existing colour
        // channel. Unproject each face to recover distance to its physical
        // edges. This keeps the scale of chips independent of panel size.
        float close=1.-smoothstep(32.,90.,dist);
        vec2 delta_x=dFdx(edge_uv);
        vec2 delta_y=dFdy(edge_uv);
        vec3 world_x=dFdx(coord);
        vec3 world_y=dFdy(coord);
        float determinant=abs(delta_x.x*delta_y.y-delta_x.y*delta_y.x);
        vec2 extent=vec2(length(world_x*delta_y.y-world_y*delta_x.y),
                         length(world_y*delta_x.x-world_x*delta_y.x))/max(.000000001,determinant);
        vec2 edge=min(edge_uv,1.-edge_uv)*extent;
        float framed=step(.000000001,determinant);
        float border=min(edge.x,edge.y);
        float narrow=framed*(1.-smoothstep(.002,.033,border));
        float wide=framed*(1.-smoothstep(.017,.175,border));
        vec2 position=weather.xy+vec2(7.319,13.772)*building;
        vec3 corrosion=texture(steel,position*vec2(.517,.138)).rgb;
        float run=smoothstep(.082,.517,corrosion.r-corrosion.b);
        float drips=smoothstep(.132,.447,corrosion.r-corrosion.g);
        float age=.457+.522*building;
        float vertical=1.-smoothstep(.463,.853,weather.z);
        float gutter=vertical*(.44+.56*wide);
        if(mode==1 || mode==2 || mode==3 || mode==8 || mode==14 || mode==20){
            vec3 worn=texture(masonry,position*.311).rgb;
            float exposed=1.-smoothstep(.089,.323,worn.g);
            float low=1.-smoothstep(.031,.338+worn.g*.741,coord.y);
            float wet=low*vertical;
            float substrate=mode==2 ? .348 : .972;
            float flakes=clamp((.153+wide*.322+narrow*.496+wet*.663+gutter*.391*run)*exposed,.0,1.);
            float height=step(.72,coord.y);
            float surface=close*age*substrate;
            if(mode==8){
                vec2 uvcell=abs(fract(UV)-.5);
                surface*=smoothstep(-.01,.019,max(uvcell.x-.332,uvcell.y-.312));
                gutter*=smoothstep(.263,.521,uvcell.y);
            }
            float strength=1.-close*(.113*wide+.226*wet+.052*narrow);
            strength*=1.-surface*(.249*exposed+.294*run*gutter+.162*drips*height);
            rgb*=max(.473,strength);
            rgb*=mix(vec3(1.),vec3(.807)+worn*.38,surface*.917);
            rgb=mix(rgb,vec3(.154,.117,.086),flakes*surface*.386);
            rgb=mix(rgb,vec3(.073,.105,.062),wet*run*surface*.412);
            float chipped=1.-smoothstep(.038,.12,worn.r);
            vec2 scored=vec2(dFdx(worn.g),dFdy(worn.g));
            relief+=clamp(scored*1.536,vec2(-.31),vec2(.31))*surface;
            relief+=vec2(.19,-.132)*chipped*surface;
            rough+=.092*flakes*surface;
            occlusion*=1.-.183*close*(wide+wet)*.5;
        }else if(mode==0 || mode==28 || mode==31 || mode==32){
            // Painted steel, painted shutters, traffic fairings and fascias.
            float industrial=mode==28 || mode==31 ? .733 : 1.;
            float fade=age*close*industrial;
            float streak=(.089+.211*wide+.097*vertical)*run;
            float rust=smoothstep(.382,.569,corrosion.r-corrosion.g);
            float abrasion=fade*(.105+.382*drips+.395*rust)*narrow;
            float chip=(.096+.634*wide+.233*narrow)*rust;
            rgb*=1.-fade*streak;
            rgb=mix(rgb,vec3(.36,.332,.267),abrasion);
            rgb=mix(rgb,vec3(.175,.068,.034),fade*chip*.624);
            rough+=fade*(.128*run+.212*chip);
            metal*=1.-fade*.643*chip;
            relief+=fade*(corrosion.gb-vec2(.341))*.132*run;
            occlusion*=1.-fade*.102*wide;
        }else if(mode==5){
            float moss=smoothstep(.342,.591,corrosion.r-corrosion.b)*close*age;
            rgb=mix(rgb,vec3(.101,.137,.068),.374*moss);
            rgb*=1.-close*(.173*run+.206*wide);
            rough+=moss*.212;
        }else if(mode==13){
            rgb=mix(rgb,vec3(.397,.276,.173),close*age*run*narrow*.434);
            rgb*=1.-close*(.154*wide+.087*run*vertical);
        }else{
            rgb*=1.-close*(.061*wide+.071*run+.069*drips);
        }
    }
    AO=clamp(occlusion,.55,1.);
    NORMAL_MAP=vec3(.5+.5*clamp(relief,vec2(-.77),vec2(.77)),1.);
    ALBEDO=max(rgb,vec3(.002));
    ROUGHNESS=clamp(rough,.09,1.);
    METALLIC=metal;
    EMISSION=glow;
}
