package vn.phoho.lite;

import static java.lang.Math.*;

/** Mỗi quầy gắn với một mặt tiền. Chỉ tìm lại các quầy gần khi di chuyển 6 m. */
final class Market {
    static final int FIRST=20, SIZE=10, END=FIRST+SIZE;
    static final String[] GOODS={"Phở bò","Cà phê đá","Bánh mì","Sách ảnh","Bún chả","Trà đá",
            "Hoa tươi","Kem hồ","Áo dài","Chè sen","Bún ốc","Bánh cốm"};
    static final String[] NAMES={"Bác Lâm","Cô Yến","Chú Bình","Cô An","Chú Đạt","Bà Liên",
            "Cô Thư","Chị Ly","Chị Hương","Bác Lan","Cô Mơ","Anh Vũ"};
    static final int[] PRICES={35,15,18,30,40,5,25,12,80,20,35,15};
    final int[] type=new int[END];
    final float[] cost=new float[END];
    float lastX,lastZ;
    int end;
    void refresh(Story st,boolean reset){
        Game g=st.g;
        Game.Object3d p=g.active;
        if(!reset&&p.distance2(lastX,lastZ)<36)return;
        lastX=p.x;lastZ=p.z;end=FIRST;
        if(g.beach){end=st.count;return;}
        if(g.old){
            Quarter q=g.quarter;
            for(int i=Quarter.col(p.x-32);i<=Quarter.col(p.x+32);i++)
              for(int j=Quarter.row(p.z-32);j<=Quarter.row(p.z+32);j++)
                for(Quarter.Prop a=q.cells[i+j*Quarter.N].props;a!=null;a=a.next)
                    if(a.kind==1&&a.w>.46f&&a.d>.48f)offer(st,a.mesh,a.x,a.z,a.a);
        }else for(Game.Object3d a:g.buildings)
            if(a.distant!=null)offer(st,a.mesh,a.x,a.z,a.a);
    }
    void offer(Story st,Game.Mesh shop,float x,float z,float a){
        float d=st.g.active.distance2(x,z);
        if(d>32*32)return;
        float u=(float)sin(a),v=(float)cos(a);
        if(st.g.wall(x+2.3f*u,z+2.3f*v,.32f,false))return;
        if(!st.g.old&&hypot(x+u+51.7,z+v-33)<4)return;
        int slot=end;
        for(int i=FIRST;i<end;i++){
            if(hypot(st.px[i]-x-.61f*u,st.pz[i]-z-.61f*v)<3.5)return;
            if(slot==END||cost[i]>cost[slot])slot=i;
        }
        if(end<END)slot=end++;
        else if(cost[slot]<=d)return;
        cost[slot]=d;
        type[slot]=st.g.old&&Quarter.tavern(x,z)?(x<1192?4:5):Integer.parseInt(shop.name.substring(st.g.old?5:4));
        st.px[slot]=x+.61f*u;st.pz[slot]=z+.61f*v;st.angle[slot]=a;
    }
    // Mép quầy ngăn xe chạy xuyên người bán và người chơi bước vào nồi phở.
    boolean occupied(Story st,float x,float z,float radius){
        for(int i=FIRST;i<end;i++){
            float dx=x-st.px[i],dz=z-st.pz[i];
            if(dx*dx+dz*dz>16)continue;
            float u=(float)sin(st.angle[i]),v=(float)cos(st.angle[i]);
            if(abs(dx*v-dz*u)<1+radius&&abs(dx*u+dz*v-.49f)<.51f+radius)return true;
        }
        return false;
    }
    void menu(Story st){
        int k=type[st.person];
        st.show(Story.COUNTER,NAMES[k]+"   /   "+GOODS[k],"Ghé quầy tôi nhé, hôm nay có "+GOODS[k].toLowerCase(java.util.Locale.ROOT)+".",
                "Tăng sức chạy "+(30+PRICES[k])+" giây khi mua hàng.",
                "MUA   •   "+PRICES[k]+"k","TẠM BIỆT");
    }
    void buy(Story st){
        int k=type[st.person],price=PRICES[k];
        if(st.cash<price){st.g.hint("Chưa đủ tiền",2);return;}
        st.cash-=price;st.boost+=30+price;st.revision++;
        st.g.hint(GOODS[k]+"  •  −"+price+"k",2);
    }
}
