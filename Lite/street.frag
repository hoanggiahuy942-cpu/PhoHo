precision highp float;
varying mediump vec3 color;
varying mediump float opacity;
varying highp vec3 world;
varying highp float distanceZ;
uniform vec3 lens;
uniform vec3 eye;
uniform float clock;
uniform sampler2D shadows;
void main(){
    vec3 sun=normalize(vec3(.62,.187,.82));
    vec3 d=normalize(world-eye);
    float angle=distance(sun,d);
    float glint=max(dot(reflect(d,vec3(0.,1.,0.)),sun),.0);
    vec3 rgb=color*vec3(1.13,.949,.847)+vec3(.025,.009,.056);
    if(world.y<.16){
        vec2 atlas=world.x>400.?vec2((world.x-512.)/1024.,.75+world.z/2048.):
            vec2(.5,.25)+world.xz*vec2(3.5/1024.,3.5/2048.);
        float shade=texture2D(shadows,atlas).r;
        vec2 p=world.xz;
        if((max(abs(p.x),abs(p.y))<46.8 || abs(world.y-.13)<.001) && world.y>.1){
            float ripple=.5+.5*sin(dot(p,vec2(4.8,7.2))+clock*1.41+2.3*sin(p.x*2.2-clock));
            rgb=mix(vec3(.08,.39,.485),vec3(.84,.57,.5),pow(1.-abs(d.y),5.));
            rgb+=vec3(1.,.67,.29)*pow(glint,42.)*ripple;
            rgb+=.11*ripple;
        } else {
            float grain=fract(52.982*fract(dot(floor(p*29.),vec2(.06711,.00584))));
            rgb*=.96+.08*grain;
            float damp=.5+.5*sin(dot(p,vec2(.63,1.46))+.45*sin(p.x*3.4));
            float wet=smoothstep(.31,.97,damp);
            float fresnel=pow(1.-abs(d.y),4.);
            rgb=mix(rgb,vec3(.95,.57,.50),fresnel*wet*.26);
            rgb+=vec3(.46,.24,.12)*pow(glint,9.)*(.45+.8*wet);
            rgb*=mix(vec3(1.),vec3(.51,.59,.78),shade);
        }
    }
    float mist=smoothstep(9.,lens.z,distanceZ);
    vec3 fog=vec3(1.,.695,.55)+vec3(.64,.38,.12)*exp(-6.2*angle);
    rgb+=vec3(.23,.097,.027)*exp(-6.*angle);
    gl_FragColor=vec4(mix(rgb,fog,mist),opacity);
}
