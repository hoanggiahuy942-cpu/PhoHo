using UnityEngine;

namespace PhoHo
{
    public sealed partial class PhoGame
    {
        Vector2 stick, lastLook;
        int padId=-1,lookId=-1;
        bool brake,use,paused;
        int throttle;
        Rect Gas => new Rect(W-272,H-106,70,82);
        Rect Reverse => new Rect(W-348,H-94,62,62);
        string hint;
        Font font;
        Texture2D disc,cover,radar;
        bool home=true;
        const int Diameter=100, Grid=384;
        readonly Color32[] streets=new Color32[Grid*Grid], radarPixels=new Color32[Diameter*Diameter];
        int mapX=int.MinValue, mapZ=int.MinValue;
        GUIStyle text;
        readonly Color ink=new Color32(16,27,41,231),gold=new Color32(255,197,87,255),
            mint=new Color32(99,241,206,255);
        float Scale => Mathf.Min(Screen.width/740f,Screen.height/414f);
        float W => Screen.width/Scale;
        float H => Screen.height/Scale;
        Rect Pad => new Rect(33,H-137,108,108);
        Rect Action => new Rect(W-109,H-114,82,82);
        Rect Brake => new Rect(W-189,H-95,64,64);
        Rect Pause => new Rect(W-70,22,44,44);
        Rect Resume => new Rect(W*.071f,H/2+14,234,49);
        Rect Reset => new Rect(W*.071f,H/2+124,234,43);

        Rect GraphicsOption => new Rect(W*.071f,H/2+74,234,43);
        Rect Journal => new Rect(140,21,213,64);
        Rect Talk => new Rect(W-170,H-181,145,54);
        Rect Choice(int index)
        {
            bool full=index==story.actions.Length-1 && story.actions.Length%2==1;
            float center=W/2+(full?0:index%2==0?-120:120);
            return new Rect(center-(full?233:113),H-72-55*((story.actions.Length-1)/2-index/2),full?466:226,46);
        }

        void InitGui()
        {
            font=Resources.Load<Font>("PhoFont");
            disc=new Texture2D(80,80,TextureFormat.RGBA32,false);
            for(int i=0;i<80;i++)
                for(int j=0;j<80;j++)
                    disc.SetPixel(i,j,new Color(1,1,1,Mathf.Clamp01(40-Vector2.Distance(
                        new Vector2(i,j),new Vector2(39.5f,39.5f)))));
            disc.Apply();
            cover=Resources.Load<Texture2D>("cover");
            radar=new Texture2D(Diameter,Diameter,TextureFormat.RGBA32,false);
            radar.wrapMode=TextureWrapMode.Clamp;
            for(int i=0;i<streets.Length;i++)streets[i]=new Color32(116,130,139,255);
            foreach(var b in walls)
            {
                Color32 tint=b.w>90?new Color32(32,99,122,255):new Color32(34,48,64,255);
                int x0=Mathf.RoundToInt(b.x-b.w/2),z0=Mathf.RoundToInt(b.z-b.d/2);
                for(int z=z0;z<z0+b.d;z++)for(int x=x0;x<x0+b.w;x++)
                    streets[Grid*(z+Grid/2)+x+Grid/2]=tint;
            }
            SetPause(true);
        }

        void Hint(string msg,float duration=2.5f){hint=msg;hintTime=duration;}

        void SetPause(bool state)
        {
            paused=state;
            padId=lookId=-1;
            stick=Vector2.zero;
            steer=drive=0;
            brake=use=false;
        }

        void OnApplicationPause(bool state){if(state)SetPause(true);}

        void Pointer(int id,Vector2 pos,bool down,bool ended)
        {
            pos=new Vector2(pos.x,Screen.height-pos.y)/Scale;
            if(ended)
            {
                if(padId==id){stick=Vector2.zero;padId=-1;}
                if(lookId==id)lookId=-1;
                return;
            }
            if(paused)
            {
                if(down && Resume.Contains(pos)){home=false;SetPause(false);}
                else if(down && GraphicsOption.Contains(pos)){
                    lowMemory=!lowMemory;
                    PlayerPrefs.SetInt("balanced",lowMemory?1:0);
                    PlayerPrefs.Save();
                    ApplyQuality();
                    story.count=lowMemory?6:8;
                    story.placeWalkers();
                }
                else if(!home && down && Reset.Contains(pos) && story.wanted<=0)
                {
                    foreach(var car in cars)Destroy(car.root.gameObject);
                    Destroy(marker.gameObject);
                    Destroy(hero.root.gameObject);
                    foreach(var model in models.Values)Destroy(model);
                    if(quarterPaint)Destroy(quarterPaint);
                    Destroy(paint);
                    Destroy(carPaint);
                    Destroy(disc);
                    Destroy(radar);
                    Destroy(gameObject);
                    Boot();
                }
                return;
            }
            if(story.panel!=0)
            {
                if(down)for(int i=0;i<story.actions.Length;i++)
                    if(Choice(i).Contains(pos)){story.select(i);SaveStory();break;}
                return;
            }
            if(!Walking && id!=padId && id!=lookId)
            {
                if(Gas.Contains(pos)){throttle=1;return;}
                if(Reverse.Contains(pos)){throttle=-1;return;}
            }
            if(down)
            {
                if(TravelButton.Contains(pos)){SwitchQuarter();return;}
                if(Journal.Contains(pos)){story.journal();return;}
                if(Talk.Contains(pos)&&(story.nearby()>=0||story.wanted>0)){story.talk();return;}
                if(Pause.Contains(pos)){SetPause(true);return;}
                if(LensButton.Contains(pos)){SwitchCamera();return;}
                if(Action.Contains(pos)){use=true;return;}
                if(Pad.Contains(pos)) padId=id;
                else if(!Brake.Contains(pos)){lookId=id;lastLook=pos;}
            }
            if(padId==id)
            {
                var d=(pos-Pad.center)/38;
                stick=Vector2.ClampMagnitude(new Vector2(d.x,-d.y),1);
            }
            else if(lookId==id)
            {
                orbit-=(pos.x-lastLook.x)*4/W;
                tilt=Mathf.Clamp(tilt+(pos.y-lastLook.y)*6/H,-1.1f,4);
                lastLook=pos;
            }
            else if(Brake.Contains(pos))brake=true;
        }

        void ReadControls()
        {
            use=brake=false;
            throttle=0;
            if(home && Input.GetKeyDown(KeyCode.Return)){home=false;SetPause(false);}
            if(Input.GetKeyDown(KeyCode.Escape))
            {
                if(home)Application.Quit();
                else if(story.panel!=0)story.close();
                else SetPause(!paused);
            }
            if(!paused&&story.panel==0)
            {
                if(Input.GetKeyDown(KeyCode.C))SwitchCamera();
                if(Input.GetKeyDown(KeyCode.F))story.talk();
                if(Input.GetKeyDown(KeyCode.J))story.journal();
            }
            if(Input.touchCount>0)
            {
                for(int i=0;i<Input.touchCount;i++)
                {
                    Touch t=Input.GetTouch(i);
                    Pointer(t.fingerId,t.position,t.phase==TouchPhase.Began,
                        t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled);
                }
            }
            else
            {
                if(Input.GetMouseButton(0)||Input.GetMouseButtonUp(0))
                    Pointer(-2,Input.mousePosition,Input.GetMouseButtonDown(0),Input.GetMouseButtonUp(0));
                if(padId==-1)stick=new Vector2(
                    (Input.GetKey(KeyCode.D)?1:0)-(Input.GetKey(KeyCode.A)?1:0),
                    (Input.GetKey(KeyCode.W)?1:0)-(Input.GetKey(KeyCode.S)?1:0));
            }
            use|=Input.GetKeyDown(KeyCode.E);
            brake|=Input.GetKey(KeyCode.Space);
        }

        void Box(Rect r,Color c,bool round=false)
        {
            GUI.color=c; GUI.DrawTexture(r,round?disc:Texture2D.whiteTexture);
            GUI.color=Color.white;
        }
        void Label(Rect r,string msg,int size,Color color)
        {
            text.fontSize=size;
            text.normal.textColor=color;
            GUI.Label(r,msg,text);
        }

        void Menu()
        {
            float x=Resume.x,cy=H/2;
            float scale=Mathf.Max(W/cover.width,H/cover.height);
            float width=cover.width*scale,height=cover.height*scale;
            GUI.DrawTexture(new Rect((W-width)*.78f,(H-height)*.38f,width,height),cover);
            for(int i=0;i<40;i++)
                Box(new Rect(i*W/68,0,W/68+1,H),new Color(.03f,.09f,.14f,(40-i)*.015f));
            text.alignment=TextAnchor.MiddleLeft;
            Label(new Rect(x,cy-156,300,26),"H À  N Ộ I   /   H O À N  K I Ế M",11,mint);
            Box(new Rect(x,cy-126,45,3),new Color32(255,112,79,255));
            Box(new Rect(x+50,cy-126,18,3),gold);
            Label(new Rect(x-4,cy-115,420,98),"PHỐ HỒ",64,new Color32(165,56,62,255));
            Label(new Rect(x-4,cy-120,420,98),"PHỐ HỒ",64,Color.white);
            Label(new Rect(x,cy-34,340,30),home?"CUỘN PHIM CUỐI":"TẠM DỪNG",15,gold);
            text.alignment=TextAnchor.MiddleCenter;
            Box(Resume,gold);
            Label(Resume,home&&story.chapter==0&&!story.racing?"VÀO PHỐ    ›":"TIẾP TỤC    ›",16,ink);
            Box(GraphicsOption,ink);
            Label(GraphicsOption,lowMemory?"Đồ họa     CÂN BẰNG   ›":"Đồ họa     SẮC NÉT   ›",13,mint);
            if(!home && story.wanted<=0)Label(Reset,"Về điểm đầu",14,Color.white);
        }

        void Map()
        {
            Vector2 center=new Vector2(78,75);
            Vector2 Offset(Vector3 p)=>new Vector2(p.x-active.Position.x,active.Position.z-p.z);
            void Dot(Vector2 offset,float radius,Color color)
            {
                if(offset.sqrMagnitude>48*48)return;
                Vector2 q=center+offset;
                Box(new Rect(q.x-radius,q.y-radius,radius*2,radius*2),color,true);
            }
            int cx=Mathf.RoundToInt(active.Position.x),cz=Mathf.RoundToInt(active.Position.z);
            if(cx!=mapX || cz!=mapZ)
            {
                mapX=cx;mapZ=cz;
                for(int j=0;j<Diameter;j++)for(int i=0;i<Diameter;i++)
                {
                    int x=i-Diameter/2,z=j-Diameter/2;
                    radarPixels[j*Diameter+i]=x*x+z*z<2500?
                        (inQuarter?(quarterPixels[(z+cz+576)*1152+x+cx-448]!=0?
                            new Color32(148,176,188,255):new Color32(25,48,64,255)):
                            streets[(z+cz+Grid/2)*Grid+x+cx+Grid/2]):new Color32(0,0,0,0);
                }
                radar.SetPixels32(radarPixels);
                radar.Apply(false);
            }
            Box(new Rect(24,21,108,108),ink,true);
            GUI.DrawTexture(new Rect(28,25,100,100),radar);
            foreach(var car in cars)Dot(Offset(car.Position),1.4f,Color.white);
            for(int i=0;i<story.count;i++)Dot(Offset(walkers[i].position),2.2f,mint);
            if(story.wanted>0)Dot(Offset(walkers[8].position),4,Color.red);
            Vector2 target=Offset(Destination);
            for(float i=9;i<Mathf.Min(43,target.magnitude)-3;i+=5)Dot(target.normalized*i,1,gold);
            Dot(target.normalized*Mathf.Clamp(target.magnitude,10,43),4.8f,gold);
            Dot(Vector2.zero,5,ink);
            Dot(Vector2.zero,3.6f,Color.white);
            Dot(Offset(active.Position+Forward(active.heading)*7),2,Color.white);
            Box(new Rect(69,14,18,18),ink,true);
            Label(new Rect(65,11,26,24),"N",10,Color.white);
        }

        void OnGUI()
        {
            if(active==null || Event.current.type!=EventType.Repaint)return;
            if(text==null)text=new GUIStyle(GUI.skin.label){alignment=TextAnchor.MiddleCenter,font=font};
            GUI.matrix=Matrix4x4.Scale(new Vector3(Scale,Scale,1));
            if(paused){Menu();return;}
            if(story.panel!=0)
            {
                float y=Choice(0).y;
                Box(new Rect(0,0,W,H),new Color(.03f,.06f,.12f,.42f));
                Box(new Rect(W/2-247,y-106,494,98),ink);
                Label(new Rect(0,y-102,W,32),story.title,17,gold);
                Label(new Rect(0,y-70,W,56),story.first+"\n"+story.second,14,Color.white);
                for(int i=0;i<story.actions.Length;i++)
                {
                    Rect choice=Choice(i);
                    Box(choice,i==0?gold:Color.white);
                    Label(choice,story.actions[i],13,ink);
                }
                return;
            }
            Map();
            Box(Journal,ink);
            Box(new Rect(Journal.x,Journal.y,3,Journal.height),gold);
            Box(TravelButton,ink);Label(TravelButton,inQuarter?"VỀ HỒ":"PHỐ CỔ",13,gold);
            if(inQuarter){
                var address=new Rect(W-315,70,232,49);
                Box(address,ink);Label(address,streetName+"\n© OpenStreetMap contributors",12,mint);
            }
            string mission=inQuarter?$"PHỐ CỔ  •  {oldStage+1}/5":story.delivery>=0?"GIAO HÀNG":story.racing?$"VÒNG {1+score/4}  /  {Stage+1} TRÊN 4":$"CUỘN PHIM CUỐI  •  {story.chapter+1}/8";
            Label(new Rect(143,22,208,24),mission,11,gold);
            int meters=Mathf.CeilToInt(Vector3.Distance(active.Position,Destination));
            Label(new Rect(143,43,208,27),$"{story.objective()} · {meters} m",15,Color.white);
            int n=inQuarter?5:story.racing?4:8;
            for(int i=0;i<n;i++)Box(new Rect(160+176*i/n,74,176/n-3,3),i<=(inQuarter?oldStage:story.racing?Stage:story.chapter)?gold:Color.gray);
            var wallet=new Rect(W-210,25,130,38);
            Box(wallet,ink);
            Label(wallet,$"{story.cash*1000L:N0} ₫",15,mint);
            float timer=story.wanted>0?story.wanted:story.delivery>=0?story.jobTime:story.timed()?story.deadline:story.boost;
            if(timer>0){
                var timerBox=new Rect(140,90,165,31);
                Box(timerBox,story.wanted>0?Color.red:ink);
                string kind=story.wanted>0?"TRUY ĐUỔI":story.delivery>=0?"GIAO HÀNG":story.timed()?"TÌM PHIM":"CHẠY NHANH";
                Label(timerBox,$"{kind}  {Mathf.CeilToInt(timer)} s",12,Color.white);
            }
            int npc=story.nearby();
            if(story.wanted>0||npc>=0)
            {
                Box(Talk,ink);
                Label(Talk,story.wanted>0?"TRẢ TÚI":Story.PEOPLE[npc]+"\n"+(npc==1&&story.delivery!=1?"Mua hàng":"Nói chuyện"),13,mint);
            }
            Box(LensButton,ink,true);Label(LensButton,"GÓC",12,Color.white);
            Box(Pause,ink,true);Label(Pause,"II",18,Color.white);
            if(!Walking)
            {
                Box(Gas,throttle==1?mint:ink,true);
                Label(Gas,"GA",16,throttle==1?ink:mint);
                Box(Reverse,throttle==-1?gold:ink,true);
                Label(Reverse,"LÙI",12,throttle==-1?ink:gold);
                Box(new Rect(155,H-83,160,65),ink);
                Label(new Rect(155,H-81,160,35),$"{Mathf.RoundToInt(Mathf.Abs(speed)*3.6f)} KM/H   {(speed<-.1f?"R":"D")}",17,Color.white);
                Box(new Rect(169,H-47,132*Mathf.Clamp01(Mathf.Abs(speed)/23),3),mint);
                Label(new Rect(155,H-43,160,24),active.title,12,gold);
            }
            else if(near!=null)Label(new Rect(W-140,H-33,144,26),near.title,12,Color.white);
            Box(Pad,new Color(0,0,.08f,.42f),true);
            var joy=Pad.center+new Vector2(stick.x,-stick.y)*34;
            Box(new Rect(joy.x-21,joy.y-21,42,42),Color.white,true);
            Box(Action,ink,true);
            Box(new Rect(Action.x+5,Action.y+5,72,72),gold,true);
            Label(Action,Walking?"LÊN XE":"XUỐNG",13,ink);
            Box(Brake,brake?mint:ink,true);Label(Brake,Walking?"CHẠY":"PHANH",11,brake?ink:Color.white);
            if(hintTime>0)
            {
                Rect tip=new Rect(W/2-157,H-(Walking?57:125),314,33);
                Box(tip,ink);Label(tip,hint,12,Color.white);
            }
        }
    }
}
