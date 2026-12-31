precision mediump float;
varying mediump vec4 radiance;
varying mediump vec2 offset;
void main(){
    float k=max(0.,1.-dot(offset,offset));
    gl_FragColor=vec4(radiance.rgb*k*k*k*radiance.a,1.);
}
