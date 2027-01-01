package vn.phoho.lite;
import static java.lang.Math.*;

/** Hai chuyến đi độc lập. Giữ nguyên xe đỗ, cốt truyện và thời tiết khi trở về. */
final class Journey {
    final Game g;
    Metro map;
    boolean active,tet,places,finished,clean;
    Game.Object3d previous;
    int place,camera,hits,next;
    float savedOrbit,savedTilt,oldDay,oldDusk,bank;
    static final float[] LUCK={-.91f,1.12f,-.45f,1.08f,-1.04f,.79f,-.75f,0};
    static float checkpoint(int k){return 19+25*k;}
    static final int FINISH=218;
    Journey(Game game){g=game;}
    boolean available(){
        return !active&&!g.beach&&!g.old&&!g.vista&&!g.showroom&&!g.paused&&g.story.panel==0&&
            g.story.wanted<=0&&!g.story.timed()&&g.story.delivery<0&&abs(g.speed)<1;
    }
    void open(boolean festival){
        if(!available()||(!festival&&map==null))return;
        previous=g.active;savedOrbit=g.orbit;savedTilt=g.tilt;oldDay=g.daylight;oldDusk=g.dusk;
        active=true;tet=festival;clean=false;camera=0;
        Game.Object3d src=(g.active.bike||(!tet&&!g.walking()))?g.active:g.showcase[g.modelIndex];
        if(tet&&!src.mesh.name.matches("Scooter[145]"))src=g.showcase[0];
        g.active=new Game.Object3d(src.mesh,null,src.label,0,0,0);
        begin(0);places=!tet;
    }
    void begin(int id){
        place=id;places=finished=false;bank=0;next=hits=0;
        g.speed=g.tilt=g.orbit=g.messageTime=0;g.clearInput();g.active.reset();
        if(tet){g.daylight=.57f;g.dusk=0;}
        else if(!map.arrive(g.active,id)){leave();g.hint("Chưa tìm được đường",2);}
    }
    void street(int name){
        if(!places||!active)return;
        if(map.street(g.active,name)){
            g.speed=g.tilt=g.orbit=bank=0;
            g.clearInput();places=false;place=-1;
        }
    }
    void leave(){
        if(!active)return;
        g.active=previous;g.orbit=savedOrbit;g.tilt=savedTilt;g.daylight=oldDay;g.dusk=oldDusk;
        g.clearInput();g.speed=0;places=active=finished=tet=false;g.findCar();
    }
    void step(float dt){
        if(places||finished)return;
        Game.Object3d p=g.active;
        g.motor(dt,tet?14:24);
        if(tet){
            float target=g.filteredSteer*.51f;
            p.a+=(target-p.a)*(1-(float)exp(-9*dt));
        }else p.a+=g.steering(dt,p.bike?2.32f:1.85f);
        float d=g.speed*dt;
        float a=p.x+(float)sin(p.a)*d,b=p.z+(float)cos(p.a)*d;
        if(tet){
            p.x=Game.clamp(a,-1.96f,1.96f);p.z=max(0,b);
            if(b<0)g.speed=0;
            if(next<LUCK.length&&p.z>=checkpoint(next)){
                if(abs(p.x-LUCK[next])<.83f){hits++;g.hint("Nhận lì xì  +8k",1);}
                else g.hint("Lỡ một bao lì xì",1);
                next++;
            }
            if(p.z>=FINISH){finished=true;g.speed=0;g.story.cash+=20+8*hits;g.story.revision++;g.clearInput();}
        }else{
            if(abs(map.mx-p.x)>19||abs(map.mz-p.z)>19){map.refresh(p.x,p.z);}
            if(map.clear(a,b,.34f)){p.x=a;p.z=b;}
            else{
                // Trượt dọc mép đường để thoát cua hẹp, giữ khả năng lùi.
                int k=map.current=map.nearest(p.x,p.z,false);
                float along=(a-p.x)*map.dx[k]+(b-p.z)*map.dz[k];
                float x=p.x+along*map.dx[k],z=p.z+along*map.dz[k];
                if(map.clear(x,z,.34f)){p.x=x;p.z=z;g.speed*=.925f;}
                else g.speed=0;
            }
            map.current=map.nearest(p.x,p.z,false);
            map.move(p,dt);
        }
        p.roll=(p.roll+dt*g.speed/(p.mesh.name.equals("Scooter4")?.264f:.286f))%6.2831855f;
        bank+=(g.filteredSteer*Game.clamp(g.speed/8,-1,1)*(p.bike?-.22f:.045f)-bank)*(1-(float)exp(-8*dt));
        g.follow(dt);
    }
}
