precision highp float;
varying highp vec3 ray;
uniform float clock;
void main(){
    vec3 d=normalize(ray);
    vec3 sun=normalize(vec3(.62,.187,.82));
    float r=distance(d,sun);
    vec3 peach=vec3(1.,.695,.55);
    vec3 sky=mix(peach,vec3(.70,.53,.71),smoothstep(.02,.34,d.y));
    sky=mix(sky,vec3(.145,.4,.595),smoothstep(.22,.68,d.y));
    float cloud=sin(d.y*99.+2.5*sin(d.x*6.+clock*.022)+sin(d.z*21.))
        +.7*sin(d.y*176.+d.x*7.+clock*.08)+.45*sin(d.y*276.+d.z*23.);
    sky+=vec3(.18,.106,.05)*smoothstep(.96,2.2,cloud)*smoothstep(.06,.2,d.y);
    sky+=vec3(1.,.57,.13)*exp(-6.2*r)*.76;
    sky=mix(sky,vec3(1.,.974,.75),1.-smoothstep(.054,.059,r));
    gl_FragColor=vec4(sky,1.);
}
