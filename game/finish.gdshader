shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 solar;
uniform float shafts;
uniform float clarity;
uniform float grain;
uniform vec2 movement;
uniform float zoom;
vec3 sample_at(vec2 p){return textureLod(frame,p,0.).rgb;}
void fragment(){
 vec2 p=SCREEN_UV;
 vec2 dx=vec2(SCREEN_PIXEL_SIZE.x,0.);
 vec2 dy=vec2(0.,SCREEN_PIXEL_SIZE.y);
 vec3 c=sample_at(p);
 if(clarity>0.){
  vec3 adjacent=(sample_at(p+dx)+sample_at(p-dx)+sample_at(p+dy)+sample_at(p-dy))*.25;
  vec3 delta=c-adjacent;
  c+=delta*clarity*(1.-smoothstep(.03,.24,length(delta)));
 }
 vec2 velocity=movement+(p-.5)*zoom;
 if(dot(velocity,velocity)>.000001){
  c=(c*3.+sample_at(p+velocity*.5)+sample_at(p-velocity*.5)+sample_at(p+velocity)+sample_at(p-velocity))/7.;
 }
 if(shafts>.001){
  vec2 v=solar-p;
  float beam=0.;
  for(int i=1;i<=8;i++){
   vec3 sky=sample_at(p+v*float(i)*.111);
   beam+=smoothstep(.66,.94,dot(sky,vec3(.27,.64,.09)));
  }
  c+=vec3(1.,.79,.52)*shafts*beam*.012*exp(-dot(v,v)*5.);
 }
 float l=dot(c,vec3(.2126,.7152,.0722));
 c=mix(vec3(l),c,.945);
 c*=1.-.105*dot(p-.5,p-.5);
 c+=(fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))+TIME))-.5)*grain;
 COLOR=vec4(clamp(c,0.,1.),1.);
}
