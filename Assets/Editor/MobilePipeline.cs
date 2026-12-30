using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace PhoHo.Editor
{
    // Generate using the actual URP package so renderer resources match Unity 6000.0.
    public static class MobilePipeline
    {
        const string Root="Assets/PhoHoSettings/";
        const string Pipeline=Root+"MobileForward.asset";
        const string Profile="Assets/Resources/SunsetGrade.asset";
        [InitializeOnLoadMethod]
        static void OnImport()
        {
            if(!Application.isBatchMode)EditorApplication.delayCall+=()=>{
                if(!EditorApplication.isPlayingOrWillChangePlaymode &&
                    !AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(Pipeline)) Configure();
            };
        }
        [MenuItem("Pho Ho/1 - Configure mobile URP")]
        public static void Configure()
        {
            if(!AssetDatabase.IsValidFolder("Assets/PhoHoSettings"))
                AssetDatabase.CreateFolder("Assets","PhoHoSettings");
            const string path=Root+"Renderer.asset";
            var renderer=AssetDatabase.LoadAssetAtPath<UniversalRendererData>(path);
            if(!renderer)
            {
                renderer=ScriptableObject.CreateInstance<UniversalRendererData>();
                renderer.postProcessData=AssetDatabase.LoadAssetAtPath<PostProcessData>(
                    "Packages/com.unity.render-pipelines.universal/Runtime/Data/PostProcessData.asset");
                if(!renderer.postProcessData)throw new System.InvalidOperationException("Missing URP post-process resources.");
                AssetDatabase.CreateAsset(renderer,path);
            }
            renderer.renderingMode=RenderingMode.Forward;
            renderer.intermediateTextureMode=IntermediateTextureMode.Auto;
            EditorUtility.SetDirty(renderer);
            var asset=AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(Pipeline);
            if(!asset)
            {
                asset=UniversalRenderPipelineAsset.Create(renderer);
                AssetDatabase.CreateAsset(asset,Pipeline);
            }
            asset.supportsCameraDepthTexture=false;
            asset.supportsCameraOpaqueTexture=false;
            asset.msaaSampleCount=1;
            asset.supportsHDR=true;
            asset.useSRPBatcher=true;
            asset.supportsDynamicBatching=false;
            asset.maxAdditionalLightsCount=0;
            asset.renderScale=1;
            asset.shadowCascadeCount=1;
            asset.mainLightShadowmapResolution=1024;
            asset.shadowDistance=22;
            asset.colorGradingMode=ColorGradingMode.HighDynamicRange;
            asset.colorGradingLutSize=16;
            var serialized=new SerializedObject(asset);
            foreach(var key in new[]{"m_AdditionalLightShadowsSupported","m_MainLightShadowsSupported",
                "m_AnyShadowsSupported","m_SoftShadowsSupported","m_EnableLODCrossFade",
                "m_ReflectionProbeBlending","m_ReflectionProbeBoxProjection","m_SupportsLightCookies",
                "m_SupportsLightLayers","m_SupportScreenSpaceLensFlare","m_SupportDataDrivenLensFlare"})
            {
                var option=serialized.FindProperty(key);
                if(option!=null)option.boolValue=false;
            }
            serialized.FindProperty("m_AdditionalLightsRenderingMode").intValue=(int)LightRenderingMode.Disabled;
            serialized.ApplyModifiedPropertiesWithoutUndo();
            EditorUtility.SetDirty(asset);
            GraphicsSettings.defaultRenderPipeline=asset;
            int current=QualitySettings.GetQualityLevel();
            for(int i=0;i<QualitySettings.names.Length;i++){
                QualitySettings.SetQualityLevel(i,false);
                QualitySettings.renderPipeline=asset;
            }
            QualitySettings.SetQualityLevel(current,false);
            PlayerSettings.colorSpace=ColorSpace.Linear;
            var grade=AssetDatabase.LoadAssetAtPath<VolumeProfile>(Profile);
            if(!grade){
                grade=ScriptableObject.CreateInstance<VolumeProfile>();
                AssetDatabase.CreateAsset(grade,Profile);
            }
            var glow=Effect<Bloom>(grade);
            glow.threshold.Override(.85f);
            glow.intensity.Override(.18f);
            glow.scatter.Override(.48f);
            glow.downscale.Override(BloomDownscaleMode.Quarter);
            glow.maxIterations.Override(3);
            glow.highQualityFiltering.Override(false);
            var balance=Effect<WhiteBalance>(grade);
            balance.temperature.Override(12);
            balance.tint.Override(4);
            var colors=Effect<ColorAdjustments>(grade);
            colors.contrast.Override(7);
            colors.saturation.Override(6);
            Effect<Tonemapping>(grade).mode.Override(TonemappingMode.ACES);
            foreach(var component in grade.components)EditorUtility.SetDirty(component);
            EditorUtility.SetDirty(grade);
            Compress("Assets/Resources/cover.png",TextureImporterFormat.ASTC_6x6,2048);
            AssetDatabase.SaveAssets();
        }
        static T Effect<T>(VolumeProfile profile) where T:VolumeComponent
        {
            if(profile.TryGet<T>(out var value))return value;
            var effect=profile.Add<T>();
            effect.name=typeof(T).Name;
            AssetDatabase.AddObjectToAsset(effect,profile);
            return effect;
        }
        static void Compress(string path,TextureImporterFormat format,int maxSize)
        {
            var importer=AssetImporter.GetAtPath(path) as TextureImporter;
            if(!importer)return;
            var settings=importer.GetPlatformTextureSettings("Android");
            if(settings.overridden && settings.format==format && settings.maxTextureSize==maxSize)return;
            settings.overridden=true;
            settings.name="Android";
            settings.format=format;
            settings.maxTextureSize=maxSize;
            importer.SetPlatformTextureSettings(settings);
            importer.SaveAndReimport();
        }
    }
}
