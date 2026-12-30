attribute vec3 pos;
attribute vec4 tint;
uniform vec4 model;
uniform vec4 turn;
uniform vec3 eye;
uniform vec4 basis;
uniform vec3 lens;
uniform float limb;
varying mediump vec3 color;
varying mediump float opacity;
varying highp vec3 world;
varying highp float distanceZ;
void main(){
    vec3 p=pos*model.w;
    if(limb>0.5) {
        p.yz=vec2(p.y*turn.w-p.z*turn.z,p.y*turn.z+p.z*turn.w);
    } else {
        p.xz*=turn.zw;
    }
    if(limb<-.5 && turn.z<.9 && p.y>1.)p.y=2.45+(p.y-3.2)*.32;
    world=model.xyz+vec3(p.x*turn.y+p.z*turn.x,p.y,p.z*turn.y-p.x*turn.x);
    vec3 v=world-eye;
    float front=dot(v.xz,basis.xy);
    float depth=front*basis.w-v.y*basis.z;
    float up=front*basis.z+v.y*basis.w;
    float side=v.x*basis.y-v.z*basis.x;
    gl_Position=vec4(side*lens.x,up*lens.y,1.006*depth-.782,depth);
    distanceZ=limb<-.5?0.:depth;
    color=tint.rgb;
    float material=floor(tint.a*255.+.5);
    opacity=1.;
    if(abs(material-60.)<.1)opacity=max(0.,.93-length(pos.xz*model.w));
    if(material>250.){
        color=color*1.22+vec3(.16,.065,.025);
    }else if(material>99. || (material>9. && material<26.)){
        bool paint=material>99.;
        float code=material-(paint?100.:10.);
        float az=mod(code,16.)*.39269908;
        float ny=paint?floor(code/16.)/3.-1.:0.;
        vec2 n=vec2(sin(az),cos(az))*sqrt(max(0.,1.-ny*ny));
        vec3 normal=vec3(n.x*turn.y+n.y*turn.x,ny,n.y*turn.y-n.x*turn.x);
        vec3 ray=normalize(v);
        float edge=1.-abs(dot(normal,ray));
        if(paint){
            vec3 reflection=reflect(ray,normal);
            vec3 sky=mix(vec3(1.,.48,.29),vec3(.17,.31,.59),smoothstep(.0,.77,reflection.y));
            float glint=pow(max(dot(reflection,normalize(vec3(.62,.187,.82))),0.),48.);
            color=mix(color,sky,(.08+.33*edge*edge)*smoothstep(-.32,.18,reflection.y));
            color+=vec3(1.,.85,.56)*glint;
        }else{
            float rim=max(0.,dot(normal,vec3(.62,.0,.78)));
            color+=vec3(.49,.16,.104)*rim*edge*edge;
        }
    }
}
