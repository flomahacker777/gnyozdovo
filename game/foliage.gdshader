shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf:source_color,filter_linear_mipmap;
uniform float wind=1.;
uniform float snow;
varying float shade;
void vertex(){
 vec3 base=MODEL_MATRIX[3].xyz;
 float t=TIME*1.36+base.x*.41+base.z*.12;
 VERTEX.x+=(sin(t)*.011+.004*sin(t*3.+VERTEX.y*8.))*wind*pow(1.-UV.y,2.);
 shade=.89+.16*sin(base.z*2.)+.1*cos(base.x);
}
void fragment(){
 vec4 a=texture(leaf,UV);
 ALPHA=a.a;ALPHA_SCISSOR_THRESHOLD=.42;
 vec3 n=normalize(vec3(UV.x-.5,.82-UV.y,.06));
 NORMAL=normalize(mat3(VIEW_MATRIX)*n+NORMAL*.26);
 vec3 leaf_color=mix(a.rgb,vec3(dot(a.rgb,vec3(.3))),.22);
 float frost=snow*smoothstep(.03,.19,leaf_color.g+.08-.14*UV.y);
 ALBEDO=mix(leaf_color,vec3(.63,.68,.72),frost)*shade*(1.12-UV.y*.52);
 BACKLIGHT=ALBEDO*.37;
 AO=.94-.39*UV.y;
 ROUGHNESS=.84;
 SPECULAR=.15;
}
