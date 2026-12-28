shader_type spatial;
render_mode unshaded;
uniform float completion=0.;
uniform float forward=1.;
uniform vec4 signal_color:source_color;
varying vec2 floor_position;
void vertex(){
    floor_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xz - vec2(0.,13.764);
}
void fragment(){
    float arc=acos(clamp(forward*floor_position.y/length(floor_position),-1.,1.))/PI;
    float progress=1.-smoothstep(completion-.01,completion+.003,arc);
    float bars=abs(fract(arc*20.+.5)-.5);
    float edge=smoothstep(.434,.487,bars);
    vec3 c=mix(signal_color.rgb*.52,signal_color.rgb*2.24,progress);
    ALBEDO=mix(c,vec3(.124,.124,.116),edge);
}
