shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform float reach=35.;
uniform float strength=.78;
uniform float haze=.21;
uniform bool economy=false;
varying vec3 eye;
varying vec3 back_pos;

void vertex() {
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	back_pos=VERTEX;
	eye.z-=21.5;
	back_pos.z-=21.5;
}

// An analytic clipped cone, integrated only between the lens and first
// opaque surface. The soft penumbra is narrower than the spotlight.
void fragment() {
	vec3 ray=normalize(back_pos-eye);
	float dy=abs(ray.z)<.00001?.00001:ray.z;
	float t0=-eye.z/dy;
	float t1=(-reach-eye.z)/dy;
	float a=max(min(t0,t1),0.);
	float b=max(t0,t1);
	if(b<=a)discard;
	float r=.237-eye.z*.209;
	float k=-ray.z*.209;
	float A=dot(ray.xy,ray.xy)-k*k;
	float B=dot(eye.xy,ray.xy)-r*k;
	float C=dot(eye.xy,eye.xy)-r*r;
	float D=B*B-A*C;
	if(A>.000001 && D<0.)discard;
	if(abs(A)>.000001 && D>.0){
		float root=sqrt(D);
		float h=(-B-root)/A;
		float j=(-B+root)/A;
		if(A>.0) {
			a=max(a,h);
			b=min(b,j);
		} else if(ray.z<.0) {
			a=max(a,h);
		} else {
			b=min(b,j);
		}
	}
	if(b<=a)discard;
	vec4 depth=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(zbuf,SCREEN_UV,0.).r,1.);
	b=min(b,length(depth.xyz)/max(.000001,depth.w));
	if(b<=a)discard;
	int steps=economy?4:8;
	float ds=(b-a)/float(steps);
	float total=.0;
	for(int i=0;i<steps;i++) {
		vec3 p=eye+ray*(a+(float(i)+.5)*ds);
		float along=-p.z;
		float radius=.219+.196*along;
		float x=dot(p.xy,p.xy)/max(.0001,radius*radius);
		float edge=1.-smoothstep(.317,1.,x);
		float axial=(1.-smoothstep(.661,1.,along/reach))/(1.+along*.222);
		float drift=1.+.048*cos(2.34*p.x+1.44*p.z+TIME*.855)+.037*sin(3.68*p.y-1.8*TIME);
		total+=edge*axial*drift*ds;
	}
	ALBEDO=vec3(.681,.784,.918);
	ALPHA=(1.-exp(-total*.131))*strength*(.28+.391*haze);
}
