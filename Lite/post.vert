attribute vec2 pos;
varying highp vec2 uv;
void main(){
    uv=pos*.5+.5;
    gl_Position=vec4(pos,0.,1.);
}
