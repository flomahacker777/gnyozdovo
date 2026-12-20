shader_type spatial;
#include "res://asphalt.gdshaderinc"
#include "res://soil.gdshaderinc"
uniform sampler2D indirect:filter_linear_mipmap;
uniform float snow;
uniform float energy=1.;
uniform sampler2D routes : filter_linear_mipmap;
uniform sampler2D land : filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D repairs : repeat_enable, filter_linear_mipmap;
uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D meadow_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D road_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D meadow_arm : repeat_enable, filter_linear_mipmap;
uniform int tier=2;
uniform float humidity=.6;
varying vec2 p;
varying float grade;
void vertex(){grade=length(NORMAL.xz);p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec3 baked=texture(indirect,(p+vec2(680.,320.))/vec2(1024.,768.)).rgb;
 vec3 m=texture(land,(p+vec2(680.,320.))/vec2(1024.,768.)).rgb;
 vec2 surface_class=texture(routes,(p+vec2(680.,320.))/vec2(1024.,768.)).rg;
 m.r=surface_class.r;
 m.b=max(m.b,surface_class.g*.82);
 float n=texture(grit,p*.32).r-.5;
 float w=texture(grit,p*.043).r-.5;
 float a=smoothstep(.22,.75,m.r+.78*n);
 float frontage=p.y-.298*p.x;
 if((p.x>-19. && p.x<58. && frontage>191. && frontage<212.) || (p.x>124. && p.x<165. && frontage>190. && frontage<218.))a=1.;
 if(p.x>46. && p.x<135. && frontage>190. && frontage<230.){
  float service=abs(p.x+.27*(p.y-210.)-64.);
  float entry=1.-smoothstep(5.,5.6,service+n);
  a=max(a,entry*(1.-smoothstep(220.,224.,frontage)));
  if(p.x>74. && frontage>198. && frontage<201.)a=1.;
  if(p.x>93. && p.x<102. && frontage<199.)a=1.;
  if(p.x>79. && frontage>200. && frontage<216.)m.b=max(m.b,.82);
  if(abs(p.x-128.+.35*(p.y-225.))<.83 && frontage<201.)m.b=.92;
 }
 vec3 wear=texture(repairs,p/13.).rgb;
 float wet=humidity*smoothstep(.076-.17*humidity,.145-.07*humidity,w+.15*n+.14*wear.g)*a;
 vec2 uv=p/3.6;
 vec3 grass=texture(meadow,uv*.84).rgb*vec3(.42,.73,.27);
 grass=mix(grass,vec3(dot(grass,vec3(.32))),.28);
 grass=soil(grass,m.b,n,humidity);
 float slope=smoothstep(.04,.21,grade+.065*n);
 float sand=smoothstep(.035,.22,w+.45*n)*(.32+.45*m.b);
 float gravel=smoothstep(.08,.31,n+w*.28)*max(m.b,slope);
 vec3 soil_tint=mix(vec3(.169,.117,.072),vec3(.195,.083,.045),slope);
 grass=mix(grass,soil_tint*(.87+.34*n),slope*.83);
 grass=mix(grass,vec3(.34,.26,.159),sand*(1.-slope));
 grass=mix(grass,vec3(.154,.144,.123)*(1.+n),gravel*.72);
 vec3 paving=pavement(texture(road,uv).rgb*.67,wear,humidity,n);
 vec3 arm=vec3(.9,.83,0.);
 if(tier>0){
  arm=mix(texture(meadow_arm,uv*.84).rgb,texture(road_arm,uv).rgb,a);
  NORMAL_MAP=mix(texture(meadow_n,uv*.84).rgb,texture(road_n,uv).rgb,a);
  NORMAL_MAP_DEPTH=mix(1.,.6,a)*(1.-wet);
 }
 float ice=snow*smoothstep(.08,.54,.67-.42*a+.19*w+1.1*n-.32*m.b);
 float contact=m.g*(1.-baked.r*.47);
 vec3 base=mix(grass,paving,a)*clamp(1.+n*.87+w*1.14,.55,1.39)*(1.-wet*.41);
 ALBEDO=mix(base,vec3(.64,.71,.79)*(1.+n*.52),ice)*contact;
 AO=arm.r*contact*(1.-baked.g*.72);
 EMISSION=ALBEDO*baked.b*vec3(.12,.079,.049)*energy;
 ROUGHNESS=mix(mix(max(.38,arm.g-.22*a)-humidity*a*.18,.074,wet),.88,ice);
 SPECULAR=.31+wet*.23;
}
