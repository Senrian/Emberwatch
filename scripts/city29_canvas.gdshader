shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void vertex(){
    // Keep every lashing in place. Only loose hems shift in the wind.
    float edge=smoothstep(.91,1.21,UV.y)*(1.-smoothstep(1.22,1.75,UV.y));
    float phase=MODEL_MATRIX[3].x*.48+MODEL_MATRIX[3].z*.13;
    VERTEX.z+=.023*edge*sin(2.2*TIME+phase+VERTEX.x*2.4);
}
void fragment(){
    float nap=texture(weave,UV*.569).g;
    float detail=1.-smoothstep(.004,.024,length(fwidth(UV)));
    float canvas=.742+.445*nap+.027*detail*cos(UV.x*487.)*sin(UV.y*569.);
    ALBEDO=pow(COLOR.rgb,vec3(1.89))*canvas;
    ROUGHNESS=.877;
}
