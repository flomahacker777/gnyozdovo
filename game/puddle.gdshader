shader_type spatial;
uniform float wet;
uniform float snow;
uniform int tier;
varying vec2 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
vec2 ripple(vec2 p){
 vec2 cell=floor(p);
 float seed=fract(sin(dot(cell,vec2(51.96,33.17)))*4123.);
 vec2 v=fract(p)-.5;
 float r=length(v);
 float age=fract(TIME*1.41+seed);
 float wave=(r-.45*age)*56.;
 return v/max(.008,r)*cos(wave)*exp(-abs(wave)*.36)*(1.-age);
}
void fragment(){
 vec2 waves=vec2(0.);
 if(tier>0 && wet>.4)waves=ripple(world*3.)+ripple(world*2.7+.44);
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(waves.x,0.,waves.y)*.13*wet);
 float f=.024+.976*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),5.);
 ALBEDO=mix(vec3(.045,.037,.03)*(1.-f*.74),vec3(.28,.32,.35),snow);
 ROUGHNESS=mix(.72,.058,wet)+snow*.09;
 SPECULAR=mix(.23,.48,wet);
 METALLIC=wet*(.21+f*.42);
}
