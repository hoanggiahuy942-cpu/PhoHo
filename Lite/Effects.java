package vn.phoho.lite;

import static java.lang.Math.*;

/** Một lô tam giác cộng sáng, không đọc lại màn hình. Có kiểm tra độ sâu. */
final class Effects {
    static final int STRIDE=9;
    final float[] data=new float[192*6*STRIDE];
    private static final int[] U={-1,1,-1,-1,1,1},V={-1,-1,1,1,-1,1};
    final Frame f;
    int size;
    Effects(Frame frame){f=frame;}
    // Quầng sáng luôn hướng về mắt. Vệt phản chiếu nằm sát mặt đường.
    void quad(float x,float y,float z,float w,float h,int rgb,float energy,boolean ground){
        if(energy<.015f||size+6*STRIDE>data.length)return;
        float dx=x-f.cx,dz=z-f.cz,front=dx*f.s+dz*f.c;
        if(front<.6f||front>47||abs(dx*f.c-dz*f.s)>front*f.aspect*.62f+w)return;
        energy*=min(1,(47-front)/18);
        float red=((rgb>>16)&255)/255f,green=((rgb>>8)&255)/255f,blue=(rgb&255)/255f;
        for(int k=0;k<6;k++){
            float u=w*U[k],v=h*V[k],depth=ground?v:v*f.down;
            data[size++]=x+u*f.c+depth*f.s;
            data[size++]=y+(ground?0:v*f.horizontal);
            data[size++]=z-u*f.s+depth*f.c;
            data[size++]=red;data[size++]=green;data[size++]=blue;data[size++]=energy;
            data[size++]=U[k];data[size++]=V[k];
        }
    }
    void lamp(float x,float z,float a,float reach,boolean pole){
        float u=(float)sin(a),v=(float)cos(a);
        float high=pole?5.43f:2.98f;
        int color=pole?0xffb461:0xff6345;
        float e=(.145f+.58f*f.dusk)*(1-f.day);
        quad(x+u*reach,high,z+v*reach,pole?1.66f:2.54f,pole?1.66f:.74f,color,e,false);
        quad(x+u*3.7f,.041f,z+v*3.7f,1.32f,3.97f,color,e*.31f,true);
    }
    void car(float x,float z,float a,boolean bike,boolean mini,boolean braking,boolean lights,int style){
        float u=(float)sin(a),v=(float)cos(a),side=bike?0:mini?.56f:.62f;
        float front=bike?.62f:mini?1.72f:2.45f,back=bike?.96f:front;
        float y=bike?.73f:.94f,head=bike?1.15f:y;
        if(style==1||style==5){front=.38f;back=.82f;y=.804f;head=1.04f;}
        else if(style==4){front=.666f;back=.78f;y=.822f;head=.716f;}
        float red=braking?.97f-.71f*f.day:lights?.48f:.045f;
        for(int sign=-1;sign<=1;sign+=2){
            float dx=x+side*v*sign,dz=z-side*u*sign;
            quad(dx-u*back,y,dz-v*back,.62f,.47f,0xff210a,red,false);
            if(lights)quad(dx+u*front,head,dz+v*front,.9f,.76f,0xffe2ac,.82f,false);
            if(bike)break;
        }
        quad(x-u*(back+1),.045f,z-v*(back+1),bike?.59f:1.3f,2.16f,0xff260e,red*.52f,true);
        if(lights)quad(x+u*(front+1.36f),.046f,z+v*(front+1.36f),bike?.77f:1.66f,3.5f,0xffbb73,.35f,true);
    }
    // Hạt quanh xe cuốn theo gió. Tái dùng lô đèn, không tạo đối tượng mỗi khung.
    void petals(float t,float x,float z,boolean low){
        for(int i=0;i<(low?24:68);i++){
            float phase=i*19.632f+t;
            float h=3.7f-(t*.71f+i*.411f)%3.62f;
            float w=(i*6.123f+t*.63f-z+480)%16-6;
            float near=max(0,1-abs(w)*.33f);
            float u=(float)sin(i*351.72f+t*.68f)*2.38f+.42f*(float)sin(phase*2.2)+near*.23f*x;
            quad(u,h+near*.32f,z+w,.029f+abs((float)cos(phase*3))*.041f,.032f,
                    i%4==0?0xff6025:0xffba1e,1.21f,false);
        }
    }
    void weather(float t,boolean low){
        // Hạt theo chuỗi cố định: không tạo Random hay cấp phát từng hạt.
        if(f.day>.7f)return;
        boolean rain=f.dusk>.5f;
        int n=low?24:60;
        for(int i=0;i<n;i++){
            float z=1+(i*1.793f)%10;
            float x=((i*.683f+t*(rain?.02f:.027f))%1-.5f)*z*1.25f*f.aspect;
            float y=((i*.433f+t*(rain?-.93f:.052f))%1+1)%1-.5f;
            float front=z*f.horizontal+y*z*f.down;
            float w=z*(rain?.0012f:.0025f);
            quad(f.cx+front*f.s+x*f.c,f.cy-z*f.down+y*z*f.horizontal,
                 f.cz+front*f.c-x*f.s,w,rain?w*19:w,rain?0x99bfff:0xffc268,
                 abs(f.dusk-.5f)*(rain?.47f:.68f),false);
        }
    }
}
