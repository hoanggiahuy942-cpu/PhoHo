package vn.phoho.lite;

import java.io.*;
import java.util.Locale;

public final class GameTest {
    static void check(boolean condition,String label){
        if(!condition)throw new AssertionError(label);
    }
    static void run(Game g,int n){
        for(int i=0;i<n;i++)g.step(.025f);
    }
    static void sample(Frame f,boolean minimum,String id)throws IOException{
        f.build(16f/9,minimum);
        System.out.printf("%s: %d draws, %d triangles%n",id,f.count,f.triangles);
        try(PrintWriter out=new PrintWriter(new File("out/"+id+".txt"),"UTF-8")){
            out.printf(Locale.ROOT,"%f %f %f %f %f %f %f %f %d%n",f.cx,f.cy,f.cz,f.s,f.c,
                    f.down,f.horizontal,f.aspect,minimum?75:103);
            for(int i=0;i<f.count;i++){
                out.print(f.meshes[i].name);
                for(int j=0;j<Frame.STRIDE;j++)out.print(" "+f.transforms[i*Frame.STRIDE+j]);
                out.println();
            }
        }
    }
    static void visit(Game g,int npc){
        Story s=g.story;
        g.active=g.hero;g.speed=0;g.clearInput();
        g.hero.x=s.px[npc];g.hero.z=s.pz[npc];
        s.talk(); check(s.person==npc&&s.panel!=0,"dialogue "+npc);
    }
    static void storyTest(Game g,int ending){
        g.reset(); Story s=g.story;
        s.chapter=0;s.cash=60;s.ending=0;s.tuned=s.racing=false;
        for(int j=0;j<5;j++){
            visit(g,0);s.select(1);
            check(s.panel==Story.GARAGE,"garage");
            s.select(j);
            check(g.active.bike&&g.active.label.equals(Story.BIKES[j]),"bike "+j);
            g.use();check(g.walking(),"dismount");
        }
        visit(g,0);s.select(0);check(s.chapter==1&&s.cash==80,"accepted");
        visit(g,1);s.select(0);check(s.chapter==2&&s.cash==70,"bought bread");
        visit(g,2);s.select(0);check(s.timed(),"race");
        s.deadline=.01f;run(g,2);check(s.chapter==2,"timeout");
        visit(g,2);s.select(0);
        for(int j=0;j<3;j++){
            g.hero.x=s.targetX();g.hero.z=s.targetZ();
            check(!g.blocked(g.hero.x,g.hero.z,g.hero),"clear checkpoint");
            run(g,1);
        }
        check(s.chapter==6&&s.cash==130,"collected film");
        visit(g,3);s.select(ending-1);check(s.chapter==7&&s.ending==ending,"choice");
        visit(g,0);s.select(0);check(s.chapter==8&&s.racing&&s.panel==Story.RESULT,"finale");
        s.select(0);
        check(s.cash==(ending==1?230:310),"reward");
        visit(g,1);s.select(1);check(s.boost>0,"coffee");
        visit(g,1);s.select(2);check(s.tuned,"upgrade");
        s.cooldown=0;
        visit(g,3);s.select(1);s.select(0);check(s.wanted>0,"chase");
        int before=s.cash;
        s.talk(); check(s.wanted==0&&s.cash==before,"return bag");
        s.cooldown=0;
        visit(g,3);s.select(1);s.select(0);run(g,120);
        check(s.wanted==0&&s.cash==before-30,"caught");
        s.cooldown=0;
        visit(g,3);s.select(1);s.select(0);
        g.hero.x=-51.5f;g.hero.a=0;g.throttle=1;g.brake=true;run(g,700);
        System.out.printf("Wanted %.2f cash %d was %d z %.1f police %.1f caught %d, escaped %d%n",s.wanted,s.cash,before,g.hero.z,s.policeZ,s.served,s.stolen);
        check(s.wanted==0&&s.cash==before+10,"escape");
        visit(g,3);s.select(0);check(s.delivery>=0,"take a job");
        int pay=s.cash;visit(g,s.delivery);s.select(0);
        check(s.delivery==-1&&s.cash==pay+45,"deliver");
        visit(g,3);s.select(0);s.jobTime=.01f;run(g,2);
        check(s.delivery==-1&&s.cash==pay+45,"late delivery");
        s.journal();s.select(0);s.select(0);
        check(s.chapter==0&&!s.racing&&s.cash==pay+45,"replay");
        System.out.println("Story "+ending+" / garage, shop, chase and timer PASS");
    }
    static boolean drawn(Frame f,String prefix){
        for(int i=0;i<f.count;i++)if(f.meshes[i].name.startsWith(prefix))return true;
        return false;
    }
    static void garage(Game g,Frame f){
        for(int index=0;index<3;index++){
            g.reset();
            int cash=g.story.cash,chapter=g.story.chapter;
            Game.Object3d bike=g.showcase[index];
            float before=g.time;
            g.openGarage();g.focusBike(index);
            run(g,100);
            check(g.showroom&&g.time==before&&g.walking(),"garage freezes simulation");
            f.build(16f/9,true);
            check(f.count==4&&drawn(f,"Studio")&&drawn(f,bike.mesh.name)
                    &&drawn(f,"Tire")&&f.triangles<11000,"studio geometry "+index);
            g.closeGarage(false);
            check(g.walking()&&bike.x==bike.startX&&bike.z==bike.startZ,"cancel preview");
            g.openGarage();g.closeGarage(true);
            check(g.active==bike&&!g.showroom&&!g.blocked(bike.x,bike.z,bike),"take bike "+index);
            check(g.story.chapter==chapter&&g.story.cash==cash,"free ride");
            g.throttle=1;run(g,12);
            check(bike.roll>0&&g.speed>2,"drive and roll "+index);
            f.build(16f/9,true);
            check(drawn(f,"RideLegNam")&&drawn(f,"Tire")&&drawn(f,bike.mesh.name),"detailed rider");
            g.brake=true;run(g,12);
            float stopped=bike.roll;
            run(g,4);check(g.speed==0&&bike.roll==stopped,"stop wheel");
            g.brake=false;g.throttle=-1;run(g,6);
            check(g.speed<0&&bike.roll<stopped,"reverse wheel");
            g.clearInput();g.brake=true;run(g,6);g.use();
            check(g.walking(),"leave chosen bike");
        }
        g.reset();
        g.story.wanted=1;g.openGarage();check(!g.showroom,"no garage during pursuit");
        g.story.wanted=0;g.story.delivery=1;g.openGarage();check(!g.showroom,"no garage during delivery");
        g.reset();
        System.out.println("PASS 3 bikes, garage, cancel, forward, brake, reverse, dismount");
    }
    static void landmarks(Game g,Frame f){
        float x=g.hero.x,z=g.hero.z;
        g.weather();run(g,90);check(g.dusk==1&&g.daylight==0,"rain");
        g.weather();run(g,90);check(g.dusk==0&&g.daylight==0,"sunset");
        g.weather();run(g,90);check(g.daylight==1,"day");
        g.story.racing=true;
        g.visitView();run(g,2);f.build(16f/9,true);
        check(g.vista&&drawn(f,"Turtle")&&drawn(f,"Branch"),"lake, low detail");
        check(!g.blocked(g.hero.x,g.hero.z,g.hero),"lake footpath");
        g.leaveView(false);
        check(!g.vista&&g.hero.x==x&&g.hero.z==z,"restore position");
        g.story.racing=false;
        g.quarter.travel();
        int stage=g.quarter.stage;
        g.visitView();run(g,24);f.build(16f/9,false);
        check(g.old&&g.vista&&drawn(f,"Table")&&drawn(f,"Beer"),"Ta Hien cafes");
        x=g.hero.x;z=g.hero.z;
        g.leaveView(true);
        check(g.quarter.stage==stage&&!g.vista&&g.hero.x==x&&g.hero.z==z&&!g.blocked(x,z,g.hero),"stay at cafe");
        g.reset();
        System.out.println("Sky cycle and landmark views PASS");
    }
    static void streets(Game g,Frame frame){
        Story s=g.story;
        check(s.market.end>Market.FIRST,"staffed lake counters");
        g.quarter.travel();
        check(s.market.end>Market.FIRST,"staffed Hang Dao counters");
        int k=Market.FIRST,price=Market.PRICES[s.market.type[k]];
        visit(g,k);
        int balance=s.cash;
        check(s.panel==Story.COUNTER,"match sign with vendor");
        s.select(0);
        check(s.cash==balance-price&&s.boost>0,"buy goods");
        s.cash=0;visit(g,k);s.select(0);
        check(s.cash==0,"no overdraft");
        s.cash=balance;
        g.reset();
        g.orbit=0;g.steer=1;
        float x=g.hero.x;
        run(g,16);
        check(g.hero.x>x+1&&Math.abs(g.hero.a+g.orbit)<.01,"camera-relative walk");
        g.clearInput();g.reset();g.use();
        g.night=true;run(g,90);
        check(g.dusk==1,"night transition");
        frame.build(1.78f,false);
        check(frame.fx.size>0&&frame.fx.size%54==0,"light batch");
        boolean lit=false;
        for(int i=0;i<frame.count;i++)if(frame.meshes[i]==g.active.mesh&&frame.transforms[Frame.STRIDE*i+9]==1)lit=true;
        check(lit,"headlights");
        g.night=false;run(g,90);check(g.dusk==0,"day transition");
        g.speed=5;
        s.px[4]=g.active.x;s.pz[4]=g.active.z+1;
        s.impact(g.active.x,g.active.z-.1f);
        check(s.recover[4]>0&&!s.fatal[4],"light collision");
        s.talk();g.speed=0;run(g,170);
        check(s.recover[4]==0,"get up");
        g.speed=14;
        s.px[0]=g.active.x;s.pz[0]=g.active.z+1;
        s.impact(g.active.x,g.active.z-.25f);
        check(s.fatal[0]&&s.fight&&s.wanted>0,"fatal collision");
        s.talk();g.speed=0;
        check(s.nearby()!=0,"no contact while down");
        frame.build(1.78f,false);
        boolean fallen=false;
        for(int i=0;i<frame.count;i++)if(frame.meshes[i].name.equals("Fallen"))fallen=true;
        check(fallen,"fallen mesh");
        run(g,1300);check(!s.fatal[0]&&s.recover[0]==0,"story can continue");
        s.cash=balance;s.boost=0;g.reset();
        g.hero.x=-21;g.hero.z=-60;g.findCar();
        check(g.nearest==null,"no parked vehicle");g.use();
        check(g.nearest!=null&&g.walking(),"summon");g.use();
        check(g.active.bike,"board called motorcycle");
        g.reset();
        Quarter.Rider[] pool=g.quarter.traffic.clone();
        g.quarter.travel();
        for(int step=0;step<120;step++){
            run(g,5);
            frame.build(1.78f,(step&1)==1);
            check(frame.count<frame.meshes.length&&frame.fx.size<=frame.fx.data.length,"frame budget");
            for(int i=0;i<pool.length;i++)check(pool[i]==g.quarter.traffic[i],"reuse rider slot");
        }
        g.reset();
        System.out.println("PASS vendors, walk, summon, day/night, collisions, recovery and traffic reuse");
    }
    private static java.nio.ByteBuffer mapData(String name)throws IOException{
        try(FileInputStream in=new FileInputStream("../Art/"+name+".dat");java.nio.channels.FileChannel c=in.getChannel()){
            return c.map(java.nio.channels.FileChannel.MapMode.READ_ONLY,0,c.size());
        }
    }
    static void explore(Game g,Frame f)throws IOException{
        Journey t=g.trip;
        Metro m=t.map=new Metro(mapData("hanoi"),mapData("blocks"),mapData("starts"));
        check(m.names.length*8==m.starts.limit(),"street index");
        Game.Object3d hero=g.active;
        float time=g.time,orbit=g.orbit;
        int balance=g.story.cash;
        t.open(false);
        check(t.places,"fast travel");
        int hi=0;
        for(int i=0;i<Metro.NAMES.length;i++){
            t.begin(i);
            check(t.active&&m.current>=0&&m.count>0&&m.clear(g.active.x,g.active.z,0),"start "+i);
            check(m.ground.remaining()==m.terrain.count*10&&m.terrain.count%3==0,"packed VBO");
            check(m.boxes%4==0&&m.waterN%6==0,"complete polygons");
            System.out.printf("%s %s • roads %d buildings %d props %d water %d%n",Metro.NAMES[i],
                m.names[m.title[m.current]],m.count,m.boxes/4,m.lots,m.waterN/6);
            for(int cam=0;cam<5;cam++){
                t.camera=cam;f.build(2.2f,cam%2==0);
                check(f.metro&&f.city.remaining()==m.ground.remaining()&&f.count<300,"map camera");
                hi=Math.max(hi,f.triangles);
            }
            g.throttle=1;run(g,148);g.steer=.54f;run(g,52);
            g.brake=true;run(g,46);
            check(g.speed==0&&m.current>=0&&m.clear(g.active.x,g.active.z,.35f),"brake and stay on road");
        }
        int found=0;
        for(int i=1;i<m.names.length;i++)if(m.names[i].equals("Phố Hàng Đào")||i%613==0){
            t.places=true;t.street(i);
            check(!t.places&&m.current>=0,"street lookup "+m.names[i]);found++;
            check(m.title[m.current]==i||m.dist(m.current,g.active.x,g.active.z)<.02f,"snap");
        }
        t.leave();check(g.active==hero&&g.orbit==orbit&&found>30,"return");
        t.open(true);check(t.tet&&t.active&&g.active.bike,"Tet");
        for(int j=0;j<5;j++){
            t.camera=j;f.build(16f/9,false);
            check(f.festival&&f.flowerCount>0&&f.flowersAt+f.flowerCount==f.count&&
                  drawn(f,"Lane")&&drawn(f,"PhoTet")&&drawn(f,"TetNam"),"festive alley");
        }
        g.drag((float)(Math.PI*2),.32f);g.throttle=1;run(g,18);
        check(Math.abs(g.orbit-Math.PI*2)<.002&&g.speed>2,"full swipe");
        g.drag(1,0);run(g,20);check(g.orbit>7,"pan hold");
        run(g,75);check(Math.abs(g.orbit)<.09,"track rider");
        t.begin(0);g.throttle=1;
        for(int i=0;i<900&&!t.finished;i++){
            if(t.next<8)g.active.x=Journey.LUCK[t.next];run(g,1);
        }
        run(g,50);
        check(t.hits==8&&t.finished&&g.story.cash==balance+84,"reward once");
        t.leave();g.story.cash=balance;g.time=time;
        check(g.active==hero&&!t.active,"exit");
        System.out.println("PASS city, zoom, named starts, full swipe, all 8 pickups. Peak metro triangles "+hi);
    }
    public static void main(String[] args)throws IOException{
        Performance perf=new Performance();
        long stamp=1000000;
        perf.rendered(stamp);
        for(int t=0;t<75;t++){stamp+=40000000;perf.rendered(stamp);perf.tune(true);}
        check(perf.fps==25&&perf.scale()==.875f,"sustained low FPS");
        for(int t=0;t<1080;t++){stamp+=16666667;perf.rendered(stamp);perf.tune(true);}
        check(perf.fps==60&&perf.scale()==1,"recovered FPS");
        perf.rendered(stamp+1000000000);
        check(perf.fps==0,"ignore pause");
        Game game;
        try(DataInputStream data=new DataInputStream(new BufferedInputStream(
                new FileInputStream("out/assets/city.bin")))){
            game=new Game(data);
        }
        Frame f=new Frame(game);
        explore(game,f);
        garage(game,f);
        landmarks(game,f);
        streets(game,f);
        check(game.cars.length==19 && game.nearest.mesh.name.equals("Car0"),"initial state");
        check(game.wall(0,0,1,false)&&game.wall(90,90,1,false)&&!game.wall(-60,0,1,false),"bounds");
        sample(f,false,"normal");
        int full=f.triangles;
        sample(f,true,"minimum");
        check(f.triangles<full,"lower complexity");
        game.nextCamera();run(game,40);check(game.cameraZoom<.73f,"close camera");
        game.nextCamera();run(game,40);check(game.cameraLift>2.8f,"overview camera");
        game.nextCamera();run(game,40);check(Math.abs(game.cameraZoom-1)<.001f,"follow camera");
        game.story.racing=true;
        game.use();check(!game.walking(),"boarding");
        sample(f,true,"car");
        game.throttle=1;
        run(game,80);game.use();check(!game.walking()&&game.speed>8,"moving exit");
        game.paused=true; float prev=game.active.z;
        run(game,30);check(game.active.z==prev,"pause");game.paused=false;
        run(game,124);
        check(game.score==1,"drive to first marker");
        game.throttle=0;game.brake=true;run(game,60);
        game.use();check(game.walking()&&!game.blocked(game.hero.x,game.hero.z,game.hero),"exit");
        for(int i=1;i<4;i++){
            game.hero.x=Game.TX[i];game.hero.z=Game.TZ[i];game.step(0);
        }
        check(game.score==4&&game.stage()==0,"lap");
        game.reset();
        for(Game.Object3d car:game.cars){
            game.hero.x=car.x+1;game.hero.z=car.z;
            game.use();check(game.active==car,"board "+car.label);
            game.use();check(game.walking(),"leave "+car.label);
        }
        int peak=0;
        for(int x=-120;x<=120;x+=10)for(int z=-120;z<=120;z+=10){
            if(game.blocked(x,z,game.hero))continue;
            game.hero.x=x;game.hero.z=z;
            for(int a=0;a<8;a++){
                game.hero.a=a*.785398f;
                f.build(2.3f,true);
                check(f.count>2&&f.count<768,"draw list");
                peak=Math.max(peak,f.triangles);
            }
        }
        System.out.println("Peak sampled triangles on minimum: "+peak);
        storyTest(game,1);storyTest(game,2);
        Story s=game.story;
        check(!game.beach&&s.count==20,"city population");
        game.travel();check(game.beach&&s.count==16,"go to beach");
        int wallet=s.cash;
        visit(game,0);s.select(0);check(s.beachTask==1,"beach mission");
        game.hero.x=12;game.hero.z=11;run(game,2);check(s.beachTask==2,"collect lost ball");
        visit(game,0);s.select(0);check(s.beachTask==0&&s.cash==wallet+50,"return ball");
        visit(game,5);s.select(0);check(s.boost>0&&s.cash==wallet+40,"coconut");
        for(int i=0;i<s.count;i++){
            check(!game.blocked(s.px[i],s.pz[i],game.hero),"walkable beach "+i);
            game.hero.x=s.px[i];game.hero.z=s.pz[i];
            s.talk();check(s.panel==Story.SHORE,"beach conversation");s.close();
            f.build(2f,false);
        }
        s.cooldown=0;visit(game,1);s.select(2);s.select(0);
        check(s.fight&&s.wanted>0&&s.reach>0,"punch reaction");
        game.travel();check(game.beach,"no travel during chase");
        s.talk();check(s.wanted==0&&s.cash==wallet+25,"surrender");
        game.travel();check(!game.beach&&s.count==20&&s.chapter==0,"return from beach");
        for(int i=0;i<s.count;i++){
            visit(game,i);s.close();
        }
        System.out.println("PASS 20 city NPCs, 16 beach NPCs, lost ball, coconut, strike and travel");
        game.reset();
        Quarter q=game.quarter;
        q.travel();
        check(game.old&&game.walking()&&game.nearest==q.rental,"enter quarter on foot");
        check(q.current.name.equals("Phố Hàng Đào")&&!game.wall(Quarter.X,Quarter.Z,.31f,false),"Hàng Đào spawn");
        check(game.meshes.get("Nam").count>game.meshes.get("Hero").count,"distinct player");
        float moving=q.traffic[0].z;
        run(game,10);
        check(q.traffic[0].z!=moving,"moving scooter");
        sample(f,false,"dao");
        sample(f,true,"dao_min");
        game.use();check(game.active==q.rental,"loan bike");
        game.throttle=1;run(game,40);check(game.speed>3,"ride in quarter");
        q.travel();check(game.old,"must stop first");
        game.brake=true;run(game,16);game.clearInput();game.use();
        check(game.walking(),"quarter dismount");
        q.pin(1397,-240);
        check(q.pinned&&!q.wall(q.gx,q.gz,.31f),"pin Phất Lộc");
        for(Quarter.Node n:q.nodes)check(n.cost<3000,"disconnected graph");
        game.hero.x=q.gx;game.hero.z=q.gz;run(game,2);
        check(!q.pinned&&q.current.name.equals("Ngõ Phất Lộc"),"pin arrival and mission resume");
        int before=s.cash;
        for(int i=0;i<Quarter.GX.length;i++){
            check(q.stage==i&&!q.wall(q.gx,q.gz,1.78f),"reachable stop "+i);
            game.hero.x=q.gx;game.hero.z=q.gz;run(game,2);
        }
        check(s.cash==before+75&&q.stage==0,"quarter reward");
        int largest=0,draws=0;
        for(Quarter.Road r:q.roads){
            game.hero.x=r.a.x+r.dx*.5f;game.hero.z=r.a.z+r.dz*.5f;
            check(!q.wall(game.hero.x,game.hero.z,.31f),"road blocked "+r.name);
            game.hero.a=(float)Math.atan2(r.dx,r.dz);
            q.track();s.placeWalkers();
            f.build(2.22f,false);
            draws=Math.max(draws,f.count);largest=Math.max(largest,f.triangles);
            for(int j=0;j<f.count;j++)check(f.meshes[j]!=null,"missing mesh");
        }
        q.travel();check(!game.old&&game.walking()&&game.hero.x==game.hero.startX,"back at lake");
        game.use();Game.Object3d initial=game.active;
        float sx=initial.x,sz=initial.z;
        q.travel();check(game.old&&q.vehicle==initial&&game.active==initial,"drive to quarter");
        game.use();check(game.walking(),"park in quarter");
        q.travel();check(!game.old&&game.active==initial&&initial.x==sx&&initial.z==sz,"car restored");
        System.out.println("PASS "+q.roads.length+" segments, map pin, 5 stops, traffic, motorcycle and car. Sampled peaks "+draws+" draws, "+largest+" triangles");
        System.out.println("PASS");
    }
}
