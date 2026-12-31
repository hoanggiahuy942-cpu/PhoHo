precision highp float;
varying highp vec3 ray;
uniform float clock;
uniform float day,dusk;
void main(){
    vec3 d=normalize(ray);
    // Giá trị 2 dành riêng cho phông liền trong nhà xe.
    if(day>1.5){
        gl_FragColor=vec4(mix(vec3(.893,.913,.923),vec3(.57,.656,.728),smoothstep(.0,.48,d.y)),1.);
        return;
    }
    float r=distance(d,normalize(vec3(-.216,.129,.968)));
    // Sắc cam ở chân trời thống nhất với sương trong street.frag.
    vec3 sky=mix(vec3(1.,.56,.355),vec3(.886,.305,.53),smoothstep(.01,.205,d.y));
    sky=mix(sky,vec3(.235,.208,.543),smoothstep(.135,.44,d.y));
    sky=mix(sky,vec3(.043,.132,.36),smoothstep(.39,.72,d.y));
    sky=mix(sky,mix(vec3(.212,.164,.349),vec3(.024,.035,.122),smoothstep(.0,.47,d.y)),dusk);
    float a=d.x*6.+clock*.027;
    float cloud=sin(d.y*61.+2.5*sin(a)+sin(d.z*19.))
        +.65*sin(d.y*129.+d.x*7.+clock*.084)+.32*sin(d.y*263.+d.z*19.);
    sky+=mix(vec3(.32,.207,.1),vec3(.068,.056,.082),dusk)*smoothstep(.45,2.,cloud)*smoothstep(.04,.18,d.y);
    sky+=vec3(1.,.57,.21)*exp(-6.2*r)*.94*(1.-dusk);
    sky=mix(sky,vec3(1.,.985,.801),(1.-smoothstep(.046,.049,r))*(1.-dusk));
    vec3 light=mix(vec3(.89,.90,.88),vec3(.392,.605,.757),smoothstep(-.05,.65,d.y));
    light+=.117*smoothstep(.42,1.93,cloud)*smoothstep(.05,.26,d.y);
    gl_FragColor=vec4(mix(sky,light,day),1.);
}
