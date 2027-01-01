package vn.phoho.lite;

import static java.lang.Math.*;
import vn.phoho.lite.Game.Mesh;
import vn.phoho.lite.Game.Object3d;

/** Reusable display list. No Android, GPU or transient collections in the simulation. */
final class Frame {
    static final int STRIDE=12;
    final Effects fx=new Effects(this);
    float dusk,day;
    private final Mesh[] streetBikes=new Mesh[6];
    private final Mesh[] rims=new Mesh[4];
    private int seat;
    private float bank;
    final Mesh[] dining=new Mesh[3];
    final Mesh[] treeLOD=new Mesh[3];
    final Mesh[] stands=new Mesh[3],locals=new Mesh[4];
    private static final int[] COLORS={0x347676,0x415775,0xb67571,0xc99557,0x6b667e,0xad5144,0x29353c,0xebddcd};
    final int[] wardrobe=new int[Market.END];
    int cloth=0xffffff;
    final Mesh[] meshes=new Mesh[896];
    final float[] transforms=new float[meshes.length*STRIDE];
    int count,triangles;
    float cx,cy,cz,s,c,down,horizontal,aspect,focal;
    private final Game game;
    private final Mesh leg,gate,shade,namLeg;
    private final Mesh[] shirts=new Mesh[9],sleeves=new Mesh[9];
    private final Mesh foot;
    Frame(Game game){
        this.game=game;
        for(int i=0;i<8;i++)terrace[i]=game.meshes.get("Nha"+i);
        for(int i=0;i<12;i++)shops[i]=game.meshes.get("Front"+i);
        namLeg=game.meshes.get("LegNam");leg=game.meshes.get("Leg");foot=game.meshes.get("ArmFoot");
        for(int i=5;i<9;i++){
            shirts[i]=game.meshes.get("Swim"+(i-5));sleeves[i]=game.meshes.get("ArmBeach");
        }
        streetBikes[1]=game.meshes.get("Street1");
        streetBikes[4]=game.meshes.get("Street4");
        streetBikes[5]=game.meshes.get("Street5");
        rims[0]=game.meshes.get("TireWaveBack");rims[1]=game.meshes.get("TireWaveFront");
        rims[2]=game.meshes.get("TireBladeBack");rims[3]=game.meshes.get("TireBladeFront");
        gate=game.meshes.get("Gate");shade=game.meshes.get("Shade");
        for(int i=0;i<5;i++){
            shirts[i]=game.meshes.get(i==0?"Nam":"Hero");
            sleeves[i]=game.meshes.get(i==0?"ArmNam":"Arm");
        }
        for(int i=0;i<4;i++)locals[i]=game.meshes.get("Resident"+i);
        for(int i=0;i<3;i++)dining[i]=game.meshes.get("Table"+i);
        for(int i=0;i<3;i++)treeLOD[i]=game.meshes.get("Canopy"+i);
        for(int i=0;i<3;i++)stands[i]=game.meshes.get("Stand"+i);
        java.util.Random rng=new java.util.Random(980);
        for(int i=0;i<wardrobe.length;i++)wardrobe[i]=COLORS[rng.nextInt(COLORS.length)];
    }
    private boolean visible(float x,float z,float radius,float distance){
        float dx=x-cx,dz=z-cz;
        if(dx*dx+dz*dz>distance*distance)return false;
        float front=dx*s+dz*c;
        return front>-radius&&abs(dx*c-dz*s)<max(0,front)*aspect*.61f+radius*2;
    }
    private void add(Mesh mesh,float x,float y,float z,float angle,float swing,float width,float length){
        int i=count*STRIDE;
        meshes[count++]=mesh;
        triangles+=mesh.count/3;
        transforms[i]=x;transforms[i+1]=y;transforms[i+2]=z;
        transforms[i+3]=1/mesh.scale;
        transforms[i+4]=(float)sin(angle);transforms[i+5]=(float)cos(angle);
        transforms[i+6]=width;transforms[i+7]=length;
        transforms[i+8]=(cloth>>16)/255f;transforms[i+9]=((cloth>>8)&255)/255f;
        transforms[i+10]=(cloth&255)/255f;transforms[i+11]=0;
        // Các chi và bánh xe đều quay quanh trục X cục bộ.
        if(mesh.name.startsWith("Leg")||mesh.name.startsWith("Arm")||mesh.name.startsWith("Tire")){transforms[i+6]=(float)sin(swing);transforms[i+7]=(float)cos(swing);}
    }
    private void actor(float x,float z,float a,float swing,boolean bike,int color){
        actor(x,z,a,swing,bike,color,-1);
    }
    private void actor(float x,float z,float a,float swing,boolean bike,int color,int id){
        Story st=game.story;
        cloth=id>=0?wardrobe[id]:color==4?0x1a684d:color==0?0xffffff:COLORS[color];
        int role=id<0?-1:st.activity(id);
        float phase=game.time*3.2f+id;
        boolean wet=game.beach&&z>8;
        float y=game.beach?(wet?.18f-min(1.19f,(z-8)*.63f)+.055f*(float)sin(phase):.208f):bike?.098f:.055f;
        boolean startled=st.reaction>0&&id==st.victim&&id>=0;
        if(startled){a=(float)atan2(x-game.active.x,z-game.active.z);y+=.14f*abs((float)sin(st.reaction*5));}
        if(role==Story.BALL)y+=.28f*max(0,(float)cos(game.time*3+id*PI));
        if(!bike&&!wet)add(shade,x,game.beach?.226f:.081f,z,0,0,.42f,.42f);
        int riderStart=count;
        if(bike){
            boolean fitted=seat==1||seat==4||seat==5;
            float offset=fitted?(seat==4?.306f:.292f):.174f;
            if(fitted)y=seat==4?.032f:.018f;
            x-=(float)sin(a)*offset;z-=(float)cos(a)*offset;
        }
        boolean local=color>0&&color<=4;
        int face=bike||color==4?3:role==Story.SELL?2:id&1;
        float breath=bike?0:.006f*(float)sin(phase)+.039f*abs(swing);
        if(festival&&!bike)y+=.12f;
        add(local?locals[face]:festival?game.meshes.get("TetNam"):shirts[color],x,y+breath,z,a,0,1,1);
        float dx=(float)cos(a),dz=-(float)sin(a);
        for(int i=-1;i<=1;i+=2){
            if(bike){
                add(game.meshes.get(festival?"TetLeg":color==0?"RideLegNam":"RideLegNPC"),x+i*.216f*dx,y+.84f,z+i*.216f*dz,a,0,1,1);
                add(game.meshes.get(festival?"TetArm":color==0?"RideArmNam":"RideArmNPC"),x+i*.225f*dx,y+1.32f,z+i*.225f*dz,a,0,1,1);
                continue;
            }
            float arm=-i*swing;
            if(wet)arm=game.time*4.8f+i*1.57f;
            else if(role==Story.PHONE&&i==1)arm=-2.67f;
            else if(role==Story.PHOTO)arm=-1.64f;
            else if(role==Story.READ)arm=-1.19f;
            else if(role==Story.WAVE&&i==1)arm=-2.6f+.32f*(float)sin(phase);
            else if(role==Story.STRETCH)arm=-1.6f-1.32f*(float)sin(phase*.48f);
            else if(role==Story.BALL)arm=-1.9f-.79f*(float)cos(game.time*3+id*PI);
            else if(role==Story.REST)arm=-2.91f;
            else if(role==Story.SELL)arm=-.67f+i*.23f*(float)sin(phase);
            if(startled)arm=-2.23f+i*.29f;
            if(color==0&&i==1&&st.reach>0)arm=-1.61f*(float)sin(st.reach*PI/.48f);
            float width=color==0?.212f:color>=5?.217f:.212f;
            add(color==0?namLeg:color>=5?foot:hypot(cx-x,cz-z)>13?leg:game.meshes.get(face==0?"LegWoman":"LegDenim"),x+i*.093f*dx,y+.84f,z+i*.093f*dz,a,i*swing,1,1);
            add(color==0&&i<0?game.meshes.get("ArmFree"):sleeves[color],x+i*width*dx,y+1.32f+breath,z+i*width*dz,a,arm,1,1);
        }
        if(bike&&bank!=0){
            // Cùng góc nghiêng từ mặt đường cho cả thân, tay, chân và xe.
            for(int j=riderStart;j<count;j++){
                int k=j*STRIDE;
                float correction=bank*(transforms[k+1]-.045f);
                transforms[k]-=dx*correction;transforms[k+2]-=dz*correction;
                transforms[k+11]=bank;
            }
        }
        cloth=0xffffff;
        if(id>=0&&!wet&&!startled){
            if(role==Story.PHOTO||role==Story.READ){
                boolean read=role==Story.READ;
                add(game.meshes.get(read?"Book":"Camera"),x-.46f*dz,y+(read?1.12f:1.49f),z+.46f*dx,a,0,1,1);
            }else if(role==Story.PHONE)add(game.meshes.get("Phone"),x+.2f*dx-.19f*dz,y+1.56f,z+.2f*dz+.19f*dx,a,0,1,1);
            if(color<5&&role!=Story.SELL&&!(st.wanted>0&&st.victim==id&&!st.fight))
                add(game.meshes.get("Bag"),x-.27f*dx,y+.91f,z-.27f*dz,a,0,1,1);
        }
        if(color==0&&st.wanted>0&&!st.fight)
            add(game.meshes.get("Bag"),x+.29f*dx,y+.72f,z+.29f*dz,a,0,1,1);
    }
    void vehicle(Mesh mesh,float x,float z,float a,boolean bike,boolean moving,boolean braking,float lean,boolean low,float roll){
        float dx=x-cx,dz=z-cz;
        boolean lod=dx*dx+dz*dz>(low?17*17:29*29);
        boolean mini=mesh.name.equals("Car0");
        boolean lamps=moving&&dusk>.36f;
        seat=bike?mesh.name.charAt(7)-'0':0;
        bank=lean;
        float floor=game.showroom?0:.045f;
        if(!lod&&!game.showroom)add(shade,x,.078f,z,a,0,bike?.47f:1.13f,bike?1:mini?1.83f:2.52f);
        Mesh body=mesh;
        if(lod)body=game.meshes.get(bike?"MotoFar":"AutoFar");
        else if(bike&&streetBikes[seat]!=null){
            if(game.showroom||(moving&&mesh==game.active.mesh&&(metro||x==game.active.x&&z==game.active.z))||dx*dx+dz*dz<(low?12:30)){
                boolean blade=seat==4;
                float axle=blade?.645f:.6125f,r=blade?.264f:.286f;
                float s=(float)sin(a),c=(float)cos(a);
                for(int i=-1;i<=1;i+=2){
                    add(rims[(blade?2:0)+(i>0?1:0)],x+i*axle*s-c*lean*r,floor+r,
                        z+i*axle*c+s*lean*r,a,roll,1,1);
                    transforms[(count-1)*STRIDE+11]=lean;
                }
            }else body=streetBikes[seat];
        }
        add(body,x,floor,z,a,0,1,1);
        int at=(count-1)*STRIDE;
        transforms[at+8]=braking?1:0;transforms[at+9]=lamps?1:0;transforms[at+11]=lean;
        if(moving)fx.car(x,z,a,bike,mini,braking,lamps,seat);

    }
    void parked(Object3d car,boolean low){
        boolean active=car==game.active;
        float lean=active?game.filteredSteer*Game.clamp(game.speed/8,-1,1)*(car.bike?-.19f:.056f):0;
        vehicle(car.mesh,car.x,car.z,car.a,car.bike,active,active&&(game.brake||
                game.speed*game.throttle<0||abs(game.speed)<.15f),lean,low,car.roll);
    }
    void streetLife(boolean low){
        for(Quarter.Rider r:game.quarter.traffic){
            if((game.old&&r.lane==null)||!visible(r.x,r.z,2.6f,low?38:56))continue;
            vehicle(r.bike,r.x,r.z,r.a,!r.car,true,r.braking,r.lean,low,r.roll);
            if(!r.car&&meshes[count-1]!=game.meshes.get("MotoFar"))actor(r.x,r.z,r.a,0,true,1);
        }
        Story st=game.story;
        for(int i=Market.FIRST;i<st.market.end;i++){
            float x=st.px[i],z=st.pz[i],a=st.angle[i];
            if(!visible(x,z,2.6f,low?18:27))continue;
            int k=st.market.type[i];
            if(game.old&&Quarter.tavern(x,z)){
                float tx=x+.87f*(float)sin(a),tz=z+.87f*(float)cos(a);
                add(shade,tx,.075f,tz,a,0,1.49f,.724f);
                add(dining[hypot(cx-x,cz-z)>(low?11:17)?2:i%2],tx,.051f,tz,a,0,1,1);
                actor(x-.23f*(float)sin(a),z-.23f*(float)cos(a),a,0,false,1,i);
                continue;
            }
            add(shade,x+(float)sin(a)*.54f,.075f,z+(float)cos(a)*.54f,a,0,1.83f,.929f);
            add(stands[k==3||k==6||k==8?2:k==1||k==5||k==7||k==9?1:0],x,.045f,z,a,0,1,1);
            if(hypot(cx-x,cz-z)>(low?11:17)){
                cloth=wardrobe[i];add(game.meshes.get("WalkerFar"),x,.05f,z,a,0,1,1);cloth=0xffffff;
            }else actor(x,z,a,0,false,1,i);
            for(int sign=-1;sign<=1;sign+=2){
                float u=(float)sin(a),v=(float)cos(a);
                fx.quad(x+u*.78f+sign*.96f*v,2,z+v*.78f-sign*.96f*u,.64f,.73f,0xff470b,(.31f+.5f*dusk)*(1-day),false);
            }
        }
    }
    private void drawQuarter(boolean minimum,float far){
        Quarter q=game.quarter;
        add(game.meshes.get("Paving"),1024,0,0,0,0,1,1);
        float range=far+55;
        for(int i=Quarter.col(cx-range);i<=Quarter.col(cx+range);i++)
          for(int j=Quarter.row(cz-range);j<=Quarter.row(cz+range);j++)
            for(Quarter.Prop m=q.cells[i+j*Quarter.N].props;m!=null;m=m.next){
                if(m.kind==4)continue;
                float dx=cx-m.x,dz=cz-m.z;
                if(m.kind==0){
                    if(!visible(m.x,m.z,49,range))continue;
                }else{
                    float dist=m.kind==1?(minimum?28:46):m.kind==2?(minimum?24:39):(minimum?37:58);
                    if(count>550||!visible(m.x,m.z,4,dist))continue;
                    if(m.kind<3&&dx*sin(m.a)+dz*cos(m.a)<-.5)continue;
                    if(m.kind==3&&dx*dx+dz*dz<8)continue;
                }
                Mesh selected=m.mesh;
                if(m.kind==1&&Quarter.tavern(m.x,m.z))
                    selected=game.meshes.get(m.x>1192+.135*(m.z+226)?"Beer0":"Beer1");
                if(m.kind==3&&m.mesh.name.startsWith("Tree")&&dx*dx+dz*dz>(minimum?185:585))
                    selected=treeLOD[m.mesh.name.charAt(4)-'0'];
                add(selected,m.x,m.y,m.z,m.a,0,m.w,m.d);
                if(m.kind==1||m.mesh.name.equals("Lamp"))fx.lamp(m.x,m.z,m.a,m.kind==1?.23f:1.15f,m.kind!=1);
            }
        Object3d car=q.vehicle;
        if(visible(car.x,car.z,3,60))parked(car,minimum);
    }
    boolean festival,metro;
    Metro network;
    private final Mesh upload=new Mesh("Hanoi",200,0);
    java.nio.ByteBuffer city;
    int revision;
    int flowersAt,flowerCount;
    float focus,velocity;
    final Mesh[] terrace=new Mesh[8],shops=new Mesh[12];

    private void journey(Object3d p,boolean low){
        Journey t=game.trip;
        network=t.map;
        float x=p.x-(metro?network.mx:0),z=p.z-(metro?network.mz:0);
        float a=game.orbit+(festival?.16f:1)*p.a+(t.camera==2?(float)PI:0);
        float d=t.camera==1?3.55f:t.camera==3?6.1f:t.camera==4?2.72f:4.18f;
        if(!p.bike)d+=2.6f;
        cy=(t.camera==1?.64f:t.camera==3?4.05f:t.camera==4?1.73f:festival?1.65f:2.36f)
                +game.tilt*.54f+(p.bike?0:.72f);
        s=(float)sin(a);c=(float)cos(a);
        if(festival&&abs(s)>.01f)d=min(d,(2.96f+signum(s)*x)/abs(s));
        if(metro)d=network.camera(p.x,p.z,s,c,d);
        cx=x-s*d;cz=z-c*d;
        float dy=cy-(t.camera==4?1.41f:1.12f);
        float l=(float)hypot(d,dy);
        down=dy/l;horizontal=d/l;focus=l;
        velocity=min(1,abs(game.speed)/14);
        focal=(t.camera==1?1.63f:1.87f)-.13f*velocity;
        if(festival)alley(z,low);else district(x,z,low);
        vehicle(p.mesh,x,z,p.a,p.bike,true,game.brake||game.speed*game.throttle<0,t.bank,low,p.roll);
        if(p.bike)actor(x,z,p.a,0,true,0);
        if(festival){
            add(game.meshes.get("Qua"),x,.045f,z,p.a,0,1,1);
            transforms[(count-1)*STRIDE+11]=t.bank;
            fx.petals(game.time,x,z,low);
            // Dãy lệnh liền nhau dùng chung hình học, một lần vẽ trên ES3.
            flowersAt=count;
            int j=(int)(z/6);
            for(int k=j-4;k<=j+4;k++)for(int i=-1;i<=1;i+=2){
                float u=i*2.82f,v=k*6+(i>0?1.25f:5.53f);
                if(visible(u,v,1.1f,low?14:22))add(game.meshes.get("Mai"),u,.05f,v,0,0,1,1);
            }
            flowerCount=count-flowersAt;
        }else fx.weather(game.time,low);
    }
    private void alley(float z,boolean low){
        add(game.meshes.get("Lane"),0,0,z,0,0,1,1);
        int j=(int)floor(z/6);
        for(int k=j-6;k<=j+6;k++)for(int i=-1;i<=1;i+=2){
            float v=k*6+3,u=i*4,a=-1.5707963f*i;
            if(!visible(u,v,5,low?28:36))continue;
            add(terrace[(k+(i<0?0:2))&7],u,0,v,a,0,1,1);
            if(!visible(i*3,v,2.05f,low?13:20))continue;
            if((k+i+3)%3==0){
                add(game.meshes.get("Banh"),i*2.92f,.05f,v,a,0,1,1);
                actor(i*3.6f,v,a,0,false,1,Market.FIRST);
            }else if((k+i)%4==0)add(streetBikes[1],i*2.79f,.05f,v,.29f*i,0,1,1);
        }
        int span=(int)floor(z/9);
        for(int k=span-4;k<=span+4;k++){
            float v=5+k*9;
            if(!visible(0,v,4,low?24:34))continue;
            add(game.meshes.get("PhoTet"),0,0,v,0,0,1,1);
            if(k%3==0)add(game.meshes.get(k%6==0?"Chuc":"Cho"),0,0,v+5,0,0,1,1);
            for(int b=-2;b<=2;b++){
                float x=b*1.3f;
                fx.quad(x,4.14f+9*((float)cosh(x/9)-1),v-.23f,.78f,.79f,0xff4b09,.44f,false);
            }
        }
        for(int k=game.trip.next;k<Journey.LUCK.length;k++){
            float v=Journey.checkpoint(k),u=Journey.LUCK[k];
            if(!visible(u,v,1,30))continue;
            add(game.meshes.get("Loc"),u,.09f*(float)sin(game.time*4),v,game.time*2,0,1,1);
            fx.quad(u,.88f,v-.13f,.63f,.68f,0xffba15,.92f,false);
        }
    }
    // Nhà OSM dùng chung bộ đệm với đường. Thêm mặt tiền mô phỏng vào chỗ trống.
    private void district(float x,float z,boolean low){
        Metro m=network;
        add(game.meshes.get("Dat"),0,0,0,0,0,1,1);
        // Chụp dữ liệu ô dưới khóa renderer để luồng mô phỏng đổi ô an toàn.
        if(revision!=m.serial){
            if(city==null)city=java.nio.ByteBuffer.allocateDirect(m.ground.capacity());
            city.clear();city.put(m.ground);m.ground.rewind();city.flip();
            revision=m.serial;upload.count=m.terrain.count;
        }
        add(upload,0,0,0,0,0,1,1);
        for(Metro.Commuter v:m.traffic){
            if(v.remaining<0)continue;
            float u=v.x-m.mx+v.uz*1.03f,k=v.z-m.mz-v.ux*1.03f;
            if(!visible(u,k,2.4f,low?31:48))continue;
            boolean bike=v.vehicle!=0;
            vehicle(game.meshes.get(bike?(v.vehicle==1?"Scooter1":"Scooter4"):"Car1"),u,k,v.heading,
                bike,true,v.braking,0,low,v.roll);
            if(bike&&seat!=0&&hypot(cx-u,cz-k)<(low?17:29))actor(u,k,v.heading,0,true,1);
        }
        int people=0,trees=0;
        for(int i=0;i<m.lots&&count<(low?84:175);i++){
            float u=m.bx[i]-m.mx,v=m.bz[i]-m.mz;
            float d=(u-x)*(u-x)+(v-z)*(v-z);
            if(!visible(u,v,5,low?53:80))continue;
            float a=m.angle[i],sx=(float)sin(a),sz=(float)cos(a);
            int id=m.kind[i];
            if(id<0){
                if(trees++<34&&d>6)add(d<215?game.meshes.get("Tree0"):treeLOD[i%3],u,0,v,a,0,1,1);
                continue;
            }
            add(game.meshes.get("Toa"),u,0,v,a,0,6.7f,5.9f);
            transforms[(count-1)*STRIDE+8]=m.levels[i];
            if(d>(low?22*22:36*36))continue;
            add(shops[id],u+sx*2.96f,.02f,v+sz*2.96f,a,0,.958f,1);
            if(d>21*21)continue;
            if((id%4)==1)add(streetBikes[4],u+sx*4,.04f,v+sz*4,a+1.2f,0,1,1);
            else if(people++<4){
                float path=(float)sin(game.time*.83f+i);
                actor(u+sx*4+sz*path,v+sz*4-sx*path,a+(cos(game.time*.83f+i)>0?1.57f:-1.57f),
                        .34f*(float)sin(game.time*6+i),false,1+i%3);
            }
        }
    }
    void build(float ratio,boolean minimum){
        aspect=ratio;count=triangles=fx.size=0;dusk=game.dusk;day=game.daylight;
        Object3d p=game.active;
        festival=game.trip.active&&game.trip.tet;metro=game.trip.active&&!festival;
        flowersAt=-1;flowerCount=0;
        if(game.trip.active){journey(p,minimum);return;}
        if(game.showroom){
            float a=game.azimuth;
            down=(float)sin(game.elevation);horizontal=(float)cos(game.elevation);
            s=(float)sin(a);c=(float)cos(a);
            cx=-s*horizontal*4.2f;cz=-c*horizontal*4.2f;cy=.581f+down*4.2f;
            focal=min(4.21f,aspect*2.74f)/(1+(.14f+.61f*abs(c))*down+.082f*abs(c));
            day=2;dusk=0;
            add(game.meshes.get("Studio"),0,0,0,0,0,1,1);
            vehicle(game.showcase[game.modelIndex].mesh,0,0,0,true,false,false,0,false,0);
            return;
        }
        float a=p.a+game.orbit,d=(game.walking()?5.45f:p.bike?6.4f:8.45f)*game.cameraZoom,free=d;
        s=(float)sin(a);c=(float)cos(a);
        for(float i=.5f;i<d;i+=.32f)
            if(game.wall(p.x-s*i,p.z-c*i,.45f,true)){free=max(.35f,i-.32f);break;}
        cx=p.x-s*free;cz=p.z-c*free;
        cy=(game.walking()?2.63f:p.bike?2.95f:3.86f)+game.tilt+game.cameraLift+(d-free)*.22f;
        float drop=cy-(game.walking()?1.1f:1.23f);
        float len=(float)sqrt(drop*drop+(free+2)*(free+2));
        horizontal=(free+2)/len;down=drop/len;
        focal=1.804f;
        if(game.vista){
            cx=p.x;cz=p.z;cy=game.old?1.57f:2.16f;
            float pitch=(game.old?-.066f:-.116f)+game.tilt*.15f;
            horizontal=(float)cos(pitch);down=(float)sin(pitch);
            focal=game.old?2.04f:3.11f;
        }
        float far=minimum?78:106;
        if(game.old){
            drawQuarter(minimum,far);
        }else if(game.beach){
            add(game.meshes.get("Sand"),0,0,0,0,0,1,1);
            add(game.meshes.get("Resort"),0,0,0,0,0,1,1);
            add(game.meshes.get("Kiosk"),-11.3f,.2f,2,0,0,1,1);
            add(game.meshes.get("Ball"),14,2.49f+1.75f*abs((float)sin(game.time*3)),-2-2.25f*(float)cos(game.time*3),0,0,1,1);
            if(game.story.beachTask==1)add(game.meshes.get("Ball"),12,.29f+.048f*(float)sin(game.time*3),11,0,0,1,1);
        }else{
        for(Object3d item:game.buildings){
            Mesh m=item.mesh;
            boolean shop=item.distant!=null;
            if(m.name.equals("Lake")){
                if(!visible(8,4,41,far+39))continue;
            }else if(!m.name.equals("Streets")){
                if(!visible(item.x,item.z,shop?8:4,shop?far:(minimum?50:76)))continue;
                if(m.name.startsWith("Tree")){
                    float range=item.distance2(cx,cz);
                    if(range<4)continue;
                    if(range>(minimum?196:625))m=treeLOD[m.name.charAt(4)-'0'];
                }
                float limit=minimum?20:32;
                if(shop&&item.distance2(cx,cz)>limit*limit)m=item.distant;
            }
            add(m,item.x,0,item.z,item.a,0,1,1);
            if(shop||m.name.equals("Lamp"))fx.lamp(item.x,item.z,item.a,shop?.34f:1.45f,!shop);
        }
        if(visible(15,-48.7f,9,39))add(game.meshes.get("Branch"),15,0,-48.7f,-.39f,0,1,1);
        if(visible(0,50,52,133))add(game.meshes.get("Banks"),0,0,50,0,0,1,1);
        if(visible(0,-12,13,far+20)){
            Mesh tower=game.meshes.get("Turtle");
            add(tower,0,0,-12,0,0,1,1);
            if(!minimum||game.vista){
                add(tower,0,0,-12,0,0,1,1);
                transforms[(count-1)*STRIDE+11]=2;
            }
        }
        for(Object3d car:game.cars){
            if(car!=p&&!visible(car.x,car.z,3,minimum?49:71))continue;
            parked(car,minimum);
        }
        }
        if(!game.beach)streetLife(minimum);
        fx.weather(game.time,minimum);
        seat=p.bike?p.mesh.name.charAt(7)-'0':0;
        bank=p.bike?game.filteredSteer*Game.clamp(game.speed/8,-1,1)*-.19f:0;
        if(!game.vista&&(game.walking()||p.bike))actor(p.x,p.z,p.a,(float)sin(game.stride)*min(1,abs(game.speed))*.57f,p.bike,0);
        Story story=game.story;
        if(!game.beach&&!game.old&&visible(-51.7f,33,2,45))add(game.meshes.get("Kiosk"),-51.7f,0,33,0,0,1,1);
        for(int i=0;i<story.count;i++){
            float x=story.px[i],z=story.pz[i];
            if(!visible(x,z,1,minimum?25:40))continue;
            if(story.recover[i]>0){
                if(!story.fatal[i]||story.recover[i]>24){
                    cloth=wardrobe[i];add(game.meshes.get("Fallen"),x,.06f,z,story.angle[i],0,1,1);cloth=0xffffff;
                }
                continue;
            }
            if(!game.beach&&hypot(x-cx,z-cz)>(minimum?13:22)){
                cloth=wardrobe[i];add(game.meshes.get("WalkerFar"),x,.05f,z,story.angle[i],0,1,1);cloth=0xffffff;
                continue;
            }
            int role=story.activity(i),style=game.beach?Story.OUTFIT[i]:-1;
            float swing=role==Story.RUN?(float)sin(game.time*11*story.pace[i]+i)*.68f:role==Story.WALK?(float)sin(game.time*6*story.pace[i]+i)*.45f:0;
            actor(x,z,story.angle[i],swing,false,style>=0?5+style:1+i%3,i);
        }
        if(story.wanted>0&&visible(story.policeX,story.policeZ,1,38))
            actor(story.policeX,story.policeZ,story.policeA,(float)sin(game.time*14)*.6f,false,4);
        float size=story.contact()>=0?.35f:1f;
        if(!game.vista)add(gate,story.targetX(),0,story.targetZ(),game.time*.7f,0,size,size);
    }
}
