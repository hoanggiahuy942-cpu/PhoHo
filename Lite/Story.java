package vn.phoho.lite;

import static java.lang.Math.*;

/** Cuộn phim cuối. Values of cash are thousands of đồng, all offline. */
final class Story {
    static final int CLOSED=0, TALK=1, SHOP=2, JOURNAL=3, RESULT=4, CONFIRM=5, GARAGE=6, DROP=7, REPLAY=8, STRIKE=9, SHORE=10, OLD=11, MAP=12, COUNTER=13;
    static final String[] PEOPLE={"Mai","Cô Hạnh","Bác Sơn","Vinh","Minh","Lan","Tú","An","Long","Thảo","Hải","Phương","Khoa","Tâm","Trúc","Vũ","Linh","Thắng","Yến","Đức"};
    static final String[] COAST={"Bảo","Ly","Hùng","Ngọc","Hà","Khánh","Cường","Hương","Tuấn","Quỳnh","Thanh","Thư","Sơn","Hoa","Lâm","Ngân"};
    static final float[] SX={-2,2.6f,5,-4,6,-10,14,14,-14,9.65f,21,-19,25,22,-25,-6};
    static final float[] SZ={2.2f,4,6,10,12,2,-4.4f,.4f,5,2.1f,6,11,1,12,4,-6};
    static final String[] SHORE_LINES={
        "Tôi đang trực cứu hộ ở bãi Hạ.","Tôi đang khởi động trước khi bơi.","Chạy dọc mép sóng thích thật!",
        "Bơi ngang bờ đến phao đỏ nhé.","Hôm nay nước rất trong.","Dừa tươi vừa bổ, bạn uống không?",
        "Đội mình đang tập phát bóng.","Tôi đang đỡ bóng cho Cường.","Tôi canh nắng để chụp cánh buồm.",
        "Tôi đang nghỉ dưới ô, nghe tiếng biển.","Chạy cùng tôi một đoạn nhé.","Tôi đang tập bơi sải.",
        "Tôi đang đọc truyện trinh thám.","Bơi sáng hay chiều đều thích!","Tôi ra đây ngắm thuyền.",
        "Mình vừa quay được cảnh hoàng hôn."};
    static final String[] CITY_LINES={"","Bánh mì nóng đây!","Hôm nay nhiều người đến tráng phim.","Phố lên đèn cũng là lúc tôi giao hàng.",
        "Mình vừa chụp Tháp Rùa lúc nắng tắt.","Mình đi bộ chờ bạn bên hồ.","Chạy một vòng hồ cùng tôi không?",
        "Tôi đang tìm quán cà phê trên điện thoại.","Tôi đọc sách ở đây mỗi chiều.","Đứng yên cho mình chụp nhé!",
        "Mình tập chạy đường dài.","Đợi tí, mình đang gọi xe.","Tôi đi dạo sau giờ làm.",
        "Bạn có đọc báo chiều không?","Tôi chạy ra bưu điện.","Đợi tôi gửi một tin nhắn.",
        "Tôi đang chụp ảnh cầu.","Tôi thích vừa đi vừa ngắm phố.","Đường ven hồ rất hợp tập chạy.","Tôi gọi cho khách nhận hàng."};
    static final int WALK=0,RUN=1,PHOTO=2,PHONE=3,READ=4,WAVE=5,SWIM=6,STRETCH=7,BALL=8,REST=9,SELL=10;
    static final int[] CITY_ACT={WAVE,SELL,READ,PHONE,PHOTO,WALK,RUN,PHONE,READ,PHOTO,RUN,PHONE,WALK,READ,RUN,PHONE,PHOTO,WALK,RUN,PHONE};
    static final int[] SEA_ACT={WAVE,STRETCH,RUN,SWIM,SWIM,SELL,BALL,BALL,PHOTO,REST,RUN,SWIM,READ,SWIM,WALK,PHONE};
    static final String[] ROLES={"Đi dạo","Chạy bộ","Chụp ảnh","Gọi điện","Đọc sách","Vẫy tay","Bơi","Khởi động","Bóng chuyền","Tắm nắng","Bán hàng"};
    static final int[] OUTFIT={-1,0,1,2,0,-1,1,2,-1,0,3,2,-1,0,3,-1};
    final Market market=new Market();
    // Tách trạng thái va chạm khỏi hiệu ứng giật túi, tránh trả thưởng nhầm.
    final float[] recover=new float[20],fallenX=new float[20],fallenZ=new float[20];
    final boolean[] fatal=new boolean[20];
    final float[] pace=new float[20];
    int activity(int i){return i>=Market.FIRST?SELL: (g.beach?SEA_ACT:CITY_ACT)[i];}
    String name(int i){return i>=Market.FIRST?Market.NAMES[market.type[i]]: (g.beach?COAST:PEOPLE)[i];}
    int beachTask, victim=-1;
    float reaction,reach;
    boolean fight;
    void setPlace(){
        count=g.beach?COAST.length:PEOPLE.length;
        java.util.Arrays.fill(recover,0);
        java.util.Arrays.fill(fatal,false);
        market.refresh(this,true);
        if(!g.old&&!g.beach)g.quarter.lake(0);
        beachTask=0;reaction=reach=0;victim=-1;fight=false;
        for(int i=0;i<4;i++){px[i]=X[i];pz[i]=Z[i];angle[i]=i==2?(float)PI:-1.57f;}
        angle[0]=2.25f;placeWalkers();revision++;
    }
    static final String[] GOALS={"Gặp Mai","Mua bánh mì","Giao bánh","Qua cầu","Phố phía nam",
        "Bờ hồ","Gặp Vinh","Về gặp Mai","Vòng tự do"};
    static final float[] X={-60.2f,-53,11,-53},Z={-23.9f,33,53,-43};
    static final int[] CONTACT={0,1,2,-1,-1,-1,3,0,-1};
    static final float[] POST_X={60,60,-20},POST_Z={23,-55,-60};
    static final String[][] LINES={
        {"Mai vừa tìm thấy máy ảnh cũ của bố.","Gặp Mai ở đầu phố và nhận lời giúp cô ấy."},
        {"Bác Sơn từng tráng ảnh cho bố Mai.","Đến quầy cô Hạnh, mua bánh mì cho bác."},
        {"Tìm bác Sơn ở phía bắc hồ để giao bánh.","Bác ấy biết chuyện về cuộn phim bị mất."},
        {"Qua ba vòng vàng trước khi đồng hồ về 0.","Điểm đầu ở đường ven cầu Thê Húc."},
        {"Còn hai vòng. Đi về phía nam hồ.","Đến góc đường rồi rẽ phải."},
        {"Còn một vòng ở bờ nam, gần Tháp Rùa.","Đi qua vòng để nhận cuộn phim."},
        {"Vinh muốn mua lại cuộn phim của bố Mai.","Gặp Vinh ở bờ tây và tự quyết định."},
        {"Mai vẫn đợi ở đầu phố.","Hãy quay về và kể cho Mai chuyện đã xảy ra."},
        {"Đã xong truyện. Tiếp tục khám phá phố,","mua đồ hoặc đua quanh hồ để kiếm tiền."}
    };
    static final String[] BIKES={"Vision","Wave Alpha","Cub 50","Exciter","Air Blade"};
    static final String[] CHAT={"Cửa hàng của cô Hạnh ở bờ tây hồ.","Đi một vòng quanh hồ kiếm được 100k.",
            "Tớ thích tiếng xe máy buổi sớm ở đây.","Ghé Mai để chọn xe trong bãi nhé."};
    final Game g;
    final float[] px=new float[Market.END],pz=new float[Market.END],angle=new float[Market.END];
    final float[] trailX=new float[128],trailZ=new float[128];
    int count=20,chapter,cash=60,panel,person,revision,ending,stolen,served;
    int head,tail,delivery=-1,delivered;
    float jobTime;
    static final String[] ORDERS={"Giao cho Mai","Giao cô Hạnh","Giao bác Sơn","Giao cho Vinh"};
    boolean tuned,racing;
    float boost,deadline,wanted,cooldown,policeX,policeZ,policeA;
    String title,first,second;
    String[] actions;
    Story(Game game){
        g=game;
        for(int i=0;i<pace.length;i++)pace[i]=.8f+.4f*((i*37)%19)/18;
        setPlace();
    }
    void placeWalkers(){
        if(g.old){g.quarter.people(this);return;}
        if(g.beach){
            for(int i=0;i<count;i++){
                int role=activity(i);
                float time=g.time;
                px[i]=SX[i];pz[i]=SZ[i];angle[i]=i==0?2.36f:i==1?-2.57f:3.12f;
                if(role==RUN||role==SWIM||role==WALK){
                    float a=time*pace[i]*(role==RUN?.63f:.32f)+i;
                    px[i]+=(float)sin(a)*(role==RUN?4.5f:2.4f);
                    angle[i]=cos(a)>0?1.5708f:-1.5708f;
                }
                if(role==BALL)angle[i]=i==6?0:3.14159f;
            }
            return;
        }
        for(int i=4;i<count;i++){
            int role=activity(i);
            float t=(37+416f*(i-4)/(count-4)+g.time*pace[i]*(role==RUN?2.65f:role==WALK?1.2f:0))%416;
            int side=(int)(t/104);
            float offset=t-side*104-52;
            px[i]=side==0?-52:side==1?offset:side==2?52:-offset;
            pz[i]=side==0?offset:side==1?52:side==2?-offset:-52;
            angle[i]=side*(float)PI*.5f+(role==PHOTO?1.57f:0);
        }
        px[4]=-53.4f;pz[4]=-20;angle[4]=1.16f;
    }
    boolean timed(){return chapter>=3&&chapter<=5;}
    int contact(){if(g.old)return -1;return g.beach?(beachTask==1?-1:0):delivery>=0?delivery:racing?-1:CONTACT[chapter];}
    float targetX(){if(g.old)return g.quarter.gx;return g.beach?(beachTask==1?12:SX[0]):delivery>=0?X[delivery]:racing?Game.TX[g.stage()]:timed()?POST_X[chapter-3]:X[contact()];}
    float targetZ(){if(g.old)return g.quarter.gz;return g.beach?(beachTask==1?11:SZ[0]):delivery>=0?Z[delivery]:racing?Game.TZ[g.stage()]:timed()?POST_Z[chapter-3]:Z[contact()];}
    String objective(){if(g.old)return g.quarter.goal;return g.beach?(beachTask==1?"Nhặt bóng":beachTask==2?"Trả bóng":"Gặp Bảo"):delivery>=0?ORDERS[delivery]:racing?Game.NAMES[g.stage()]:GOALS[chapter];}
    int nearby(){
        if(abs(g.speed)>1)return -1;
        int best=-1;float dist=4.6f*4.6f;
        for(int i=0;i<market.end;i++){
            if(i<count&&recover[i]>0)continue;
            float d=g.active.distance2(px[i],pz[i]);
            if(i==contact()&&d<4.6f*4.6f&&!g.beach)return i;
            if(d<dist){
                best=i;dist=d;
            }
        }
        return best;
    }
    void show(int view,String heading,String a,String b,String... buttons){
        panel=view;title=heading;first=a;second=b;actions=buttons;
        g.clearInput();
    }
    void close(){panel=CLOSED;g.clearInput();}
    void journal(){
        if(g.old){
            show(RESULT,"HÀ NỘI  /  NĂM GÓC PHỐ","Qua cả năm vòng vàng để nhận 75k.",
                "Chạm bản đồ tròn để ghim đường đi riêng.","QUAY LẠI");return;
        }
        if(wanted>0){g.hint("Giữ khoảng cách hoặc trả lại túi",2);return;}
        if(g.beach){
            show(RESULT,"BÃI HẠ  /  TÌM BÓNG","Gặp cứu hộ Bảo gần tháp đỏ ở đầu bãi.",
                "Nhặt bóng ở dưới nước rồi trả lại để nhận 50k.","QUAY LẠI");return;
        }
        String[] lines=LINES[chapter];
        if(delivery>=0)show(JOURNAL,"GIAO HÀNG  /  +45k",ORDERS[delivery]+" trước khi hết giờ.",
                "Đến gần, dừng lại rồi chọn Nói chuyện.","HỦY ĐƠN","QUAY LẠI");
        else if(chapter==8)show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],"CHƠI LẠI TRUYỆN","QUAY LẠI");
        else if(timed())show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],"QUAY LẠI");
        else show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],
                  racing?"THEO CỐT TRUYỆN":"ĐUA TỰ DO","QUAY LẠI");
    }
    void talk(){
        if(wanted>0){
            wanted=0;cooldown=8;
            int fine=fight?min(15,cash):0;cash-=fine;revision++;
            g.hint(fight?"Đã nộp phạt "+fine+"k":"Đã trả lại túi • Hết truy đuổi",3);return;
        }
        person=nearby();
        if(person<0)return;
        if(person>=Market.FIRST){market.menu(this);return;}
        if(g.old){
            show(OLD,name(person)+"  /  "+ROLES[activity(person)],
                person==1?"Cà phê đá đây, uống một cốc cho tỉnh nhé!":"Bạn đang ở "+g.quarter.current.name+".",
                "Lối nhỏ dễ đi hơn khi xuống xe.",
                person==1?"CÀ PHÊ ĐÁ  •  15k":"HỎI ĐƯỜNG","GIẬT TÚI","ĐÁNH","TẠM BIỆT");return;
        }
        if(g.beach){
            String action=person==0?(beachTask==0?"NHẬN VIỆC":beachTask==2?"TRẢ BÓNG  +50k":"HỎI ĐƯỜNG"):
                person==5?"NƯỚC DỪA  •  10k":"HỎI THĂM";
            String line=person==0?(beachTask==0?"Bạn tìm giúp quả bóng trôi ra biển nhé?":
                beachTask==1?"Đi theo điểm vàng, bơi ra chỗ bóng.":"Bạn tìm thấy bóng rồi à?"):"Bạn muốn làm gì?";
            String heading=name(person)+"  /  "+ROLES[activity(person)];
            if(person==0||person==5||activity(person)==SWIM)
                show(SHORE,heading,SHORE_LINES[person],line,action,"TẠM BIỆT");
            else show(SHORE,heading,SHORE_LINES[person],line,action,"GIẬT TÚI","ĐÁNH","TẠM BIỆT");
            return;
        }
        if(delivery>=0&&person==delivery){
            show(DROP,PEOPLE[person],"Đơn hàng của tôi đây rồi. Cảm ơn bạn!",
                    "Bấm giao hàng để nhận tiền công.","GIAO HÀNG  +45k","ĐỂ SAU");return;
        }
        if(person==contact()){
            switch(chapter){
                case 0:show(TALK,"MAI  /  CUỘN PHIM CUỐI","Bố mình từng chụp cả phố trước ngày mất.",
                    "Mang bánh cho bác Sơn rồi hỏi về cuộn phim nhé?","NHẬN VIỆC  +20k","CHỌN XE MÁY","ĐỂ SAU");return;
                case 1:shop();return;
                case 2:show(TALK,"BÁC SƠN  /  BA DẤU HẸN","Bố Mai giấu cuộn phim ở cuối tuyến xe cũ.",
                    "Cháu qua đủ ba vòng vàng trong 60 giây nhé!","GIAO BÁNH VÀ ĐI","ĐỂ SAU");return;
                case 6:show(TALK,"VINH  /  LỜI ĐỀ NGHỊ","Bức ảnh cuối là cửa hiệu cũ của nhà tôi.",
                    "Tôi trả 180k để giữ riêng cuộn phim đó.","GIỮ CHO MAI","BÁN  +180k","ĐỂ SAU");return;
                case 7:show(TALK,"MAI  /  NGÀY TRỞ VỀ","Bạn tìm được ảnh rồi chứ? Hôm nay là giỗ bố.",
                    ending==1?"Bạn mở túi và đưa Mai cuộn phim.":"Bạn thú nhận mình đã bán cuộn phim.",
                    "KỂ LẠI MỌI CHUYỆN","ĐỂ SAU");return;
                default:break;
            }
        }
        if(person==1){shop();return;}
        String a=person==0?"CHỌN XE MÁY":timed()||delivery>=0?"HỎI ĐƯỜNG":"NHẬN ĐƠN  +45k";
        show(TALK,name(person)+"  /  "+ROLES[activity(person)],CITY_LINES[person],"Bạn muốn làm gì?",a,"GIẬT TÚI","ĐÁNH","TẠM BIỆT");
    }
    void shop(){
        show(SHOP,"QUẦY CÔ HẠNH  /  "+cash+"k",
            chapter==1?"Bánh mì nóng đây! Mang sang cho bác Sơn nhé.":"Bánh mì và cà phê giúp chạy bộ nhanh hơn.",
            "Bộ nâng cấp tăng tốc độ tối đa cho xe máy.",
            chapter==1&&cash<10?"BÁNH MÌ • CÔ TẶNG":"BÁNH MÌ • 10k","CÀ PHÊ • 15k",
            tuned?"XE ĐÃ NÂNG CẤP":"NÂNG XE • 80k","ĐÓNG");
    }
    void result(String name,String a,String b){
        show(RESULT,name,a,b,"TIẾP TỤC");
    }
    void select(int option){
        if(panel==CLOSED||option<0||option>=actions.length)return;
        int old=panel;
        close();
        if(old==COUNTER){if(option==0)market.buy(this);return;}
        if(old==STRIKE){if(option==0)offence(true);return;}
        if(old==OLD){
            if(option==1||option==2){confirmAction(option);return;}
            if(option==0&&person==1){
                if(cash>=15){cash-=15;boost+=60;revision++;g.hint("Cà phê đá • Chạy nhanh 60 giây",3);}
                else g.hint("Không đủ tiền",2);
            }else if(option==0)g.hint("Theo nét vàng trên bản đồ để đến "+objective(),4);
            return;
        }
        if(old==SHORE){
            if(option==actions.length-1)return;
            if(option==1||option==2){confirmAction(option);return;}
            if(person==0){
                if(beachTask==2){beachTask=0;cash+=50;g.hint("Đã trả bóng cho Bảo • +50k",3);}
                else {beachTask=1;g.hint("Tìm quả bóng bên phao vàng",3);}
                revision++;
            }else if(person==5){
                if(cash>=10){cash-=10;boost+=45;revision++;g.hint("Nước dừa • Tăng sức chạy 45 giây",3);}
                else g.hint("Chưa đủ tiền",2);
            }else g.hint(person%2==0?"Gặp Bảo ở tháp cứu hộ để nhận việc":"Khánh bán nước dừa dưới hàng ô",3);
            return;
        }
        if(old==JOURNAL){
            if(option==0&&delivery>=0){delivery=-1;g.hint("Đã hủy đơn",2);}
            else if(option==0&&chapter==8){
                show(REPLAY,"CHƠI LẠI TRUYỆN?","Bạn sẽ gặp lại Mai ở điểm đầu.",
                    "Tiền và nâng cấp hiện có được giữ lại.","BẮT ĐẦU","THÔI");return;
            }
            else if(option==0&&!timed())racing=!racing;
            revision++;return;
        }
        if(old==REPLAY&&option==0){
            chapter=ending=0;racing=false;g.reset();return;
        }
        if(old==DROP&&option==0){
            cash+=45;delivered++;delivery=-1;revision++;
            g.hint("Giao hàng thành công • +45k",3);return;
        }
        if(old==CONFIRM){
            if(option==0)offence(false);
            return;
        }
        if(old==GARAGE){
            if(option<5){
                for(Game.Object3d bike:g.cars)if(bike.bike&&bike.label.equals(BIKES[option])&&bike.startX==-53&&bike.startZ<0){
                    g.active=bike;g.speed=g.orbit=0;
                    g.hint("Đã lên "+bike.label,2);return;
                }
            }
            return;
        }
        if(old==SHOP){
            if(option==3)return;
            if(option==2&&tuned){g.hint("Xe đã được nâng cấp",2);return;}
            int price=option==0?(chapter==1&&cash<10?0:10):option==1?15:80;
            if(cash<price){g.hint("Chưa đủ tiền • Đua quanh hồ để kiếm thêm",3);return;}
            cash-=price;
            if(option==0&&chapter==1){
                chapter=2;racing=false;g.hint("Đã nhận bánh • Giao cho bác Sơn",3);
            }else if(option==2){tuned=true;g.hint("Đã nâng cấp toàn bộ xe máy",3);}
            else {boost+=option==0?30:60;g.hint("Chạy bộ nhanh hơn!",3);}
            revision++;return;
        }
        if(old!=TALK||option==actions.length-1)return;
        if(person==0&&((person==contact()&&chapter==0&&option==1)||((person!=contact())&&option==0))){
            show(GARAGE,"BÃI XE CỦA MAI","Chọn xe để chuyển đến vị trí đang đỗ.",
                "Mỗi xe có tốc độ và độ nhạy lái riêng.","VISION","WAVE ALPHA","CUB 50","EXCITER","AIR BLADE","ĐÓNG");return;
        }
        if(person!=contact()){
            if(option==1||option==2)confirmAction(option);
            else if(!timed()&&delivery<0){
                delivery=(person+delivered+1)%4;
                if(g.active.distance2(X[delivery],Z[delivery])<25*25)delivery=(delivery+2)%4;
                jobTime=55;revision++;g.hint(ORDERS[delivery]+" trong 55 giây",3);
            }else g.hint("Điểm vàng • "+objective(),3);
            return;
        }
        switch(chapter){
            case 0:cash+=20;chapter=1;g.hint("Đến quầy cô Hạnh mua bánh mì",3);break;
            case 2:chapter=3;deadline=60;g.hint("60 giây • Qua ba vòng vàng",3);break;
            case 6:ending=option+1;chapter=7;
                if(ending==2)cash+=180;
                g.hint(ending==1?"Đã giữ phim cho Mai":"Đã bán phim • +180k",3);break;
            case 7:
                if(ending==1){
                    cash+=100;tuned=true;
                    result("KẾT 1  /  PHỐ TRONG ẢNH","Mai mở triển lãm ngoài trời cho cả phố.",
                           "Bạn nhận 100k và bộ nâng cấp xe máy.");
                }else result("KẾT 2  /  KHUNG ẢNH TRỐNG","Mai lặng im. Vinh giữ tấm ảnh cuối cùng.",
                           "Cửa hiệu đóng cửa, trên tường chỉ còn khung trống.");
                chapter=8;racing=true;break;
            default:break;
        }
        revision++;
    }
    void confirmAction(int option){
        if(option==2)show(STRIKE,"ĐÁNH "+name(person)+"?","Tuần tra sẽ đuổi theo. Bị bắt mất tối đa 30k.",
                "Bạn có thể dừng lại và nộp phạt.","ĐÁNH","THÔI");
        else show(CONFIRM,"GIẬT TÚI?","Bị bắt sẽ mất 30k. Có thể trả lại khi bị đuổi.",
                "Bạn chắc muốn lấy túi của "+name(person)+"?","LẤY TÚI","THÔI");
    }
    void offence(boolean strike){
        if(!g.walking()){g.hint("Xuống xe trước",2);return;}
        if(g.active.distance2(px[person],pz[person])>2.4f*2.4f){g.hint("Đến gần hơn để tương tác",2);return;}
        if(cooldown>0){g.hint("Hãy đợi một chút",2);return;}
        Game.Object3d p=g.active;
        for(int i=0;i<12;i++){
            double a=p.a+PI+i*PI/6;
            float x=p.x+10*(float)sin(a),z=p.z+10*(float)cos(a);
            if(g.wall(x,z,.22f,false))continue;
            boolean clear=true;
            for(int j=1;j<10;j++)if(g.wall(p.x+(x-p.x)*j/10,p.z+(z-p.z)*j/10,.22f,false))clear=false;
            if(!clear)continue;
            policeX=x;policeZ=z;
            head=0;tail=1;trailX[0]=p.x;trailZ[0]=p.z;
            fight=strike;victim=person;reaction=2.4f;reach=.48f;
            p.a=(float)atan2(px[person]-p.x,pz[person]-p.z);g.orbit=0;
            wanted=strike?11:16;g.hint("Bị truy đuổi • Giữ khoảng cách!",3);return;
        }
        g.hint("Không thể lấy túi ở đây",2);
    }
    void pursuit(float dt){
        Game.Object3d p=g.active;
        int last=(tail+127)%128;
        if(p.distance2(trailX[last],trailZ[last])>1){
            trailX[tail]=p.x;trailZ[tail]=p.z;tail=(tail+1)%128;
            if(tail==head)head=(head+1)%128;
        }
        float x=trailX[head]-policeX,z=trailZ[head]-policeZ;
        float length=(float)sqrt(x*x+z*z);
        if(length<.55f&&(head+1)%128!=tail)head=(head+1)%128;
        else if(length>.001f){
            float amount=min(1,dt*5.8f/length);
            policeX+=amount*x;policeZ+=amount*z;policeA=(float)atan2(x,z);
        }
        float d=p.distance2(policeX,policeZ);
        if(d<2.25f){
            int fine=min(30,cash);cash-=fine;served++;wanted=0;
            g.speed=0;g.hint("Bị bắt • Nộp phạt "+fine+"k",3);
        }else if(d>36){
            wanted=max(0,wanted-dt);
            if(wanted<=0){
                if(!fight){cash+=40;stolen++;}
                g.hint(fight?"Đã thoát truy đuổi":"Thoát truy đuổi • +40k",3);
            }
        }
        if(wanted<=0){cooldown=12;revision++;}
    }
    // Quét đường đi trong một bước mô phỏng theo hai trục cục bộ của xe.
    void impact(float x0,float z0){
        float speed=abs(g.speed);
        if(speed<2.5f||g.beach)return;
        Game.Object3d p=g.active;
        float sn=(float)sin(p.a),cs=(float)cos(p.a);
        float travel=(p.x-x0)*sn+(p.z-z0)*cs;
        float half=p.bike?1:p.radius*1.24f,side=p.bike?.57f:1.17f;
        for(int i=0;i<count;i++){
            if(recover[i]>0)continue;
            float dx=px[i]-x0,dz=pz[i]-z0,along=dx*sn+dz*cs;
            if(abs(dx*cs-dz*sn)>side||along<min(0,travel)-half||along>max(0,travel)+half)continue;
            fatal[i]=speed>=9;
            recover[i]=fatal[i]?32:4;
            fallenX[i]=px[i];fallenZ[i]=pz[i];
            g.speed*=.76f;
            if(wanted<=0){
                policeX=x0-10*sn;policeZ=z0-10*cs;
                head=0;tail=1;trailX[0]=p.x;trailZ[0]=p.z;
            }
            fight=true;reaction=0;victim=-1;
            wanted=max(wanted,fatal[i]?16:8);
            g.hint(fatal[i]?"Tai nạn chết người • Bị truy đuổi":"Va chạm • Bị truy đuổi",3);
        }
    }
    void tick(float dt){
        placeWalkers();
        market.refresh(this,false);
        for(int i=0;i<count;i++)if(recover[i]>0){
            recover[i]=max(0,recover[i]-dt);
            if(recover[i]>0){px[i]=fallenX[i];pz[i]=fallenZ[i];}
            else fatal[i]=false;
        }
        boost=max(0,boost-dt);cooldown=max(0,cooldown-dt);
        if(wanted>0)pursuit(dt);
        reaction=max(0,reaction-dt);reach=max(0,reach-dt);
        if(g.old){
            if(g.vista)g.quarter.traffic(dt);
            else g.quarter.tick(dt);
            return;
        }
        if(g.beach){
            if(beachTask==1&&g.active.distance2(12,11)<3){
                beachTask=2;revision++;g.hint("Đã nhặt bóng • Quay lại gặp Bảo",3);
            }
            return;
        }
        g.quarter.lake(dt);
        if(g.vista)return;
        if(delivery>=0){
            jobTime-=dt;
            if(jobTime<=0){delivery=-1;revision++;g.hint("Đơn quá giờ • Thử lại với người đi đường",3);}
            return;
        }
        if(timed()){
            deadline-=dt;
            if(deadline<=0){
                chapter=2;revision++;g.hint("Hết giờ • Gặp bác Sơn để thử lại",4);
            }else if(g.active.distance2(targetX(),targetZ())<16){
                chapter++;
                if(chapter==6){cash+=60;g.hint("Tìm thấy cuộn phim!  +60k",3);}
                else g.hint("Qua trạm • Đến vòng tiếp theo",2);
                revision++;
            }
        }
        if(racing&&g.active.distance2(targetX(),targetZ())<16){
            g.score++;cash+=25;revision++;
            g.hint((g.stage()==0?"Hoàn thành vòng hồ":"Qua trạm")+"  •  +25k",2);
        }
    }
}
