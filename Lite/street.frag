precision highp float;
varying mediump vec3 color;
varying mediump float opacity;
varying highp vec3 world;
varying highp float distanceZ;
varying mediump vec4 surface;
uniform vec3 lens;
uniform vec4 festival;
uniform vec3 eye;
uniform float clock;
uniform float day,dusk;
uniform sampler2D road,pavers,plaster,leaves,signs;
uniform sampler2D shadows;
uniform sampler2D asphalt;
uniform samplerCube environment;

// Đường cong ACES fitted, tính trên RGB gần tuyến tính của màu đỉnh.
vec3 film(vec3 c){
    vec3 x=max(c,vec3(0.));
    x=1.15*x*x;
    x=sqrt(clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.));
    x=(x-.5)*1.055+.5;
    return mix(vec3(dot(x,vec3(.2126,.7152,.0722))),x,.94);
}
vec3 env(vec3 r){
    vec3 e=textureCube(environment,r).rgb;
    return mix(e,e.bgr*vec3(.44,.54,.62),dusk);
}
void main(){
    bool studio=day>1.5;
    float daylight=min(day,1.);
    vec3 sun=normalize(vec3(-.216,.129,.968));
    vec3 d=normalize(world-eye);
    float halo=exp(-6.2*distance(sun,d))*(1.-dusk);
    halo*=1.-daylight;
    vec3 key=mix(mix(vec3(.98,.81,.728),vec3(.44,.46,.565),dusk),vec3(.913,.93,.963),daylight);
    vec3 rgb=color*key;
    rgb+=mix(vec3(.02,.009,.051),vec3(.036,.017,.077),dusk);
    rgb=mix(rgb,color*key+vec3(.012,.017,.023),daylight);
    float mode=floor(-surface.w+.5);
    vec2 wallUV=vec2(world.x+world.z,-world.y);
    if(mode==14.){
        // Bóng tiếp xúc mềm dưới lốp và khối động cơ trên sàn liền phông.
        vec2 p=abs(world.xz);
        vec2 t=vec2(p.x,p.y-.625);
        float shade=.39*exp(-dot(p*p,vec2(11.,1.86)))+.48*exp(-dot(t*t,vec2(180.,34.)));
        vec3 floorCol=mix(vec3(.748,.779,.806),vec3(.893,.913,.923),smoothstep(.5,5.,length(p)));
        gl_FragColor=vec4(floorCol*(1.-shade),1.);
        return;
    }
    if(mode==15.){
        rgb=color*vec3(1.65,1.21,.85)+vec3(.34,.045,.003);
    }else if(mode==16.){
        vec4 petal=texture2D(leaves,surface.xy);
        if(petal.a<.40)discard;
        float wrap=max(0.,dot(d,normalize(vec3(-1.,.93,.46))));
        rgb=petal.rgb/petal.a*(.54+.53*color.b)+vec3(.52,.205,.014)*wrap*wrap;
    }else if(mode==17.||mode==18.){
        vec2 p=world.xz;
        vec3 grain=texture2D(road,p*.165).rgb;
        vec4 tex=texture2D(asphalt,p*.177);
        float wet=mode==17.?smoothstep(.49,.584,grain.b+.059*(tex.b-.5)):dusk*.59;
        float rough=mix(.51+.39*tex.b,.084,wet);
        vec2 slope=(tex.rg-.5)*(.023+rough*.21);
        vec3 ray=reflect(d,normalize(vec3(slope.x,1.,slope.y)));
        float f=pow(1.-abs(d.y),3.);
        vec3 reflection=env(ray);
        if(mode==17.&&festival.y>.5){
            reflection=texture2D(pavers,gl_FragCoord.xy*festival.zw+slope*.112).rgb;
        }
        float grit=(.104+.86*grain.r)*(.82+.32*tex.a);
        if(mode==17.)grit*=grain.g;
        rgb=vec3(grit)*key*vec3(.94,.934,.985)*(1.-wet*.45);
        rgb=mix(rgb,reflection,wet*(.34+f*.49));
        rgb+=pow(max(0.,dot(ray,sun)),18.+wet*67.)*vec3(.62,.29,.071)*wet;
    }else if(mode==19.){
        vec2 n=texture2D(asphalt,world.xz*vec2(.075,.18)+clock*.017).rg-.5;
        vec3 r=reflect(d,normalize(vec3(n.x*.23,1.,n.y*.28)));
        rgb=mix(vec3(.12,.31,.286)*key,env(r),.14+.53*pow(1.-abs(d.y),3.));
        rgb+=vec3(1.,.62,.18)*pow(max(0.,dot(r,sun)),54.)*(1.-dusk);
    }else if(mode==22.){
        vec3 stone=texture2D(pavers,world.xz*.385).rgb;
        rgb=stone*vec3(.93,.89,.82)*key;
    }else if(mode==21.){
        if(fract((world.x+world.z)*.18)>.56)discard;
        rgb=vec3(.97,.74,.35)*key;
    }else if(mode==12.){

        rgb=texture2D(signs,surface.xy).rgb*mix(vec3(.98,.97,.93),vec3(1.24,.96,.71),dusk);
    }else if(mode==5.){
        vec4 leaf=texture2D(leaves,surface.xy);
        if(leaf.a<.42)discard;
        rgb=leaf.rgb/max(.44,leaf.a)*(.37+color.b*.99)*key*vec3(.92,.985,.91);
    }else if(mode==4.){
        rgb=color*key*(.10+texture2D(plaster,wallUV*vec2(.74,.32)).rgb*1.07);
    }else if(mode==2.||mode==3.||mode==13.){
        vec3 wear=texture2D(plaster,wallUV*.32).rgb;
        float stain=texture2D(plaster,wallUV*.082).g;
        rgb*=clamp(wear*1.18+stain*.77-.18,.24,1.18);
        if(abs(festival.x)==1.){
            float weather=texture2D(road,wallUV*vec2(.33,.112)).b;
            rgb*=.68+.46*weather+.16*smoothstep(.18,2.,world.y);
        }
        if(mode==2.&&world.x>400.)rgb*=.60+.4*smoothstep(.04,3.4,world.y);
        if(mode==3.)rgb*=vec3(.93,.974,.935);
        // Nhịp cửa sổ, lam và gờ hắt sáng trên nhà xa. Không vẽ thêm mesh.
        if(mode==13.){
            vec2 pane=abs(fract(vec2((world.x+.73*world.z)*.347,(world.y-.21)*.315))-.5);
            float border=max(pane.x*1.07,pane.y);
            vec3 glass=mix(vec3(.102,.177,.171),vec3(.28,.344,.316),stain)*key;
            glass*=.61+.39*smoothstep(.012,.035,min(pane.x,pane.y));
            rgb=mix(glass,rgb,smoothstep(.27,.292,border));
            rgb*=.82+.18*smoothstep(.29,.36,pane.y);
        }
    }else if(mode==6.||mode==7.){
        float small=texture2D(road,wallUV*1.38).r;
        rgb*=.922+small*.27;
        if(mode==7.)rgb*=vec3(.878,.753,.655);
    }else if(mode==11.){
        rgb*=.42+1.27*texture2D(plaster,world.xz*.41).g;
    }else if(mode==9.){
        float ripple=texture2D(asphalt,world.xz*vec2(.06,.22)+clock*.015).b;
        if(ripple>.77)discard;
        rgb=mix(vec3(.24,.352,.29),rgb,.42+.29*ripple)*(1.-dusk*.6);
    }else if(surface.w>1.9){
        rgb=studio?color*1.28:color*(1.+.35*dusk-.39*daylight);
    }else if(surface.w>0.){
        // Lớp sơn bóng kết hợp ảnh môi trường với đốm phản quang hẹp.
        vec3 r=normalize(surface.xyz);
        const float coatRoughness=.14;
        const float metallic=.63;
        vec3 f0=mix(vec3(.04),color,metallic);
        float flash=pow(max(dot(r,sun),0.),2./(coatRoughness*coatRoughness));
        vec3 reflected=env(r)*mix(vec3(1.,.77,.54),vec3(1.),daylight);
        if(studio){
            // Vệt phản chiếu đèn mềm trên lớp sơn.
            float strip=smoothstep(.16,.27,r.y)*(1.-smoothstep(.39,.56,r.y));
            reflected=mix(vec3(.20,.24,.30),vec3(.87,.935,1.),smoothstep(-.3,.9,r.y));
            reflected+=vec3(.51,.52,.49)*strip;
            rgb=rgb*(.83+.29*max(0.,r.y))+reflected*(surface.w*.56+.042);
        }else rgb=mix(rgb,reflected,surface.w)+reflected*f0*.19;
        if(!studio)rgb+=vec3(1.,.79,.45)*flash*1.28*(1.-dusk);
    }else if(!studio&&world.y<.16&&festival.x==0.){
        vec2 atlas=world.x>400.?vec2((world.x-512.)/1024.,.75+world.z/2048.):
            vec2(.5,.25)+world.xz*vec2(3.5/1024.,3.5/2048.);
        vec2 p=world.xz;
        float fresnel=pow(1.-abs(d.y),4.);
        if((max(abs(p.x),abs(p.y))<46.8 || abs(world.y-.13)<.001) && world.y>.1){
            float wave=texture2D(asphalt,vec2(p.x*.031,p.y*.077+clock*.019)).b*2.-1.;
            vec3 r=reflect(d,normalize(vec3(.025*wave,1.,.028*wave)));
            float ripple=texture2D(asphalt,p*vec2(.019,.18)-clock*.015).g;
            vec3 lake=mix(vec3(.13,.27,.28),vec3(.34,.449,.36),daylight);
            vec3 waterSky=mix(vec3(.95,.55,.31),vec3(.65,.744,.76),daylight);
            rgb=mix(lake,waterSky,.10+.4*fresnel+.115*wave+.14*ripple)*(1.-dusk*.73);
            rgb+=vec3(1.,.64,.23)*(1.-daylight)*pow(max(dot(r,sun),0.),49.)*(1.-dusk);
        }else{
            bool tavern=abs(world.x-(1192.+.135*(world.z+226.)))<4.5&&world.z> -284.&&world.z< -198.;
            if(mode==8.||mode==10.||(tavern&&mode==1.)){
                vec3 stone=texture2D(pavers,p*.34).rgb;
                rgb=mix(stone,vec3(dot(stone,vec3(.299,.587,.114))),.69)*key;
                rgb*=mode!=10.?vec3(.79,.856,.949):vec3(1.,1.01,1.);
                rgb+=vec3(.038,.054,.076)*fresnel;
            }else if(mode==1.){
                rgb*=.18+texture2D(road,p*.19).rgb*2.35;
                vec4 tex=texture2D(asphalt,p*.133);
                float rough=max(.085,tex.b-.24*dusk);
                float wet=(1.-smoothstep(.17,.68,rough))*(1.-.93*daylight);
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
    bool alley=abs(festival.x)==1.;
    if(alley&&mode!=15.&&surface.w<1.9){
        // R nắng trực tiếp, G hắt sáng bậc một, B bầu trời và che khuất góc tường.
        float rx=world.x;
        if(abs(rx)>3.48)rx=sign(rx)*(4.+min(7.97,world.y));
        vec3 light=texture2D(shadows,vec2((rx+12.)/24.,world.z/48.)).rgb;
        vec3 tint=vec3(.38,.406,.47)+light.b*vec3(.47,.466,.51)
                 +light.g*vec3(.37,.25,.124)+light.r*vec3(.72,.52,.296);
        rgb*=mix(tint,vec3(1.),mode==17.?.22:mode==16.?.29:.0);
    }
    float m=max(distanceZ-7.,0.)/lens.z;
    if(lens.y>3.)m*=.58;
    float mist=1.-exp(-mix(3.7,1.56,daylight)*m*m);
    vec3 fog=mix(vec3(1.,.56,.355),vec3(.212,.164,.349),dusk)+vec3(.94,.54,.2)*halo;
    fog=mix(fog,vec3(.816,.86,.869),daylight);
    if(alley){
        mist=1.-exp(-.00235*max(0.,distanceZ-5.)*max(0.,distanceZ-5.));
        fog=vec3(.915,.836,.75);
    }
    vec3 mapped=film(rgb+vec3(.24,.086,.023)*halo);
    vec3 neutral=mix(vec3(dot(rgb,vec3(.299,.587,.114))),rgb,.81);
    mapped=mix(mapped,neutral,daylight*.81);
    gl_FragColor=vec4(mix(mapped,fog,mist),alley&&opacity==1.?clamp(distanceZ/48.,0.,1.):opacity);
}
