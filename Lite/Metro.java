package vn.phoho.lite;

import java.nio.*;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import static java.lang.Math.*;

/** Dữ liệu ODbL, tọa độ mét theo gốc 105.85 E, 21.03 N. Chỉ giải mã các ô quanh xe. */
final class Metro {
    static final String[] NAMES={"Hồ Gươm","Hồ Tây","Ba Đình","Long Biên","Cầu Giấy","Đống Đa",
        "Hà Đông","Mỹ Đình","Hoàng Mai","Gia Lâm","Đông Anh","Sóc Sơn","Sơn Tây","Ba Vì","Chùa Hương","Phú Xuyên","Thạch Thất","Thanh Trì"};
    static final double[] LON={105.85363,105.8258,105.8352,105.8703,105.8004,105.8308,
        105.777,105.7656,105.8517,105.938,105.849,105.8488,105.5056,105.428,105.746,105.9096,105.5794,105.846};
    static final double[] LAT={21.0298,21.0586,21.0366,21.0451,21.035,21.016,
        20.9727,21.022,20.974,21.021,21.1389,21.258,21.138,21.194,20.618,20.743,21.054,20.948};
    final ByteBuffer raw;
    final String[] names;
    final int[] keys,offset;
    static final int MAX=4096;
    final float[] x=new float[MAX],z=new float[MAX],dx=new float[MAX],dz=new float[MAX],width=new float[MAX],len=new float[MAX];
    final int[] title=new int[MAX];
    int count,current,serial;
    float mx,mz;
    final ByteBuffer ground=ByteBuffer.allocateDirect(1024*1024).order(ByteOrder.nativeOrder());
    final Game.Mesh terrain=new Game.Mesh("Hanoi",200,0);
    final float[] water=new float[12000];
    int waterN;
    private static int key(int i,int j){return i*2048+j;}
    // Nhà có dấu chân thật dùng chung lô tam giác. Hộp bao cũng dùng để tránh xuyên camera.
    private final ByteBuffer buildings;
    private final int[] areas,index;
    final float[] bounds=new float[4*1500],px=new float[120],pz=new float[120];
    int boxes,lots;
    final float[] bx=new float[500],bz=new float[500],angle=new float[500],levels=new float[500];
    final int[] kind=new int[500];

    private void point(int i,float h,int c,int material){
        ground.putShort((short)round(Game.clamp(px[i]-mx,-160,160)*200)).putShort((short)round(min(160,h)*200))
              .putShort((short)round(Game.clamp(pz[i]-mz,-160,160)*200));
        ground.put((byte)(c>>16)).put((byte)(c>>8)).put((byte)c).put((byte)material);
    }
    static final int[] PALETTE={0xb59e80,0xc3b798,0xe7d5b5,0xa2abab,0xc6aba1,0xacc0b1,0xb7ac97,0xc19668};
    private boolean contains(float u,float v,int n){
        boolean inside=false;
        for(int i=0,j=n-1;i<n;j=i++)
            if((pz[i]>v)!=(pz[j]>v)&&u<(px[j]-px[i])*(v-pz[i])/(pz[j]-pz[i])+px[i])inside=!inside;
        return inside;
    }
    // Dữ liệu phẳng có những đường đi dưới mái vòm. Bỏ khối đè lên tim đường.
    private boolean covers(float l,float r,float t,float b,int n){
        for(int i=0;i<count;i++){
            float u=x[i],v=z[i];
            if(u<l-39||u>r+39||v<t-39||v>b+39)continue;
            for(int j=0;j<=4;j++){
                float a=u+len[i]*dx[i]*.25f*j,c=v+len[i]*dz[i]*.25f*j;
                if(a>l&&a<r&&c>t&&c<b&&contains(a,c,n))return true;
            }
        }
        return false;
    }
    static final class Commuter {
        float x,z,ux,uz,heading,roll,remaining,speed;
        int vehicle;
        boolean braking;
    }
    final Commuter[] traffic=new Commuter[10];
    void move(Game.Object3d player,float dt){
        if(count==0)return;
        float fx=(float)sin(player.a),fz=(float)cos(player.a);
        for(int j=0;j<traffic.length;j++){
            Commuter p=traffic[j];
            float u=p.x-player.x,v=p.z-player.z;
            if(p.remaining<0||u*u+v*v>72*72){
                p.remaining=-1;
                int k=-1;
                // Tái dùng xe trên những đoạn đường đủ rộng, tránh sinh xe sát người chơi.
                for(int t=0;t<Math.min(90,count);t++){
                    int i=(serial*17+j*107+t)%count;
                    if(len[i]<8||width[i]<(j%3==0?6:3.5f))continue;
                    float a=x[i]+dx[i]*len[i]*.5f-player.x,b=z[i]+dz[i]*len[i]*.5f-player.z;
                    if(a*a+b*b>57*57||a*a+b*b<15*15||a*fx+b*fz< -32)continue;
                    boolean taken=false;
                    for(Commuter o:traffic)if(o!=p&&o.remaining>=0&&abs(o.x-player.x-a)+abs(o.z-player.z-b)<7){taken=true;break;}
                    if(!taken){k=i;break;}
                }
                if(k<0)continue;
                int sign=(j&1)*2-1;
                p.ux=dx[k]*sign;p.uz=dz[k]*sign;
                p.remaining=len[k]*.5f;p.x=x[k]+dx[k]*p.remaining;p.z=z[k]+dz[k]*p.remaining;
                p.speed=2;p.vehicle=j%3==0?0:j%2==1?1:4;
                p.heading=(float)atan2(p.ux,p.uz);
            }
            if(p.remaining<.02f){
                float best=-1.3f;int route=-1,dir=1;
                for(int i=0;i<count;i++){
                    float a=p.x-x[i],b=p.z-z[i];
                    if(abs(a)>41||abs(b)>41)continue;
                    int sign=1;
                    if(a*a+b*b>.24f){
                        a-=dx[i]*len[i];b-=dz[i]*len[i];
                        if(a*a+b*b>.24f)continue;
                        sign=-1;
                    }
                    float grade=sign*(p.ux*dx[i]+p.uz*dz[i])+.01f*width[i];
                    if(grade>best){best=grade;route=i;dir=sign;}
                }
                if(route<0){p.remaining=-1;continue;}
                p.ux=dir*dx[route];p.uz=dir*dz[route];p.remaining=len[route];
            }
            float target=(float)atan2(p.ux,p.uz);
            p.heading+=(float)atan2(sin(target-p.heading),cos(target-p.heading))*(1-(float)exp(-9*dt));
            float ax=p.x-player.x,az=p.z-player.z;
            p.braking=ax*ax+az*az<21&&ax*p.ux+az*p.uz<0;
            float speed=p.braking?0:4.3f+j*.47f;
            p.speed+=Game.clamp(speed-p.speed,-14*dt,4*dt);
            float d=min(p.remaining,p.speed*dt);
            p.x+=p.ux*d;p.z+=p.uz*d;p.roll=(p.roll+d/.285f)%6.283185f;p.remaining-=d;
        }
    }
    private void blocks(int i,int j){
        int k=Arrays.binarySearch(areas,key(i,j));
        if(k<0)return;
        buildings.position(index[k]);
        int end=buildings.getInt()+buildings.position();
        while(buildings.position()<end){
            int n=buildings.get()&255,h=buildings.get()&255,c=PALETTE[buildings.get()];
            float l=1e6f,r=-1e6f,t=1e6f,b=-1e6f;
            for(int a=0;a<n;a++){
                float u=px[a]=128*i+buildings.getShort()*.1f,v=pz[a]=128*j+buildings.getShort()*.1f;
                l=min(l,u);r=max(r,u);t=min(t,v);b=max(b,v);
            }
            if(l>mx+100||r<mx-100||t>mz+100||b<mz-100||ground.remaining()<90*n+12000||covers(l,r,t,b,n)){
                buildings.position(buildings.position()+3*(n-2));continue;
            }
            if(boxes<bounds.length){
                bounds[boxes++]=l;bounds[boxes++]=r;bounds[boxes++]=t;bounds[boxes++]=b;
            }
            for(int a=0;a<n;a++){
                int m=(a+1)%n;
                int tone=px[a]>px[m]?c:c-0x151515;
                point(a,0,tone,53);point(m,0,tone,53);point(a,h,tone,53);
                point(a,h,tone,53);point(m,0,tone,53);point(m,h,tone,53);
            }
            for(int a=0;a<3*(n-2);a++)point(buildings.get()&255,h,0x785b51,42);
        }
    }
    private boolean occupied(float x,float z,float pad){
        for(int j=0;j<boxes;j+=4)
            if(x>bounds[j]-pad&&x<bounds[j+1]+pad&&z>bounds[j+2]-pad&&z<bounds[j+3]+pad)return true;
        return false;
    }
    private boolean overlap(float x,float z,float pad){
        if(occupied(x,z,pad))return true;
        for(int i=0;i<lots;i++){
            float u=bx[i]-x,v=bz[i]-z,w=pad+(kind[i]<0?1:3.31f);
            if(u*u+v*v<w*w)return true;
        }
        return false;
    }
    // Chèn cây và nhà ống mô phỏng ở vùng trống, chừa khoảng thở cho ngã tư và bờ hồ.
    private void dress(){
        lots=0;
        for(int i=0;i<count;i++){
            float l=len[i];
            if(l<2.8f)continue;
            int n=max(1,round(l/7.3f));
            for(int k=0;k<n;k++)for(int side=-1;side<=1;side+=2){
                if(lots==bx.length)return;
                float along=(k+.5f)*l/n;
                float u=x[i]+along*dx[i],v=z[i]+along*dz[i];
                if(abs(u-mx)>92||abs(v-mz)>92)continue;
                float rx=side*dz[i],rz=-side*dx[i];
                int seed=(round(u)*1031+round(v)*337+side*43)&0x7fffffff;
                boolean tree=(seed%5==0||width[i]<3);
                float reach=width[i]*.5f+(tree?1.6f:5.3f);
                float a=u+reach*rx,b=v+reach*rz;
                float pad=tree?.72f:3.32f;
                if(overlap(a,b,pad)||clear(a,b,pad)||lake(a,b))continue;
                bx[lots]=a;bz[lots]=b;angle[lots]=(float)atan2(-rx,-rz);
                kind[lots]=tree?-1:seed%12;
                levels[lots++]=2.16f+seed%((mx*mx+mz*mz)<1.8e8f?5:2);
            }
        }
    }
    float camera(float x,float z,float s,float c,float distance){
        for(float d=.75f;d<distance;d+=.45f){
            float a=x-d*s,b=z-d*c;
            if(overlap(a,b,.1f)&&!clear(a,b,-.23f))return max(1.25f,d-.35f);
        }
        return distance;
    }

    final ByteBuffer starts;
    Metro(ByteBuffer data,ByteBuffer footprints,ByteBuffer addresses){
        starts=addresses.order(ByteOrder.BIG_ENDIAN);
        for(int i=0;i<traffic.length;i++)traffic[i]=new Commuter();
        buildings=footprints.order(ByteOrder.BIG_ENDIAN);
        areas=new int[buildings.getInt()];index=new int[areas.length];
        for(int i=0;i<areas.length;i++){
            areas[i]=key(buildings.getShort(),buildings.getShort());index[i]=buildings.position();
            buildings.position(buildings.getInt()+buildings.position());
        }
        raw=data.order(ByteOrder.BIG_ENDIAN);
        if(raw.getInt()!=11)throw new IllegalArgumentException("Map version");
        names=new String[raw.getInt()];
        for(int i=0;i<names.length;i++){
            byte[] b=new byte[raw.getShort()&65535];raw.get(b);
            names[i]=new String(b,StandardCharsets.UTF_8);
        }
        keys=new int[raw.getInt()];offset=new int[keys.length];raw.getInt();
        for(int i=0;i<keys.length;i++){
            keys[i]=key(raw.getShort(),raw.getShort());offset[i]=raw.position();
            int size=(raw.getShort()&65535)*11+(raw.getShort()&65535)*12;
            raw.position(raw.position()+size);
        }
    }
    private void vertex(float a,float b,float y,int mat){
        ground.putShort((short)round((a-mx)*200)).putShort((short)round(y*200)).putShort((short)round((b-mz)*200));
        ground.putInt(-1);ground.put(ground.position()-1,(byte)mat);
    }
    private void ribbon(float a,float b,float c,float d,float u,float v,float h,int mat){
        vertex(a-u,b-v,h,mat);vertex(a+u,b+v,h,mat);vertex(c+u,d+v,h,mat);
        vertex(c+u,d+v,h,mat);vertex(c-u,d-v,h,mat);vertex(a-u,b-v,h,mat);
    }
    void refresh(float a,float b){
        mx=a;mz=b;count=waterN=0;ground.clear();
        int ix=(int)floor(a/128),iz=(int)floor(b/128);
        // Đặt gốc tại xe để giữ độ chính xác của tọa độ ở xa trung tâm.
        for(int i=ix-1;i<=ix+1;i++)for(int j=iz-1;j<=iz+1;j++){
            int k=Arrays.binarySearch(keys,key(i,j));
            if(k<0)continue;
            raw.position(offset[k]);
            int nr=raw.getShort()&65535,nw=raw.getShort()&65535;
            for(int h=0;h<nr;h++){
                float ax=i*128+raw.getShort()*.01f,az=j*128+raw.getShort()*.01f;
                float bx=i*128+raw.getShort()*.01f,bz=j*128+raw.getShort()*.01f;
                float w=(raw.get()&255)*.1f;
                int name=raw.getShort()&65535;
                if(count==MAX||abs((ax+bx)*.5f-a)>121||abs((az+bz)*.5f-b)>121)continue;
                int n=count++;
                x[n]=ax;z[n]=az;width[n]=w;title[n]=name;
                float l=len[n]=(float)hypot(bx-ax,bz-az);
                float u=dx[n]=(bx-ax)/max(.01f,l),v=dz[n]=(bz-az)/max(.01f,l);
                float overlap=w*.32f;
                float verge=w*.5f+1.88f;
                if(w>2.5f)ribbon(ax-u*overlap,az-v*overlap,bx+u*overlap,bz+v*overlap,v*verge,-u*verge,.021f,62);
                ribbon(ax-u*overlap,az-v*overlap,bx+u*overlap,bz+v*overlap,v*w*.5f,-u*w*.5f,.04f,58);
                if(w>=7&&l>5)ribbon(ax,az,bx,bz,v*.047f,-u*.047f,.055f,61);
            }
            for(int h=0;h<nw;h++){
                int start=waterN;
                for(int r=0;r<3;r++){
                    float wx=128*i+raw.getShort()*.1f,wz=128*j+raw.getShort()*.1f;
                    if(start+6<=water.length){water[waterN++]=wx;water[waterN++]=wz;}
                }
                if(waterN>start)waterTriangle(start);
            }
        }
        boxes=0;
        for(int i=ix-1;i<=ix+1;i++)for(int j=iz-1;j<=iz+1;j++)blocks(i,j);
        dress();
        terrain.count=ground.position()/10;ground.flip();serial++;
    }
    private void waterTriangle(int n){
        // Giới hạn biên ngoài vùng nhìn theo phạm vi short.
        for(int j=n;j<n+6;j+=2)vertex(mx+Game.clamp(water[j]-mx,-158,158),mz+Game.clamp(water[j+1]-mz,-158,158),.005f,59);
    }
    boolean lake(float a,float b){
        for(int i=0;i<waterN;i+=6){
            float ax=water[i]-a,az=water[i+1]-b,bx=water[i+2]-a,bz=water[i+3]-b,cx=water[i+4]-a,cz=water[i+5]-b;
            float u=ax*bz-az*bx,v=bx*cz-bz*cx,w=cx*az-cz*ax;
            if((u>=0&&v>=0&&w>=0)||(u<=0&&v<=0&&w<=0))return true;
        }
        return false;
    }
    float dist(int n,float a,float b){
        float u=a-x[n],v=b-z[n],along=Game.clamp(u*dx[n]+v*dz[n],0,len[n]);
        u-=dx[n]*along;v-=dz[n]*along;
        return u*u+v*v;
    }
    int nearest(float a,float b,boolean arrival){
        float best=Float.MAX_VALUE;int hit=-1;
        for(int i=0;i<count;i++){
            float d=dist(i,a,b)+(arrival?(title[i]==0?1200:0)+(width[i]<5?2950:0)+(len[i]<6?400:0)+(lake(x[i],z[i])?6400:0):0);
            if(d<best){hit=i;best=d;}
        }
        return hit;
    }
    boolean clear(float a,float b,float pad){
        for(int i=0;i<count;i++){
            float w=width[i]*.5f+pad;
            if(w>0&&dist(i,a,b)<w*w)return true;
        }
        return false;
    }
    boolean street(Game.Object3d p,int name){
        return start(p,starts.getFloat(name*8),starts.getFloat(name*8+4),name);
    }
    boolean arrive(Game.Object3d p,int index){
        float a=(float)((LON[index]-105.85)*103950),b=(float)((LAT[index]-21.03)*110724);
        return start(p,a,b,0);
    }
    private boolean start(Game.Object3d p,float a,float b,int name){
        for(Commuter car:traffic)car.remaining=-1;
        int hit=-1;
        for(int ring=0;ring<10&&hit<0;ring++)for(int k=0;k<=8*ring&&hit<0;k++){
            double angle=k*PI/max(1,4*ring);
            refresh(a+ring*160*(float)cos(angle),b+ring*160*(float)sin(angle));
            hit=nearest(a,b,true);
            if(name!=0){
                float d=Float.MAX_VALUE;
                for(int i=0;i<count;i++)if(title[i]==name&&dist(i,a,b)<d){hit=i;d=dist(i,a,b);}
            }
        }
        if(hit<0)return false;
        p.x=x[hit]+dx[hit]*len[hit]*.5f;p.z=z[hit]+dz[hit]*len[hit]*.5f;
        p.a=(float)atan2(dx[hit],dz[hit]);refresh(p.x,p.z);
        current=nearest(p.x,p.z,false);
        if(current>=0)move(p,0);
        return current>=0;
    }
}
