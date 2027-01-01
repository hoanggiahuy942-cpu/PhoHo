package vn.phoho.lite;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.*;
import android.opengl.GLSurfaceView;
import android.os.SystemClock;
import android.view.MotionEvent;
import android.view.View;
import static java.lang.Math.*;

final class Hud extends View implements Runnable {
    static final int INK=0xff101b29,GOLD=0xffffc557,MINT=0xff61f5d2,WHITE=0xfffff9e9;
    final Game game;
    Runnable onSearch;
    final Story story;
    final StreetRenderer renderer;
    final GLSurfaceView scene;
    final SharedPreferences prefs;
    final Paint paint=new Paint(Paint.ANTI_ALIAS_FLAG);
    final RectF rect=new RectF();
    final Path arrow=new Path();
    float unit,w,h,lookX,lookY;
    int joy=-1,gas=-1,stopPedal=-1,reverse=-1,look=-1;
    long prev;
    boolean minimum,started,home=true;
    final Bitmap cover;
    final Typeface heavy=Typeface.create("sans-serif-black",Typeface.NORMAL);
    final Typeface condensed=Typeface.create("sans-serif-condensed",Typeface.BOLD);
    final Path shape=new Path(),mask=new Path();
    final Matrix artwork=new Matrix();
    Shader topShade,bottomShade,menuShade,fade,optionsShade;
    String meters="",rate="";
    int lastRate;
    final String[] speedDigits=new String[101];
    String route="",points="";
    int oldCash=-1,oldScore=-1,oldDistance=-1,revision,oldRevision=-1,oldTime=-1;
    String wallet="",timerText="";


    Hud(Context context,Game game,GLSurfaceView scene,StreetRenderer renderer,boolean low){
        super(context);
        this.game=game;this.renderer=renderer;this.scene=scene;
        prefs=context.getSharedPreferences("graphics",Context.MODE_PRIVATE);
        minimum=prefs.getBoolean("balanced",low);
        try(java.io.InputStream in=context.getAssets().open("cover.png")){
            cover=BitmapFactory.decodeStream(in);
        }catch(java.io.IOException error){throw new IllegalStateException(error);}
        for(int i=0;i<speedDigits.length;i++)speedDigits[i]=Integer.toString(i);
        story=game.story;
        story.cash=prefs.getInt("cash",60);
        story.chapter=prefs.getInt("chapter",0);
        story.ending=prefs.getInt("ending",0);
        story.tuned=prefs.getBoolean("tuned",false);
        game.score=prefs.getInt("score",0);
        story.racing=story.chapter==8||prefs.getBoolean("racing",false);
        story.placeWalkers();
        if(story.chapter!=0||story.racing)game.hint("Chạm mục tiêu để xem nhật ký",4);
        paint.setTypeface(Typeface.DEFAULT_BOLD);
        paint.setTextAlign(Paint.Align.CENTER);
    }
    private void resize(){
        if(getWidth()==0||getHeight()==0)return;
        int fullWidth=getWidth(),fullHeight=getHeight();
        float factor=min(1f,min((minimum?960f:1440f)/fullWidth,(minimum?540f:810f)/fullHeight));
        if(minimum)factor*=renderer.performance.scale();
        scene.getHolder().setFixedSize(max(1,round(fullWidth*factor)),max(1,round(fullHeight*factor)));
    }
    @Override protected void onSizeChanged(int x,int y,int oldX,int oldY){
        unit=min(x/740f,y/414f);if(unit==0)return;
        w=x/unit;h=y/unit;resize();
        float scale=max(w/cover.getWidth(),h/cover.getHeight());
        artwork.setScale(scale,scale);
        artwork.postTranslate((w-cover.getWidth()*scale)*.78f,(h-cover.getHeight()*scale)*.38f);
        topShade=gradient(0,0,0,145,0x9a100e21,0x00140d20);
        bottomShade=gradient(0,h,0,h-160,0xa80c0e1c,0x00090d12);
        menuShade=gradient(0,0,w*.58f,0,0xa4081c25,0x00041b20);
        fade=gradient(136,0,356,0,0xb7101b29,0x00101b29);
        optionsShade=gradient(0,h,0,h-330,0xff091320,0x000a1221);
        mask.rewind();mask.addCircle(78,75,50,Path.Direction.CW);
    }
    void start(){
        started=true;prev=0;removeCallbacks(this);postOnAnimation(this);
    }
    void save(){
        if(revision==story.revision)return;
        revision=story.revision;
        prefs.edit().putInt("chapter",story.timed()?2:story.chapter).putInt("cash",story.cash)
            .putInt("ending",story.ending).putBoolean("tuned",story.tuned)
            .putBoolean("racing",story.racing).putInt("score",game.score).apply();
    }
    void stop(){save();started=false;pause(true);removeCallbacks(this);}
    void pause(boolean value){
        game.paused=value;clear();invalidate();
        if(!value&&started)start();
    }
    void clear(){game.clearInput();joy=gas=stopPedal=reverse=look=-1;}
    @Override public void run(){
        if(!started||home)return;
        long now=SystemClock.uptimeMillis();
        if(w>0 && h>0){
            float dt=prev==0?0:min(.1f,(now-prev)/1000f);
            prev=now;
            while(dt>0){
                float step=min(.0334f,dt);
                game.step(step);dt-=step;
            }
            save();
            synchronized(renderer){
                renderer.minimum=minimum;renderer.seconds=game.time;
                renderer.frame.build(w/h,minimum);
            }
            if(renderer.performance.tune(minimum))resize();
            scene.requestRender();invalidate();
        }
        if(!game.paused&&story.panel==0)postOnAnimation(this);
    }
    private void move(int id,float x,float y){
        if(id==joy){
            float dx=x-(game.walking()?87:96),dy=h-83-y;
            float len=max(40,(float)sqrt(dx*dx+dy*dy));
            if(game.walking()){game.steer=dx/len;game.throttle=dy/len;}
            else game.steer=Game.clamp(signum(dx)*max(0,abs(dx)-6)/42,-1,1);
        }else if(id==look){
            if(game.showroom){
                game.azimuth-=(x-lookX)*6.28f/w;
                game.elevation=Game.clamp(game.elevation+(y-lookY)*1.25f/h,.042f,.63f);
                lookX=x;lookY=y;return;
            }
            game.drag(-(x-lookX)*6.283185f/w,(y-lookY)*4/h);
            lookX=x;lookY=y;
        }
    }
    // Mỗi bàn đạp giữ một ID cảm ứng độc lập. Phanh luôn ưu tiên.
    void pedals(){
        game.brake=stopPedal>=0;
        game.throttle=game.brake||((gas>=0)==(reverse>=0))?0:gas>=0?1:-1;
    }
    @Override public boolean onTouchEvent(MotionEvent e){
        int action=e.getActionMasked(),i=e.getActionIndex(),id=e.getPointerId(i);
        float x=e.getX(i)/unit,y=e.getY(i)/unit;
        if(action==MotionEvent.ACTION_CANCEL){clear();return true;}
        if(action==MotionEvent.ACTION_UP||action==MotionEvent.ACTION_POINTER_UP){
            if(joy==id){joy=-1;game.steer=0;if(game.walking())game.throttle=0;}
            if(look==id){look=-1;game.looking=false;}
            if(gas==id)gas=-1;
            if(stopPedal==id)stopPedal=-1;
            if(reverse==id)reverse=-1;
            if(!game.walking())pedals();else game.brake=stopPedal>=0;
            return true;
        }
        if(action==MotionEvent.ACTION_MOVE){
            for(int j=0;j<e.getPointerCount();j++)
                move(e.getPointerId(j),e.getX(j)/unit,e.getY(j)/unit);
            return true;
        }
        if(action!=MotionEvent.ACTION_DOWN&&action!=MotionEvent.ACTION_POINTER_DOWN)return true;
        if(home||game.paused){
            float v=y-h/2;
            if(x<menuX()-14||x>menuX()+254)return true;
            if(v>=10&&v<68){home=false;pause(false);}
            else if(v>=72&&v<119){
                minimum=!minimum;renderer.performance.reset();story.placeWalkers();
                prefs.edit().putBoolean("balanced",minimum).apply();
                resize();invalidate();
            }else if(!home&&v>=122&&v<=168){
                if(story.wanted>0){game.hint("Đang bị truy đuổi",2);pause(false);}
                else{game.reset();pause(false);}
            }
            return true;
        }
        if(story.panel==Story.MAP){
            float zoom=mapScale();
            if(abs(x-w*.34f)<465*zoom&&abs(y-h*.5f)<495*zoom)
                game.quarter.pin((x-w*.34f)/zoom+1024,(h*.5f-y)/zoom);
            else if(x>w*.62f&&y>h*.50f&&y<h*.66f){game.quarter.target();story.revision++;}
            story.close();clear();invalidate();start();return true;
        }
        if(story.panel!=0){
            for(int k=0;k<story.actions.length;k++){
                optionRect(k);
                if(rect.contains(x,y)){
                    story.select(k);clear();save();invalidate();start();break;
                }
            }
            return true;
        }
        Journey trip=game.trip;
        if(trip.active){
            if(trip.places){
                if(y<73&&x>w-176){if(onSearch!=null)onSearch.run();return true;}
                if(y<74&&x<170){trip.leave();clear();return true;}
                int k=placeHit(x,y);
                if(k>=0){trip.begin(k);clear();}
                return true;
            }
            if(x<95&&y<70){trip.leave();clear();return true;}
            if(trip.finished){
                if(y>h*.53f&&y<h*.72f){if(x<w*.5f)trip.leave();else trip.begin(0);clear();}
                return true;
            }
            if(y<76&&x>w-76){pause(true);return true;}
            if(y<77&&x>w-144){trip.camera=(trip.camera+1)%5;game.tilt=game.orbit=0;clear();return true;}
            if(!trip.tet&&y<78&&x<232){trip.places=true;game.speed=0;clear();return true;}
            if(x>w-110&&y>=78&&y<135){trip.clean=!trip.clean;clear();return true;}
            if(x>w-250&&y>=h-122){
                if(x>w-104){if(gas<0)gas=id;}
                else if(x>w-187){if(stopPedal<0)stopPedal=id;}
                else if(reverse<0)reverse=id;
                pedals();
            }else if(x<186&&y>h-180&&joy<0){joy=id;move(id,x,y);}
            else if(look<0){look=id;lookX=x;lookY=y;game.looking=true;}
            return true;
        }
        if(trip.available()&&y>82&&y<135&&x>w-404&&x<w-200){
            clear();trip.open(x<w-305);return true;
        }
        if(game.showroom){
            if(x<142&&y<77){game.closeGarage(false);clear();}
            else if(x>w-174&&y>h-76){game.closeGarage(true);clear();}
            else if(y>h-72&&abs(x-w*.5f)<72){game.focusBike(x<w*.5f-24?0:x>w*.5f+24?2:1);clear();}
            else if(abs(y-h*.5f)<49&&(x<90||x>w-90)){game.focusBike(game.modelIndex+(x<90?-1:1));clear();}
            else if(look<0){look=id;lookX=x;lookY=y;game.looking=true;}
            return true;
        }
        if(game.canBrowse()&&x>w-307&&x<=w-202&&y>=141&&y<=184){clear();game.openGarage();return true;}
        if(game.vista){
            if(y>h-73&&x<180){game.leaveView(false);clear();}
            else if(y>h-73&&x>w-180){game.leaveView(true);clear();}
            else if(look<0){look=id;lookX=x;lookY=y;game.looking=true;}
            return true;
        }
        if(!game.beach&&game.walking()&&story.wanted<=0&&!story.timed()&&story.delivery<0&&x>w-202&&x<w-77&&y>=143&&y<=182){
            clear();game.visitView();
        }
        else if(game.old&&x<138&&y<140){story.panel=Story.MAP;clear();invalidate();}
        else if(!game.beach&&!game.old&&x>w-402&&x<=w-307&&y>15&&y<76){game.quarter.travel();clear();save();invalidate();}
        else if(x>w-307&&x<w-207&&y>15&&y<76){game.travel();clear();save();invalidate();}
        else if(x>w-85&&y<83)pause(true);
        else if(x>w-76&&y>=83&&y<139)game.nextCamera();
        else if(x>w-74&&y>=139&&y<188){
            game.weather();
        }
        else if(x<350&&y<115){story.journal();clear();invalidate();}
        else if(x>w-175&&y>h-184&&y<h-123&&(story.nearby()>=0||story.wanted>0)){
            story.talk();clear();invalidate();
        }
        else if(game.walking()&&x>w-116&&y>h-123){game.use();clear();}
        else if(game.walking()&&x>w-205&&y>h-116){stopPedal=id;game.brake=true;}
        else if(!game.walking()&&x>w-250&&x<w-170&&y>h-185&&y<h-122){game.use();clear();}
        else if(!game.walking()&&x>w-250&&y>=h-122){
            if(x>w-104){if(gas<0)gas=id;}
            else if(x>w-187){if(stopPedal<0)stopPedal=id;}
            else if(reverse<0)reverse=id;
            pedals();
        }
        else if(x<186&&y>h-180&&joy<0){joy=id;move(id,x,y);}
        else if(look<0){look=id;lookX=x;lookY=y;game.looking=true;}
        return true;
    }

    static LinearGradient gradient(float x,float y,float u,float v,int first,int last){
        return new LinearGradient(x,y,u,v,first,last,Shader.TileMode.CLAMP);
    }
    void wash(Canvas c,Shader shader,float x,float y,float r,float b){
        paint.setColor(WHITE);paint.setShader(shader);
        c.drawRect(x,y,r,b,paint);paint.setShader(null);
    }
    void plate(Canvas c,float x,float y,float width,float height,float corner,int col){
        paint.setColor(col);c.drawRoundRect(x,y,x+width,y+height,corner,corner,paint);
    }
    void dot(Canvas c,float x,float y,float r,int col){
        paint.setColor(col);c.drawCircle(x,y,r,paint);
    }
    void ring(Canvas c,float x,float y,float r,float size,int col,float start,float sweep){
        paint.setStyle(Paint.Style.STROKE);paint.setStrokeWidth(size);paint.setColor(col);
        c.drawArc(x-r,y-r,x+r,y+r,start,sweep,false,paint);
        paint.setStyle(Paint.Style.FILL);
    }
    void line(Canvas c,float x,float y,float u,float v,float stroke,int col){
        paint.setStrokeWidth(stroke);paint.setColor(col);c.drawLine(x,y,u,v,paint);
    }
    void label(Canvas c,String msg,float x,float y,float size,int col,Paint.Align align,Typeface font){
        paint.setTextAlign(align);paint.setTextSize(size);paint.setColor(col);paint.setTypeface(font);
        c.drawText(msg,x,y-(paint.ascent()+paint.descent())*.5f,paint);
    }
    void center(Canvas c,String msg,float x,float y,float size,int col){
        label(c,msg,x,y,size,col,Paint.Align.CENTER,condensed);
    }
    void left(Canvas c,String msg,float x,float y,float size,int col){
        label(c,msg,x,y,size,col,Paint.Align.LEFT,condensed);
    }
    void right(Canvas c,String msg,float x,float y,float size,int col){
        label(c,msg,x,y,size,col,Paint.Align.RIGHT,heavy);
    }
    void chevron(Canvas c,float x,float y,float r,int col){
        line(c,x-r,y-r,x,y,2,col);line(c,x,y,x-r,y+r,2,col);
    }
    private static final String[] FINISH={"XANH NGỌC","ĐEN NHÁM","BẠC  •  ĐỎ"};
    private static final int[] SWATCH={0xff069dc6,0xff24272c,0xffc6cbd1};
    private static final String[] SERIAL={"01   /   03","02   /   03","03   /   03"};
    void garage(Canvas c){
        int selected=game.modelIndex;
        float mid=w*.5f;
        // Giao diện chỉ phủ hai mép để giữ trọn đường nét xe khi xoay dọc.
        plate(c,21,19,104,36,18,0xf2101b29);
        chevron(c,39,37,-5,WHITE);center(c,"VỀ PHỐ",79,37,12,WHITE);
        paint.setLetterSpacing(.15f);
        left(c,"PHỐ HỒ    /    NHÀ XE",145,37,11,INK);
        paint.setLetterSpacing(0);
        right(c,SERIAL[selected],w-27,29,18,INK);
        label(c,"Vuốt để xoay 360°",w-27,51,12,0xff46596a,Paint.Align.RIGHT,condensed);
        dot(c,48,h*.5f,23,0xe7101b29);chevron(c,45,h*.5f,-7,WHITE);
        dot(c,w-48,h*.5f,23,0xe7101b29);chevron(c,w-45,h*.5f,7,WHITE);
        plate(c,17,h-68,w-34,57,21,0xf3101b29);
        label(c,selected==2?"Air Blade":"Wave Alpha",36,h-47,21,WHITE,Paint.Align.LEFT,heavy);
        paint.setLetterSpacing(.08f);
        left(c,FINISH[selected],37,h-25,10,MINT);paint.setLetterSpacing(0);
        for(int i=0;i<3;i++){
            float x=mid+48*(i-1);
            dot(c,x,h-39,13,SWATCH[i]);
            ring(c,x,h-39,13,.8f,0x7bffffff,0,360);
            if(i==2)ring(c,x,h-39,9,7,0xffcd2132,-42,166);
            if(i==selected)ring(c,x,h-39,18,2,MINT,0,360);
        }
        plate(c,w-154,h-60,127,41,15,GOLD);
        center(c,"LÁI XE",w-97,h-39,15,INK);chevron(c,w-54,h-39,5,INK);
    }
    float menuX(){return max(36,w*.071f);}
    void menu(Canvas c){
        paint.setColor(WHITE);paint.setFilterBitmap(true);
        c.drawBitmap(cover,artwork,paint);
        wash(c,menuShade,0,0,w,h);
        wash(c,bottomShade,0,h-160,w,h);
        float x=menuX(),y=h/2;
        c.save();c.translate(x,y);
        paint.setLetterSpacing(.2f);
        left(c,"HÀ NỘI  /  HOÀN KIẾM",1,-142,11,MINT);
        paint.setLetterSpacing(0);
        line(c,0,-126,39,-126,3,0xffff704f);
        line(c,45,-126,67,-126,3,GOLD);
        c.save();c.skew(-.125f,0);
        paint.setLetterSpacing(-.065f);
        label(c,"PHỐ HỒ",-7,-70,79,0xffa5383e,Paint.Align.LEFT,heavy);
        label(c,"PHỐ HỒ",-7,-75,79,WHITE,Paint.Align.LEFT,heavy);
        paint.setLetterSpacing(0);c.restore();
        paint.setLetterSpacing(.23f);
        left(c,home?"CUỘN PHIM CUỐI":"TẠM DỪNG",2,-17,15,GOLD);
        paint.setLetterSpacing(0);
        plate(c,0,14,234,49,8,GOLD);
        shape.rewind();shape.moveTo(18,31);shape.lineTo(18,46);shape.lineTo(31,38.5f);shape.close();
        paint.setColor(INK);c.drawPath(shape,paint);
        left(c,home&&story.chapter==0&&!story.racing?"VÀO PHỐ":"TIẾP TỤC",46,38,17,INK);
        chevron(c,212,39,5,INK);
        plate(c,0,74,234,43,8,0xac0b1929);
        for(int k=0;k<3;k++){
            float v=87+8*k,u=k==1?20:28;
            line(c,15,v,35,v,1.5f,WHITE);dot(c,u,v,2.6f,WHITE);
        }
        left(c,"Đồ họa",46,95,14,WHITE);
        right(c,minimum?"CÂN BẰNG":"SẮC NÉT",203,95,10,MINT);
        chevron(c,219,95,3,MINT);
        if(!home)left(c,"↺   Về điểm đầu",7,144,14,WHITE);
        c.restore();
        right(c,"PHỐ HỒ    /    0.9",w-26,h-20,10,0xdffff9e9);
    }
    float mapScale(){return min(w*.55f/930,(h-42)/990);}
    void network(Canvas c,float ox,float oy,float r,boolean full){
        Quarter q=game.quarter;
        for(Quarter.Road road:q.roads){
            float x=ox+road.a.x*r,z=oy-road.a.z*r,X=ox+road.b.x*r,Z=oy-road.b.z*r;
            if(!full&&(min(x,X)>145||max(x,X)<11||min(z,Z)>142||max(z,Z)<8))continue;
            line(c,x,z,X,Z,max(full?1.25f:2,r*road.w),road.w>=5?0xff8fa9bb:0xff557485);
        }
        float x=ox+game.active.x*r,z=oy-game.active.z*r;
        Quarter.Node n=q.next();
        for(int j=0;j<q.nodes.length;j++){
            float X=ox+(n==null?q.gx:n.x)*r,Z=oy-(n==null?q.gz:n.z)*r;
            line(c,x,z,X,Z,full?3.6f:2.8f,GOLD);
            if(n==null||(!full&&hypot(X-78,Z-75)>100))break;
            n=n.next;x=X;z=Z;
        }
    }
    void districtLabel(Canvas c,String name,float x,float y){
        plate(c,x-39,y-10,78,20,10,0xd3142535);
        center(c,name,x,y,11,WHITE);
    }
    void atlas(Canvas c){
        c.drawColor(INK);
        float s=mapScale(),ox=w*.34f-1024*s,oy=h*.5f;
        network(c,ox,oy,s,true);
        Quarter q=game.quarter;
        districtLabel(c,"Đồng Xuân",ox+868*s,oy-146*s);
        districtLabel(c,"Hàng Mã",ox+743*s,oy-17*s);
        districtLabel(c,"Hàng Buồm",ox+1071*s,oy+97*s);
        districtLabel(c,"Phất Lộc",ox+1397*s,oy+241*s);
        districtLabel(c,"Hàng Đào",ox+1094*s,oy+413*s);
        float x=ox+game.active.x*s,z=oy-game.active.z*s;
        dot(c,x,z,7,INK);dot(c,x,z,5,MINT);
        dot(c,ox+q.gx*s,oy-q.gz*s,7,GOLD);dot(c,ox+q.gx*s,oy-q.gz*s,3,INK);
        float a=w*.65f;
        left(c,"HÀ NỘI    /    HOÀN KIẾM",a,h*.16f,12,MINT);
        left(c,"Phố cổ",a,h*.235f,29,WHITE);
        left(c,q.current.name,a,h*.32f,14,WHITE);
        left(c,"Chạm một con phố để ghim.",a,h*.409f,13,WHITE);
        left(c,"Vạch vàng dẫn tới điểm hẹn.",a,h*.459f,13,WHITE);
        plate(c,a,h*.53f,189,42,21,GOLD);center(c,"THEO NHIỆM VỤ",a+94,h*.53f+21,13,INK);
        plate(c,a,h*.67f,189,42,21,0xff324458);center(c,"ĐÓNG BẢN ĐỒ",a+94,h*.67f+21,13,WHITE);
        left(c,"© OpenStreetMap contributors",a,h*.873f,11,WHITE);
        left(c,"openstreetmap.org/copyright  •  ODbL",a,h*.916f,10,WHITE);
    }
    void map(Canvas c){
        float mx=78,my=75,r=game.old?.72f:game.beach?1.8f:1.04f;
        Game.Object3d p=game.active;
        dot(c,mx,my,54,0xbd09111d);
        c.save();c.clipPath(mask);
        c.drawColor(0xff74828b);
        float ox=mx-p.x*r,oy=my+p.z*r;
        if(game.old){
            c.drawColor(0xff172c3b);network(c,ox,oy,r,false);
            Game.Object3d v=game.quarter.vehicle;
            dot(c,ox+v.x*r,oy-v.z*r,2.3f,WHITE);
        }else if(game.beach){
            c.drawColor(0xff116681);
            plate(c,ox-34*r,oy-8*r,68*r,21*r,4,0xffdcb888);
            line(c,ox-33*r,oy-8*r,ox+33*r,oy-8*r,2,0xffffebc9);
        }else for(float[] block:game.blocks){
            float a=ox+block[0]*r,b=oy-block[1]*r;
            float dx=block[2]*r,dy=block[3]*r;
            if(abs(a-mx)>dx+55||abs(b-my)>dy+55)continue;
            boolean lake=block[2]>45;
            plate(c,a-dx-3,b-dy-3,2*dx+6,2*dy+6,5,lake?0xff48766c:0xff414b58);
            plate(c,a-dx,b-dy,2*dx,2*dy,3,lake?0xff20637a:0xff223040);
            if(!lake){
                line(c,a-dx,b,a+dx,b,1,0xff424e5a);
                line(c,a,b-dy,a,b+dy,1,0xff424e5a);
            }else{
                line(c,ox+20*r,oy-23*r,ox+47*r,oy-23*r,2,0xfff88764);
                dot(c,ox+20*r,oy-23*r,6,0xff648c7b);
                dot(c,ox,oy+12*r,5,0xff648c7b);
            }
        }
        if(!game.beach&&!game.old)for(Game.Object3d car:game.cars)dot(c,ox+car.x*r,oy-car.z*r,1.5f,0xffdfeeee);
        for(int i=0;i<story.market.end;i++){
            if(i<story.count&&story.recover[i]>0)continue;
            float x=ox+story.px[i]*r,y=oy-story.pz[i]*r;
            dot(c,x,y,3,INK);dot(c,x,y,2.2f,i>=Market.FIRST?0xffff8964:MINT);
        }
        float tx=(story.targetX()-p.x)*r,tz=(p.z-story.targetZ())*r;
        float len=max(.01f,(float)hypot(tx,tz));
        if(!game.old)for(float i=10;i<min(44,len)-3;i+=5)dot(c,mx+tx*i/len,my+tz*i/len,1.15f,GOLD);
        float reach=Game.clamp(len,11,44)/len;
        float goalX=mx+tx*reach,goalY=my+tz*reach;
        dot(c,goalX,goalY,6,0xd51f2025);dot(c,goalX,goalY,4.5f,GOLD);dot(c,goalX,goalY,1.8f,INK);
        if(story.wanted>0)dot(c,ox+story.policeX*r,oy-story.policeZ*r,4,0xffff5148);
        c.translate(mx,my);c.rotate((float)toDegrees(p.a));
        arrow.rewind();arrow.moveTo(0,-8);arrow.lineTo(5.4f,5);arrow.lineTo(0,3);arrow.lineTo(-5.4f,5);arrow.close();
        paint.setColor(INK);paint.setStyle(Paint.Style.STROKE);paint.setStrokeWidth(2.2f);
        c.drawPath(arrow,paint);paint.setStyle(Paint.Style.FILL);paint.setColor(WHITE);c.drawPath(arrow,paint);
        c.restore();
        ring(c,mx,my,50,1.2f,0x91ffffff,0,360);
        ring(c,mx,my,53,2.4f,story.wanted>0?0xffff5533:MINT,46,88);
        dot(c,mx,23,8,INK);center(c,"N",mx,23,10,WHITE);
    }
    void pedal(Canvas c,float x,float width,float height,String label,int color,boolean held){
        float y=h-27-height;
        plate(c,x-width/2-2,y-2,width+4,height+4,19,0xa4071021);
        plate(c,x-width/2,y,width,height,17,held?color:0xe61c2c40);
        int ink=held?INK:color;
        for(int i=-1;i<=1;i++)plate(c,x+i*9-2,y+10,4,height-42,2,ink);
        center(c,label,x,h-45,14,ink);
    }
    void controls(Canvas c){
        float x=87,y=h-83;
        if(!game.walking()){
            plate(c,19,y-33,155,66,33,0xa50b1726);
            chevron(c,155,y,9,MINT);
            c.save();c.translate(37,y);c.rotate(180);chevron(c,0,0,9,MINT);c.restore();
            dot(c,96+game.steer*39,y,22,joy>=0?MINT:WHITE);
            pedal(c,w-60,74,92,"GA",MINT,gas>=0);
            pedal(c,w-145,68,75,"PHANH",0xffff8270,stopPedal>=0);
            pedal(c,w-218,54,63,"LÙI",GOLD,reverse>=0);
            if(game.trip.active)return;
            plate(c,w-248,h-172,80,44,22,0xe4131a29);
            center(c,"XUỐNG",w-208,h-150,13,GOLD);
        }else{
            dot(c,x,y,53,0x4c0e1827);
            ring(c,x,y,52,1.4f,0x8bffffff,0,360);
            for(int i=0;i<4;i++){
                c.save();c.translate(x,y);c.rotate(90*i);c.rotate(-90);
                chevron(c,45,0,4,0xafffffff);c.restore();
            }
            float kx=x+game.steer*32,ky=y-game.throttle*32;
            dot(c,kx,ky,23,0x44000f22);dot(c,kx,ky,20,joy>=0?MINT:0xeaffffff);
            x=w-68;y=h-73;
            dot(c,x,y,41,0xaa0b1222);
            ring(c,x,y,39,1.3f,0xaaffffff,0,360);
            dot(c,x,y,35,GOLD);
            c.save();c.translate(x,y-7);
            if(game.beach){
                line(c,-13,0,0,-10,3,INK);line(c,13,0,0,-10,3,INK);
                plate(c,-9,-2,18,12,1,INK);plate(c,-2,3,4,8,1,GOLD);
            }else{
                plate(c,-15,-2,30,10,3,INK);
                line(c,-12,-1,-8,-9,3,INK);line(c,12,-1,8,-9,3,INK);line(c,-8,-9,8,-9,3,INK);
                dot(c,-10,3,2,GOLD);dot(c,10,3,2,GOLD);
                plate(c,-13,6,5,5,2,INK);plate(c,8,6,5,5,2,INK);
            }
            c.restore();
            center(c,game.beach?"VỀ PHỐ":game.nearest==null?"GỌI XE":"LÊN XE",x,y+15,11,INK);
            x=w-157;y=h-63;
            int fg=game.brake?INK:WHITE;
            dot(c,x,y,31,game.brake?MINT:0x9f101927);ring(c,x,y,30,1.3f,0xb5ffffff,0,360);
            dot(c,x+5,y-16,3.3f,fg);
            line(c,x+3,y-11,x-3,y-2,3,fg);line(c,x-3,y-2,x-12,y+1,3,fg);
            line(c,x-3,y-2,x+5,y+3,3,fg);line(c,x-8,y-9,x+3,y-11,2.6f,fg);
            line(c,x+3,y-11,x+10,y-6,2.6f,fg);
            center(c,game.beach&&game.active.z>8?"BƠI":"CHẠY",x,y+13,10,fg);
        }
        int npc=story.nearby();
        if(npc>=0||story.wanted>0){
            x=w-160;y=h-172;
            plate(c,x,y,134,44,22,0xe4131a29);
            int accent=story.wanted>0?0xffff795b:MINT;
            plate(c,x+13,y+13,23,15,5,accent);
            line(c,x+18,y+27,x+17,y+31,2.2f,accent);
            for(int i=0;i<3;i++)dot(c,x+19+5*i,y+20.5f,1.3f,INK);
            if(story.wanted>0)left(c,story.fight?"NỘP PHẠT":"TRẢ TÚI",x+45,y+22,14,accent);
            else{
                left(c,story.name(npc),x+45,y+14,10,accent);
                left(c,(game.beach?npc==5:npc>=Market.FIRST||npc==1&&story.delivery!=1)?"Mua hàng":"Nói chuyện",x+45,y+29,14,WHITE);
            }
        }
    }
    void optionRect(int k){
        int n=story.actions.length;
        boolean full=n%2==1&&k==n-1;
        float cy=h-48-54*((n+1)/2-1-k/2);
        float half=full?239:117,mid=w/2+(full?0:k%2==0?-122:122);
        rect.set(mid-half,cy-22,mid+half,cy+22);
    }
    void dialogue(Canvas c){
        c.drawColor(0x48060b1c);
        wash(c,optionsShade,0,h-330,w,h);
        int n=story.actions.length,rows=(n+1)/2;
        float y=h-91-54*(rows-1),x=w/2-239;
        plate(c,x-12,y-89,502,99,12,0xe8101b29);
        plate(c,x,y-75,4,21,2,GOLD);
        left(c,story.title,x+14,y-65,18,GOLD);
        left(c,story.first,x,y-34,15,WHITE);
        left(c,story.second,x,y-13,15,WHITE);
        for(int k=0;k<n;k++){
            optionRect(k);
            boolean primary=k==0;
            paint.setColor(primary?GOLD:k==n-1?0xff203546:0xffeef6f2);
            c.drawRoundRect(rect,8,8,paint);
            int color=primary||k<n-1?INK:WHITE;
            center(c,story.actions[k],rect.centerX(),rect.centerY(),14,color);
            if(primary)chevron(c,rect.right-16,rect.centerY(),4,INK);
        }
    }
    // Bản đồ xoay theo hướng xe. Vẽ đúng trục của các đoạn đường đã nạp.
    private void streetMap(Canvas c,Metro m){
        Game.Object3d p=game.active;
        float s=(float)sin(p.a),cs=(float)cos(p.a);
        c.save();c.translate(0,42);
        dot(c,78,75,53,0xb309111d);c.clipPath(mask);c.drawColor(0xd9142e38);
        for(int i=0;i<m.count;i++){
            float ux=m.x[i]-p.x,uz=m.z[i]-p.z;
            if(ux*ux+uz*uz>121*121)continue;
            float x=78+.68f*(ux*cs-uz*s),y=75-.68f*(uz*cs+ux*s);
            float d=.68f*m.len[i];
            line(c,x,y,x+d*(m.dx[i]*cs-m.dz[i]*s),y-d*(m.dz[i]*cs+m.dx[i]*s),
                 max(1,m.width[i]*.68f),i==m.current?GOLD:0xff788e91);
        }
        dot(c,78,75,6,INK);dot(c,78,75,4,MINT);
        line(c,78,71,78,62,2,MINT);
        c.restore();
    }
    int placeHit(float x,float y){
        int col=(int)((x-24)/((w-48)/3)),row=(int)((y-73)/((h-108)/6));
        if(x<24||y<73||col>=3||row>=6)return -1;
        return row*3+col;
    }
    void journey(Canvas c){
        Journey tr=game.trip;
        wash(c,topShade,0,0,w,120);
        if(tr.places){
            c.drawColor(0xea0c1724);
            plate(c,24,20,110,36,18,0xff203a49);center(c,"VỀ HỒ",79,38,12,WHITE);
            left(c,"HÀ NỘI    /    CHỌN ĐIỂM XUẤT PHÁT",156,38,17,GOLD);
            plate(c,w-164,20,138,36,18,0xff265361);center(c,"TÌM TÊN ĐƯỜNG",w-95,38,13,MINT);
            for(int k=0;k<Metro.NAMES.length;k++){
                float x=24+k%3*((w-48)/3),dy=(h-108)/6,y=73+k/3*dy;
                plate(c,x,y,(w-48)/3-8,dy-7,12,k==tr.place?GOLD:0xff233747);
                left(c,Metro.NAMES[k],x+18,y+dy*.5f-3,15,k==tr.place?INK:WHITE);
                chevron(c,x+(w-48)/3-27,y+dy*.5f-3,5,k==tr.place?INK:MINT);
            }
            center(c,"© OpenStreetMap contributors    •    ODbL 1.0",w/2,h-19,11,WHITE);
            return;
        }
        plate(c,16,17,65,34,17,0xca101b29);center(c,"VỀ HỒ",48,34,11,WHITE);
        int km=min(100,round(abs(game.speed)*3.6f));
        if(tr.tet){
            star(c,102,34,GOLD);left(c,speedDigits[tr.hits]+" / 8",117,34,14,WHITE);
            float ww=(w-393)/20f;
            for(int k=0;k<20;k++){
                float x=169+k*ww,r=Game.clamp(20*game.active.z/Journey.FINISH-k,0,1);
                plate(c,x,31,ww-3,5,2,0x90213141);
                if(r>0)plate(c,x,31,(ww-3)*r,5,2,k<6?WHITE:k<11?GOLD:k<16?0xffee6548:MINT);
            }
            if(game.active.z<5&&!tr.clean)center(c,"Lái qua các bao lì xì đỏ",w*.5f,70,14,WHITE);
            else if(game.messageTime>0&&!tr.clean)center(c,game.message,w*.5f,73,14,GOLD);
        }else{
            plate(c,91,17,130,34,17,0xe11b303e);center(c,"ĐỔI ĐỊA ĐIỂM",156,34,11,MINT);
            String name=tr.map.names[tr.map.title[tr.map.current]];
            if(name.length()>33)name=name.substring(0,32)+"…";
            left(c,name,233,34,13,WHITE);
            if(!tr.clean)streetMap(c,tr.map);
            center(c,"© OpenStreetMap contributors",w*.5f,h-18,10,WHITE);
        }
        right(c,speedDigits[km]+" km/h",w-144,34,14,WHITE);
        dot(c,w-99,34,20,0xca101b29);center(c,"C"+(1+tr.camera),w-99,34,13,GOLD);
        dot(c,w-42,34,20,0xca101b29);center(c,"II",w-42,34,16,WHITE);
        plate(c,w-96,83,77,32,16,0x99101b29);center(c,tr.clean?"HIỆN NÚT":"ẨN NÚT",w-57,99,10,WHITE);
        if(!tr.clean){
            controls(c);
            if(renderer.performance.fps>0){
                int hz=renderer.performance.fps;
                if(lastRate!=hz){lastRate=hz;rate=hz+" FPS";}
                plate(c,25,tr.tet?61:174,58,19,10,0xbb101b29);
                center(c,rate,54,tr.tet?70:183,10,hz>=55?MINT:GOLD);
            }
        }
        if(tr.finished){
            c.drawColor(0x90101b29);plate(c,w/2-193,h*.5f-99,386,198,24,0xf6101b29);
            center(c,"LỘC ĐẦU XUÂN",w*.5f,h*.5f-58,22,GOLD);
            center(c,tr.hits+" / 8 bao lì xì     •     +"+(20+8*tr.hits)+".000 ₫",w*.5f,h*.5f-14,16,WHITE);
            for(int i=-1;i<=1;i+=2){
                plate(c,w*.5f+i*86-76,h*.5f+25,152,47,19,i<0?0xff2a4054:GOLD);
                center(c,i<0?"VỀ HỒ":"CHẠY LẠI",w*.5f+i*86,h*.5f+48,14,i<0?WHITE:INK);
            }
        }
    }
    void dashboard(Canvas c){
        float cx=w*.5f,cy=h-53;
        int km=min(100,round(abs(game.speed)*3.6f));
        plate(c,cx-80,cy-25,160,65,18,0xce101b29);
        label(c,speedDigits[km],cx-7,cy-4,32,WHITE,Paint.Align.RIGHT,heavy);
        left(c,"KM/H",cx,cy+1,11,MINT);
        center(c,game.speed<-.1f?"R":"D",cx+55,cy-3,15,GOLD);
        for(int k=0;k<25;k++){
            int col=k<km*.25f?(k>20?0xffff714b:MINT):0x46ffffff;
            plate(c,cx-62+k*5,cy+13,4,4,1,col);
        }
        center(c,game.active.label,cx,cy+27,12,WHITE);
    }
    void star(Canvas c,float x,float y,int col){
        shape.rewind();
        for(int j=0;j<10;j++){
            float radius=(j&1)==0?8:3.8f;
            float u=x+radius*(float)sin(PI*j/5),v=y-radius*(float)cos(PI*j/5);
            if(j==0)shape.moveTo(u,v);else shape.lineTo(u,v);
        }
        shape.close();paint.setColor(col);c.drawPath(shape,paint);
    }
    @Override public void onDraw(Canvas c){
        if(unit<=0||topShade==null)return;
        c.save();c.scale(unit,unit);
        if(home||game.paused){menu(c);c.restore();return;}
        if(story.panel==Story.MAP){atlas(c);c.restore();return;}
        if(story.panel!=0){dialogue(c);c.restore();return;}
        if(game.trip.active){journey(c);c.restore();return;}
        if(game.showroom){garage(c);c.restore();return;}
        if(game.vista){
            plate(c,19,h-61,122,39,19,0xb2131d29);
            center(c,"QUAY LẠI",80,h-41,12,WHITE);
            plate(c,w-151,h-61,130,39,19,0xd7131d29);
            center(c,"ĐI BỘ Ở ĐÂY",w-86,h-41,12,MINT);
            if(game.old)center(c,"© OpenStreetMap contributors",w*.5f,h-22,10,WHITE);
            c.restore();return;
        }
        Game.Object3d p=game.active;
        int dist=(int)ceil(sqrt(p.distance2(story.targetX(),story.targetZ())));
        int timer=(int)ceil(story.wanted>0?story.wanted:story.delivery>=0?story.jobTime:story.timed()?story.deadline:story.boost);
        if(oldRevision!=story.revision||game.score!=oldScore||dist!=oldDistance||timer!=oldTime){
            points=game.old?("PHỐ CỔ   /   "+(game.quarter.stage+1)+" TRÊN 5"):game.beach?"BÃI HẠ   /   TÌM BÓNG":story.delivery>=0?"GIAO HÀNG   /   45k":story.racing?"VÒNG "+(1+game.score/4)+"   /   "+(game.stage()+1)+" TRÊN 4":"CUỘN PHIM CUỐI   /   0"+(story.chapter+1);
            route=story.objective();
            meters=dist+" m";
            if(oldCash!=story.cash){
                oldCash=story.cash;
                wallet=story.cash==0?"0 ₫":String.format(new java.util.Locale("vi","VN"),"%,d ₫",story.cash*1000L);
            }
            timerText=(story.wanted>0?"TRUY ĐUỔI   ":story.delivery>=0?"GIAO HÀNG   ":story.timed()?"TÌM PHIM   ":"CHẠY NHANH   ")+timer+" s";
            oldTime=timer;oldScore=game.score;oldDistance=dist;oldRevision=story.revision;
        }
        wash(c,topShade,0,0,w,145);wash(c,bottomShade,0,h-160,w,h);
        map(c);
        int fps=renderer.performance.fps;
        if(fps>0){
            if(lastRate!=fps){lastRate=fps;rate=fps+" FPS";}
            plate(c,49,133,58,18,9,0xb9101b29);
            center(c,rate,78,142,10,fps>=55?MINT:GOLD);
        }
        wash(c,fade,142,25,360,89);
        plate(c,142,25,3,64,1,GOLD);
        paint.setLetterSpacing(.10f);
        left(c,points,156,39,10,GOLD);
        paint.setLetterSpacing(0);
        left(c,route,156,59,18,WHITE);
        float end=156+paint.measureText(route);
        left(c,meters,end+10,60,12,WHITE);
        int n=game.old?5:game.beach?3:story.racing?4:8,done=game.old?game.quarter.stage:game.beach?story.beachTask:story.racing?game.stage():story.chapter;
        for(int k=0;k<n;k++)plate(c,156+k*(128f/n),77,128f/n-3,3,1.5f,k<=done?GOLD:0x55ffffff);
        if(timer>0){
            plate(c,142,94,140,26,5,story.wanted>0?0xffc63741:0xca101b29);
            center(c,timerText,212,107,12,WHITE);
        }
        dot(c,w-44,44,22,0xbe101b29);
        ring(c,w-44,44,21,1,0x72ffffff,0,360);
        plate(c,w-51,36,5,16,1.5f,WHITE);plate(c,w-42,36,5,16,1.5f,WHITE);
        if(!game.beach&&game.walking()&&story.wanted<=0&&!story.timed()&&story.delivery<0){
            if(game.canBrowse()){
                plate(c,w-300,144,99,34,17,0xe2101b29);
                center(c,"NHÀ XE",w-251,161,12,MINT);
            }
            plate(c,w-192,144,107,34,17,0xcd101b29);
            center(c,game.old?"TẠ HIỆN":"THÁP RÙA",w-138,161,12,GOLD);
        }
        dot(c,w-44,160,21,0xcd101b29);
        dot(c,w-44,160,game.night?7:10,GOLD);
        if(!game.morning)ring(c,w-44,160,12,2,GOLD,0,360);
        else dot(c,w-40,156,9,INK);
        dot(c,w-44,108,21,0xbe101b29);
        plate(c,w-55,102,22,14,3,WHITE);
        plate(c,w-49,99,10,6,2,WHITE);
        dot(c,w-44,109,5.4f,INK);dot(c,w-44,109,3.25f,MINT);
        if(!game.beach&&!game.old){
            plate(c,w-396,26,88,36,18,0xe2142334);
            center(c,"PHỐ CỔ",w-352,44,13,GOLD);
        }
        if(game.trip.available()){
            plate(c,w-396,90,88,36,18,0xf8ab2822);center(c,"PHỐ TẾT",w-352,108,13,WHITE);
            plate(c,w-300,90,99,36,18,0xf0101b29);center(c,"HÀ NỘI",w-251,108,13,MINT);
        }
        if(game.old){
            plate(c,w-300,71,220,39,12,0xd2101b29);
            center(c,game.quarter.current.name,w-190,83,13,WHITE);
            center(c,"© OpenStreetMap contributors",w-190,99,9,MINT);
        }
        plate(c,w-300,26,88,36,18,0xe2142334);
        center(c,game.old?"VỀ HỒ":game.beach?"VỀ HÀ NỘI":"RA BIỂN",w-256,44,13,MINT);
        plate(c,w-203,26,126,36,18,0xbe101b29);
        dot(c,w-185,44,10,MINT);center(c,"₫",w-185,44,13,INK);
        right(c,wallet,w-90,44,16,WHITE);
        if(story.wanted>0){
            for(int i=0;i<3;i++)star(c,w-141+21*i,game.old?128:77,i<ceil(story.wanted/5.34)?GOLD:0xbd34323e);
        }
        controls(c);
        if(!game.walking())dashboard(c);
        else if(game.nearest!=null){
            plate(c,w-120,h-24,102,19,8,0xab101b29);
            center(c,game.nearest.label,w-69,h-15,11,WHITE);
        }
        if(game.messageTime>0){
            float x=w/2, y=game.walking()?h-38:h-101;
            paint.setTextSize(13);paint.setTypeface(condensed);
            float width=paint.measureText(game.message)+34;
            plate(c,x-width/2,y-15,width,30,15,0xdf101b29);
            center(c,game.message,x,y,13,WHITE);
        }
        c.restore();
    }
}
