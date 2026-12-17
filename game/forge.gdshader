shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool is_cape=false;
uniform vec2 gust=vec2(0.0);
varying vec3 pos;
varying vec3 local_n;
void vertex(){
	if(is_cape){
		float u=max(-VERTEX.y,0.0);
		float w=gust.y*u*u;
		VERTEX.z+=w*(0.21+0.135*sin(gust.x*7.0-u*6.0+VERTEX.x*3.0));
		VERTEX.x+=w*0.115*sin(gust.x*5.2-u*4.);
		VERTEX.y+=w*(0.104+0.039*cos(gust.x*5.7-u*4.+VERTEX.x*4.0));
	}
	pos=VERTEX;
	local_n=NORMAL;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.0){n=-n;}
	vec3 w=abs(local_n);
	w=w*w*w;
	w/=max(0.001,w.x+w.y+w.z);
	float m=COLOR.a;
	float metal=smoothstep(0.25,0.85,m);
	vec3 p=pos*mix(0.57,2.1,step(0.01,m));
	vec3 s=texture(grain,p.xy).rgb*w.z+texture(grain,p.zy).rgb*w.x+texture(grain,p.xz).rgb*w.y;
	float noise=(s.r-0.5)*0.39+(s.g-0.5)*0.19;
	float rim=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
	float weave=(s.b-0.5)*0.024*step(0.05,m);
	vec3 albedo=COLOR.rgb*(1.0+noise+weave);
	ALBEDO=albedo;
	METALLIC=metal*0.69;
	ROUGHNESS=clamp(0.79-0.48*metal+noise*0.43,0.19,0.96);
	NORMAL=normalize(n+vec3(s.rg-0.5,0.0)*(0.047+metal*0.053));
	vec3 refl=reflect(-VIEW,n);
	float window=pow(max(0.0,1.0-abs(refl.y-0.35)),7.0);
	EMISSION=albedo*(0.085+metal*(0.14+window*0.43))+vec3(0.8,0.65,0.45)*rim*(metal*0.24+0.075);
	if(m>0.965){ EMISSION=COLOR.rgb*1.67; }
}
