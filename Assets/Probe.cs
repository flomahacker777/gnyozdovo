using UnityEngine;
public sealed class Probe : MonoBehaviour {
  GameObject spindle;
  [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
  static void StartProbe() { new GameObject("Android Test").AddComponent<Probe>(); }
  void Start() {
    var camera = new GameObject("Camera").AddComponent<Camera>();
    camera.transform.position = new Vector3(3, 2, -4);
    camera.transform.LookAt(new Vector3(0, .3f, 0));
    camera.clearFlags = CameraClearFlags.SolidColor;
    camera.backgroundColor = new Color(.09f,.12f,.16f);
    var sun = new GameObject("Sun").AddComponent<Light>();
    sun.type = LightType.Directional;
    sun.intensity = 1.6f;
    sun.transform.rotation = Quaternion.Euler(48,-45,0);
    spindle = GameObject.CreatePrimitive(PrimitiveType.Cube);
    spindle.transform.position = Vector3.up*.45f;
    var floor = GameObject.CreatePrimitive(PrimitiveType.Plane);
    floor.transform.localScale = Vector3.one*.5f;
    var shader = Shader.Find("Universal Render Pipeline/Lit");
    if (shader) {
      var m = new Material(shader);
      m.SetColor("_BaseColor", new Color(.10f,.45f,.69f));
      spindle.GetComponent<Renderer>().sharedMaterial = m;
      var p = new Material(shader);
      p.SetColor("_BaseColor", new Color(.23f,.27f,.32f));
      floor.GetComponent<Renderer>().sharedMaterial = p;
    }
  }
  void Update() { if(spindle) spindle.transform.Rotate(0,Time.deltaTime*39f,0); }
  void OnGUI() {
    var style=new GUIStyle(GUI.skin.label);
    style.fontSize=Mathf.Clamp(Screen.height/15,14,44);
    GUI.Label(new Rect(22,18,Screen.width-30,65), "Unity / Android build probe",style);
  }
}
