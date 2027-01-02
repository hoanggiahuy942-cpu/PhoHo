using System;
using System.Collections.Generic;
using System.Text;
using UnityEngine;
using UnityEngine.Rendering;

namespace PhoHo
{
    public sealed partial class PhoGame
    {
        // The extract lives at an offset so static lightmaps around the lake stay untouched.
        bool inQuarter;
        Rect TravelButton => new Rect(W-314,25,96,38);
        readonly Vector3[] oldStops = {
            new Vector3(1042.24f,0,-268.11f),new Vector3(1184.59f,0,-284.99f),
            new Vector3(1196.22f,0,-197.93f),new Vector3(1159.08f,0,-67.52f),new Vector3(974.52f,0,-130.36f)
        };
        readonly string[] oldTitles={"Hàng Bạc","Tạ Hiện","Ngã tư bia","Hàng Buồm","Hàng Ngang"};
        int oldStage;
        Vector3 savedPosition,parkedPosition;
        float savedAngle,parkedAngle;
        Actor prior,parked;
        Material quarterPaint;
        string streetName;
        struct StreetLine
        {
            public Vector2 a,dir;
            public float inv,width;
            public string label;
            public float Distance2(Vector2 p){
                Vector2 d=p-a;
                return (d-dir*Mathf.Clamp01(Vector2.Dot(d,dir)*inv)).sqrMagnitude;
            }
        }
        StreetLine[] quarterRoads;
        readonly byte[] quarterPixels=new byte[1152*1152];
        readonly Dictionary<int,List<StreetLine>> roadCells=new Dictionary<int,List<StreetLine>>();
        struct Decoration { public int id;public Matrix4x4 matrix; }
        class Batch {
            public Mesh mesh;
#if !UNITY56_PORT
            public Matrix4x4[] buffer=new Matrix4x4[192];
            public int count;
#endif
        }
        readonly List<Batch> details=new List<Batch>();
        readonly Dictionary<int,List<Decoration>> placesByCell=new Dictionary<int,List<Decoration>>();
        static int Cell(float x,float z)=>Mathf.FloorToInt(x/48)+64*(Mathf.FloorToInt(z/48)+16);
        void ReadQuarter()
        {
            // Counts/placements are big endian. GLES vertex positions are signed little endian.
            var asset=Resources.Load<TextAsset>("quarter");
            byte[] data=asset.bytes;
            int offset=0;
            int Integer(){
                int value=(data[offset]<<24)|(data[offset+1]<<16)|(data[offset+2]<<8)|data[offset+3];
                offset+=4;return value;
            }
#if UNITY56_PORT
            float Number()=>BitConverter.ToSingle(BitConverter.GetBytes(Integer()),0);
#else
            float Number()=>BitConverter.Int32BitsToSingle(Integer());
#endif
            string Text(){
                int len=(data[offset]<<8)|data[offset+1];offset+=2;
                string s=Encoding.UTF8.GetString(data,offset,len);offset+=len;return s;
            }
            float Coord(float scale){
                short v=(short)(data[offset]|(data[offset+1]<<8));offset+=2;return v/scale;
            }
            quarterPaint=new Material(paint){enableInstancing=true};
            quarterPaint.SetInt("_Cull",0);
            int parts=Integer();
            for(int i=0;i<parts;i++){
                string name=Text();float scale=Number();int count=Integer()/10;
                var v=new Vector3[count];var colors=new Color32[count];var tri=new int[count];
                for(int k=0;k<count;k++){
                    v[k]=new Vector3(Coord(scale),Coord(scale),Coord(scale));
                    colors[k]=new Color32(data[offset],data[offset+1],data[offset+2],data[offset+3]);
                    offset+=4;tri[k]=k;
                }
#if UNITY56_PORT
                if(count>65535)throw new InvalidOperationException(name+" exceeds Unity 5 mesh limit");
                var mesh=new Mesh{name=name};
#else
                Mesh mesh=new Mesh{name=name,indexFormat=count>65535?IndexFormat.UInt32:IndexFormat.UInt16};
#endif
                mesh.vertices=v;mesh.colors32=colors;mesh.triangles=tri;
                mesh.RecalculateNormals();mesh.UploadMeshData(true);
                models.Add(name,mesh);
            }
            var names=new string[Integer()];
            for(int i=0;i<names.Length;i++){string n=Text();names[i]=n==""?"Lối nhỏ":n;}
            quarterRoads=new StreetLine[Integer()];
            for(int i=0;i<quarterRoads.Length;i++){
                var road=new StreetLine{label=names[Integer()],width=Number(),a=new Vector2(Number(),Number())};
                Vector2 b=new Vector2(Number(),Number());road.dir=b-road.a;
                road.inv=1/Mathf.Max(.00001f,road.dir.sqrMagnitude);
                quarterRoads[i]=road;
                int left=Mathf.FloorToInt(Mathf.Min(b.x,road.a.x))-12,right=Mathf.CeilToInt(Mathf.Max(b.x,road.a.x))+12;
                int bottom=Mathf.FloorToInt(Mathf.Min(b.y,road.a.y))-12,top=Mathf.CeilToInt(Mathf.Max(b.y,road.a.y))+12;
                for(int x=left/48;x<=right/48;x++)
                    for(int z=Mathf.FloorToInt(bottom/48f);z<=Mathf.FloorToInt(top/48f);z++){
                        int key=x+(z+16)*64;
                        if(!roadCells.TryGetValue(key,out var list))roadCells[key]=list=new List<StreetLine>();
                        list.Add(road);
                    }
                for(int x=left;x<=right;x++)for(int z=bottom;z<=top;z++)
                    if(road.Distance2(new Vector2(x,z))<=road.width*road.width*.25f)
                        quarterPixels[(z+576)*1152+x-448]=1;
            }
            var lookup=new Dictionary<string,int>();
            int propCount=Integer();
            for(int i=0;i<propCount;i++){
                string name=Text();
                float x=Number(),z=Number(),angle=Number()*Mathf.Rad2Deg,w=Number(),d=Number(),y=Number();
                Vector3 p=new Vector3(x,y,z);
                if(name.StartsWith("Block")||name=="Paving"){
                    var tile=Model(name,transform);tile.position=p;
                    tile.GetComponent<MeshRenderer>().sharedMaterial=quarterPaint;
                }else{
                    if(!lookup.TryGetValue(name,out int id)){
                        id=details.Count;lookup.Add(name,id);
                        details.Add(new Batch{mesh=models[name]});
                    }
                    int key=Cell(x,z);
                    if(!placesByCell.TryGetValue(key,out var list))placesByCell[key]=list=new List<Decoration>();
                    list.Add(new Decoration{id=id,matrix=Matrix4x4.TRS(p,Quaternion.Euler(0,angle,0),new Vector3(w,1,d))});
                }
            }
            Resources.UnloadAsset(asset);
        }

        bool QuarterWall(Vector3 p,float radius)
        {
            if(p.x<559||p.x>1489||Mathf.Abs(p.z)>495)return true;
            if(!roadCells.TryGetValue(Cell(p.x,p.z),out var lines))return true;
            foreach(var r in lines){
                float clear=r.width*.5f+(r.width>=5?.76f:.13f)-radius;
                if(clear>0&&r.Distance2(new Vector2(p.x,p.z))<clear*clear)return false;
            }
            return true;
        }
        void DrawQuarter()
        {
#if !UNITY56_PORT
            var rp=new RenderParams(quarterPaint){camera=view,shadowCastingMode=ShadowCastingMode.Off,
                receiveShadows=false,lightProbeUsage=LightProbeUsage.Off};
#endif
            float far=lowMemory?32:52;
            Vector3 eye=view.transform.position;
            int center=Cell(eye.x,eye.z);
            for(int z=-2;z<=2;z++)for(int x=-2;x<=2;x++){
                if(!placesByCell.TryGetValue(center+x+64*z,out var nearby))continue;
                foreach(var prop in nearby){
                    var group=details[prop.id];
                    Vector3 p=prop.matrix.MultiplyPoint3x4(group.mesh.bounds.center);
                    if((p-eye).sqrMagnitude>far*far||!GeometryUtility.TestPlanesAABB(planes,new Bounds(p,Vector3.one*12)))continue;
#if UNITY56_PORT
                    DrawLegacy(group.mesh,quarterPaint,prop.matrix);
                }
            }
#else
                    if(!SystemInfo.supportsInstancing){Graphics.RenderMesh(rp,group.mesh,0,prop.matrix);continue;}
                    group.buffer[group.count++]=prop.matrix;
                    if(group.count==group.buffer.Length){
                        Graphics.RenderMeshInstanced(rp,group.mesh,0,group.buffer,group.count);group.count=0;
                    }
                }
            }
            foreach(var group in details)if(group.count>0){
                Graphics.RenderMeshInstanced(rp,group.mesh,0,group.buffer,group.count);group.count=0;
            }
#endif
        }
        void SwitchQuarter()
        {
            if(story.wanted>0||story.delivery>=0||story.timed()||Mathf.Abs(speed)>1){
                Hint("Dừng xe và hoàn thành thử thách trước");return;
            }
            if(!inQuarter){
                if(quarterRoads==null)ReadQuarter();
                prior=active;savedPosition=active.Position;savedAngle=active.heading;
                parked=Walking?cars.Find(car=>car.title=="Wave Alpha"):null;
                if(parked!=null){
                    parkedPosition=parked.Position;parkedAngle=parked.heading;
                    parked.Position=new Vector3(1077.57f,.045f,-342.55f);parked.heading=-.406f;
                    parked.root.rotation=Quaternion.Euler(0,-23.26f,0);
                }
                active.Position=new Vector3(1075.32f,.045f,-345);active.heading=-.406f;
                oldStage=0;inQuarter=true;Hint("Hàng Đào • Đi qua năm điểm vàng");
            }else{
                if(parked!=null){
                    parked.Position=parkedPosition;parked.heading=parkedAngle;
                    parked.root.rotation=Quaternion.Euler(0,parkedAngle*Mathf.Rad2Deg,0);
                }
                active=prior;active.Position=savedPosition;active.heading=savedAngle;
                inQuarter=false;story.RestoreContacts();Hint("Đã về bờ hồ");
            }
            speed=orbit=tilt=0;tracking=null;ClearStoryInput();
        }
        void QuarterLife(Story s)
        {
            Vector2 p=new Vector2(active.Position.x,active.Position.z);
            if(!roadCells.TryGetValue(Cell(p.x,p.y),out var lines))return;
            float best=float.MaxValue;
            StreetLine nearest=default;
            foreach(var r in lines){
                float d=r.Distance2(p);
                if(d<best){best=d;nearest=r;streetName=r.label;}
            }
            for(int i=0;i<s.count;i++){
                StreetLine r=i==0?nearest:lines[i%lines.Count];
                var normal=new Vector2(r.dir.y,-r.dir.x).normalized;
                float t=Mathf.PingPong(i*.618f+elapsed/Mathf.Max(5,r.dir.magnitude),1);
                Vector2 v=r.a+r.dir*t+normal*((i%2==0?1:-1)*(r.width*.5f-.5f));
                s.px[i]=v.x;s.pz[i]=v.y;s.angle[i]=Mathf.Atan2(r.dir.x,r.dir.y);
            }
        }
    }
}
