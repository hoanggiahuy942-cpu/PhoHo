using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
#if UNITY56_PORT

#else
using UnityEngine.Rendering.Universal;
#endif

namespace PhoHo
{
    public sealed partial class PhoGame : MonoBehaviour
    {
        class Actor
        {
            public Transform root;
            public string title;
            public float radius, heading, startX, startZ;
            public float distance2(float x,float z)
            {
                var v=Position;
                return (v.x-x)*(v.x-x)+(v.z-z)*(v.z-z);
            }
            public bool bike;
            public Vector3 Position {get => root.position; set => root.position = value;}
        }

        readonly Dictionary<string,Mesh> models = new Dictionary<string,Mesh>();
        readonly List<Actor> cars = new List<Actor>();
        readonly List<Transform> limbs = new List<Transform>();
        readonly Vector3[] stops = {
            new Vector3(-58,0,36), new Vector3(18,0,59),
            new Vector3(60,0,23), new Vector3(-26,0,-59)
        };
        readonly string[] places = { "Phố ven hồ", "Phố sách", "Cầu Thê Húc", "Tháp Rùa" };
        bool lowMemory;
        Material paint,carPaint;
        Camera view;
        CityModel.Block[] walls;
        Actor hero,active,near;
        Transform marker,diamond;
        float speed,orbit=.27f,tilt,stride,hintTime;
        int score;
        int Stage => score%4;
        bool Walking => active==hero;

#if !UNITY56_PORT
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
#endif
        static void Boot()
        {
#if !UNITY56_PORT
            // Cảnh PhoHo có sẵn bộ điều khiển, cảnh trống vẫn tự khởi động.
            if (Object.FindFirstObjectByType<PhoGame>() != null) return;
#endif
            new GameObject("Phố Hồ").AddComponent<PhoGame>();
        }

        Transform Model(string id,Transform parent)
        {
            var o = new GameObject(id);
            o.transform.SetParent(parent,false);
            o.AddComponent<MeshFilter>().sharedMesh = models[id];
            var renderer=o.AddComponent<MeshRenderer>();
            bool vehicle=id.StartsWith("Car")||id.StartsWith("Scooter");
            renderer.sharedMaterial=vehicle?carPaint:paint;
            renderer.reflectionProbeUsage=vehicle?ReflectionProbeUsage.Simple:ReflectionProbeUsage.Off;
            renderer.shadowCastingMode=ShadowCastingMode.Off;
            return o.transform;
        }

        void ApplyQuality()
        {
            if(view) view.farClipPlane = lowMemory ? 83 : 116;
#if UNITY56_PORT
            int hz=60;
#else
            int hz=Mathf.RoundToInt((float)Screen.currentResolution.refreshRateRatio.value);
#endif
            Application.targetFrameRate=lowMemory?60:Mathf.Clamp(hz,60,120);
            if (Application.isMobilePlatform)
            {
                QualitySettings.vSyncCount = 0;
                QualitySettings.antiAliasing = 0;
                QualitySettings.shadows = ShadowQuality.Disable;
                int width = Mathf.Max(Display.main.systemWidth,Display.main.systemHeight);
                int height = Mathf.Min(Display.main.systemWidth,Display.main.systemHeight);
                int maxWidth = lowMemory ? 960 : 1440;
                maxWidth = Mathf.Min(maxWidth,width);
                if (width>0 && height>0)
                    Screen.SetResolution(maxWidth, Mathf.RoundToInt(height * (float)maxWidth / width), true);
            }
        }

        void Start()
        {
            lowMemory=PlayerPrefs.GetInt("balanced",Application.isMobilePlatform && SystemInfo.systemMemorySize <= 3584 ? 1 : 0)!=0;
            ApplyQuality();
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
            Screen.orientation = ScreenOrientation.LandscapeLeft;
            view = Camera.main;
            if(!view) view = new GameObject("Camera").AddComponent<Camera>();
            view.clearFlags = CameraClearFlags.Skybox;
            var sky = view.GetComponent<Skybox>();
            if (!sky) sky = view.gameObject.AddComponent<Skybox>();
            if (!sky.material || sky.material.shader.name != "PhoHo/Sunset")
                sky.material = new Material(Resources.Load<Shader>("Sunset"));
            view.backgroundColor = new Color32(255,177,140,255);
            view.nearClipPlane = .07f;
            view.farClipPlane = lowMemory ? 83 : 116;
            view.fieldOfView = 58;
            paint = new Material(Resources.Load<Shader>("Street")) { enableInstancing=true };
            carPaint = new Material(Resources.Load<Shader>("ClearCoat"));
#if UNITY56_PORT
            view.allowHDR=false;
            view.renderingPath=RenderingPath.Forward;
#else
            var pipelineCamera=view.GetUniversalAdditionalCameraData();
            pipelineCamera.renderPostProcessing=true;
            pipelineCamera.antialiasing=AntialiasingMode.None;
            pipelineCamera.requiresDepthTexture=false;
            pipelineCamera.requiresColorTexture=false;
            view.allowHDR=true;
            var grade=gameObject.AddComponent<Volume>();
            grade.isGlobal=true;
            grade.sharedProfile=Resources.Load<VolumeProfile>("SunsetGrade");
#endif
            bool baked=GameObject.Find("PhoHoBakedCity")!=null;
            var data = JsonUtility.FromJson<CityModel>(Resources.Load<TextAsset>("city").text);
            walls = data.walls;
            foreach(var m in data.meshes){
                if(baked&&(m.name=="Streets"||m.name=="Lake"||m.name.StartsWith("Shop")))continue;
                models.Add(m.name,m.Create());
            }
            hero = active = new Actor {root=new GameObject("Driver").transform,
                title="Đi bộ",radius=.31f,Position=new Vector3(-58.12f,.045f,-26)};
            foreach(var it in data.items)
            {
                if(it.kind=="model")continue;
                if(it.kind=="limb" || it.kind=="hero")
                {
                    var part = Model(it.name,hero.root);
                    if(it.kind=="model")continue;
                if(it.kind=="limb")
                    {
                        part.localPosition = it.Position-new Vector3(-57,0,-26);
                        limbs.Add(part);
                    }
                    continue;
                }
                if(IsProp(it.name)&&SystemInfo.supportsInstancing){AddInstance(it);continue;}
                if(baked&&it.kind=="static"&&!IsProp(it.name))continue;
                var root = Model(it.name,transform);
                root.SetPositionAndRotation(it.Position,Quaternion.Euler(0,it.angle,0));
                if(it.kind!="car") continue;
                root.position += .045f*Vector3.up;
                bool bike = it.name.StartsWith("Scooter");
                cars.Add(new Actor { root=root, startX=it.x, startZ=it.z, title=it.label, heading=it.angle*Mathf.Deg2Rad,
                    radius=bike?.69f:it.name=="Car0"?1.37f:1.78f, bike=bike });
            }
            SpawnWalkers();
            // Swap only the playable rig. Residents keep their low-detail meshes.
            foreach(Transform part in hero.root){
                string id=part.name=="Hero"?"Nam":part.name+"Nam";
                part.GetComponent<MeshFilter>().sharedMesh=models[id];
                if(part.name!="Hero"){
                    Vector3 p=part.localPosition;
                    p.x=Mathf.Sign(p.x)*(part.name=="Arm"?.239f:.107f);
                    part.localPosition=p;
                }
            }
            PrepareAppearance();
            MakeMarker();
            InitGui();
            Hint("Chạm NÓI CHUYỆN để gặp Mai",7);
            Follow();
        }

        void MakeMarker()
        {
            marker = new GameObject("Destination").transform;
            marker.position = stops[Stage];
            var mesh = new Mesh();
            var v = new List<Vector3>();
            var c = new List<Color32>();
            var t = new List<int>();
            for(int i=0;i<48;i++)
            {
                Vector3 dir = Forward(i*Mathf.PI/24);
                v.Add(dir*3.57f+Vector3.up*.16f);
                v.Add(dir*3.9f+Vector3.up*.16f);
                c.Add(new Color32(255,191,35,255)); c.Add(c[c.Count-1]);
                int a=i*2,b=(a+2)%96;
                t.AddRange(new[]{a,a+1,b,b,a+1,b+1});
            }
            mesh.SetVertices(v); mesh.SetColors(c); mesh.SetTriangles(t,0);
            mesh.RecalculateNormals();
            models.Add("Ring",mesh);
            Model("Ring",marker);
            diamond=Model("Ring",marker);
            diamond.localScale = Vector3.one*.22f;
        }

        static Vector3 Forward(float angle) => new Vector3(Mathf.Sin(angle),0,Mathf.Cos(angle));

        bool Wall(Vector3 p,float radius,bool camera=false)
        {
            if(inQuarter)return QuarterWall(p,radius);
            if(Mathf.Max(Mathf.Abs(p.x),Mathf.Abs(p.z))+radius>128.6f) return true;
            foreach(var b in walls)
                if((!camera || b.w<90) && b.Contains(p,radius)) return true;
            return false;
        }

        bool Blocked(Vector3 p, Actor moving)
        {
            if(Wall(p,moving.radius)) return true;
            foreach(var car in cars)
                if(car!=moving && Vector3.Distance(p,car.Position)<moving.radius+car.radius) return true;
            return false;
        }

        void UseVehicle()
        {
            if(Walking)
            {
                if(near==null){Hint("Đến gần một xe đang đỗ");return;}
                active=near;
                Hint("Kéo lên để ga • Kéo xuống để lùi");
            }
            else
            {
                if(Mathf.Abs(speed)>1){Hint("Giữ PHANH để dừng trước khi xuống");return;}
                bool found=false;
                for(int i=0;i<8;i++)
                {
                    Vector3 dest = active.Position + Forward(active.heading+Mathf.PI*(.5f+i*.25f))*(active.radius+.85f);
                    if(Blocked(dest,hero)) continue;
                    hero.Position=dest;
                    hero.heading=active.heading;
                    active=hero;
                    found=true;
                    break;
                }
                if(!found){Hint("Hãy đỗ ở chỗ rộng hơn");return;}
            }
            speed=orbit=steer=drive=0;
        }

        void Update()
        {
            ReadControls();
            if(paused || story.panel!=0) return;
            float dt=Mathf.Min(.055f,Time.deltaTime);
            hintTime-=dt;

            near=null;
            float closest=4.45f;
            foreach(var car in cars)
            {
                float d=Vector3.Distance(active.Position,car.Position);
                if(d<closest){near=car;closest=d;}
            }
            if(use) UseVehicle();
            float x=stick.x,y=stick.y;
            if(Walking)
            {
                speed=y*(brake?(story.boost>0?10:7):4.1f);
                active.heading+=x*dt*2.65f;
            }
            else
            {
                Drive(dt,new Vector2(stick.x,throttle==0 ? stick.y : throttle));
            }
            if(lookId==-1 && Mathf.Abs(speed)>.5f) orbit*=Mathf.Exp(-4*dt);
            Vector3 next=active.Position+Forward(active.heading)*speed*dt;
            if(!Blocked(next,active)) active.Position=next;
            else speed=0;
            active.root.rotation=Quaternion.Euler(0,active.heading*Mathf.Rad2Deg,0);
            hero.root.gameObject.SetActive(Walking||active.bike);
            if(active.bike) hero.root.SetPositionAndRotation(active.Position+Vector3.up*.09f,active.root.rotation);
            stride+=Mathf.Abs(speed)*dt*2.95f;
            foreach(var limb in limbs)
            {
                bool leg=limb.localPosition.y<1;
                float angle=active.bike?(leg?-36:-71):Mathf.Sin(stride)*Mathf.Min(1,Mathf.Abs(speed))*
                    Mathf.Sign(limb.localPosition.x)*(leg?-33:33);
                limb.localRotation=Quaternion.Euler(angle,0,0);
            }
            UpdateAppearance();
            StreetLife(dt);
            diamond.localPosition=Vector3.up*(3.4f+.3f*Mathf.Sin(Time.time*3));
            diamond.localRotation=Quaternion.Euler(90,Time.time*100,0);
            Follow();
        }

    }
}
