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
        glBindAttribLocation(id,2,"uv");
        glLinkProgram(id);
        glDeleteShader(vert);glDeleteShader(frag);
        int[] ok=new int[1]; glGetProgramiv(id,GL_LINK_STATUS,ok,0);
        if(ok[0]==0)throw new IOException(glGetProgramInfoLog(id));
        return id;
    }
    private void loadShadows()throws IOException{
        int[] texture=new int[1];glGenTextures(1,texture,0);
        glActiveTexture(GL_TEXTURE0);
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
    private void photo(String file,String sampler,int unit)throws IOException{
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
        glUniform1i(glGetUniformLocation(program,sampler),unit);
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
            style=glGetUniformLocation(program,"style");
            glUseProgram(program);
            loadShadows();
            loadMaterial("asphalt.rgba",false,1,128);
            loadMaterial("street.rgb",true,2,64);
            photo("road.jpg","road",3);
            photo("pavers.jpg","pavers",4);
            photo("plaster.jpg","plaster",5);
            photo("foliage.webp","leaves",6);
            photo("signs.jpg","signs",7);
            glActiveTexture(GL_TEXTURE0);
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
    @Override public void onSurfaceChanged(GL10 unused,int w,int h){glViewport(0,0,w,h);}
    @Override public synchronized void onDrawFrame(GL10 unused){
        glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
        if(frame.count==0)return;
        glUseProgram(sky);
        glBindBuffer(GL_ARRAY_BUFFER,0);
        glEnableVertexAttribArray(0);glDisableVertexAttribArray(1);
        glUniform4f(skyBasis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(skyLens,frame.focal/frame.aspect,frame.focal,1);
        glUniform1f(skyTime,seconds);glUniform1f(skyDusk,frame.dusk);glUniform1f(skyDay,frame.day);
        glVertexAttribPointer(0,2,GL_FLOAT,false,0,triangle);
        glDepthMask(false);
        glDrawArrays(GL_TRIANGLES,0,3);
        glDepthMask(true);
        glUseProgram(program);
        glUniform1f(time,seconds);glUniform1f(dusk,frame.dusk);glUniform1f(day,frame.day);
        glEnableVertexAttribArray(0);glEnableVertexAttribArray(1);
        glUniform3f(eye,frame.cx,frame.cy,frame.cz);
        glUniform4f(basis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(lens,frame.focal/frame.aspect,frame.focal,minimum?75:103);
        glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA);
        int last=0;
        for(int i=0;i<frame.count;i++){
            Game.Mesh m=frame.meshes[i];
            if(m.buffer!=last){
                last=m.buffer;glBindBuffer(GL_ARRAY_BUFFER,last);
                glVertexAttribPointer(0,3,GL_SHORT,false,10,0);
                glVertexAttribPointer(1,4,GL_UNSIGNED_BYTE,true,10,6);
                glUniform1f(limb,m.name.equals("Gate")?-1:(m.name.startsWith("Leg")||m.name.startsWith("Arm")||m.name.startsWith("Tire")?1:0));
            }
            glUniform4fv(style,1,frame.transforms,i*Frame.STRIDE+8);
            glUniform4fv(model,1,frame.transforms,i*Frame.STRIDE);
            glUniform4fv(turn,1,frame.transforms,i*Frame.STRIDE+4);
            if(m.name.equals("Shade")){
                glEnable(GL_BLEND);glDepthMask(false);
                glDrawArrays(GL_TRIANGLES,0,m.count);
                glDepthMask(true);glDisable(GL_BLEND);
            }else glDrawArrays(GL_TRIANGLES,0,m.count);
        }
        drawEffects();
        performance.rendered(System.nanoTime());
    }
}
