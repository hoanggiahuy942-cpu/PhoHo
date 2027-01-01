package vn.phoho.lite;

import java.io.DataInputStream;
import java.io.IOException;
import java.util.HashMap;
import static java.lang.Math.*;

/** Pure Java simulation. All updates run on the UI thread. */
final class Game {
    static final class Mesh {
        final String name;
        final float scale;
        int count;
        int buffer;
        Mesh(String name, float scale, int bytes) {
            this.name=name; this.scale=scale; count=bytes/10;
        }
    }
    static final class Object3d {
        final Mesh mesh, distant;
        final String label;
        final float radius, startX, startZ, startAngle;
        final boolean bike;
        float x,z,a,roll;
        Object3d(Mesh mesh, Mesh distant, String label, float x, float z, float a) {
            this.mesh=mesh; this.distant=distant; this.label=label;
            startX=x; startZ=z; startAngle=a;
            bike=mesh.name.startsWith("Scooter");
            radius=bike?.69f:mesh.name.equals("Car0")?1.37f:mesh.name.equals("Hero")?.31f:1.78f;
            reset();
        }
        void reset(){ roll=0; x=startX; z=startZ; a=startAngle; }
        float distance2(float px,float pz){ return (x-px)*(x-px)+(z-pz)*(z-pz); }
    }
    final HashMap<String,Mesh> meshes=new HashMap<>();
    final Object3d[] buildings,cars;
    final float[][] blocks;
    final Object3d hero;
    final Story story;
    Object3d active,nearest;
    static final float[] TX={-58,18,60,-26}, TZ={36,59,23,-59};
    static final String[] NAMES={"Phố ven hồ","Phố sách","Cầu Thê Húc","Tháp Rùa"};
    int score;
    float dusk,speed,orbit,tilt,time,stride,messageTime,steer,throttle;
    // Ban ngày → mưa đêm → hoàng hôn → ban ngày.
    boolean morning=true;
    float daylight=1;
    void weather(){
        if(morning){morning=false;night=true;}
        else if(night)night=false;
        else morning=true;
        hint(morning?"Ban ngày":night?"Đêm mưa":"Chiều vàng",1.6f);
    }
    boolean night,brake,looking,paused,beach,old;
    final Quarter quarter;
    final Journey trip=new Journey(this);
    private float pan,lift,hold,powerInput;
    void drag(float x,float y){
        pan+=x;lift+=y;hold=1.35f;
    }
    private void smoothView(float dt){
        float u=1-(float)exp(-26*dt);
        orbit+=u*pan;tilt=clamp(tilt+u*lift,-1.1f,4);
        pan*=1-u;lift*=1-u;
        if(looking)hold=1.35f;else hold=max(hold-dt,0);
    }
    void follow(float dt){
        if(looking||hold>0||abs(speed)<.5f)return;
        float shortest=(float)atan2(sin(orbit),cos(orbit));
        orbit=shortest*(float)exp(-dt*2.9f);
    }
    float steering(float dt,float rate){
        float factor=1-.46f*clamp((abs(speed)-5)/15,0,1);
        return filteredSteer*clamp(speed/3,-1,1)*dt*rate*factor;
    }
    float motor(float dt,float limit){
        Object3d p=active;
        float top=23,turnRate=1.86f,power=9;
        if(p.bike){
            if(p.label.equals("Cub 50")){top=12;turnRate=2.9f;power=7;}
            else if(p.label.startsWith("Wave Alpha")){top=18;turnRate=2.5f;}
            else if(p.label.equals("Exciter")){turnRate=2.3f;power=12;}
            else if(p.label.equals("Air Blade")){top=20;turnRate=2.15f;power=11;}
            else {top=16;turnRate=2.65f;power=8;}
            if(story.tuned){top+=3;power+=2;}
        }
        // Phanh ăn ngay. Nhấn ga, nhả ga và đảo chiều đều có quán tính.
        powerInput+=(throttle-powerInput)*(1-(float)exp(-dt*21));
        if(brake)powerInput=0;
        float acc=powerInput*(speed*powerInput<0?17:power)-speed*(abs(throttle)<.1f?.86f:.32f);
        speed=brake?signum(speed)*max(0,abs(speed)-dt*27):clamp(speed+acc*dt,-7,min(top,limit));
        float shaped=steer*(.56f+.44f*abs(steer));
        filteredSteer+=(shaped-filteredSteer)*(1-(float)exp(-dt*(steer==0?14:9)));
        return turnRate;
    }
    float savedX,savedZ,savedA;
    void travel(){
        if(old){quarter.travel();return;}
        if(story.wanted>0||story.delivery>=0||story.timed()){
            hint("Hoàn tất thử thách trước khi đi",2);return;
        }
        if(!walking()){hint("Xuống xe để đổi khu vực",2);return;}
        if(!beach){
            savedX=hero.x;savedZ=hero.z;savedA=hero.a;
            hero.x=0;hero.z=0;hero.a=0;
        }else{hero.x=savedX;hero.z=savedZ;hero.a=savedA;}
        beach=!beach;speed=tilt=0;orbit=beach?.18f:.27f;
        clearInput();story.setPlace();findCar();
        hint(beach?"Bãi Hạ • Gặp Bảo ở đầu bãi":"Đã về Hà Nội",3);
    }
    // Xem xe độc lập với đồng hồ và vị trí người chơi trong thành phố.
    final Object3d[] showcase=new Object3d[3];
    boolean showroom;
    int modelIndex;
    float azimuth,elevation;
    boolean canBrowse(){
        return walking()&&!beach&&!old&&!vista&&!paused&&story.panel==Story.CLOSED
                &&story.wanted<=0&&!story.timed()&&story.delivery<0;
    }
    void openGarage(){
        if(!canBrowse())return;
        clearInput();showroom=true;speed=0;
        focusBike(modelIndex);
    }
    void focusBike(int id){
        modelIndex=(id+showcase.length)%showcase.length;
        azimuth=modelIndex==2?-2.23f:-1.57f;
        elevation=modelIndex==2?.175f:.066f;
    }
    void closeGarage(boolean ride){
        if(!showroom)return;
        showroom=false;clearInput();
        if(!ride)return;
        Object3d choice=showcase[modelIndex];
        if(!placeBike(choice))return;
        active=choice;speed=orbit=tilt=0;
        cameraMode=1;cameraZoom=.72f;cameraLift=-.37f;
        hint("Đã lên "+choice.label+"  •  Giữ GA để đi",2.5f);
    }
    boolean vista;
    float backX,backZ,backA,backOrbit,backTilt;
    // Điểm ngắm nằm trực tiếp trên đường đi bộ. Không thay mốc nhiệm vụ khi xem.
    void visitView(){
        if(!walking()||beach||story.wanted>0||story.timed()||story.delivery>=0||vista){
            hint("Đi bộ tự do để ngắm cảnh",2);return;
        }
        backX=hero.x;backZ=hero.z;backA=hero.a;backOrbit=orbit;backTilt=tilt;
        hero.x=old?1188.53f:15;hero.z=old?-244.21f:-48.2f;hero.a=old?-.356f:-.367f;
        orbit=tilt=speed=messageTime=0;vista=true;
        refreshView();
    }
    void leaveView(boolean stay){
        if(!stay){
            hero.x=backX;hero.z=backZ;hero.a=backA;orbit=backOrbit;tilt=backTilt;
        }else tilt=0;
        vista=false;
        refreshView();
    }
    private void refreshView(){
        clearInput();
        if(old){quarter.lastX=-500;quarter.track();}
        story.market.refresh(story,true);
        story.placeWalkers();findCar();
    }
    int cameraMode;
    float cameraZoom=1,cameraLift,filteredSteer;
    void nextCamera(){
        cameraMode=(cameraMode+1)%3;
        hint(cameraMode==0?"Góc theo sau":cameraMode==1?"Góc gần":"Góc toàn cảnh",1.5f);
    }
    String message;

    Game(DataInputStream in) throws IOException {
        int count=in.readInt();
        for(int i=0;i<count;i++){
            String name=in.readUTF();
            float scale=in.readFloat();
            int bytes=in.readInt();
            meshes.put(name,new Mesh(name,scale,bytes));
            // GPU buffers are uploaded separately, also after EGL context loss.
            while(bytes>0){
                int n=in.skipBytes(bytes);
                if(n==0){ in.readByte(); n=1; }
                bytes-=n;
            }
        }
        buildings=objects(in); cars=objects(in);
        for(Object3d o:cars){
            if(o.mesh.name.equals("Scooter1"))showcase[0]=o;
            if(o.mesh.name.equals("Scooter5"))showcase[1]=o;
            if(o.mesh.name.equals("Scooter4")&&o.startZ<0)showcase[2]=o;
        }
        for(Object3d choice:showcase)if(choice==null)throw new IOException("Missing garage bike");
        blocks=new float[in.readInt()][4];
        for(float[] b:blocks)for(int i=0;i<4;i++)b[i]=in.readFloat();
        hero=new Object3d(meshes.get("Hero"),null,"Đi bộ",-58.12f,-26,0);
        quarter=new Quarter(this,in);
        reset();
        story=new Story(this);
    }
    private Object3d[] objects(DataInputStream in)throws IOException {
        Object3d[] items=new Object3d[in.readInt()];
        for(int i=0;i<items.length;i++){
            String id=in.readUTF();
            items[i]=new Object3d(meshes.get(id),meshes.get(id+"Far"),in.readUTF(),
                    in.readFloat(),in.readFloat(),in.readFloat());
        }
        return items;
    }
    void reset(){
        trip.leave();
        for(Object3d c:cars)c.reset();
        hero.reset(); showroom=vista=old=beach=false;active=hero; paused=false; score=0;
        if(story!=null){story.close(); story.setPlace(); story.delivery=-1; story.wanted=0;story.cooldown=10; if(story.timed())story.chapter=2; story.revision++;}
        speed=tilt=time=stride=0; orbit=.27f;
        cameraMode=0;cameraZoom=1;cameraLift=0;
        clearInput(); findCar(); hint("Chạm NÓI CHUYỆN để gặp Mai",6);
    }
    void clearInput(){pan=lift=hold=powerInput=filteredSteer=steer=throttle=0; brake=looking=false;}
    void hint(String text,float seconds){message=text; messageTime=seconds;}
    int stage(){return score%4;}
    boolean walking(){return active==hero;}
    void findCar(){
        nearest=null;
        if(beach)return;
        float best=7*7;
        if(old){if(quarter.vehicle.distance2(active.x,active.z)<best&&accessible(quarter.vehicle))nearest=quarter.vehicle;return;}
        for(Object3d car:cars){
            float d=car.distance2(active.x,active.z);
            if(d<best&&accessible(car)){nearest=car;best=d;}
        }
    }
    boolean wall(float x,float z,float r,boolean camera){
        if(old)return quarter.wall(x,z,r);
        if(beach)return !camera&&(abs(x)+r>32||z+r>15||z-r< -11.8f);
        if(max(abs(x),abs(z))+r>128.6f)return true;
        for(float[] b:blocks)if((!camera||b[2]<45)&&abs(x-b[0])<b[2]+r&&abs(z-b[1])<b[3]+r)return true;
        return false;
    }
    boolean blocked(float x,float z,Object3d who){
        if(wall(x,z,who.radius,false))return true;
        if(beach)return false;
        if(story.market.occupied(story,x,z,who.radius))return true;
        if(old)return who!=quarter.vehicle&&quarter.vehicle.distance2(x,z)<pow(who.radius+quarter.vehicle.radius,2);
        for(Object3d c:cars){
            float d=who.radius+c.radius;
            if(who!=c && c.distance2(x,z)<d*d)return true;
        }
        return false;
    }
    boolean accessible(Object3d car){
        for(int k=1;k<8;k++){
            float t=k*.125f;
            if(wall(hero.x+(car.x-hero.x)*t,hero.z+(car.z-hero.z)*t,.16f,false))return false;
        }
        return true;
    }
    // Gọi xe đang đỗ đến khoảng trống trước mặt, không sinh thêm đối tượng.
    void summon(){
        Object3d ride=old?quarter.vehicle:null;
        if(!old)for(Object3d c:cars)if(c.bike&&(ride==null||c.distance2(hero.x,hero.z)<ride.distance2(hero.x,hero.z)))ride=c;
        placeBike(ride);
    }
    private boolean placeBike(Object3d ride){
        // Ưu tiên đường thoáng phía trước xe để người lái có thể tăng ga ngay.
        float direction=hero.a+orbit;
        if(ride!=null)for(int i=0;i<32;i++){
            float a=direction+(i%16)*.392699f;
            float x=hero.x+3*(float)sin(a),z=hero.z+3*(float)cos(a);
            if(blocked(x,z,ride))continue;
            if(i<16&&(blocked(x+1.6f*(float)sin(direction),z+1.6f*(float)cos(direction),ride)||
                    blocked(x+3.2f*(float)sin(direction),z+3.2f*(float)cos(direction),ride)))continue;
            boolean occupied=false;
            for(int j=0;j<story.count;j++)if(hypot(x-story.px[j],z-story.pz[j])<ride.radius+.4)occupied=true;
            if(occupied)continue;
            ride.x=x;ride.z=z;ride.a=hero.a+orbit;findCar();
            hint("Xe đã tới • Chạm LÊN XE",3);return true;
        }
        hint("Ra đường rộng để gọi xe",2);return false;
    }
    void use(){
        if(paused||showroom||story.panel!=Story.CLOSED)return;
        if(beach){travel();return;}
        if(walking()){
            findCar();
            if(nearest==null){summon();return;}
            active=nearest;
            hint("Lái bên trái  •  Giữ GA để đi",3);
        }else{
            if(abs(speed)>1){hint("Phanh dừng xe trước khi xuống",2);return;}
            for(int k=0;k<8;k++){
                double a=active.a+PI/2+k*PI/4;
                float x=active.x+(float)sin(a)*(active.radius+.85f);
                float z=active.z+(float)cos(a)*(active.radius+.85f);
                if(!blocked(x,z,hero)){
                    hero.x=x;hero.z=z;hero.a=active.a;active=hero;
                    break;
                }
            }
            if(!walking()){hint("Hãy đỗ ở chỗ rộng hơn",2);return;}
            messageTime=0;
        }
        speed=orbit=0;clearInput();findCar();
    }
    static float clamp(float n,float lo,float hi){return min(hi,max(lo,n));}
    void step(float dt){
        if(paused||showroom||story.panel!=Story.CLOSED)return;
        time+=dt;messageTime-=dt;smoothView(dt);
        if(trip.active){trip.step(dt);return;}
        daylight+=clamp((morning&&!night?1:0)-daylight,-dt*.52f,dt*.52f);
        dusk+=clamp((night?1:0)-dusk,-dt*.52f,dt*.52f);
        float t=1-(float)exp(-dt*7);
        cameraZoom+=((cameraMode==0?1:cameraMode==1?.72f:1.36f)-cameraZoom)*t;
        cameraLift+=((cameraMode==0?0:cameraMode==1?-.37f:2.9f)-cameraLift)*t;
        Object3d p=active;
        float startX=p.x,startZ=p.z;
        if(walking()){
            // Cần trái theo hướng máy quay. Giữ nguyên phương nhìn khi đi ngang.
            float magnitude=min(1,(float)hypot(steer,throttle));
            if(magnitude>.08f){
                float delta=orbit+(float)atan2(steer,throttle);
                float turn=(float)atan2(sin(delta),cos(delta))*(1-(float)exp(-22*dt));
                p.a+=turn;orbit-=turn;
            }else magnitude=0;
            speed=magnitude*(beach&&hero.z>8?(brake?4.6f:2.8f):brake?(story.boost>0?10:7):4.1f);

        }else{
            p.a+=steering(dt,motor(dt,26));
            follow(dt);
        }
        float x=p.x+(float)sin(p.a)*dt*speed,z=p.z+(float)cos(p.a)*dt*speed;
        if(!blocked(x,z,p)){p.x=x;p.z=z;}
        else if(walking()&&abs(x-p.x)>.00001f&&!blocked(x,p.z,p))p.x=x;
        else if(walking()&&abs(z-p.z)>.00001f&&!blocked(p.x,z,p))p.z=z;
        else{
            if(!walking()&&abs(speed)>2)hint("Bị chặn • Lùi lại rồi đổi hướng",2);
            speed=0;
        }
        // Va vào tường hoặc giữ phanh thì bánh ngừng quay, lùi thì đảo chiều.
        if(p.bike)p.roll=(p.roll+dt*speed/(p.mesh.name.equals("Scooter4")?.264f:.286f))%6.2831855f;
        stride+=abs(speed)*dt*2.95f;
        if(walking())findCar();
        if(!walking())story.impact(startX,startZ);
        story.tick(dt);
    }
}
