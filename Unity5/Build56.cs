using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;
using System;
using System.IO;

public static class Build56 {
    [MenuItem("Pho Ho/Android 5.6")]
    public static void Android() {
        string sdk=Environment.GetEnvironmentVariable("ANDROID_HOME");
        string jdk=Environment.GetEnvironmentVariable("JAVA_HOME");
        if(!String.IsNullOrEmpty(sdk)) EditorPrefs.SetString("AndroidSdkRoot",sdk);
        if(!String.IsNullOrEmpty(jdk)) EditorPrefs.SetString("JdkPath",jdk);
        var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
        // Gắn trực tiếp vào scene để Unity 5 giữ lại MonoBehaviour trong DLL.
        new GameObject("Pho Ho").AddComponent<PhoHo.PhoGame>();
        if(!EditorSceneManager.SaveScene(scene,"Assets/Hanoi.unity"))
            throw new IOException("Cannot create Hanoi.unity");
        PlayerSettings.productName="Phố Hồ Unity 5";
        PlayerSettings.companyName="PhoHo";
        PlayerSettings.applicationIdentifier="vn.phoho.unity56";
        PlayerSettings.bundleVersion="0.1";
        PlayerSettings.Android.bundleVersionCode=1;
        PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel23;
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android,ScriptingImplementation.Mono2x);
        PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android,false);
        PlayerSettings.SetGraphicsAPIs(BuildTarget.Android,new[]{UnityEngine.Rendering.GraphicsDeviceType.OpenGLES3});
        string file=Path.GetFullPath("PhoHo-Unity5.apk");
        string error=BuildPipeline.BuildPlayer(new[]{"Assets/Hanoi.unity"},file,BuildTarget.Android,BuildOptions.None);
        if(!String.IsNullOrEmpty(error)||!File.Exists(file))throw new Exception("Android build: "+error);
    }
}
