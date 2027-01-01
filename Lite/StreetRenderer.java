package vn.phoho.lite;

import android.content.res.AssetManager;
import android.opengl.GLSurfaceView;
import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;
import static android.opengl.GLES20.*;

final class StreetRenderer implements GLSurfaceView.Renderer {
    final Performance performance=new Performance();
    final Frame frame;
    final AssetManager assets;
    final Game game;
    private int program,model,turn,eye,basis,lens,limb;
    private int lights,lightEye,lightBasis,lightLens,dusk,skyDusk,style;
    private final FloatBuffer sprites;
    private int skyDay,day;
    private int sky,skyBasis,skyLens,skyTime,time;
    private final FloatBuffer triangle=ByteBuffer.allocateDirect(24)
            .order(ByteOrder.nativeOrder()).asFloatBuffer();
    boolean minimum;
    float seconds;
    StreetRenderer(Game game,AssetManager assets){
        this.game=game;this.assets=assets;
        frame=new Frame(game);
        sprites=ByteBuffer.allocateDirect(frame.fx.data.length*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
        triangle.put(new float[]{-1,-1,3,-1,-1,3}).rewind();
    }
    private int shader(int type,String file)throws IOException{
        StringBuilder source=new StringBuilder();
        try(BufferedReader input=new BufferedReader(new InputStreamReader(assets.open(file),"UTF-8"))){
            for(String line;(line=input.readLine())!=null;)source.append(line).append('\n');
        }
        int shader=glCreateShader(type);
        glShaderSource(shader,source.toString());glCompileShader(shader);
        int[] ok=new int[1]; glGetShaderiv(shader,GL_COMPILE_STATUS,ok,0);
        if(ok[0]==0)throw new IOException(glGetShaderInfoLog(shader));
        return shader;
    }
    int makeProgram(String name)throws IOException{
        int vert=shader(GL_VERTEX_SHADER,name+".vert"),frag=shader(GL_FRAGMENT_SHADER,name+".frag");
        int id=glCreateProgram();
        glAttachShader(id,vert);glAttachShader(id,frag);
        glBindAttribLocation(id,0,name.equals("sky")?"screen":"pos");
        glBindAttribLocation(id,1,"tint");
        glBindAttribLocation(id,2,"uv");glBindAttribLocation(id,3,"instance");
        glLinkProgram(id);
        glDeleteShader(vert);glDeleteShader(frag);
        int[] ok=new int[1]; glGetProgramiv(id,GL_LINK_STATUS,ok,0);
        if(ok[0]==0)throw new IOException(glGetProgramInfoLog(id));
        return id;
    }
    private void loadShadows()throws IOException{
        int[] texture=new int[1];glGenTextures(1,texture,0);
        normal[0]=texture[0];glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D,texture[0]);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
        ByteBuffer shade=ByteBuffer.allocateDirect(1024*2048);
        try(InputStream in=assets.open("shade.bin")){
            byte[] part=new byte[16384];
            for(int n;(n=in.read(part))!=-1;)shade.put(part,0,n);
        }
        shade.rewind();
        glTexImage2D(GL_TEXTURE_2D,0,GL_LUMINANCE,1024,2048,0,GL_LUMINANCE,GL_UNSIGNED_BYTE,shade);
    }
    // Ảnh tĩnh tải một lần sau khi tạo EGL. Mipmap giảm nhiễu khi nhìn dọc đường.
    private int photo(String file,String sampler,int unit)throws IOException{
        android.graphics.Bitmap bitmap;
        try(InputStream in=assets.open(file)){
            bitmap=android.graphics.BitmapFactory.decodeStream(in);
        }
        if(bitmap==null)throw new IOException(file);
        int[] texture=new int[1];
        glGenTextures(1,texture,0);
        glActiveTexture(GL_TEXTURE0+unit);
        glBindTexture(GL_TEXTURE_2D,texture[0]);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR_MIPMAP_NEAREST);
        android.opengl.GLUtils.texImage2D(GL_TEXTURE_2D,0,bitmap,0);
        bitmap.recycle();
        glGenerateMipmap(GL_TEXTURE_2D);
        glUniform1i(glGetUniformLocation(program,sampler),unit);return texture[0];
    }
    private void loadMaterial(String file,boolean cube,int unit,int side)throws IOException{
        int target=cube?GL_TEXTURE_CUBE_MAP:GL_TEXTURE_2D;
        int format=cube?GL_RGB:GL_RGBA;
        int[] texture=new int[1];
        glGenTextures(1,texture,0);
        glActiveTexture(GL_TEXTURE0+unit);
        glBindTexture(target,texture[0]);
        glTexParameteri(target,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
        glTexParameteri(target,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
        glTexParameteri(target,GL_TEXTURE_WRAP_S,cube?GL_CLAMP_TO_EDGE:GL_REPEAT);
        glTexParameteri(target,GL_TEXTURE_WRAP_T,cube?GL_CLAMP_TO_EDGE:GL_REPEAT);
        byte[] part=new byte[side*side*(cube?3:4)];
        ByteBuffer data=ByteBuffer.allocateDirect(part.length);
        try(DataInputStream in=new DataInputStream(assets.open(file))){
            for(int i=0;i<(cube?6:1);i++){
                in.readFully(part);data.clear();data.put(part);data.flip();
                glTexImage2D(cube?GL_TEXTURE_CUBE_MAP_POSITIVE_X+i:target,0,format,
                        side,side,0,format,GL_UNSIGNED_BYTE,data);
            }
        }
        glUniform1i(glGetUniformLocation(program,cube?"environment":"asphalt"),unit);
    }
    private void drawEffects(){
        int n=frame.fx.size;
        if(n==0)return;
        glUseProgram(lights);
        glUniform3f(lightEye,frame.cx,frame.cy,frame.cz);
        glUniform4f(lightBasis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(lightLens,frame.focal/frame.aspect,frame.focal,1);
        sprites.clear();sprites.put(frame.fx.data,0,n);sprites.flip();
        glBindBuffer(GL_ARRAY_BUFFER,0);
        glEnableVertexAttribArray(2);
        glVertexAttribPointer(0,3,GL_FLOAT,false,36,sprites);
        sprites.position(3);glVertexAttribPointer(1,4,GL_FLOAT,false,36,sprites);
        sprites.position(7);glVertexAttribPointer(2,2,GL_FLOAT,false,36,sprites);
        glEnable(GL_BLEND);glBlendFunc(GL_ONE,GL_ONE);
        glDepthMask(false);glDrawArrays(GL_TRIANGLES,0,n/Effects.STRIDE);
        glDepthMask(true);glDisable(GL_BLEND);glDisableVertexAttribArray(2);
    }
    @Override public void onSurfaceCreated(GL10 unused,EGLConfig config){
        glClearColor(.985f,.675f,.54f,1);
        glEnable(GL_DEPTH_TEST);glDepthFunc(GL_LEQUAL);
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(assets.open("city.bin")))){
            image.reset();mirror.reset();rev=0;
            instanced=glGetString(GL_VERSION).contains("OpenGL ES 3");
            int[] extra=new int[2];glGenBuffers(2,extra,0);
            patch=extra[0];offsetBuffer=extra[1];
            post=makeProgram("post");
            postEye=glGetUniformLocation(post,"eye");
            postBasis=glGetUniformLocation(post,"basis");
            postLens=glGetUniformLocation(post,"lens");
            sky=makeProgram("sky");
            skyBasis=glGetUniformLocation(sky,"basis");
            skyLens=glGetUniformLocation(sky,"lens");
            skyTime=glGetUniformLocation(sky,"clock");
            program=makeProgram("street");
            time=glGetUniformLocation(program,"clock");
            lights=makeProgram("lights");
            lightEye=glGetUniformLocation(lights,"eye");
            lightBasis=glGetUniformLocation(lights,"basis");
            lightLens=glGetUniformLocation(lights,"lens");
            skyDay=glGetUniformLocation(sky,"day");
            day=glGetUniformLocation(program,"day");
            skyDusk=glGetUniformLocation(sky,"dusk");
            dusk=glGetUniformLocation(program,"dusk");
            festival=glGetUniformLocation(program,"festival");
            style=glGetUniformLocation(program,"style");
            glUseProgram(program);
            loadShadows();
            loadMaterial("asphalt.rgba",false,1,128);
            loadMaterial("street.rgb",true,2,64);
            normal[3]=photo("road.jpg","road",3);
            normal[4]=photo("pavers.jpg","pavers",4);
            photo("plaster.jpg","plaster",5);
            normal[6]=photo("foliage.webp","leaves",6);
            normal[7]=photo("signs.jpg","signs",7);
            glActiveTexture(GL_TEXTURE0);
            spring[0]=photo("Nang.png","shadows",0);
            spring[3]=photo("Ngo.png","road",3);
            spring[4]=normal[4];
            spring[6]=photo("Mai.png","leaves",6);
            spring[7]=photo("Hoi.png","signs",7);
            model=glGetUniformLocation(program,"model");
            turn=glGetUniformLocation(program,"turn");
            eye=glGetUniformLocation(program,"eye");
            basis=glGetUniformLocation(program,"basis");
            lens=glGetUniformLocation(program,"lens");
            limb=glGetUniformLocation(program,"limb");
            int n=in.readInt();
            int[] buffers=new int[n];glGenBuffers(n,buffers,0);
            byte[] chunk=new byte[16384];
            ByteBuffer data=ByteBuffer.allocateDirect(chunk.length);
            for(int i=0;i<n;i++){
                Game.Mesh mesh=game.meshes.get(in.readUTF());
                in.readFloat();int size=in.readInt();
                mesh.buffer=buffers[i];glBindBuffer(GL_ARRAY_BUFFER,mesh.buffer);
                glBufferData(GL_ARRAY_BUFFER,size,null,GL_STATIC_DRAW);
                for(int offset=0;offset<size;offset+=chunk.length){
                    int count=Math.min(chunk.length,size-offset);
                    in.readFully(chunk,0,count);((java.nio.Buffer)data).clear();data.put(chunk,0,count);((java.nio.Buffer)data).flip();
                    glBufferSubData(GL_ARRAY_BUFFER,offset,count,data);
                }
            }
        }catch(IOException e){throw new IllegalStateException("Cannot load city",e);}
    }
    private int width,height,post,postLens,postEye,postBasis,festival,patch,rev,offsetBuffer;
    private final int[] normal=new int[8],spring=new int[8];
    private boolean instanced;
    private final FloatBuffer offsets=ByteBuffer.allocateDirect(32*12).order(ByteOrder.nativeOrder()).asFloatBuffer();
    private final Target mirror=new Target(),image=new Target();
    // Mỗi đích dùng một texture RGBA8 và độ sâu 16 bit. Không cấp phát lại khi xe chạy.
    private static final class Target {
        final int[] ids=new int[3];
        int w,h;
        void reset(){w=h=ids[0]=ids[1]=ids[2]=0;}
        void release(){
            glDeleteTextures(1,ids,0);glDeleteRenderbuffers(1,ids,1);glDeleteFramebuffers(1,ids,2);
            reset();
        }
        boolean attach(int x,int y){
            if(w!=x||h!=y){
                release();
                w=x;h=y;
                glGenTextures(1,ids,0);glActiveTexture(GL_TEXTURE4);
                glBindTexture(GL_TEXTURE_2D,ids[0]);
                glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
                glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
                glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
                glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
                glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA,w,h,0,GL_RGBA,GL_UNSIGNED_BYTE,null);
                glGenRenderbuffers(1,ids,1);
                glBindRenderbuffer(GL_RENDERBUFFER,ids[1]);
                glRenderbufferStorage(GL_RENDERBUFFER,GL_DEPTH_COMPONENT16,w,h);
                glGenFramebuffers(1,ids,2);
                glBindFramebuffer(GL_FRAMEBUFFER,ids[2]);
                glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,ids[0],0);
                glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_DEPTH_ATTACHMENT,GL_RENDERBUFFER,ids[1]);
                if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE){
                    release();w=x;h=y;return false;
                }
            }else if(ids[2]==0)return false;
            glBindFramebuffer(GL_FRAMEBUFFER,ids[2]);glViewport(0,0,x,y);return true;
        }
    }
    private void textures(boolean reflected){
        int[] group=frame.festival?spring:normal;
        for(int i=0;i<8;i++)if(group[i]!=0){
            glActiveTexture(GL_TEXTURE0+i);
            glBindTexture(GL_TEXTURE_2D,i==4&&reflected?mirror.ids[0]:group[i]);
        }
    }
    private void output(){
        glBindFramebuffer(GL_FRAMEBUFFER,0);glViewport(0,0,width,height);
    }
    private void finish(){
        output();
        glUseProgram(post);
        glUniform3f(postEye,frame.cx,frame.cy,frame.cz);
        glUniform4f(postBasis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform4f(postLens,frame.focal/frame.aspect,frame.focal,frame.focus,frame.velocity);
        glActiveTexture(GL_TEXTURE0);glBindTexture(GL_TEXTURE_2D,image.ids[0]);
        glBindBuffer(GL_ARRAY_BUFFER,0);
        glDisableVertexAttribArray(1);glVertexAttribPointer(0,2,GL_FLOAT,false,0,triangle);
        glDisable(GL_DEPTH_TEST);glDrawArrays(GL_TRIANGLES,0,3);glEnable(GL_DEPTH_TEST);
    }
    private void flowers(Game.Mesh m,int at){
        int n=frame.flowerCount;
        offsets.clear();
        for(int i=0;i<n;i++)offsets.put(frame.transforms,(at+i)*Frame.STRIDE,3);
        offsets.flip();
        glBindBuffer(GL_ARRAY_BUFFER,offsetBuffer);
        glBufferData(GL_ARRAY_BUFFER,12*n,offsets,GL_STREAM_DRAW);
        glEnableVertexAttribArray(3);glVertexAttribPointer(3,3,GL_FLOAT,false,12,0);
        android.opengl.GLES30.glVertexAttribDivisor(3,1);
        glUniform4f(model,0,0,0,1/m.scale);
        android.opengl.GLES30.glDrawArraysInstanced(GL_TRIANGLES,0,m.count,n);
        android.opengl.GLES30.glVertexAttribDivisor(3,0);
        glDisableVertexAttribArray(3);glVertexAttrib3f(3,0,0,0);
    }
    @Override public void onSurfaceChanged(GL10 unused,int w,int h){
        width=w;height=h;output();
    }
    @Override public synchronized void onDrawFrame(GL10 unused){
        if(frame.count==0){glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);return;}
        boolean reflection=false;
        if(frame.festival){
            int w=Math.min(width/2,minimum?240:480);
            reflection=mirror.attach(w,Math.max(1,w*height/width));
            if(reflection)drawScene(true,false);
        }
        boolean cinema=frame.festival&&!minimum&&image.attach(width,height);
        if(!cinema)output();
        drawScene(false,reflection);
        if(cinema)finish();
        performance.rendered(System.nanoTime());
    }
    private void drawScene(boolean flipped,boolean reflection){
        textures(reflection);
        glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
        glUseProgram(sky);
        glBindBuffer(GL_ARRAY_BUFFER,0);
        glEnableVertexAttribArray(0);glDisableVertexAttribArray(1);
        glUniform4f(skyBasis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(skyLens,frame.focal/frame.aspect,frame.focal,flipped?-1:1);
        glUniform1f(skyTime,seconds);glUniform1f(skyDusk,frame.dusk);glUniform1f(skyDay,frame.day);
        glVertexAttribPointer(0,2,GL_FLOAT,false,0,triangle);
        glDepthMask(false);
        glDrawArrays(GL_TRIANGLES,0,3);
        glDepthMask(true);
        glUseProgram(program);
        glUniform4f(festival,flipped?-1:frame.festival?1:frame.metro?2:0,reflection?1:0,1f/width,1f/height);
        glUniform1f(time,seconds);glUniform1f(dusk,frame.dusk);glUniform1f(day,frame.day);
        glEnableVertexAttribArray(0);glEnableVertexAttribArray(1);
        glUniform3f(eye,frame.cx,frame.cy,frame.cz);
        glUniform4f(basis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(lens,frame.focal/frame.aspect,frame.focal,minimum?75:103);
        glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA);
        int last=0;
        for(int i=0;i<frame.count;i++){
            Game.Mesh m=frame.meshes[i];
            if(flipped){
                if(m.name.equals("Lane")||m.name.equals("Shade"))continue;
                float dx=frame.transforms[i*Frame.STRIDE]-frame.cx,dz=frame.transforms[i*Frame.STRIDE+2]-frame.cz;
                if(i<frame.flowersAt&&dx*dx+dz*dz>(minimum?11*11:18*18))continue;
            }
            if(m.name.equals("Hanoi")){
                m.buffer=patch;
                if(rev!=frame.revision){
                    glBindBuffer(GL_ARRAY_BUFFER,patch);
                    glBufferData(GL_ARRAY_BUFFER,frame.city.remaining(),frame.city,GL_DYNAMIC_DRAW);
                    rev=frame.revision;
                }
            }
            if(m.buffer!=last){
                last=m.buffer;glBindBuffer(GL_ARRAY_BUFFER,last);
                glVertexAttribPointer(0,3,GL_SHORT,false,10,0);
                glVertexAttribPointer(1,4,GL_UNSIGNED_BYTE,true,10,6);
                glUniform1f(limb,m.name.equals("Gate")?-1:(m.name.startsWith("Leg")||m.name.startsWith("Arm")||m.name.startsWith("Tire")?1:0));
            }
            glUniform4fv(style,1,frame.transforms,i*Frame.STRIDE+8);
            glUniform4fv(model,1,frame.transforms,i*Frame.STRIDE);
            glUniform4fv(turn,1,frame.transforms,i*Frame.STRIDE+4);
            if(i==frame.flowersAt&&instanced){
                flowers(m,i);i+=frame.flowerCount-1;continue;
            }
            if(m.name.equals("Shade")){
                glColorMask(true,true,true,false);
                glEnable(GL_BLEND);glDepthMask(false);
                glDrawArrays(GL_TRIANGLES,0,m.count);
                glDepthMask(true);glDisable(GL_BLEND);glColorMask(true,true,true,true);
            }else glDrawArrays(GL_TRIANGLES,0,m.count);
        }
        if(!flipped){
            glColorMask(true,true,true,false);drawEffects();glColorMask(true,true,true,true);
        }
    }
}
