using UnityEngine;
using UnityEngine.Rendering;
using System.Collections.Generic;

namespace PhoHo
{
    public sealed partial class PhoGame
    {
        GameObject customPlayer;
        Animator locomotion;
        readonly List<Transform> defaultBody=new List<Transform>();
        readonly List<Material> playerMaterials=new List<Material>();
        int currentState;
        static readonly int Idle=Animator.StringToHash("Base Layer.Idle");
        static readonly int Walk=Animator.StringToHash("Base Layer.Walk");
        static readonly int Run=Animator.StringToHash("Base Layer.Run");
        static bool Matches(string name,params string[] words){
            foreach(var word in words)if(name.Contains(word))return true;
            return false;
        }
        static string Slot(Material source,params string[] names){
            foreach(var key in names)
                if(source.HasProperty(key)&&source.GetTexture(key)!=null)return key;
            return null;
        }
        Material Dress(Material src,string mesh,Shader shader){
            string name=src.name.ToLowerInvariant();
            if(!Matches(name,"hair","eye","cornea","skin","body","head","face","cloth","shirt","pants","shoes"))
                name=mesh.ToLowerInvariant();
            int type=Matches(name,"hair","lash","brow")?3:Matches(name,"eye","cornea")?2:
                Matches(name,"skin","body","head","face")?1:0;
            var mat=new Material(shader);
            mat.SetFloat("_SurfaceId",type);
            mat.SetFloat("_Roughness",type==2?.05f:type==1?.58f:.88f);
            string color=Slot(src,"_BaseMap","_MainTex","baseColorTexture","_BaseColorTexture");
            if(color!=null){
                mat.SetTexture("_BaseMap",src.GetTexture(color));
                mat.SetTextureScale("_BaseMap",src.GetTextureScale(color));
                mat.SetTextureOffset("_BaseMap",src.GetTextureOffset(color));
            }
            if(src.HasProperty("_BaseColor"))mat.SetColor("_BaseColor",src.GetColor("_BaseColor"));
            else if(src.HasProperty("_Color"))mat.SetColor("_BaseColor",src.GetColor("_Color"));
            string normal=Slot(src,"_BumpMap","normalTexture","_NormalMap");
            if(normal!=null)mat.SetTexture("_BumpMap",src.GetTexture(normal));
            string rough=Slot(src,"_RoughnessMap","metallicRoughnessTexture","_MetallicRoughnessMap","_MetallicGlossMap");
            if(rough!=null){
                mat.SetTexture("_Rough",src.GetTexture(rough));
                if(rough=="_MetallicGlossMap"){
                    mat.SetVector("_RoughChannel",new Vector4(0,0,0,1));
                    mat.SetFloat("_InvertRough",1);
                }else if(rough!="_RoughnessMap")mat.SetVector("_RoughChannel",new Vector4(0,1,0,0));
            }
            playerMaterials.Add(mat);return mat;
        }
        void PrepareAppearance(){
            var shader=Resources.Load<Shader>("PlayerSurface");
            var palette=new Material(shader);
            playerMaterials.Add(palette);palette.SetFloat("_VertexModel",1);
            foreach(Transform part in hero.root){
                defaultBody.Add(part);
                part.GetComponent<MeshRenderer>().sharedMaterial=palette;
            }
            // An optional imported humanoid can override Nam when on foot.
            var prefab=Resources.Load<GameObject>("Character");
            if(!prefab)return;
            customPlayer=Instantiate(prefab,hero.root,false);
            var renderers=customPlayer.GetComponentsInChildren<Renderer>(true);
            if(renderers.Length==0){Destroy(customPlayer);customPlayer=null;return;}
            foreach(var r in renderers){
                var set=r.sharedMaterials;
                for(int i=0;i<set.Length;i++)if(set[i])set[i]=Dress(set[i],r.name,shader);
                r.sharedMaterials=set;r.shadowCastingMode=ShadowCastingMode.Off;
            }
            locomotion=customPlayer.GetComponentInChildren<Animator>();
            if(locomotion)locomotion.applyRootMotion=false;
            UpdateAppearance();
        }
        void UpdateAppearance(){
            if(!customPlayer)return;
            if(customPlayer.activeSelf!=Walking)customPlayer.SetActive(Walking);
            foreach(var part in defaultBody)if(part.gameObject.activeSelf==Walking)part.gameObject.SetActive(!Walking);
            if(!Walking||!locomotion||!locomotion.runtimeAnimatorController||!locomotion.isActiveAndEnabled)return;
            int next=Mathf.Abs(speed)<.15f?Idle:Mathf.Abs(speed)>5&&locomotion.HasState(0,Run)?Run:Walk;
            if(currentState!=next&&locomotion.HasState(0,next)){
                currentState=next;locomotion.CrossFadeInFixedTime(next,.19f,0);
            }
        }
        void OnDestroy(){
            foreach(var mat in playerMaterials)if(mat)Destroy(mat);
        }
    }
}
