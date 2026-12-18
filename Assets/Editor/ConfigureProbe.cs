using System.Reflection;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public sealed class ConfigureProbe : IPreprocessBuildWithReport {
  public int callbackOrder => -999;
  public void OnPreprocessBuild(BuildReport report) { SetUpPipeline(); }
  static void SetUpPipeline() {
    const string rendererPath="Assets/ProbeRenderer.asset";
    const string pipelinePath="Assets/ProbeURP.asset";
    var renderer=AssetDatabase.LoadAssetAtPath<UniversalRendererData>(rendererPath);
    if(!renderer) {
      var method=typeof(UniversalRenderPipelineAsset).GetMethod("CreateRendererAsset", BindingFlags.Static|BindingFlags.NonPublic);
      if(method==null)throw new BuildFailedException("Expected URP 17 renderer factory not found");
      renderer=(UniversalRendererData)method.Invoke(null,new object[]{rendererPath,RendererType.UniversalRenderer,false,"Renderer"});
    }
    var pipeline=AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(pipelinePath);
    if(!pipeline) {
      pipeline=UniversalRenderPipelineAsset.Create(renderer);
      AssetDatabase.CreateAsset(pipeline,pipelinePath);
    }
    GraphicsSettings.defaultRenderPipeline=pipeline;
    QualitySettings.renderPipeline=pipeline;
    AssetDatabase.SaveAssets();
  }
  // Unity Build Automation's pre-export method. Also safe to run in the editor.
  public static void PreExport() {
    SetUpPipeline();
    PlayerSettings.productName="Unity Android Probe";
    PlayerSettings.bundleVersion="0.0.1";
    PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
    PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android,"org.gnezdovo.unity.probe");
    PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android,ScriptingImplementation.IL2CPP);
    PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;
    PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel26;
    EditorUserBuildSettings.buildAppBundle=false;
    PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android,false);
    PlayerSettings.SetGraphicsAPIs(BuildTarget.Android,new[]{GraphicsDeviceType.OpenGLES3});
    AssetDatabase.SaveAssets();
  }
}
