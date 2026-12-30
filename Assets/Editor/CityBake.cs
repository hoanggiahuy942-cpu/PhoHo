using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace PhoHo.Editor
{
    public static class CityBake
    {
        public const string ScenePath="Assets/PhoHoLighting.unity";
        [MenuItem("Pho Ho/2 - Prepare static city and probes")]
        public static void Prepare()
        {
            if(!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())return;
            if(File.Exists(ScenePath)){EditorSceneManager.OpenScene(ScenePath);return;}
            MobilePipeline.Configure();
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            var root=new GameObject("PhoHoBakedCity").transform;
            var data=JsonUtility.FromJson<CityModel>(Resources.Load<TextAsset>("city").text);
            var near=new Dictionary<string,Mesh>();
            var far=new Dictionary<string,Mesh>();
            var material=new Material(Resources.Load<Shader>("Street")){enableInstancing=true};
            material.globalIlluminationFlags=MaterialGlobalIlluminationFlags.BakedEmissive;
            string Save(Object obj,string name){
                var path=AssetDatabase.GenerateUniqueAssetPath("Assets/PhoHoSettings/"+name);
                AssetDatabase.CreateAsset(obj,path);
                return path;
            }
            Save(material,"City.mat");
            foreach(var source in data.meshes)
            {
                if(source.name!="Streets"&&source.name!="Lake"&&!source.name.StartsWith("Shop"))continue;
                var mesh=source.Create(true);
                Unwrapping.GenerateSecondaryUVSet(mesh);
                Save(mesh,source.name+".asset");
                near.Add(source.name,mesh);
                if(!source.name.StartsWith("Shop"))continue;
                var lod=source.Create(true,true);
                Save(lod,source.name+"Far.asset");
                far.Add(source.name,lod);
            }
            foreach(var item in data.items)
            {
                if(!near.TryGetValue(item.name,out var mesh))continue;
                var model=new GameObject(item.name);
                model.transform.SetParent(root,false);
                model.transform.SetPositionAndRotation(item.Position,Quaternion.Euler(0,item.angle,0));
                MeshRenderer Part(Mesh geometry,bool detailed){
                    var child=new GameObject(geometry.name);
                    child.transform.SetParent(model.transform,false);
                    child.AddComponent<MeshFilter>().sharedMesh=geometry;
                    var renderer=child.AddComponent<MeshRenderer>();
                    renderer.sharedMaterial=material;
                    renderer.receiveGI=ReceiveGI.Lightmaps;
                    var flags=StaticEditorFlags.OccludeeStatic|StaticEditorFlags.ReflectionProbeStatic;
                    if(detailed)flags|=StaticEditorFlags.ContributeGI;
                    if(detailed&&item.name.StartsWith("Shop"))flags|=StaticEditorFlags.OccluderStatic;
                    GameObjectUtility.SetStaticEditorFlags(child,flags);
                    return renderer;
                }
                var detail=Part(mesh,true);
                if(far.TryGetValue(item.name,out var low)){
                    var group=model.AddComponent<LODGroup>();
                    group.SetLODs(new[]{new LOD(.32f,new Renderer[]{detail}),
                        new LOD(.064f,new Renderer[]{Part(low,false)})});
                    group.RecalculateBounds();
                }
            }
            var sun=new GameObject("Baked sunset").AddComponent<Light>();
            sun.type=LightType.Directional;sun.lightmapBakeType=LightmapBakeType.Baked;
            sun.transform.rotation=Quaternion.LookRotation(new Vector3(-.62f,-.38f,-.82f));
            sun.color=new Color(1,.68f,.45f);sun.intensity=1.6f;sun.shadows=LightShadows.Hard;
            var sky=new Material(Resources.Load<Shader>("Sunset"));
            Save(sky,"Sky.mat");
            RenderSettings.skybox=sky;
            RenderSettings.ambientMode=AmbientMode.Trilight;
            RenderSettings.ambientSkyColor=new Color(.52f,.45f,.69f);
            RenderSettings.ambientEquatorColor=new Color(.55f,.34f,.31f);
            RenderSettings.ambientGroundColor=new Color(.28f,.21f,.27f);
            var lighting=new LightingSettings{bakedGI=true,realtimeGI=false,
                lightmapResolution=4,lightmapMaxSize=2048,directionalityMode=LightmapsMode.NonDirectional};
            Save(lighting,"Sunset.lighting");
            Lightmapping.lightingSettings=lighting;
            for(int side=-1;side<=1;side+=2)
                for(int axis=0;axis<2;axis++)
                    for(int offset=-45;offset<=45;offset+=30)
                    {
                        var probe=new GameObject("Street probe").AddComponent<ReflectionProbe>();
                        probe.transform.SetParent(root,false);
                        probe.transform.position=axis==0?new Vector3(side*59,2,offset):new Vector3(offset,2,side*59);
                        probe.size=axis==0?new Vector3(26,14,34):new Vector3(34,14,26);
                        probe.mode=ReflectionProbeMode.Baked;
                        probe.resolution=128;probe.hdr=true;probe.farClipPlane=78;
                        probe.boxProjection=false;
                    }
            AssetDatabase.SaveAssets();
            if(!EditorSceneManager.SaveScene(scene,ScenePath))throw new IOException(ScenePath);
            Selection.activeGameObject=root.gameObject;
        }
    }
}
