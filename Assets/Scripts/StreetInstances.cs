using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
namespace PhoHo
{
    public sealed partial class PhoGame
    {
        readonly Dictionary<string,List<Matrix4x4>> groups=new Dictionary<string,List<Matrix4x4>>();
        readonly Matrix4x4[] visibleInstances=new Matrix4x4[256];
        readonly Plane[] planes=new Plane[6];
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
            GeometryUtility.CalculateFrustumPlanes(view,planes);
            if(inQuarter){DrawQuarter();return;}
            var rp=new RenderParams(paint){camera=view,shadowCastingMode=ShadowCastingMode.Off,
                receiveShadows=false,lightProbeUsage=LightProbeUsage.Off};
            float far=lowMemory?48:70;
            foreach(var group in groups)
            {
                int count=0;
                Mesh mesh=models[group.Key];
                foreach(var matrix in group.Value)
                {
                    var p=matrix.MultiplyPoint3x4(mesh.bounds.center);
                    if((p-view.transform.position).sqrMagnitude>far*far)continue;
                    if(!GeometryUtility.TestPlanesAABB(planes,new Bounds(p,Vector3.one*mesh.bounds.size.magnitude)))continue;
                    visibleInstances[count++]=matrix;
                    if(count==visibleInstances.Length){
                        Graphics.RenderMeshInstanced(rp,mesh,0,visibleInstances,count);
                        count=0;
                    }
                }
                if(count>0)Graphics.RenderMeshInstanced(rp,mesh,0,visibleInstances,count);
            }
        }
    }
}
