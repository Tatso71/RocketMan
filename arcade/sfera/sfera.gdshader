shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 tint : source_color;
uniform bool window = false;
uniform bool lamp = false;
uniform bool metal = false;
void fragment(){
    vec3 n=normalize(NORMAL);
    float d=dot(n,normalize(vec3(-.44,.78,.51)));
    float a=.26+.26*smoothstep(-.32,.05,d)+.28*smoothstep(.04,.25,d)+.26*smoothstep(.3,.98,d);
    vec3 c=tint.rgb*a*mix(vec3(.77,.74,1.),vec3(1.,.98,.86),smoothstep(-.6,.6,n.y));
    float spec=max(0.,dot(n,normalize(vec3(-.31,.53,.80))));
    float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
    c+=vec3(.85,.94,1.)*(pow(spec,metal?62.:28.)*(metal?.55:.18)+rim*.12);
    if(window){
        c=mix(vec3(.002,.045,.086),vec3(.004,.50,.49),smoothstep(.25,.95,-n.y));
        c+=vec3(.012,.22,.21)*smoothstep(.06,.32,n.y);
        c+=vec3(.17,.8,.83)*rim*.8+vec3(.78,1.,1.)*(smoothstep(.977,.996,spec)+.21*pow(spec,18.));
    }
    if(lamp) c=tint.rgb*1.6;
    ALBEDO=OUTPUT_IS_SRGB?pow(max(c,vec3(0)),vec3(.4545)):c;
}
