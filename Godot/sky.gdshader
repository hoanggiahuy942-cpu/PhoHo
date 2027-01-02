shader_type sky;
uniform bool day=false;
void sky(){
    vec3 d=EYEDIR;
    vec3 c=mix(vec3(1.13,.552,.282),vec3(.75,.246,.315),smoothstep(.0,.25,d.y));
    c=mix(c,vec3(.09,.128,.327),smoothstep(.2,.77,d.y));
    vec3 sun=normalize(vec3(-.48,.32,-.86));
    float distance_to_sun=length(d-sun);
    float cloud=sin(d.y*64.+sin(d.x*8.)*3.)+.47*sin(d.y*131.+d.z*28.)+.31*sin(d.y*260.+sin(18.*d.x));
    c+=smoothstep(.36,1.71,cloud)*vec3(.28,.154,.09)*smoothstep(.1,.23,d.y);
    c+=vec3(1.6,.81,.29)*(exp(-7.*distance_to_sun)+3.*(1.-smoothstep(.035,.041,distance_to_sun)));
    if(day){
        c=mix(vec3(.89,.736,.61),vec3(.173,.342,.626),smoothstep(.0,.54,d.y));
        c+=vec3(.22,.18,.14)*smoothstep(.18,1.61,cloud)*smoothstep(.04,.26,d.y);
        c+=vec3(1.6,1.18,.78)*exp(-5.*distance_to_sun);
    }
    COLOR=mix(vec3(.086,.064,.09),c,smoothstep(-.17,.012,d.y));
}
