vec3 pavement(vec3 base,vec3 scars,float damp,float grit_value){
 float cut=clamp(scars.b*.64+scars.g*.21,0.,.86);
 return base*(1.-scars.r*.32)*(1.-cut)*(1.-damp*.38)*(.94+grit_value*.34);
}
