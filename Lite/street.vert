attribute vec3 pos;
attribute vec3 instance;
uniform vec4 festival;
attribute vec4 tint;
uniform vec4 model;
uniform vec4 turn;
uniform vec3 eye;
uniform vec4 basis;
uniform vec3 lens;
uniform float limb;
// RGB của áo hoặc trạng thái hai đèn. W là góc nghiêng thân xe.
uniform vec4 style;
varying mediump vec4 surface;
varying mediump vec3 color;
varying mediump float opacity;
varying highp vec3 world;
varying highp float distanceZ;
void main(){
    vec3 p=pos*model.w;
    float codeId=floor(tint.a*255.+.5);
    if(festival.x>1.5&&codeId==53.)p.y*=style.x;
    if(limb>0.5) {
        p.yz=vec2(p.y*turn.w-p.z*turn.z,p.y*turn.z+p.z*turn.w);
    } else {
        p.xz*=turn.zw;
    }
    if(limb<-.5 && turn.z<.9 && p.y>1.)p.y=2.45+(p.y-3.2)*.32;
    if(style.w<1.5)p.x-=style.w*p.y;
    world=model.xyz+instance+vec3(p.x*turn.y+p.z*turn.x,p.y,p.z*turn.y-p.x*turn.x);
    // Phản chiếu tháp trên mặt phẳng hồ, quy về vị trí mặt nước để kiểm tra độ sâu.
    if(style.w>1.5){
        world.y=.26-world.y;
        world=eye+(world-eye)*((eye.y-.157)/max(.01,eye.y-world.y));
    }
    vec3 v=world-eye;
    if(festival.x<-.5)v.y=.086-world.y-eye.y;
    float front=dot(v.xz,basis.xy);
    float depth=front*basis.w-v.y*basis.z;
    float up=front*basis.z+v.y*basis.w;
    float side=v.x*basis.y-v.z*basis.x;
    gl_Position=vec4(side*lens.x,up*lens.y,1.006*depth-.782,depth);
    distanceZ=limb<-.5?0.:depth;
    color=tint.rgb;
    float material=codeId;
    opacity=1.;
    if(abs(material-60.)<.1)opacity=max(0.,.93-length(pos.xz*model.w));
    surface=vec4(0.);
    if(style.w>1.5){surface.w=-9.;if(material==45.)color=vec3(.21,.35,.12);}
    else if(material>239.){
        float power=material>250.?1.:material<241.5?.14+style.x*1.25+style.y*.34:.12+style.y*1.24;
        color*=.42+power;
        surface.w=2.+power;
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
            surface.xyz=reflect(ray,normal);
            surface.w=.14+.49*edge*edge;
        }else{
            float rim=max(0.,dot(normal,vec3(-.216,.0,.968)));
            color+=vec3(.57,.17,.108)*rim*edge*edge;
        }
    }else if(material==85.)surface.w=-1.;
    else if(material==40.){color*=style.rgb;surface.w=-6.;}
    else if(material>=42.&&material<=62.&&material!=60.){
        // 42 tường, 43 đá tháp, 44 vỏ cây, 45 lá, 46 vải, 47 da,
        // 48 đường lát đá, 49 ảnh phản chiếu, 50 gạch hè, 51 cỏ, 52 biển hiệu, 53 vách nhà phía xa.
        surface.w=40.-material;
        if(material==45.||material==52.||material==56.)surface.xy=tint.rg;
    }
}
