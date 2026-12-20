shader_type spatial;
uniform sampler2D albedo_map:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pbr:repeat_enable,filter_linear_mipmap;
uniform sampler2D normal_tex:hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color=vec3(1.);
uniform float rough=.78;
uniform float metal=0.;
uniform int kind=0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 paint=tint;
 ROUGHNESS=rough;
 METALLIC=metal;
 if(kind==1){
  vec2 u=UV*vec2(1.41,1.62);
  vec3 orm=texture(pbr,u).rgb;
  vec3 a=texture(albedo_map,u).rgb;
  paint*=mix(a,vec3(dot(a,vec3(.27,.59,.14))),.68);
  NORMAL_MAP=texture(normal_tex,u).rgb;
  NORMAL_MAP_DEPTH=.64;
  ROUGHNESS=orm.g;AO=orm.r;
 }else if(kind==2){
  paint*=texture(albedo_map,UV).rgb;
 }
 float sky=clamp(dot(COLOR.rgb,vec3(.333)),0.,1.);
 ALBEDO=paint*(.74+.26*sky);
 EMISSION=paint*(.105+.11*sky);
}
