vec3 soil(vec3 grass,float trail,float noise_value,float wetness){
 float mix_amount=smoothstep(.025,.83,trail+noise_value*.55);
 return mix(grass,vec3(.28,.18,.097),mix_amount)*(1.-wetness*(.12+.31*mix_amount));
}
