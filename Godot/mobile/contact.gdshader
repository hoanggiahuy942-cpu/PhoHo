shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
    vec2 d=(UV-.5)*2.;
    float falloff=1.-smoothstep(.04,1.,dot(d,d));
    ALBEDO=vec3(.032,.019,.014);
    ALPHA=.42*falloff*falloff;
}
