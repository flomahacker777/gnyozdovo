shader_type spatial;
uniform float night=0.;
varying float flat_id;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 flat_id=fract(sin(dot(anchor,vec3(31.3,17.1,43.2)))*3127.351);
}
void fragment(){
 vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
 float high=smoothstep(-.19,.25,ray.y);
 float veil=1.-smoothstep(.07,.14,abs(UV.x-.14-flat_id*.19));
 float drape=veil*(.65+.14*sin(113.*UV.x))*step(.42,flat_id);
 float edge=smoothstep(.0,.13,min(UV.y,1.-UV.y));
 vec3 room=mix(vec3(.012,.017,.024),vec3(.039,.071,.092),high)*(.44+.95*flat_id);
 ALBEDO=(room+vec3(.13,.124,.105)*drape)*(.55+.45*edge);
 ROUGHNESS=.115+.16*flat_id;
 METALLIC=.37;
 SPECULAR=.56;
 EMISSION=vec3(.81,.47,.21)*night*step(.69,flat_id)*(.28+.55*drape)*edge;
}
