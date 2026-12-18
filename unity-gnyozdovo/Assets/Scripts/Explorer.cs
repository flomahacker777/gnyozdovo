using UnityEngine;
public class Explorer:MonoBehaviour {
 public DistrictSeasons seasons; public Camera view; public CharacterController walker; public Samara car; public Light sun; public Material sky;
 public Transform[] chunks; public string[] addresses; public Vector3[] landmarks;
 Vector2 move,look,stickOrigin;int stick=-1,eye=-1;float yaw,pitch,clock=13,resolution=1,frames,elapsed;int quality=2;bool driving,photo,debug,night,rain,autoQuality=true;float rainLevel;Vector3 photoPos;
 void Start(){Screen.orientation=ScreenOrientation.LandscapeLeft; Application.targetFrameRate=60;ApplyQuality();}
 void Update(){
 float dt=Time.deltaTime;move=new Vector2(Input.GetAxisRaw("Horizontal"),Input.GetAxisRaw("Vertical")); look=Vector2.zero;
 foreach(var t in Input.touches){if(t.phase==TouchPhase.Began){if(t.position.x<Screen.width*.42f){stick=t.fingerId;stickOrigin=t.position;}else if(t.position.y<Screen.height*.72f)eye=t.fingerId;}if(t.fingerId==stick)move=Vector2.ClampMagnitude((t.position-stickOrigin)/90,1);if(t.fingerId==eye&&t.phase==TouchPhase.Moved)look=t.deltaPosition*.12f;if(t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled){if(t.fingerId==stick)stick=-1;if(t.fingerId==eye)eye=-1;}}
 if(Input.GetMouseButton(1))look=new Vector2(Input.GetAxis("Mouse X"),Input.GetAxis("Mouse Y"))*2;
 yaw+=look.x;pitch=Mathf.Clamp(pitch-look.y,-75,75);
 if(Input.GetKeyDown(KeyCode.E))Enter(); if(Input.GetKeyDown(KeyCode.F1))debug=!debug;
 if(photo){view.transform.rotation=Quaternion.Euler(pitch,yaw,0);view.transform.position+=view.transform.TransformDirection(move.x,0,move.y)*dt*6;}
 else if(driving){car.throttle=move.y;car.steer=move.x;car.brake=Input.GetKey(KeyCode.Space);var target=car.transform.position+Vector3.up*1.1f;if(car.cabin){view.transform.position=car.transform.TransformPoint(-.36f,1.16f,-.19f);view.transform.rotation=car.transform.rotation*Quaternion.Euler(pitch,yaw,0);}else{var rot=Quaternion.Euler(pitch+12,car.transform.eulerAngles.y+yaw,0);var dest=target+rot*new Vector3(0,1.2f,-6);if(Physics.Linecast(target,dest,out var hit,1,QueryTriggerInteraction.Ignore))dest=hit.point+hit.normal*.2f;view.transform.SetPositionAndRotation(dest,rot);}}
 else{transform.rotation=Quaternion.Euler(0,yaw,0);walker.Move((transform.TransformDirection(move.x,0,move.y)*(Input.GetKey(KeyCode.LeftShift)?5.6f:2.5f)+Vector3.down*2)*dt);view.transform.SetPositionAndRotation(transform.position+Vector3.up*(1.68f+.018f*Mathf.Sin(Time.time*11)*move.magnitude),Quaternion.Euler(pitch,yaw,0));}
 if(Input.GetKeyDown(KeyCode.C))car.cabin=!car.cabin;
 if(!photo)clock=(clock+dt/120)%24;
 night=clock<6||clock>20;
 if(seasons)seasons.Apply(clock,rain,quality,sun);
 if(seasons&&Input.GetKeyDown(KeyCode.F2))seasons.ToggleWinter();
 car.Lamps(night); foreach(var c in chunks)if(c)c.gameObject.SetActive(Vector3.Distance(c.position,view.transform.position)<(quality==0?240:440));
 frames++;elapsed+=dt;if(elapsed>3){float fps=frames/elapsed;if(autoQuality&&fps<27&&quality>0){quality--;ApplyQuality();}frames=elapsed=0;}
 }
 void Enter(){if(photo)return;if(driving){var p=car.transform.TransformPoint(-1.6f,.2f,0);if(Physics.Raycast(p+Vector3.up*5,Vector3.down,out var h,12))p.y=h.point.y+.1f;transform.position=p;walker.enabled=true;car.throttle=0;}else if(Vector3.Distance(transform.position,car.transform.position)<5){walker.enabled=false;yaw=0;}else return;driving=!driving;}
 void ApplyQuality(){QualitySettings.SetQualityLevel(Mathf.Min(quality,QualitySettings.names.Length-1),true);QualitySettings.shadowDistance=new[]{25,45,75,120}[quality];QualitySettings.lodBias=new[]{.5f,.8f,1.2f,2f}[quality];QualitySettings.globalTextureMipmapLimit=quality==0?1:0;var pipe=UnityEngine.Rendering.GraphicsSettings.currentRenderPipeline as UnityEngine.Rendering.Universal.UniversalRenderPipelineAsset;if(pipe){pipe.renderScale=new[]{.65f,.8f,.9f,1f}[quality];pipe.msaaSampleCount=quality>1?4:2;}}
 void OnGUI(){float s=Screen.height/720f;GUI.matrix=Matrix4x4.Scale(new Vector3(s,s,1));float w=Screen.width/s;
 if(GUI.Button(new Rect(w-150,15,140,45),"Сесть / выйти"))Enter();if(GUI.Button(new Rect(w-150,65,140,45),"Камера"))car.cabin=!car.cabin;
 if(GUI.Button(new Rect(w-150,115,140,45),new[]{"Low","Medium","High","Ultra"}[quality])){autoQuality=false;quality=(quality+1)%4;ApplyQuality();}
 if(GUI.Button(new Rect(w-150,165,140,45),"Дождь"))rain=!rain;
 if(GUI.Button(new Rect(w-150,215,140,45),"Фото")){photo=!photo;car.body.isKinematic=photo;}
 if(seasons&&GUI.Button(new Rect(w-150,265,140,38),seasons.Winter?"Зима ON":"Зима OFF"))seasons.ToggleWinter();
 if(photo&&GUI.Button(new Rect(w-150,355,140,40),"Сумерки"))clock=18.9f;
 if(photo){clock=GUI.HorizontalSlider(new Rect(w-270,312,110,25),clock,0,24);if(GUI.Button(new Rect(w-150,315,140,45),"Снимок 4K"))ScreenCapture.CaptureScreenshot(System.IO.Path.Combine(Application.persistentDataPath,"Gnezdovo-"+System.DateTime.Now.Ticks+".png"),Mathf.Max(1,Mathf.CeilToInt(3840f/Screen.width)));}
 GUI.Label(new Rect(15,15,180,30),driving?Mathf.Round(car.body.linearVelocity.magnitude*3.6f)+" км/ч":"Гнёздово");
 if(debug){for(int i=0;i<addresses.Length;i++){var p=view.WorldToScreenPoint(landmarks[i]);if(p.z>0)GUI.Label(new Rect(p.x/s,(Screen.height-p.y)/s,210,25),addresses[i]);}}
 }
}
