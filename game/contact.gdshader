shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 vec2 d=abs(UV*2.-1.);
 float soft=1.-smoothstep(.42,1.,max(d.x,d.y)+.11*dot(d,d));
 ALBEDO=vec3(.003,.004,.006);
 ALPHA=.72*soft;
}
