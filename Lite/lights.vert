attribute vec3 pos;
attribute vec4 tint;
attribute vec2 uv;
uniform vec3 eye;
uniform vec4 basis;
uniform vec3 lens;
varying mediump vec4 radiance;
varying mediump vec2 offset;
void main(){
    vec3 v=pos-eye;
    float f=dot(v.xz,basis.xy);
    float depth=f*basis.w-v.y*basis.z;
    gl_Position=vec4((v.x*basis.y-v.z*basis.x)*lens.x,(f*basis.z+v.y*basis.w)*lens.y,1.006*depth-.782,depth);
    radiance=tint;
    offset=uv;
}
