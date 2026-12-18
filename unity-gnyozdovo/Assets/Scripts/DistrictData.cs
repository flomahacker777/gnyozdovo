using UnityEngine;
using Newtonsoft.Json.Linq;
using System.IO;
public sealed class DistrictData {
 public JObject Map, Notes, Meta; public short[] Heights;
 public DistrictData(string folder) {
 Map=JObject.Parse(File.ReadAllText(Path.Combine(folder,"map.json"))); Notes=JObject.Parse(File.ReadAllText(Path.Combine(folder,"district_notes.json"))); Meta=JObject.Parse(File.ReadAllText(Path.Combine(folder,"relief.json")));
 var bytes=File.ReadAllBytes(Path.Combine(folder,"relief.raw")); Heights=new short[bytes.Length/2];System.Buffer.BlockCopy(bytes,0,Heights,0,bytes.Length);
 }
 public float Height(float x,float z) {
 int w=(int)Meta["width"],h=(int)Meta["height"];float u=Mathf.Clamp(x-(float)Meta["x"],0,w-1.001f),v=Mathf.Clamp(-z-(float)Meta["z"],0,h-1.001f);
 int a=(int)v*w+(int)u;u-=Mathf.Floor(u);v-=Mathf.Floor(v);
 return .001f*(u+v<=1? Heights[a]*(1-u-v)+Heights[a+1]*u+Heights[a+w]*v:Heights[a+w+1]*(u+v-1)+Heights[a+1]*(1-v)+Heights[a+w]*(1-u));
 }
 public static Vector3 Point(JToken p,float y=0)=>new Vector3((float)p[0],y,-(float)p[1]);
}
