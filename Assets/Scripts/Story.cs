using System;
namespace PhoHo
{
    public sealed partial class PhoGame
    {
        // Keep chapters and choices aligned with Lite/Story.java.
        sealed class Story
        {
            public const int CLOSED=0, TALK=1, SHOP=2, JOURNAL=3, RESULT=4, CONFIRM=5, GARAGE=6, DROP=7, REPLAY=8;
            public static readonly string[] PEOPLE={"Mai","Cô Hạnh","Bác Sơn","Vinh","Minh","Lan","Tú","An"};
            static readonly string[] GOALS={"Gặp Mai","Mua bánh mì","Giao bánh","Qua cầu","Phố phía nam",
                "Bờ hồ","Gặp Vinh","Về gặp Mai","Vòng tự do"};
            static readonly float[] X={-60.2f,-53,11,-53},Z={-23.9f,33,53,-43};
            static readonly int[] CONTACT={0,1,2,-1,-1,-1,3,0,-1};
            static readonly float[] POST_X={60,60,-20},POST_Z={23,-55,-60};
            static readonly string[][] LINES={
                new string[]{"Mai vừa tìm thấy máy ảnh cũ của bố.","Gặp Mai ở đầu phố và nhận lời giúp cô ấy."},
                new string[]{"Bác Sơn từng tráng ảnh cho bố Mai.","Đến quầy cô Hạnh, mua bánh mì cho bác."},
                new string[]{"Tìm bác Sơn ở phía bắc hồ để giao bánh.","Bác ấy biết chuyện về cuộn phim bị mất."},
                new string[]{"Qua ba vòng vàng trước khi đồng hồ về 0.","Điểm đầu ở đường ven cầu Thê Húc."},
                new string[]{"Còn hai vòng. Đi về phía nam hồ.","Đến góc đường rồi rẽ phải."},
                new string[]{"Còn một vòng ở bờ nam, gần Tháp Rùa.","Đi qua vòng để nhận cuộn phim."},
                new string[]{"Vinh muốn mua lại cuộn phim của bố Mai.","Gặp Vinh ở bờ tây và tự quyết định."},
                new string[]{"Mai vẫn đợi ở đầu phố.","Hãy quay về và kể cho Mai chuyện đã xảy ra."},
                new string[]{"Đã xong truyện. Tiếp tục khám phá phố,","mua đồ hoặc đua quanh hồ để kiếm tiền."}
            };
            static readonly string[] BIKES={"Vision","Wave Alpha","Cub 50","Exciter","Air Blade"};
            static readonly string[] CHAT={"Cửa hàng của cô Hạnh ở bờ tây hồ.","Đi một vòng quanh hồ kiếm được 100k.",
                    "Tớ thích tiếng xe máy buổi sớm ở đây.","Ghé Mai để chọn xe trong bãi nhé."};
            readonly PhoGame g;
            public readonly float[] px=new float[8],pz=new float[8],angle=new float[8];
            public readonly float[] trailX=new float[128],trailZ=new float[128];
            public int count=6,chapter,cash=60,panel,person,revision,ending,stolen,served;
            public int head,tail,delivery=-1,delivered;
            public float jobTime;
            static readonly string[] ORDERS={"Giao cho Mai","Giao cô Hạnh","Giao bác Sơn","Giao cho Vinh"};
            public bool tuned,racing;
            public float boost,deadline,wanted,cooldown,policeX,policeZ,policeA;
            public string title,first,second;
            public string[] actions;
            public Story(PhoGame game){
                g=game;RestoreContacts();
            }
            public void RestoreContacts(){
                for(int i=0;i<4;i++){px[i]=X[i];pz[i]=Z[i];angle[i]=i==2?(float)Math.PI:-1.57f;}
                angle[0]=2.25f;
                placeWalkers();
            }
            public void placeWalkers(){
                if(g.inQuarter){g.QuarterLife(this);return;}
                for(int i=4;i<count;i++){
                    float t=(g.elapsed*1.34f+37+416*(i-4)/(count-4))%416;
                    int side=(int)(t/104);
                    float offset=t-side*104-52;
                    px[i]=side==0?-52:side==1?offset:side==2?52:-offset;
                    pz[i]=side==0?offset:side==1?52:side==2?-offset:-52;
                    angle[i]=side*(float)Math.PI*.5f;
                }
            }
            public bool timed(){return chapter>=3&&chapter<=5;}
            public int contact(){if(g.inQuarter)return -1;return delivery>=0?delivery:racing?-1:CONTACT[chapter];}
            public float targetX(){if(g.inQuarter)return g.oldStops[g.oldStage].x;return delivery>=0?X[delivery]:racing?g.stops[g.Stage].x:timed()?POST_X[chapter-3]:X[contact()];}
            public float targetZ(){if(g.inQuarter)return g.oldStops[g.oldStage].z;return delivery>=0?Z[delivery]:racing?g.stops[g.Stage].z:timed()?POST_Z[chapter-3]:Z[contact()];}
            public string objective(){if(g.inQuarter)return g.oldTitles[g.oldStage];return delivery>=0?ORDERS[delivery]:racing?g.places[g.Stage]:GOALS[chapter];}
            public int nearby(){
                if(Math.Abs(g.speed)>1)return -1;
                int best=-1;float dist=4.6f*4.6f;
                for(int i=0;i<count;i++){
                    float d=g.active.distance2(px[i],pz[i]);
                    if(i==contact()&&d<4.6f*4.6f)return i;
                    if(d<dist){
                        best=i;dist=d;
                    }
                }
                return best;
            }
            public void show(int view,string heading,string a,string b,params string[] buttons){
                panel=view;title=heading;first=a;second=b;actions=buttons;
                g.ClearStoryInput();
            }
            public void close(){panel=CLOSED;g.ClearStoryInput();}
            public void journal(){
                if(g.inQuarter){result("NĂM GÓC PHỐ","Qua đủ 5 điểm vàng để nhận 75k.","© OpenStreetMap contributors • openstreetmap.org/copyright");return;}
                if(wanted>0){g.Hint("Giữ khoảng cách hoặc trả lại túi",2);return;}
                string[] lines=LINES[chapter];
                if(delivery>=0)show(JOURNAL,"GIAO HÀNG  /  +45k",ORDERS[delivery]+" trước khi hết giờ.",
                        "Đến gần, dừng lại rồi chọn Nói chuyện.","HỦY ĐƠN","QUAY LẠI");
                else if(chapter==8)show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],"CHƠI LẠI TRUYỆN","QUAY LẠI");
                else if(timed())show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],"QUAY LẠI");
                else show(JOURNAL,"CUỘN PHIM CUỐI",lines[0],lines[1],
                          racing?"THEO CỐT TRUYỆN":"ĐUA TỰ DO","QUAY LẠI");
            }
            public void talk(){
                if(wanted>0){
                    wanted=0;cooldown=8;g.Hint("Đã trả lại túi • Hết truy đuổi",3);return;
                }
                person=nearby();
                if(person<0)return;
                if(g.inQuarter){
                    result(PEOPLE[person],"Bạn đang ở "+g.streetName+".","Đi theo vòng vàng tới "+objective()+" nhé.");return;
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
                string a=person==0?"CHỌN XE MÁY":timed()||delivery>=0?"HỎI ĐƯỜNG":"NHẬN ĐƠN  +45k";
                show(TALK,PEOPLE[person],CHAT[person%4],"Bạn muốn làm gì?",a,"GIẬT TÚI","TẠM BIỆT");
            }
            public void shop(){
                show(SHOP,"QUẦY CÔ HẠNH  /  "+cash+"k",
                    chapter==1?"Bánh mì nóng đây! Mang sang cho bác Sơn nhé.":"Bánh mì và cà phê giúp chạy bộ nhanh hơn.",
                    "Bộ nâng cấp tăng tốc độ tối đa cho xe máy.",
                    chapter==1&&cash<10?"BÁNH MÌ • CÔ TẶNG":"BÁNH MÌ • 10k","CÀ PHÊ • 15k",
                    tuned?"XE ĐÃ NÂNG CẤP":"NÂNG XE • 80k","ĐÓNG");
            }
            public void result(string name,string a,string b){
                show(RESULT,name,a,b,"TIẾP TỤC");
            }
            public void select(int option){
                if(panel==CLOSED||option<0||option>=actions.Length)return;
                int old=panel;
                close();
                if(old==JOURNAL){
                    if(option==0&&delivery>=0){delivery=-1;g.Hint("Đã hủy đơn",2);}
                    else if(option==0&&chapter==8){
                        show(REPLAY,"CHƠI LẠI TRUYỆN?","Bạn sẽ gặp lại Mai ở điểm đầu.",
                            "Tiền và nâng cấp hiện có được giữ lại.","BẮT ĐẦU","THÔI");return;
                    }
                    else if(option==0&&!timed())racing=!racing;
                    revision++;return;
                }
                if(old==REPLAY&&option==0){
                    chapter=ending=0;racing=false;g.RestartStory();return;
                }
                if(old==DROP&&option==0){
                    cash+=45;delivered++;delivery=-1;revision++;
                    g.Hint("Giao hàng thành công • +45k",3);return;
                }
                if(old==CONFIRM){
                    if(option==0)snatch();
                    return;
                }
                if(old==GARAGE){
                    if(option<5){
                        foreach(Actor bike in g.cars)if(bike.bike&&bike.title==BIKES[option]&&bike.startX==-53&&bike.startZ<0){
                            g.active=bike;g.speed=g.orbit=0;
                            g.Hint("Đã lên "+bike.title,2);return;
                        }
                    }
                    return;
                }
                if(old==SHOP){
                    if(option==3)return;
                    if(option==2&&tuned){g.Hint("Xe đã được nâng cấp",2);return;}
                    int price=option==0?(chapter==1&&cash<10?0:10):option==1?15:80;
                    if(cash<price){g.Hint("Chưa đủ tiền • Đua quanh hồ để kiếm thêm",3);return;}
                    cash-=price;
                    if(option==0&&chapter==1){
                        chapter=2;racing=false;g.Hint("Đã nhận bánh • Giao cho bác Sơn",3);
                    }else if(option==2){tuned=true;g.Hint("Đã nâng cấp toàn bộ xe máy",3);}
                    else {boost+=option==0?30:60;g.Hint("Chạy bộ nhanh hơn!",3);}
                    revision++;return;
                }
                if(old!=TALK||option==actions.Length-1)return;
                if(person==0&&((person==contact()&&chapter==0&&option==1)||((person!=contact())&&option==0))){
                    show(GARAGE,"BÃI XE CỦA MAI","Chọn xe để chuyển đến vị trí đang đỗ.",
                        "Mỗi xe có tốc độ và độ nhạy lái riêng.","VISION","WAVE ALPHA","CUB 50","EXCITER","AIR BLADE","ĐÓNG");return;
                }
                if(person!=contact()){
                    if(option==1)show(CONFIRM,"GIẬT TÚI?","Bị bắt sẽ mất 30k. Có thể trả lại khi bị đuổi.",
                            "Bạn chắc muốn lấy túi của "+PEOPLE[person]+"?","LẤY TÚI","THÔI");
                    else if(!timed()&&delivery<0){
                        delivery=(person+delivered+1)%4;
                        if(g.active.distance2(X[delivery],Z[delivery])<25*25)delivery=(delivery+2)%4;
                        jobTime=55;revision++;g.Hint(ORDERS[delivery]+" trong 55 giây",3);
                    }else g.Hint("Điểm vàng • "+objective(),3);
                    return;
                }
                switch(chapter){
                    case 0:cash+=20;chapter=1;g.Hint("Đến quầy cô Hạnh mua bánh mì",3);break;
                    case 2:chapter=3;deadline=60;g.Hint("60 giây • Qua ba vòng vàng",3);break;
                    case 6:ending=option+1;chapter=7;
                        if(ending==2)cash+=180;
                        g.Hint(ending==1?"Đã giữ phim cho Mai":"Đã bán phim • +180k",3);break;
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
            public void snatch(){
                if(cooldown>0){g.Hint("Hãy đợi một chút",2);return;}
                Actor p=g.active;
                for(int i=0;i<12;i++){
                    double a=p.heading+Math.PI+i*Math.PI/6;
                    float x=p.Position.x+10*(float)Math.Sin(a),z=p.Position.z+10*(float)Math.Cos(a);
                    if(g.StoryWall(x,z,.22f,false))continue;
                    bool clear=true;
                    for(int j=1;j<10;j++)if(g.StoryWall(p.Position.x+(x-p.Position.x)*j/10,p.Position.z+(z-p.Position.z)*j/10,.22f,false))clear=false;
                    if(!clear)continue;
                    policeX=x;policeZ=z;
                    head=0;tail=1;trailX[0]=p.Position.x;trailZ[0]=p.Position.z;
                    wanted=16;g.Hint("Bị truy đuổi • Giữ khoảng cách!",3);return;
                }
                g.Hint("Không thể lấy túi ở đây",2);
            }
            public void pursuit(float dt){
                Actor p=g.active;
                int last=(tail+127)%128;
                if(p.distance2(trailX[last],trailZ[last])>1){
                    trailX[tail]=p.Position.x;trailZ[tail]=p.Position.z;tail=(tail+1)%128;
                    if(tail==head)head=(head+1)%128;
                }
                float x=trailX[head]-policeX,z=trailZ[head]-policeZ;
                float length=(float)Math.Sqrt(x*x+z*z);
                if(length<.55f&&(head+1)%128!=tail)head=(head+1)%128;
                else if(length>.001f){
                    float amount=Math.Min(1,dt*5.8f/length);
                    policeX+=amount*x;policeZ+=amount*z;policeA=(float)Math.Atan2(x,z);
                }
                float d=p.distance2(policeX,policeZ);
                if(d<2.25f){
                    int fine=Math.Min(30,cash);cash-=fine;served++;wanted=0;
                    g.speed=0;g.Hint("Bị bắt • Trả túi và nộp "+fine+"k",3);
                }else if(d>36){
                    wanted=Math.Max(0,wanted-dt);
                    if(wanted<=0){cash+=40;stolen++;g.Hint("Thoát truy đuổi • +40k",3);}
                }
                if(wanted<=0){cooldown=12;revision++;}
            }
            public void tick(float dt){
                placeWalkers();
                boost=Math.Max(0,boost-dt);cooldown=Math.Max(0,cooldown-dt);
                if(wanted>0)pursuit(dt);
                if(g.inQuarter){
                    if(g.active.distance2(targetX(),targetZ())<17){
                        if(++g.oldStage==g.oldStops.Length){
                            cash+=75;g.oldStage=0;revision++;g.Hint("Đã qua 5 điểm Phố cổ • +75k");
                        }else g.Hint("Tiếp theo • "+objective());
                    }
                    return;
                }
                if(delivery>=0){
                    jobTime-=dt;
                    if(jobTime<=0){delivery=-1;revision++;g.Hint("Đơn quá giờ • Thử lại với người đi đường",3);}
                    return;
                }
                if(timed()){
                    deadline-=dt;
                    if(deadline<=0){
                        chapter=2;revision++;g.Hint("Hết giờ • Gặp bác Sơn để thử lại",4);
                    }else if(g.active.distance2(targetX(),targetZ())<16){
                        chapter++;
                        if(chapter==6){cash+=60;g.Hint("Tìm thấy cuộn phim!  +60k",3);}
                        else g.Hint("Qua trạm • Đến vòng tiếp theo",2);
                        revision++;
                    }
                }
                if(racing&&g.active.distance2(targetX(),targetZ())<16){
                    g.score++;cash+=25;revision++;
                    g.Hint((g.Stage==0?"Hoàn thành vòng hồ":"Qua trạm")+"  •  +25k",2);
                }
            }
        }
    }
}
