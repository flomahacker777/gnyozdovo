shader_type spatial;
render_mode cull_disabled;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D finish_map:repeat_enable,filter_linear_mipmap;
uniform sampler2D clay:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D clay_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D clay_arm:repeat_enable,filter_linear_mipmap;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color;
uniform int kind;
uniform float wet;
uniform float snow;
uniform sampler2D weather:filter_linear_mipmap;
uniform int tier=2;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=UV2;
 vec2 cell=abs(fract(UV)-.5);
 float lum=texture(grit,uv*.19).r;
 float streak=texture(grit,uv*vec2(.65,.068)).r;
 vec2 stone=uv*.96+COLOR.b*2.; vec3 brick=texture(clay,stone).rgb;
 float l=dot(brick,vec3(.33));
 vec3 c=tint*(.32+2.1*l);
 if(kind==1){c=tint*mix(1.,.54,smoothstep(.485,.499,max(cell.x,cell.y)));}
 if(kind==2){c=tint*(.95+.1*lum);}
 if(kind==3){c=mix(brick*vec3(1.22,.74,.46),vec3(.54,.44,.32),smoothstep(.39,.64,lum+streak*.06)*smoothstep(-.8,.65,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).x*(-1.)+.1));}
 if(kind==3)c*=mix(vec3(1.,.51,.35),vec3(1.),smoothstep(.0,.8,-(INV_VIEW_MATRIX*vec4(NORMAL,0.)).x)); float damp=smoothstep(-.66,-.19,uv.y);
 float aged=clamp(.83+(lum-.48)*.8+(streak-.47)*.91-damp*.37,.28,1.17);
 aged*=mix(.48,1.16,texture(weather,COLOR.rg).r); float frame=1.-smoothstep(.247,.255,max(cell.x,cell.y));
 if(UV.x<0. || ((kind==2 || kind==3) && UV.x>=2. && abs((INV_VIEW_MATRIX * vec4(NORMAL,0.)).z)>.8))frame=0.;
 if(kind==0||kind==3){
  if(tier>0){NORMAL_MAP=texture(clay_n,stone).rgb;NORMAL_MAP_DEPTH=.65*(1.-frame);}
  AO=texture(clay_arm,stone).r;
 }
 vec2 finish_uv=kind==1?(UV+.5)*.5:uv/2.5;
 vec3 packed=texture(finish_map,finish_uv).rgb;
 if(tier>0 && kind!=3){
  NORMAL_MAP=texture(relief,finish_uv).rgb;
  NORMAL_MAP_DEPTH=.48*(1.-frame);
  AO=packed.b;
  c*=packed.r*1.43;
 }
 float stain=(1.-smoothstep(.0,.41,abs(cell.x-.22)))*smoothstep(.14,.28,fract(UV.y))*(1.-smoothstep(.25,.5,fract(UV.y)));
 aged*=1.-stain*max(0.,streak-.22)*.39;
 ALBEDO=mix(c*aged,mix(vec3(.58),vec3(.066,.084,.093),1.-step(.219,max(cell.x,cell.y))),frame);
 float runoff=wet*smoothstep(.27,.76,streak+.13*damp);
 ALBEDO*=1.-runoff*.22;
 ALBEDO=mix(ALBEDO,vec3(.57,.61,.68),snow*.64*smoothstep(-.24,.0,uv.y));
 ROUGHNESS=mix(.44+.5*packed.g-runoff*.31,.24,frame);
}
