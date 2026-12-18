shader_type spatial;
render_mode cull_disabled;
uniform float wet;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
 float grain=fract(52.982*fract(dot(floor(local.xz*640.+local.y*403.),vec2(.06711,.005837))));
 float sparkle=(grain-.5)*.11*(1.-smoothstep(2.,6.,length(VERTEX)));
 ALBEDO=mix(vec3(.005,.063,.029),vec3(.024,.118,.074),edge)*(1.+sparkle);
 METALLIC=.59;
 ROUGHNESS=.29+sparkle-.085*wet;
 SPECULAR=.49;
 CLEARCOAT=.84;
 CLEARCOAT_ROUGHNESS=.15-.07*wet;
}
