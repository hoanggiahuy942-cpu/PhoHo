package vn.phoho.lite;

import static java.lang.Math.*;
import vn.phoho.lite.Game.Mesh;
import vn.phoho.lite.Game.Object3d;

/** Reusable display list. No Android, GPU or transient collections in the simulation. */
final class Frame {
    static final int STRIDE=8;
    final Mesh[] meshes=new Mesh[768];
    final float[] transforms=new float[meshes.length*STRIDE];
    int count,triangles;
    float cx,cy,cz,s,c,down,horizontal,aspect;
    private final Game game;
    private final Mesh leg,gate,shade,namLeg;
    private final Mesh[] shirts=new Mesh[9],sleeves=new Mesh[9];
    private final Mesh foot;
    Frame(Game game){
        this.game=game;
        namLeg=game.meshes.get("LegNam");leg=game.meshes.get("Leg");foot=game.meshes.get("ArmFoot");
        for(int i=5;i<9;i++){
            shirts[i]=game.meshes.get("Swim"+(i-5));sleeves[i]=game.meshes.get("ArmBeach");
        }
        gate=game.meshes.get("Gate");shade=game.meshes.get("Shade");
        String[] palette={"","Mint","Blue","Pink","Police"};
        for(int i=0;i<palette.length;i++){
            shirts[i]=game.meshes.get(i==0?"Nam":"Hero"+palette[i]);
            sleeves[i]=game.meshes.get(i==0?"ArmNam":"Arm"+palette[i]);
        }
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
        // The two limb meshes use the last pair for their X-axis rotation.
        if(mesh==leg||mesh==namLeg||mesh.name.startsWith("Arm")){transforms[i+6]=(float)sin(swing);transforms[i+7]=(float)cos(swing);}
    }
    private void actor(float x,float z,float a,float swing,boolean bike,int color){
        actor(x,z,a,swing,bike,color,-1);
    }
    private void actor(float x,float z,float a,float swing,boolean bike,int color,int id){
        Story st=game.story;
        int role=id<0?-1:st.activity(id);
        float phase=game.time*3.2f+id;
        boolean wet=game.beach&&z>8;
        float y=game.beach?(wet?.18f-min(1.19f,(z-8)*.63f)+.055f*(float)sin(phase):.208f):bike?.14f:.055f;
        boolean startled=st.reaction>0&&id==st.victim&&id>=0;
        if(startled){a=(float)atan2(x-game.active.x,z-game.active.z);y+=.14f*abs((float)sin(st.reaction*5));}
        if(role==Story.BALL)y+=.28f*max(0,(float)cos(game.time*3+id*PI));
        if(!bike&&!wet)add(shade,x,game.beach?.226f:.081f,z,0,0,.42f,.42f);
        add(shirts[color],x,y,z,a,0,1,1);
        float dx=(float)cos(a),dz=-(float)sin(a);
        for(int i=-1;i<=1;i+=2){
            float arm=bike?-1.24f:-i*swing;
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
            float width=color==0?.239f:color>=5?.217f:.29f;
            add(color==0?namLeg:color>=5?foot:leg,x+i*.107f*dx,y+.84f,z+i*.107f*dz,a,bike?-.63f:i*swing,1,1);
            add(sleeves[color],x+i*width*dx,y+1.32f,z+i*width*dz,a,arm,1,1);
        }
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
                add(m.mesh,m.x,m.y,m.z,m.a,0,m.w,m.d);
            }
        for(int i=0;i<(minimum?3:q.traffic.length);i++){
            Quarter.Rider r=q.traffic[i];
            if(r.lane==null||!visible(r.x,r.z,2,minimum?27:41))continue;
            add(shade,r.x,.076f,r.z,r.a,0,.43f,1);
            add(r.bike,r.x,.044f,r.z,r.a,0,1,1);
            actor(r.x,r.z,r.a,0,true,i%3+1);
        }
        Object3d car=q.vehicle;
        if(visible(car.x,car.z,3,60)){
            add(shade,car.x,.079f,car.z,car.a,0,car.bike?.46f:1.2f,car.radius*1.35f);
            add(car.mesh,car.x,.045f,car.z,car.a,0,1,1);
        }
    }
    void build(float ratio,boolean minimum){
        aspect=ratio;count=triangles=0;
        Object3d p=game.active;
        float a=p.a+game.orbit,d=(game.walking()?5.45f:p.bike?6.4f:8.45f)*game.cameraZoom,free=d;
        s=(float)sin(a);c=(float)cos(a);
        for(float i=.5f;i<d;i+=.32f)
            if(game.wall(p.x-s*i,p.z-c*i,.45f,true)){free=max(.35f,i-.32f);break;}
        cx=p.x-s*free;cz=p.z-c*free;
        cy=(game.walking()?2.63f:p.bike?2.95f:3.86f)+game.tilt+game.cameraLift+(d-free)*.22f;
        float drop=cy-(game.walking()?1.1f:1.23f);
        float len=(float)sqrt(drop*drop+(free+2)*(free+2));
        horizontal=(free+2)/len;down=drop/len;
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
                if(m.name.startsWith("Tree") && item.distance2(cx,cz)<25)continue;
                float limit=minimum?20:32;
                if(shop&&item.distance2(cx,cz)>limit*limit)m=item.distant;
            }
            add(m,item.x,0,item.z,item.a,0,1,1);
        }
        for(Object3d car:game.cars){
            if(car!=p&&!visible(car.x,car.z,3,minimum?49:71))continue;
            add(shade,car.x,.079f,car.z,car.a,0,car.bike?.46f:1.2f,car.radius*1.35f);
            add(car.mesh,car.x,.045f,car.z,car.a,0,1,1);
        }
        }
        if(game.walking()||p.bike)actor(p.x,p.z,p.a,(float)sin(game.stride)*min(1,abs(game.speed))*.57f,p.bike,0);
        Story story=game.story;
        if(!game.beach&&!game.old&&visible(-51.7f,33,2,45))add(game.meshes.get("Kiosk"),-51.7f,0,33,0,0,1,1);
        for(int i=0;i<story.count;i++){
            float x=story.px[i],z=story.pz[i];
            if(!visible(x,z,1,minimum?25:40))continue;
            int role=story.activity(i),style=game.beach?Story.OUTFIT[i]:-1;
            float swing=role==Story.RUN?(float)sin(game.time*11+i)*.68f:role==Story.WALK?(float)sin(game.time*6+i)*.45f:0;
            actor(x,z,story.angle[i],swing,false,style>=0?5+style:1+i%3,i);
        }
        if(story.wanted>0&&visible(story.policeX,story.policeZ,1,38))
            actor(story.policeX,story.policeZ,story.policeA,(float)sin(game.time*14)*.6f,false,4);
        float size=story.contact()>=0?.35f:1f;
        add(gate,story.targetX(),0,story.targetZ(),game.time*.7f,0,size,size);
    }
}
