shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform float motion = 0.;
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 offset=uv-vec2(.5,.49);
    vec3 rgb=texture(screen_texture,uv).rgb;
    float edge=smoothstep(.19,.575,length(offset));
    vec2 v=offset*motion*edge*.022;
    if(motion>.06){
        rgb=rgb*.4+.2*(texture(screen_texture,uv-v).rgb+
            texture(screen_texture,uv-v*.43).rgb+texture(screen_texture,uv+v*.34).rgb);
    }
    // Giữ rõ nhân vật và bảng điều khiển. Tách nhẹ màu tối lạnh khỏi nắng ấm.
    float l=dot(rgb,vec3(.2126,.7152,.0722));
    rgb+=(vec3(.002,.019,.037)*(1.-smoothstep(.06,.57,l))+vec3(.012,.005,-.019)*l);
    rgb*=1.-.147*edge*edge;
    COLOR=vec4(rgb,1.);
}
