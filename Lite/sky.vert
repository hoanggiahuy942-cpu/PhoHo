attribute vec2 screen;
uniform vec4 basis;
uniform vec3 lens;
varying highp vec3 ray;
void main(){
    vec2 q=screen/lens.xy;
    float front=basis.w+q.y*basis.z;
    ray=vec3(front*basis.x+q.x*basis.y,q.y*basis.w-basis.z,front*basis.y-q.x*basis.x);
    ray.y*=lens.z;
    gl_Position=vec4(screen,1.,1.);
}
