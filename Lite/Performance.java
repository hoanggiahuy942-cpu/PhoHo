package vn.phoho.lite;

/** Count submitted GL frames, not input events. No allocations during rendering. */
final class Performance {
    private long start,last;
    private int frames;
    volatile int fps,serial;
    private int seen,slow,fast,level;
    void rendered(long now){
        if(start==0||now-last>500000000L){
            frames=0;start=last=now;fps=0;return;
        }
        last=now;
        frames++;
        long elapsed=now-start;
        if(elapsed>=1000000000L){
            fps=(int)Math.round(frames*1e9/elapsed);
            start=now;frames=0;serial++;
        }
    }
    float scale(){return level==0?1:level==1?.875f:.75f;}
    void reset(){slow=fast=level=0;seen=serial;}
    boolean tune(boolean balanced){
        if(!balanced||serial==seen)return false;
        seen=serial;
        int rate=fps;
        slow=rate>0&&rate<51?slow+1:0;
        fast=rate>=59?fast+1:0;
        if(slow>=3&&level<2){level++;slow=fast=0;return true;}
        if(fast>=18&&level>0){level--;slow=fast=0;return true;}
        return false;
    }
}
