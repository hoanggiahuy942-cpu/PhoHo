package vn.phoho.lite;

import android.app.Activity;
import android.app.ActivityManager;
import android.opengl.GLSurfaceView;
import android.os.Bundle;
import android.view.WindowManager;
import android.widget.FrameLayout;
import java.io.*;

public class MainActivity extends Activity {
    private GLSurfaceView scene;
    private Hud hud;
    private java.nio.ByteBuffer mapped(String name)throws IOException{
        try(android.content.res.AssetFileDescriptor f=getAssets().openFd(name);
            FileInputStream in=new FileInputStream(f.getFileDescriptor())){
            return in.getChannel().map(java.nio.channels.FileChannel.MapMode.READ_ONLY,f.getStartOffset(),f.getLength());
        }
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        Game game;
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(getAssets().open("city.bin")))){
            game=new Game(in);
            // Ánh xạ tệp đọc trực tiếp, hệ điều hành chỉ nạp các trang đang dùng.
            game.trip.map=new Metro(mapped("hanoi.dat"),mapped("blocks.dat"),mapped("starts.dat"));
        }catch(IOException e){throw new IllegalStateException(e);}
        scene=new GLSurfaceView(this);
        scene.setEGLContextClientVersion(2);
        scene.setPreserveEGLContextOnPause(true);
        StreetRenderer renderer=new StreetRenderer(game,getAssets());
        scene.setRenderer(renderer);
        scene.setRenderMode(GLSurfaceView.RENDERMODE_WHEN_DIRTY);
        ActivityManager am=(ActivityManager)getSystemService(ACTIVITY_SERVICE);
        ActivityManager.MemoryInfo memory=new ActivityManager.MemoryInfo();
        am.getMemoryInfo(memory);
        boolean low=am.isLowRamDevice()||memory.totalMem<=3584L*1024*1024;
        hud=new Hud(this,game,scene,renderer,low);
        hud.onSearch=new Runnable(){
            public void run(){StreetSearch.show(MainActivity.this,game.trip);}
        };
        FrameLayout container=new FrameLayout(this);
        container.addView(scene);container.addView(hud);
        setContentView(container);
    }
    @Override public void onWindowFocusChanged(boolean focus){
        super.onWindowFocusChanged(focus);
        if(focus){
            android.view.WindowInsetsController bar=getWindow().getInsetsController();
            if(bar!=null){
                bar.hide(android.view.WindowInsets.Type.systemBars());
                bar.setSystemBarsBehavior(android.view.WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            }
        }
    }
    @Override protected void onResume(){super.onResume();scene.onResume();hud.start();}
    @Override protected void onPause(){hud.stop();scene.onPause();super.onPause();}
    @Override public void onBackPressed(){
        if(hud.home)finish();
        else if(hud.game.paused)hud.pause(false);
        else if(hud.game.trip.active){hud.game.trip.leave();hud.clear();hud.start();}
        else if(hud.game.showroom){hud.game.closeGarage(false);hud.clear();hud.start();}
        else if(hud.game.vista){hud.game.leaveView(false);hud.clear();hud.start();}
        else if(hud.story.panel!=0){hud.story.close();hud.start();}
        else hud.pause(true);
    }
}
