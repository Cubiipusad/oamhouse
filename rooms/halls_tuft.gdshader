shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D yarn : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 dimmers=vec4(1.,.88,.97,1.);
uniform vec3 lamp_colour=vec3(1.,.867,.69);
uniform mat4 from_world;
varying vec3 local;
void vertex(){
	local=(from_world*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float pool(vec2 d){
	return exp(-dot(d,d));
}
float line(float delta,float w){
	float aa=clamp(fwidth(delta),.0002,.13);
	return 1.-smoothstep(max(0.,w-aa*.5),w+.5*aa,abs(delta));
}

// Survey the nearest seat plinth in the curved fan. The same radial
// pitch is used in halls_routes.gd. Contact occlusion follows the fabric
// and floor at every distance, without a decal or shadow caster per chair.
void fragment(){
	float x=abs(local.x);
	float z=local.z;
	float upper=step(4.98,local.y);
	float sky=step(17.6,local.y);
	float sag=90.-sqrt(max(.01,8100.-x*x));
	float v=z+sag;
	float start=mix(mix(-18.35,8.446,upper),13.318,sky);
	float row=clamp(round((v-start)/1.218),.0,35.-22.*upper-4.*sky);
	float index=clamp(round((x-1.362)/.634),.0,17.);
	float chair=1.362+index*.634;
	if(x>13.083)chair=14.015+.634*clamp(round((x-14.015)/.634),.0,16.);
	float dx=chair-x;
	float dz=start+1.218*row-v;
	float box=upper*step(23.,x)*(1.-step(2.127,z));
	if(box>.51) {
		dx=(x<26.83?25.72:29.2)-x;
		float i=clamp(round((z+19.55)/.78),.0,27.);
		dz=-19.55+i*.78-z;
	}
	vec2 delta=vec2(dx,dz);
	float broad=pool(delta/vec2(.578,.52));
	float feet=pool(delta/vec2(.197,.243));
	float core=pool(delta/vec2(.136,.134));
	float contact=clamp(1.-.60*broad-.266*feet-.193*core,.041,1.);
	float aisle=abs(x-13.08);
	aisle=min(x,aisle);
	aisle=min(abs(x-25.5),aisle);
	if(box>.51)aisle=abs(x-27.35);
	float extent=min(z+22.69,mix(27.,26.4,upper)-z);
	float pattern=smoothstep(-.126,.423,extent);
	pattern*=mix(1.,smoothstep(6.8,7.97,v),upper*(1.-box));
	float flank=aisle-(x<6.8?.934:(x<18.918?.608:.778));
	float ribbon=line(flank,.023)*pattern*(1.-box);
	float gash=exp(-abs(flank)*11.17)*pattern*(1.-box);
	float border=(line(flank,.022)+.696*line(flank+.063,.009))*.508*pattern;
	float grain=texture(yarn,local.xz*vec2(.413,.588)).r;
	float nap=texture(yarn,local.xz*vec2(1.531,1.683)).g;
	float wool=.983+(grain-.673)*.992+(nap-.635)*.535;
	float track=pattern*(1.-smoothstep(.9,.939,aisle));
	vec3 colour=mix(vec3(.109,.078,.064),vec3(.141,.112,.092),track);
	colour=mix(colour,vec3(.363,.262,.159),border);
	float fresh=1.-smoothstep(7.,17.,v);
	float sweep=1.-smoothstep(-.5,11.,z+22.16);
	float glow=exp(-abs(z+22.64)*2.693)*(1.-upper);
	glow+=exp(-abs(aisle)*3.931)*pattern;
	float light=clamp(.881*dimmers.x+.156*dimmers.z,.0,1.);
	float level=.052+.948*sqrt(light);
	ALBEDO=colour*wool*contact*level;
	ROUGHNESS=.872;
	SPECULAR=.107*light;
	EMISSION=colour*wool*contact*(.247*glow*dimmers.z
		+lamp_colour*(.077*fresh+.331*sweep)*dimmers.y*(1.-upper));
	EMISSION+=vec3(1.,.56,.235)*(.228*gash+2.811*ribbon)*max(dimmers.z,.043);
}
