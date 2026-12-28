shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float power=0.0;
void fragment(){
    float y=abs(UV.y-.5);
    float beam=1.-smoothstep(.009,.022,y);
    float skirt=exp(-y*10.);
    ALBEDO=vec3(.24,.78,1.)*(beam*1.5+skirt*.57);
    ALPHA=power*smoothstep(.0,.021,min(UV.x,1.-UV.x));
}
