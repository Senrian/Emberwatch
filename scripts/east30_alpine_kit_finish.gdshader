shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One material covers all walking-distance ornament. UVs are either in
// metres along the wall or a single painter's tile for a bounded motif.
uniform sampler2D stucco : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D masonry : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D steel : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D wood : source_color,repeat_enable,filter_linear_mipmap;
uniform float dark : hint_range(0.,1.)=.0;
varying flat float technique;
varying vec3 timber;
varying vec3 local_p;

float alewife(vec2 p){
    vec3 k=fract(vec3(p.xyx)*vec3(.1163,.1297,.1553));
    k+=dot(k,k.zxy+24.19);
    return fract((k.x+k.y)*k.z);
}
float grain_noise(vec2 p){
    vec2 id=floor(p);
    vec2 q=fract(p);
    q=q*q*(3.-2.*q);
    return mix(mix(alewife(id),alewife(id+vec2(1.,0.)),q.x),
               mix(alewife(id+vec2(0.,1.)),alewife(id+vec2(1.,1.)),q.x),q.y);
}
float stroke(float v,float width,float aa){
    return 1.-smoothstep(max(.0,width-aa),width+aa,abs(v));
}
float edelweiss(vec2 xy,float aa){
    float a=atan(xy.y,xy.x+.000001);
    float r=length(xy);
    float petal=.5+.5*cos(a*9.);
    float tip=.132+.138*pow(petal,.476);
    float area=1.-smoothstep(tip-aa,tip+aa,r);
    float leaf=area*(.644+.291*petal);
    return max(leaf,stroke(r-.292,.009,aa));
}
void vertex(){
    technique=round(COLOR.a*16.);
    timber=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.037));
    local_p=VERTEX;
}
void fragment(){
    int style=int(technique);
    float aa=clamp(.419*length(fwidth(UV)),.0006,.048);
    float detail=1.-smoothstep(.011,.041,aa);
    vec3 colour=timber;
    vec3 glow=vec3(.0);
    float rough=.792;
    float metal=.0;
    vec2 relief=vec2(.0);
    vec2 p=UV;
    float soil=1.-smoothstep(.087,1.63,local_p.y);
    float speck=grain_noise(p*17.939);
    float wear=grain_noise(p*vec2(1.819,1.71));
    if(style==0||style==1){
        vec3 lime=texture(stucco,p*.441).rgb;
        vec3 grit=texture(masonry,p*.592).rgb;
        float damp=grain_noise(p*vec2(3.141,.821));
        float rain=grain_noise(p*vec2(32.74,.76));
        float stain=.614*damp+.386*rain;
        if(style==0){
            // Uneven whitewash, rain channels and damaged material where
            // wet snow collects at the base of a lime-plastered wall.
            float breakage=.194*wear+.216*speck+.284*damp+.124*soil+.261*grit.r+.138*lime.g;
            float breach=smoothstep(.711,.92,breakage);
            colour*=.766+.307*lime+.141*wear+.042*rain;
            colour=mix(colour,vec3(.297,.221,.154)*(.74+.45*grit),breach*.669);
            colour*=1.-.294*soil*stain-.17*smoothstep(.631,.893,stain);
            relief=(lime.rg-.477)*.135+(grit.rg-.4)*.042;
        }else{
            // Irregular limestone ashlar. Vary the laying bond by course.
            float row=floor(p.y*3.632);
            float patch=alewife(vec2(6.721,row));
            vec2 cell=vec2(p.x*(1.687+.421*patch)+patch*7.,p.y*3.632);
            cell+=detail*(grit.rg-.367)*.13;
            vec2 v=fract(cell);
            vec2 edge=min(v,1.-v);
            vec2 cut=vec2(edge.x,edge.y*.574);
            float line=min(cut.x,cut.y);
            float mortar=1.-smoothstep(.005,.027+aa,line);
            float bevel=1.-smoothstep(.021,.058,line);
            float block=alewife(floor(cell));
            colour*=.657+.379*block+.274*grit+.071*speck;
            colour=mix(colour,vec3(.229,.182,.132)*(.816+.474*lime),mortar*detail);
            relief=sign(v-.5)*vec2(.267,-.267)*bevel+(grit.rg-.411)*.113;
            colour*=1.-.239*soil*(.614+stain);
        }
    }else if(style==2||style==10){
        // Side-lapped slate or rounded terracotta pantiles. A fine black
        // underside marks each overlapping edge; moss takes the damp end.
        float clay=step(9.5,technique);
        vec2 scale=mix(vec2(3.41,4.415),vec2(4.366,3.274),clay);
        vec2 course=p*scale;
        float row=floor(course.y);
        course.x+=mod(row,2.)*(.5-.491*clay);
        float ridge=cos(course.x*6.283185);
        course.y+=.042*ridge*clay+.037*(speck-.5);
        vec2 q=fract(course);
        float patch=alewife(floor(course));
        float seam=1.-smoothstep(.021,.057,min(q.x,1.-q.x));
        float lip=1.-smoothstep(.021,.084,min(q.y,1.-q.y));
        float black=clamp(.631*lip+.426*seam,.0,.813);
        vec3 slate=texture(masonry,p*.934).rgb;
        colour*=.598+.358*patch+.331*slate+.174*clay*ridge;
        colour*=1.-black*detail;
        colour=mix(colour,vec3(.119,.147,.064),.311*smoothstep(.577,.816,.684*wear+.361*speck));
        relief=vec2(-.592*clay*sin(course.x*6.283185)+sign(q.x-.5)*seam*.121,.219*lip);
        rough=.674+patch*.129;
    }else if(style==3){
        // Painted frieze, repeated by hand along the balcony and pediment.
        vec2 q=fract(p)-.5;
        float band=abs(q.y);
        float border=max(stroke(band-.391,.017,aa),stroke(band-.433,.007,aa));
        vec2 v=vec2(fract(p.x+.5)-.5,q.y-.18*sin(p.x*6.283185));
        float vine=stroke(q.y-.152*sin(p.x*6.283185),.018,aa);
        float leaf=stroke(length(v*vec2(1.91,1.))-.091,.036,aa);
        vec3 paint=mix(colour,vec3(.158,.256,.089),max(vine,leaf));
        paint=mix(paint,vec3(.868,.706,.368),border);
        paint=mix(paint,vec3(.869,.741,.592),edelweiss(q,aa));
        paint=mix(paint,vec3(.823,.398,.045),stroke(length(q),.078,aa));
        colour=mix(colour,paint,.583+.364*speck);
        colour*=.832+.254*texture(stucco,p*.367).rgb;
    }else if(style==4){
        // Rose and lancet panes are leaded in a common polar grid.
        vec2 q=p-.5;
        float r=length(q);
        float a=atan(q.y,q.x+.000001);
        float wedge=a*1.91+r*.66;
        float orbit=r*7.916-.47*cos(wedge*6.283185);
        float lead=max(stroke(fract(orbit+.5)-.5,.039,aa*4.1),
                       stroke(fract(wedge+.5)-.5,.029,aa*3.19));
        float h=alewife(floor(vec2(orbit,wedge)));
        vec3 jewel=mix(vec3(.382,.039,.021),vec3(.017,.149,.364),step(.477,h));
        jewel=mix(jewel,vec3(.692,.366,.037),step(.834,h));
        jewel=mix(jewel,vec3(.074,.361,.264),1.-step(.188,h));
        jewel*=.643+.674*speck;
        float heart=edelweiss(q*2.44,aa);
        colour=mix(jewel,vec3(.872,.608,.221),heart);
        colour=mix(colour,vec3(.016,.022,.023),lead);
        glow=colour*(.734+.719*dark);
        rough=.241;
        relief=vec2(.1,-.1)*(speck-.5);
    }else if(style==5){
        vec2 q=fract(p*14.749);
        vec2 stripe=step(vec2(.5),q);
        float tone=(stripe.x+stripe.y)*.441;
        float yarn=grain_noise(p*171.);
        colour=mix(colour,vec3(.923,.811,.623),mix(.428,tone,detail));
        colour*=.813+.287*yarn;
        relief=vec2(.141,-.141)*(yarn-.5);
        rough=.891;
    }else if(style==6){
        vec2 tile=fract(p*vec2(2.719,1.411));
        float rib=stroke(tile.x-.5,.043,aa);
        float joint=stroke(tile.y-.5,.022,aa);
        vec3 age=texture(steel,p*.422).rgb;
        colour*=.691+age*.483+.219*wear;
        colour=mix(colour,vec3(.039,.174,.129),.631*speck);
        colour*=1.-.261*joint;
        relief=vec2(sign(tile.x-.5)*rib*.259,joint*.131);
        rough=.519+wear*.163;
        metal=.417;
    }else if(style==7){
        float row=floor(p.x*4.387);
        float band=alewife(vec2(row,13.27));
        float width=fract(p.x*4.387);
        float edge=min(width,1.-width);
        float joint=1.-smoothstep(.012,.054,edge);
        vec3 grain=texture(wood,vec2(p.y*.351,p.x*.613+band)).rgb;
        colour*=.663+.246*band+.944*grain;
        colour*=1.-.674*joint*detail-.233*soil;
        relief=vec2(sign(width-.5)*joint*.284,.051*(grain.g-.32));
        rough=.672+.131*speck;
    }else if(style==8){
        float chaff=grain_noise(p*vec2(127.,8.13)+wear);
        float fibre=sin(p.x*411.+chaff*7.);
        colour*=.682+.534*chaff+.116*fibre*detail;
        relief=vec2(.071*fibre,(speck-.5)*.086);
    }else if(style==9){
        float holes=grain_noise(p*47.);
        float rind=smoothstep(.771,.828,holes);
        colour*=.917+.137*speck-.424*rind;
        rough=.372+.224*speck;
        relief=vec2(.341,-.211)*rind;
    }
    ALBEDO=colour;
    NORMAL_MAP=vec3(.5+.5*relief*detail,1.);
    ROUGHNESS=rough;
    METALLIC=metal;
    EMISSION=glow;
}
