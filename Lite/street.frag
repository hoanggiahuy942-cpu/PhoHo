precision highp float;
varying mediump vec3 color;
varying mediump float opacity;
varying highp vec3 world;
varying highp float distanceZ;
varying mediump vec4 surface;
uniform vec3 lens;
uniform vec3 eye;
uniform float clock;
uniform float dusk;
uniform sampler2D shadows;
uniform sampler2D asphalt;
uniform samplerCube environment;

// Đường cong ACES fitted, tính trên RGB gần tuyến tính của màu đỉnh.
vec3 film(vec3 c){
    vec3 x=max(c,vec3(0.));
    x=1.15*x*x;
    x=sqrt(clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.));
    x=(x-.5)*1.055+.5;
    return mix(vec3(dot(x,vec3(.2126,.7152,.0722))),x,1.09);
}
vec3 env(vec3 r){
    vec3 e=textureCube(environment,r).rgb;
    return mix(e,e.bgr*vec3(.44,.54,.62),dusk);
}
void main(){
    vec3 sun=normalize(vec3(-.216,.129,.968));
    vec3 d=normalize(world-eye);
    float halo=exp(-6.2*distance(sun,d))*(1.-dusk);
    vec3 rgb=color*mix(vec3(1.04,.875,.823),vec3(.45,.485,.617),dusk);
    rgb+=mix(vec3(.02,.009,.051),vec3(.036,.017,.077),dusk);
    if(surface.w>1.9){
        rgb=color*(1.+.35*dusk);
    }else if(surface.w>0.){
        // Lớp sơn bóng kết hợp ảnh môi trường với đốm phản quang hẹp.
        vec3 r=normalize(surface.xyz);
        const float coatRoughness=.14;
        const float metallic=.63;
        vec3 f0=mix(vec3(.04),color,metallic);
        float flash=pow(max(dot(r,sun),0.),2./(coatRoughness*coatRoughness));
        vec3 reflected=env(r);
        rgb=mix(rgb,reflected,surface.w)+reflected*f0*.19;
        rgb+=vec3(1.,.79,.45)*flash*1.28*(1.-dusk);
    }else if(world.y<.16){
        vec2 atlas=world.x>400.?vec2((world.x-512.)/1024.,.75+world.z/2048.):
            vec2(.5,.25)+world.xz*vec2(3.5/1024.,3.5/2048.);
        vec2 p=world.xz;
        float fresnel=pow(1.-abs(d.y),4.);
        if((max(abs(p.x),abs(p.y))<46.8 || abs(world.y-.13)<.001) && world.y>.1){
            float wave=texture2D(asphalt,vec2(p.x*.031,p.y*.077+clock*.019)).b*2.-1.;
            vec3 r=reflect(d,normalize(vec3(.025*wave,1.,.028*wave)));
            rgb=mix(vec3(.065,.32,.41)*(1.-dusk*.68),env(r),.24+.63*fresnel);
            rgb+=vec3(1.,.64,.23)*pow(max(dot(r,sun),0.),49.)*(1.-dusk);
        }else{
            if(surface.w<-.5){
                vec4 tex=texture2D(asphalt,p*.133);
                float rough=max(.085,tex.b-.24*dusk);
                float wet=1.-smoothstep(.17,.68,rough);
                vec2 slope=(tex.rg-.5)*(.032+.118*rough);
                vec3 r=reflect(d,normalize(vec3(slope.x,1.,slope.y)));
                rgb*=.91+.19*tex.a-.18*wet;
                rgb=mix(rgb,env(r),(.085+.525*fresnel)*wet);
                rgb+=vec3(1.,.49,.2)*pow(max(dot(r,sun),0.),12.+wet*39.)*(.13+.71*wet)*(1.-dusk);
            }
            float shade=texture2D(shadows,atlas).r;
            rgb*=mix(vec3(1.),vec3(.47,.53,.77),shade);
        }
    }
    float m=max(distanceZ-7.,0.)/lens.z;
    float mist=1.-exp(-3.7*m*m);
    vec3 fog=mix(vec3(1.,.56,.355),vec3(.212,.164,.349),dusk)+vec3(.94,.54,.2)*halo;
    gl_FragColor=vec4(mix(film(rgb+vec3(.24,.086,.023)*halo),fog,mist),opacity);
}
