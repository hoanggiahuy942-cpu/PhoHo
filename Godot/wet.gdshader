shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform bool reflected=false;
varying vec2 point;
void vertex(){
    point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
    vec2 p=point*vec2(.163,-.163);
    vec3 tex=texture(grit,p).rgb;
    float wet=smoothstep(.49,.563,tex.b);
    vec2 slope=vec2(texture(grit,p+vec2(.002,0.)).r,texture(grit,p+vec2(0.,.002)).r)-tex.rr;
    vec3 n=normalize(vec3(slope.x*(1.-.96*wet),1.,slope.y*(1.-.96*wet)));
    NORMAL=normalize(mat3(VIEW_MATRIX)*n);
    ALBEDO=vec3(.228,.215,.226)*tex.g*tex.g*(tex.r*1.24+.14)*(1.-wet*.64);
    ROUGHNESS=mix(.75+tex.r*.23,.096,wet);
    float f=pow(1.-abs(dot(NORMAL,VIEW)),3.);
    if(reflected){
        vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*.031;
        EMISSION=texture(mirror,uv).rgb*wet*(.14+.48*f);
    }
}
