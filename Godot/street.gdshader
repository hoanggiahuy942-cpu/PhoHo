shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D flowers : source_color, filter_linear_mipmap;
uniform sampler2D sign_atlas : source_color, filter_linear_mipmap;
uniform sampler2D leaf : source_color, filter_linear_mipmap;
uniform sampler2D plaster : filter_linear_mipmap, repeat_enable;
uniform sampler2D pavement : filter_linear_mipmap, repeat_enable;
uniform sampler2D bounce : filter_linear_mipmap, repeat_enable;
uniform sampler2D stones : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D skin_map : source_color, filter_linear_mipmap;
uniform sampler2D features : source_color, filter_linear_mipmap;
uniform float ankle=0.;
uniform vec2 flex = vec2(0.);
uniform bool smooth_body = false;
uniform bool tet = true;
uniform vec4 palette : source_color = vec4(0.42,0.56,0.52,1.0);
uniform float brake = 0.0;
varying vec4 ink;
varying vec2 face_uv;
varying vec3 point;
void vertex(){
    ink=CUSTOM0;
    vec3 packed_uv=floor(ink.rgb*255.+.5);
    face_uv=(packed_uv.xy*16.+vec2(floor(packed_uv.b/16.),mod(packed_uv.b,16.)))/4095.;
    if(flex.x>0.){
        if(abs(ankle)>.001){
            float angle=ankle*smoothstep(.66,.756,-VERTEX.y);
            mat2 foot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
            VERTEX.yz=foot*(VERTEX.yz+vec2(.709,0.))-vec2(.709,0.);
            NORMAL.yz=foot*NORMAL.yz;
        }
        float a=flex.y*smoothstep(flex.x-.084,flex.x+.084,-VERTEX.y);
        mat2 rot=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
        VERTEX.yz=rot*(VERTEX.yz+vec2(flex.x,0.))-vec2(flex.x,0.);
        NORMAL.yz=rot*NORMAL.yz;
    }
    point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    if (abs(ink.a*255.-56.)<.1) {
        VERTEX.x+=.023*sin(TIME*2.6+point.z*2.+point.y*3.);
    }
}
void fragment(){
    // Các lưới gọn dùng mặt phẳng hai phía. Dựng pháp tuyến từ vi phân vị trí.
    vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if(smooth_body)n=normalize(NORMAL);
    NORMAL=dot(n,VIEW)<0.?-n:n;
    float t=floor(ink.a*255.+.5);
    vec3 base=pow(max(ink.rgb,vec3(.001)),vec3(2.05));
    vec2 uv=vec2(point.x-point.z,-point.y);
    ROUGHNESS=.79;
    if(t==68.){
        base=texture(skin_map,face_uv).rgb*vec3(.91,.79,.72);
        ROUGHNESS=.57;
        EMISSION=base*vec3(.08,.045,.036);
    }else if(t>=69.&&t<=71.){
        vec4 detail=texture(features,face_uv);
        if(detail.a<.38)discard;
        if(t==71.){
            base=detail.rgb*.7;
            ROUGHNESS=.16;
            CLEARCOAT=.88;
        }else{
            float v=(face_uv.x>.5?.008+detail.g*.063:.009+detail.g*.82);
            base=t==70.?vec3(.03,.017,.012):vec3(1.,.82,.73)*v;
            ROUGHNESS=.61;
        }
    }else if(t==62.||t==66.){
        vec2 p=point.xz;
        // Gạch vòng cung ở bồn phun, đá mài vuông dọc hồ.
        if(t==62.){
            float r=length(p);
            float angle=atan(p.x,p.y);
            vec2 q=vec2(angle*floor(r*3.85)*.16,r*3.85);
            q.x+=floor(q.y)*.5;
            vec2 border=abs(fract(q)-.5);
            base*=.41+.65*(1.-smoothstep(.42,.5,max(border.x,border.y)));
        }
        vec3 rock=texture(stones,p*.27).rgb;
        base*=.18+rock*1.44;
        ROUGHNESS=.55+rock.r*.42;
    }else if(t==63.){
        base*=.49+texture(plaster,uv*.21+point.xz*.11).rgb*.97;
    }else if(t==64.){
        ROUGHNESS=.16;
        METALLIC=.62;
    }else if(t==65.){
        EMISSION=vec3(.21,.25,.24)*(.6+.39*sin(41.*point.y+TIME*11.));
        ROUGHNESS=.14;
    }else if(t==56.||t==45.){
        vec4 a=texture(flowers,ink.xy);
        if(t==45.)a=texture(leaf,ink.xy);
        if(a.a<.48)discard;
        base=a.rgb*(.48+ink.b*.78);
        if(t==45.) EMISSION=base*.093;
        if(t==56.)EMISSION=base*(.25+.58*pow(max(0.,dot(VIEW,mat3(VIEW_MATRIX)*normalize(vec3(-1.,.6,-.45)))),2.));
    }else if(t==52.){
        base=texture(sign_atlas,ink.xy).rgb;
        EMISSION=base*.34;
    }else if(t==58.){
        vec3 road=texture(pavement,point.xz*.173).rgb;
        base=vec3(.033)+road*road*.55;
        ROUGHNESS=.53;
    }else if(t==59.){
        vec2 ripples=texture(plaster,point.xz*vec2(.06,.18)+TIME*.012).rg-.5;
        NORMAL=mat3(VIEW_MATRIX)*normalize(vec3(ripples.x*.21,1.,ripples.y*.21));
        ROUGHNESS=.17;
        METALLIC=.43;
        float fresnel=pow(1.-abs(dot(VIEW,NORMAL)),3.);
        base=vec3(.023,.074,.065)+ripples.y*.028;
        SPECULAR=.23;
        METALLIC=.16+.16*fresnel;
    }else if(t==61.){
        if(fract((point.x-point.z)*.19)>.55)discard;
    }else if(t==42.||t==43.||t==53.){
        vec3 wear=texture(plaster,uv*.33).rgb;
        base*=clamp(.16+wear*1.22+texture(plaster,uv*.063).b*.45,.27,1.21);
        base*=.47+.53*smoothstep(.0,1.55,point.y);
        if(t==53.){
            vec2 q=abs(fract(vec2(uv.x*.33,uv.y*.32))-.5);
            float v=max(q.x,q.y);
            base=mix(vec3(.035,.082,.096)*(.7+smoothstep(.01,.032,q.x)),base,smoothstep(.27,.302,v));
        }
    }else if(t==44.){
        base*=texture(plaster,uv*vec2(1.51,.26)).rgb*.83;
    }else if(t==40.){
        base*=palette.rgb;
        ROUGHNESS=.93;
    }
    else if(t==47.){
        ROUGHNESS=.48;
        base*=vec3(.83,.72,.7);
        EMISSION=base*vec3(.075,.032,.022);
    }else if(t==55.||t>=240.){
        EMISSION=base*(t==55.?2.4:t<242.?(.68+brake*5.):2.7);
    }else if(t>=100.){
        METALLIC=.44;
        ROUGHNESS=.19;
        CLEARCOAT=.94;
        CLEARCOAT_ROUGHNESS=.13;
    }else if(t==51.)base*=texture(plaster,point.xz*.2).rgb;
    if(tet&&point.y<7.9){
        float u=abs(point.x)>3.45?sign(point.x)*(4.+point.y):point.x;
        vec3 indirect=texture(bounce,vec2((u+12.)/24.,-point.z/48.)).rgb;
        AO=.56+.44*indirect.b;
        EMISSION+=base*vec3(.22,.135,.067)*indirect.g;
    }
    // Compatibility chiếu sáng trong sRGB, bù gamma cho màu đã tuyến tính hóa.
    ALBEDO=OUTPUT_IS_SRGB ? pow(max(base,vec3(0.0)),vec3(.65)) : base;
}
