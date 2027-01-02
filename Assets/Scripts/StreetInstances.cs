using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
namespace PhoHo
{
    public sealed partial class PhoGame
    {
        readonly Dictionary<string,List<Matrix4x4>> groups=new Dictionary<string,List<Matrix4x4>>();
#if !UNITY56_PORT
        readonly Matrix4x4[] visibleInstances=new Matrix4x4[256];
#endif
        Plane[] planes=new Plane[6];
#if UNITY56_PORT
        void DrawLegacy(Mesh mesh,Material material,Matrix4x4 transformMatrix)
        {
            Graphics.DrawMesh(mesh,transformMatrix,material,0,view,0,null,false,false);
        }
#endif
        public static bool IsProp(string name)=>name=="Lamp"||name.StartsWith("Tree");
        void AddInstance(CityModel.Placement it)
        {
            if(!groups.TryGetValue(it.name,out var list))
                groups.Add(it.name,list=new List<Matrix4x4>());
            list.Add(Matrix4x4.TRS(it.Position,Quaternion.Euler(0,it.angle,0),Vector3.one));
        }
        void LateUpdate()
        {
            if(!view||paused)return;
#if UNITY56_PORT
            planes=GeometryUtility.CalculateFrustumPlanes(view);
#else
            GeometryUtility.CalculateFrustumPlanes(view,planes);
#endif
            if(inQuarter){DrawQuarter();return;}
#if !UNITY56_PORT
            var rp=new RenderParams(paint){camera=view,shadowCastingMode=ShadowCastingMode.Off,
                receiveShadows=false,lightProbeUsage=LightProbeUsage.Off};
#endif
            float far=lowMemory?48:70;
            foreach(var group in groups)
            {
#if !UNITY56_PORT
                int count=0;
#endif
                Mesh mesh=models[group.Key];
                foreach(var matrix in group.Value)
                {
                    var p=matrix.MultiplyPoint3x4(mesh.bounds.center);
                    if((p-view.transform.position).sqrMagnitude>far*far)continue;
                    if(!GeometryUtility.TestPlanesAABB(planes,new Bounds(p,Vector3.one*mesh.bounds.size.magnitude)))continue;
#if UNITY56_PORT
                    DrawLegacy(mesh,paint,matrix);
                }
#else
                    visibleInstances[count++]=matrix;
                    if(count==visibleInstances.Length){
                        Graphics.RenderMeshInstanced(rp,mesh,0,visibleInstances,count);
                        count=0;
                    }
                }
                if(count>0)Graphics.RenderMeshInstanced(rp,mesh,0,visibleInstances,count);
#endif
            }
        }
    }
}
