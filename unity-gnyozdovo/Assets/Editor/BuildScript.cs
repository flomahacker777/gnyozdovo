using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;
using UnityEngine.Rendering;
using System.IO;
public static class BuildScript {
 public static void PerformBuild(){
 EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Android,BuildTarget.Android);
 PlayerSettings.companyName="Gnezdovo";PlayerSettings.productName="Гнёздово";PlayerSettings.SetApplicationIdentifier(UnityEditor.Build.NamedBuildTarget.Android,"org.gnezdovo.unity");PlayerSettings.bundleVersion="0.1.0";PlayerSettings.Android.bundleVersionCode=1;
 PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Android,ScriptingImplementation.IL2CPP);PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel24;PlayerSettings.Android.targetSdkVersion=AndroidSdkVersions.AndroidApiLevel34;
 PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android,false);PlayerSettings.SetGraphicsAPIs(BuildTarget.Android,new[]{GraphicsDeviceType.Vulkan,GraphicsDeviceType.OpenGLES3});PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;PlayerSettings.Android.useCustomKeystore=false;
 EditorUserBuildSettings.androidBuildSystem=AndroidBuildSystem.Gradle;EditorUserBuildSettings.buildAppBundle=false;
 WorldBuilder.Generate();
 // CPU lightmapper is available on headless runners. GPU bake can be selected locally.
 if(System.Environment.GetEnvironmentVariable("GNEZDOVO_BAKE")=="1")WorldBuilder.Bake();
 Directory.CreateDirectory("build");var result=BuildPipeline.BuildPlayer(new BuildPlayerOptions{scenes=new[]{"Assets/Scenes/Gnezdovo.unity"},locationPathName="build/gnezdovo-debug.apk",target=BuildTarget.Android,options=BuildOptions.Development});
 if(result.summary.result!=BuildResult.Succeeded)throw new System.Exception("Android build failed: "+result.summary.result);
 }
}
public class MobileImport:AssetPostprocessor {
 void OnPreprocessTexture(){var t=(TextureImporter)assetImporter;t.mipmapEnabled=true;t.streamingMipmaps=true;t.maxTextureSize=1024;if(assetPath.EndsWith("_n.jpg"))t.textureType=TextureImporterType.NormalMap;if(assetPath.Contains("_arm")){t.sRGBTexture=false;}
 var settings=t.GetPlatformTextureSettings("Android");settings.overridden=true;settings.maxTextureSize=1024;settings.format=TextureImporterFormat.ASTC_6x6;t.SetPlatformTextureSettings(settings);}
 void OnPreprocessModel(){var m=(ModelImporter)assetImporter;m.materialImportMode=ModelImporterMaterialImportMode.ImportStandard;m.generateSecondaryUV=true;m.meshCompression=ModelImporterMeshCompression.Medium;m.isReadable=false;}
}
