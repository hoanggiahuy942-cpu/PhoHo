using System;
using UnityEngine;
using UnityEngine.Rendering;

namespace PhoHo
{
    [Serializable]
    public sealed class CityModel
    {
        public Geometry[] meshes;
        public Placement[] items;
        public Block[] walls;

        [Serializable]
        public class Geometry
        {
            public string name;
            public float[] v;
            public int[] t, c;

            // Blender XYZ -> Unity XZY is a reflection. Reverse the index
            // order and the cross product for clockwise front faces.
            public Mesh Create(bool editable=false,bool distant=false)
            {
#if UNITY56_PORT
                if(t.Length>65535)throw new InvalidOperationException(name+" exceeds Unity 5 mesh limit");
                var mesh=new Mesh {name=name};
#else
                var mesh = new Mesh { name = name, indexFormat =
                    t.Length > 65535 ? IndexFormat.UInt32 : IndexFormat.UInt16 };
#endif
                bool vehicle=name.StartsWith("Car")||name.StartsWith("Scooter");
                var uv=vehicle?new Vector2[t.Length]:null;
                var positions = new Vector3[t.Length];
                var normals = new Vector3[t.Length];
                var colors = new Color32[t.Length];
                var indices = new int[t.Length];
                for (int i = 0; i < t.Length; i++)
                {
                    int j = 3 * t[i];
                    positions[i] = new Vector3(v[j],v[j+1],v[j+2]);
                    indices[i] = i + 2 - 2 * (i % 3);
                    int rgb = c[i / 3];
                    // Alpha encodes surface type instead of requiring an extra draw per material.
                    byte surface=0;
                    if(name.EndsWith("Nam")){
                        if(rgb==0xdb8857||rgb==0xeea16c||rgb==0xae6452)surface=85;
                        if(rgb==0x152433)surface=170;
                        if(rgb==0x211e2a||rgb==0x2d2431||rgb==0x382831)surface=255;
                    }else if(name.StartsWith("Streets")){
                        if(rgb==0x505461)surface=85;
                        if(rgb==0x329da1||rgb==0x84dacc||rgb==0x56c4bd||rgb==0x2b939d)surface=170;
                    }else if(vehicle){
                        if(rgb==0xff3026||rgb==0xff3623||rgb==0xffffdd)surface=255;
                        else if(rgb!=0x182330&&rgb!=0x202739)surface=128;
                    }else if(rgb==0xfff2cd&&(name=="Lamp"||(name.StartsWith("Shop")&&Mathf.Abs(v[j+2]-.25f)<.01f&&v[j+1]>2.7f&&v[j+1]<3.8f))){
                        surface=255;
                        rgb=name=="Lamp"?0xffbd6c:name.Length%2==0?0x32ddfc:0xff6495;
                    }
                    colors[i] = new Color32((byte)(rgb >> 16),(byte)(rgb >> 8),(byte)rgb,surface);
                    if (i % 3 != 2) continue;
                    Vector3 normal = Vector3.Cross(positions[i-1] - positions[i-2],
                        positions[i] - positions[i-2]).normalized;
                    normals[i] = normals[i-1] = normals[i-2] = -normal;
                    if(vehicle)for(int k=i-2;k<=i;k++){
                        Vector3 p=positions[k];
                        uv[k]=Mathf.Abs(normal.y)>.6f?new Vector2(p.x,p.z):
                            Mathf.Abs(normal.x)>.6f?new Vector2(p.z,p.y):new Vector2(p.x,p.y);
                    }
                }
                mesh.vertices = positions;
                mesh.colors32 = colors;
                mesh.normals = normals;
                if(distant){
                    var far=new System.Collections.Generic.List<int>();
                    for(int k=0;k<indices.Length;k+=3){
                        if(c[k/3]==0xfff2cd||c[k/3]==0x578944||c[k/3]==0xea5575||c[k/3]==0x202739)continue;
                        var area=Vector3.Cross(positions[k+1]-positions[k],positions[k+2]-positions[k]).sqrMagnitude;
                        if(area<.5f)continue;
                        far.Add(indices[k]);far.Add(indices[k+1]);far.Add(indices[k+2]);
                    }
                    indices=far.ToArray();
                }
                mesh.triangles = indices;
                if(vehicle){mesh.uv=uv;mesh.RecalculateTangents();}
                if(!editable)mesh.UploadMeshData(true);
                return mesh;
            }
        }

        [Serializable]
        public class Placement
        {
            public string name, label, kind;
            public float x, y, z, angle;
            public Vector3 Position => new Vector3(x,y,z);
        }

        [Serializable]
        public class Block
        {
            public float x,z,w,d;
            public bool Contains(Vector3 p, float margin) =>
                Mathf.Abs(p.x-x) < .5f*w+margin && Mathf.Abs(p.z-z) < .5f*d+margin;
        }
    }
}
