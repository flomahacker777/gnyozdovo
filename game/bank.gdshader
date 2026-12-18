shader_type spatial;
render_mode cull_disabled;
varying vec2 world;
void vertex(){world=VERTEX.xz;}
void fragment(){
 vec2 ripple=sin(world*vec2(4.,6.)+TIME*vec2(.73,.88))*.046;
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(ripple.x,1.,ripple.y));
 ALBEDO=vec3(.033,.077,.068);
 ROUGHNESS=.22;
 SPECULAR=.56;
}
