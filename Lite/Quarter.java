package vn.phoho.lite;

import java.io.*;
import java.util.*;
import static java.lang.Math.*;

/** OSM extract in local metres. Immutable geometry is shared with the Unity build. */
final class Quarter {
    static final float X=1075.32f,Z=-345,HEADING=-.406f;
    static final float[] GX={1042.24f,1184.59f,1196.22f,1159.08f,974.52f};
    static final float[] GZ={-268.11f,-284.99f,-197.93f,-67.52f,-130.36f};
    static final String[] TITLES={"Hàng Bạc","Tạ Hiện","Ngã tư bia","Hàng Buồm","Hàng Ngang"};
    static final int N=26;
    static boolean tavern(float x,float z){
        return z>=-284&&z<=-198&&abs(x-(1192+.135*(z+226)))<6.9;
    }
    static int col(float x){return max(0,min(N-1,(int)floor((x-1024)/48)+13));}
    static int row(float z){return max(0,min(N-1,(int)floor(z/48)+13));}
    static final class Prop {
        Game.Mesh mesh;
        float x,z,a,w,d,y;
        int kind;
        Prop next;
    }
    static final class Node {
        float x,z,cost;
        Node next;
        Node(float x,float z){this.x=x;this.z=z;}
    }
    static final class Road {
        Node a,b;
        float w,dx,dz,length,inv;
        String name;
        float projection(float x,float z){
            return Game.clamp(((x-a.x)*dx+(z-a.z)*dz)*inv,0,1);
        }
        float d2(float x,float z){
            float t=projection(x,z),u=x-a.x-dx*t,v=z-a.z-dz*t;
            return u*u+v*v;
        }
    }
    static final class Cell {
        final ArrayList<Road> list=new ArrayList<>();
        Prop props;
    }
    final Cell[] cells=new Cell[N*N];
    final Road[] roads;
    final Road[] walkers=new Road[20];
    /** Decorative traffic follows connected streets and slows for the player. */
    final Rider[] traffic=new Rider[10];
    static final class Rider {
        Game.Mesh bike;
        Road lane;
        boolean reverse,car,braking;
        float t,x,z,a,speed,lean,skip,retry,roll;
        void drive(Game.Object3d player,float dt,int id){
            float dx=player.x-x,dz=player.z-z;
            float ahead=dx*(float)sin(a)+dz*(float)cos(a);
            float lateral=dx*(float)cos(a)-dz*(float)sin(a);
            float safety=(car?3.5f:2.3f)+player.radius;
            boolean stop=ahead>0&&ahead<safety+speed*.48f&&abs(lateral)<(car?1.3f:.68f)+player.radius;
            float target=stop?0:4.6f+.36f*id;
            braking=stop||speed>target+.25f;
            speed+=Game.clamp(target-speed,-10*dt,3.8f*dt);
        }
        void corner(float angle,float dt){
            float delta=(float)atan2(sin(angle-a),cos(angle-a));
            float tilt=Game.clamp(-delta*speed*.13f,-1,1)*(car?.068f:.235f);
            lean+=(tilt-lean)*min(1,dt*9);
            a+=delta*min(1,dt*7);
        }
    }
    void traffic(float dt){
        Game.Object3d player=g.active;
        for(int id=0;id<traffic.length;id++){
            Rider rider=traffic[id];
            // Làn xa chỉ cập nhật theo nhịp 5 Hz. Không quét toàn bản đồ để tìm xe mới.
            float d=player.distance2(rider.x,rider.z);
            rider.skip+=dt;
            if(rider.lane!=null&&d>32*32&&d<78*78&&rider.skip<.2f)continue;
            float step=rider.skip;rider.skip=0;
            if(rider.lane==null||d>78*78){
                rider.retry-=step;
                if(rider.retry>0)continue;
                rider.retry=.8f;
                float width=rider.car?6.5f:5;
                Road choice=null;
                if(current.w>=width&&current.length>35&&id<3)choice=current;
                else {
                    int skip=id*3;
                    ArrayList<Road> nearby=cells[col(player.x)+row(player.z)*N].list;
                    for(int j=0;j<nearby.size();j++){
                        Road r=nearby.get((id*17+j)%nearby.size());
                        if(r.w<width||r.length<14||r.d2(player.x,player.z)>50*50)continue;
                        choice=r;
                        if(skip--<=0)break;
                    }
                }
                rider.lane=choice;
                if(choice==null)continue;
                rider.reverse=id%2==0;
                float anchor=choice.projection(player.x,player.z);
                rider.t=Game.clamp(anchor+(id==0?.16f:id==1?.24f:(id-3.4f)*.26f),.1f,.9f);
                float x=choice.a.x+choice.dx*rider.t,z=choice.a.z+choice.dz*rider.t;
                boolean overlap=player.distance2(x,z)<25;
                for(Rider other:traffic)if(other!=rider&&other.lane==choice&&
                    rider.reverse==other.reverse&&abs(other.t-rider.t)*choice.length<6)overlap=true;
                if(overlap){
                    rider.lane=null;continue;
                }
                rider.x=x;rider.z=z;rider.speed=4;rider.lean=0;
                rider.a=(float)atan2(choice.dx,choice.dz)+(rider.reverse?3.14159f:0);
            }
            Road r=rider.lane;
            rider.drive(player,step,id);
            for(Rider other:traffic)if(other!=rider&&other.lane==r&&rider.reverse==other.reverse){
                float gap=(other.t-rider.t)*(rider.reverse?-1:1)*r.length;
                if(gap>0&&gap<(rider.car||other.car?6:3)){
                    rider.speed=min(rider.speed,other.speed*.88f);rider.braking=true;
                }
            }
            rider.roll=(rider.roll+step*rider.speed/(rider.bike.name.equals("Scooter4")?.264f:.286f))%6.2831855f;
            rider.t+=(rider.reverse?-1:1)*step*rider.speed/r.length;
            if(rider.t>1||rider.t<0){
                Node end=rider.reverse?r.a:r.b;
                Road candidate=r;float best=-2;
                ArrayList<Road> connected=cells[col(end.x)+row(end.z)*N].list;
                for(int k=0;k<connected.size();k++){
                    Road next=connected.get(k);
                    if(next==r||next.w<(rider.car?6:4)||next.length<.1f||(next.a!=end&&next.b!=end))continue;
                    float same=(r.dx*next.dx+r.dz*next.dz)/(r.length*next.length);
                    if((next.b==end)!=rider.reverse)same=-same;
                    if(same>best){best=same;candidate=next;}
                }
                rider.lane=r=candidate;
                rider.reverse=r.b==end;rider.t=rider.reverse?1:0;
            }
            float side=min(1.55f,r.w*.24f)*(rider.reverse?-1:1)/r.length;
            rider.x=r.a.x+r.dx*rider.t+r.dz*side;
            rider.z=r.a.z+r.dz*rider.t-r.dx*side;
            rider.corner((float)atan2(r.dx,r.dz)+(rider.reverse?3.14159f:0),step);
        }
    }
    // Đường một vòng quanh hồ. Cùng nhóm xe được tái sử dụng khi đổi cảnh.
    void lake(float dt){
        for(int i=0;i<traffic.length;i++){
            Rider r=traffic[i];
            if(dt==0){r.t=46+i*46;r.speed=4;r.skip=r.lean=0;r.lane=null;}
            r.skip+=dt;
            if(dt>0&&g.active.distance2(r.x,r.z)>39*39&&r.skip<.2f)continue;
            float step=r.skip;r.skip=0;
            r.drive(g.active,step,i);
            r.roll=(r.roll+step*r.speed/(r.bike.name.equals("Scooter4")?.264f:.286f))%6.2831855f;
            r.t=(r.t+r.speed*step)%460;
            int side=(int)(r.t/115);
            float t=r.t-side*115-57.5f;
            r.x=side==0?-57.5f:side==1?t:side==2?57.5f:-t;
            r.z=side==0?t:side==1?57.5f:side==2?-t:-57.5f;
            if(dt==0)r.a=side*1.570796f;
            else r.corner(side*1.570796f,step);
        }
    }
    final Game g;
    final Node[] nodes;
    final Game.Object3d rental;
    int stage;
    float gx,gz;
    String goal;
    boolean pinned;
    Road current;
    float lastX,lastZ;
    Game.Object3d vehicle,previous;
    float oldX,oldZ,oldAngle;
    private Node node(Map<Long,Node> map,DataInputStream in)throws IOException{
        float x=in.readFloat(),z=in.readFloat();
        long key=((long)Float.floatToIntBits(x)<<32)|(Float.floatToIntBits(z)&0xffffffffL);
        Node n=map.get(key);
        if(n==null){n=new Node(x,z);map.put(key,n);}
        return n;
    }
    Quarter(Game g,DataInputStream in)throws IOException{
        this.g=g;
        for(int i=0;i<cells.length;i++)cells[i]=new Cell();
        String[] names=new String[in.readInt()];
        for(int i=0;i<names.length;i++){
            String name=in.readUTF();names[i]=name.isEmpty()?"Lối nhỏ":name;
        }
        HashMap<Long,Node> graph=new HashMap<>();
        roads=new Road[in.readInt()];
        for(int k=0;k<roads.length;k++){
            Road r=new Road();roads[k]=r;
            r.name=names[in.readInt()];r.w=in.readFloat();
            r.a=node(graph,in);r.b=node(graph,in);r.dx=r.b.x-r.a.x;r.dz=r.b.z-r.a.z;
            r.length=(float)hypot(r.dx,r.dz);r.inv=1/max(.00001f,r.length*r.length);
            for(int i=col(min(r.a.x,r.b.x)-16);i<=col(max(r.a.x,r.b.x)+16);i++)
                for(int j=row(min(r.a.z,r.b.z)-16);j<=row(max(r.a.z,r.b.z)+16);j++)
                    cells[i+j*N].list.add(r);
        }
        nodes=graph.values().toArray(new Node[0]);
        int count=in.readInt();
        while(count-->0){
            Prop p=new Prop();String id=in.readUTF();
            p.mesh=g.meshes.get(id);
            if(p.mesh==null)throw new IOException(id);
            p.x=in.readFloat();p.z=in.readFloat();p.a=in.readFloat();p.w=in.readFloat();p.d=in.readFloat();p.y=in.readFloat();
            p.kind=id.startsWith("Block")?0:id.startsWith("Front")?1:id.startsWith("Upper")?2:id.equals("Paving")?4:3;
            Cell c=cells[col(p.x)+N*row(p.z)];p.next=c.props;c.props=p;
        }
        for(int i=0;i<traffic.length;i++){
            traffic[i]=new Rider();
            traffic[i].car=i%3==2;
            traffic[i].bike=g.meshes.get(traffic[i].car?"Car"+(i%4):"Scooter"+(i==6?5:i%5));
        }
        Game.Object3d wave=null;
        for(Game.Object3d v:g.cars)if(v.label.equals("Wave Alpha"))wave=v;
        rental=new Game.Object3d(wave.mesh,null,wave.label,X+2.25f,Z+2.45f,HEADING);
    }
    void travel(){
        Story st=g.story;
        if(g.beach||st.wanted>0||st.delivery>=0||st.timed()){g.hint("Về bờ hồ và hoàn tất thử thách trước",2);return;}
        if(abs(g.speed)>1){g.hint("Dừng lại trước khi đổi khu vực",2);return;}
        if(!g.old){
            previous=g.active;oldX=previous.x;oldZ=previous.z;oldAngle=previous.a;
            rental.reset();vehicle=g.walking()?rental:previous;
            previous.x=X;previous.z=Z;previous.a=HEADING;
            g.old=true;lastX=-500;stage=0;target();track();
            for(Rider rider:traffic){rider.lane=null;rider.retry=rider.skip=0;}
            traffic(0);
            g.hint("Hàng Đào • Chạm bản đồ để chọn điểm đến",4);
        }else{
            g.active=previous;previous.x=oldX;previous.z=oldZ;previous.a=oldAngle;
            g.old=false;g.hint("Đã về bờ hồ",2);
        }
        g.speed=g.tilt=0;g.orbit=g.old?.06f:.27f;
        g.clearInput();st.setPlace();g.findCar();
    }
    boolean wall(float x,float z,float radius){
        if(x<559||x>1489||abs(z)>495)return true;
        ArrayList<Road> near=cells[col(x)+N*row(z)].list;
        for(int i=0;i<near.size();i++){
            Road r=near.get(i);
            float clear=r.w*.5f+(r.w>=5?.76f:.13f)-radius;
            if(clear>0&&r.d2(x,z)<clear*clear)return false;
        }
        return true;
    }
    Road nearest(float x,float z){
        float best=Float.MAX_VALUE;Road closest=roads[0];
        for(Road r:roads){float d=r.d2(x,z);if(d<best){closest=r;best=d;}}
        return closest;
    }
    void target(){pinned=false;goal=TITLES[stage];route(GX[stage],GZ[stage]);}
    void pin(float x,float z){
        Road r=nearest(x,z);pinned=true;goal="Điểm ghim";
        float t=r.projection(x,z);
        route(r.a.x+r.dx*t,r.a.z+r.dz*t);
        g.hint("Đã ghim • "+r.name,3);g.story.revision++;
    }
    // Reverse shortest paths. Only re-run on arrival or a new pin, never per frame.
    void route(float x,float z){
        gx=x;gz=z;
        Road end=nearest(x,z);
        for(Node n:nodes){n.cost=Float.MAX_VALUE;n.next=null;}
        end.a.cost=(float)hypot(end.a.x-x,end.a.z-z);
        end.b.cost=(float)hypot(end.b.x-x,end.b.z-z);
        for(int k=0;k<nodes.length;k++){
            boolean changed=false;
            for(Road r:roads){
                if(r.a.cost>r.b.cost+r.length){r.a.cost=r.b.cost+r.length;r.a.next=r.b;changed=true;}
                if(r.b.cost>r.a.cost+r.length){r.b.cost=r.a.cost+r.length;r.b.next=r.a;changed=true;}
            }
            if(!changed)break;
        }
    }
    Node next(){
        if(current.d2(gx,gz)<.001f)return null;
        Game.Object3d p=g.active;Road r=current;
        float along=r.projection(p.x,p.z)*r.length;
        return r.a.cost+along<r.b.cost+r.length-along?r.a:r.b;
    }
    void track(){
        float x=g.active.x,z=g.active.z;
        ArrayList<Road> near=cells[col(x)+N*row(z)].list;
        float best=Float.MAX_VALUE;
        for(int i=0;i<near.size();i++){
            Road r=near.get(i);float d=r.d2(x,z);
            if(d<best){current=r;best=d;}
        }
        if(hypot(lastX-x,lastZ-z)<24||g.story.wanted>0)return;
        lastX=x;lastZ=z;
        // Keep nearby pedestrians on their original street, recycle far agents.
        int k=0;
        for(int i=0;i<walkers.length;i++){
            walkTime[i]=0;
            if(i<3&&current.w>=5&&current.length>28){walkers[i]=current;continue;}
            if(walkers[i]!=null&&g.active.distance2(g.story.px[i],g.story.pz[i])<34*34)continue;
            for(int j=0;j<roads.length;j++){
                Road r=roads[k++%roads.length];
                if(r.length>12&&r.w>=4&&r.d2(x,z)<65*65){walkers[i]=r;break;}
            }
            if(walkers[i]==null)walkers[i]=current;
        }
    }
    final float[] walkTime=new float[20];
    void people(Story st){
        for(int i=0;i<st.count;i++){
            Road r=walkers[i];
            if(g.active.distance2(st.px[i],st.pz[i])>34*34&&walkTime[i]>g.time&&walkTime[i]<g.time+.26f)continue;
            walkTime[i]=g.time+.25f;
            float side=(r.w*.5f-.64f)*(i%2==0?-1:1);
            int role=st.activity(i);
            float wave=(i*.618034f+g.time*st.pace[i]*(role==Story.RUN?2.35f:role==Story.WALK?1.18f:0)/max(2,r.length-3))%2;
            float t=.05f+.9f*(1-abs(wave-1));
            if(i<3&&r==current&&r.length>28)
                t=Game.clamp(.39f+i*.13f,.07f,.93f);
            float len=max(.01f,r.length);
            st.px[i]=r.a.x+r.dx*t+r.dz/len*side;st.pz[i]=r.a.z+r.dz*t-r.dx/len*side;
            st.angle[i]=(float)atan2(r.dx,r.dz)+(role==Story.RUN||role==Story.WALK?(wave>1?3.14159f:0):side<0?1.57f:-1.57f);
        }
    }
    void tick(float dt){
        track();traffic(dt);
        if(g.active.distance2(gx,gz)>17)return;
        Story st=g.story;
        if(pinned){g.hint("Đã đến điểm ghim",3);}
        else if(++stage==GX.length){
            stage=0;st.cash+=75;g.hint("Đã qua 5 điểm Phố cổ • +75k",4);
        }else g.hint("Đã tới "+goal+" • Đi tiếp đến "+TITLES[stage],3);
        target();st.revision++;
    }
}
