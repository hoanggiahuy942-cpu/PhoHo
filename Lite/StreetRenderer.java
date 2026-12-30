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
    private int sky,skyBasis,skyLens,skyTime,time;
    private final FloatBuffer triangle=ByteBuffer.allocateDirect(24)
            .order(ByteOrder.nativeOrder()).asFloatBuffer();
    boolean minimum;
    float seconds;
    StreetRenderer(Game game,AssetManager assets){
        this.game=game;this.assets=assets;
        frame=new Frame(game);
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
            loadShadows();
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
        glUniform3f(skyLens,1.804f/frame.aspect,1.804f,1);
        glUniform1f(skyTime,seconds);
        glVertexAttribPointer(0,2,GL_FLOAT,false,0,triangle);
        glDepthMask(false);
        glDrawArrays(GL_TRIANGLES,0,3);
        glDepthMask(true);
        glUseProgram(program);
        glUniform1f(time,seconds);
        glEnableVertexAttribArray(0);glEnableVertexAttribArray(1);
        glUniform3f(eye,frame.cx,frame.cy,frame.cz);
        glUniform4f(basis,frame.s,frame.c,frame.down,frame.horizontal);
        glUniform3f(lens,1.804f/frame.aspect,1.804f,minimum?75:103);
        glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA);
        int last=0;
        for(int i=0;i<frame.count;i++){
            Game.Mesh m=frame.meshes[i];
            if(m.buffer!=last){
                last=m.buffer;glBindBuffer(GL_ARRAY_BUFFER,last);
                glVertexAttribPointer(0,3,GL_SHORT,false,10,0);
                glVertexAttribPointer(1,4,GL_UNSIGNED_BYTE,true,10,6);
                glUniform1f(limb,m.name.equals("Gate")?-1:(m.name.startsWith("Leg")||m.name.startsWith("Arm")?1:0));
            }
            glUniform4fv(model,1,frame.transforms,i*Frame.STRIDE);
            glUniform4fv(turn,1,frame.transforms,i*Frame.STRIDE+4);
            if(m.name.equals("Shade")){
                glEnable(GL_BLEND);glDepthMask(false);
                glDrawArrays(GL_TRIANGLES,0,m.count);
                glDepthMask(true);glDisable(GL_BLEND);
            }else glDrawArrays(GL_TRIANGLES,0,m.count);
        }
        performance.rendered(System.nanoTime());
    }
}
