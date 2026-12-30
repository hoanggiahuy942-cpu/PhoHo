using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class AndroidBuild
{
    [MenuItem("Pho Ho/Build Android APK")]
    public static void PerformBuild()
    {
        if(EditorUserBuildSettings.activeBuildTarget!=BuildTarget.Android)
            throw new InvalidOperationException("Switch the active build profile to Android first.");
        if(!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())return;
        PhoHo.Editor.MobilePipeline.Configure();
        string path=File.Exists(PhoHo.Editor.CityBake.ScenePath)?PhoHo.Editor.CityBake.ScenePath:"Assets/PhoHo.unity";
        if(!File.Exists(path))
        {
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            if(!EditorSceneManager.SaveScene(scene,path))throw new IOException(path);
        }
        var target=NamedBuildTarget.Android;
        PlayerSettings.bundleVersion="0.7";
        PlayerSettings.Android.bundleVersionCode=7;
        PlayerSettings.productName="Phố Hồ";
        PlayerSettings.companyName="Pho Ho";
        PlayerSettings.SetApplicationIdentifier(target,"vn.phoho.unity");
        PlayerSettings.SetScriptingBackend(target,ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64 | AndroidArchitecture.ARMv7;
        PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel30;
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
        EditorUserBuildSettings.buildAppBundle=false;
        Directory.CreateDirectory("build/Android");
        var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions {
            scenes=new[]{path}, target=BuildTarget.Android,
            locationPathName="build/Android/PhoHo-Unity.apk",
            options=BuildOptions.None
        });
        if(report.summary.result!=BuildResult.Succeeded)throw new BuildFailedException(report.summary.result.ToString());
    }
}
