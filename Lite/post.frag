precision highp float;
uniform sampler2D image;
uniform vec4 basis;
uniform vec3 eye;
// Tiêu cự ngang, dọc, khoảng nét (m) và vận tốc chuẩn hóa.
uniform vec4 lens;
varying highp vec2 uv;
void main(){
    vec4 mainTap=texture2D(image,uv);
    float depth=48.*mainTap.a;
    vec2 delta=uv-.5;
    float blur=smoothstep(1.4,12.,abs(depth-lens.z));
    vec2 motion=delta*lens.w*smoothstep(.16,.49,length(delta))*.035;
    vec2 coc=vec2(.0024,.0041)*blur;
    vec3 sum=mainTap.rgb*2.;
    float count=2.;
    // Chặn tràn màu hậu cảnh lên vai và mũ bảo hiểm.
    for(int i=0;i<4;i++){
        vec2 offset=i==0?vec2(-1.,-1.):i==1?vec2(1.,-1.):i==2?vec2(-1.,1.):vec2(1.,1.);
        vec4 tap=texture2D(image,uv+offset*coc+motion*(float(i)-1.5)*.54);
        float weight=1.-smoothstep(.02,.18,abs(tap.a-mainTap.a));
        sum+=tap.rgb*weight;count+=weight;
    }
    vec3 col=sum/count;
    // Tích phân sương sáng qua ba khoảng trống của dãy mái nhà, dừng tại điểm bị che.
    vec2 q=delta*2./lens.xy;
    float front=basis.w+q.y*basis.z;
    vec3 ray=vec3(front*basis.x+q.x*basis.y,q.y*basis.w-basis.z,front*basis.y-q.x*basis.x);
    float limit=min(depth,21.);
    float light=0.;
    for(int i=0;i<6;i++){
        vec3 p=eye+ray*limit*((float(i)+.5)/6.);
        float x=p.x+4.;
        float z=mod(p.z+x*.46,48.);
        float gap=min(min(abs(z-9.),abs(z-27.)),abs(z-39.));
        light+=(1.-smoothstep(2.35,3.,gap))*smoothstep(3.7,4.45,p.y+x*.93);
    }
    col+=vec3(.0021,.00154,.00076)*limit*light;
    vec3 shadow=vec3(.007,.019,.026);
    col=mix(shadow,vec3(1.04,1.006,.94),clamp((col-.5)*1.06+.5,0.,1.));
    col*=1.-.225*dot(delta,delta);
    gl_FragColor=vec4(col,1.);
}
