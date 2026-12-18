using UnityEngine;
public class Samara:MonoBehaviour {
 public Rigidbody body;public WheelCollider[] wheels;public Transform[] rims;public Light[] lamps;public AudioSource engine;public float throttle,steer;public bool brake,cabin;
 void FixedUpdate(){float speed=body.linearVelocity.magnitude;for(int i=0;i<wheels.Length;i++){var w=wheels[i];w.motorTorque=i<2?throttle*310/(1+speed*.04f):0;w.brakeTorque=brake?1800:(Mathf.Abs(throttle)<.03f?32:0);w.steerAngle=i<2?steer*29/(1+speed*.055f):0;w.GetWorldPose(out var p,out var q);if(rims[i])rims[i].SetPositionAndRotation(p,q*Quaternion.Euler(0,0,90));}if(engine){engine.pitch=.65f+speed*.07f+Mathf.Abs(throttle)*.28f;engine.volume=.12f+Mathf.Abs(throttle)*.16f;}}
 public void Lamps(bool active){foreach(var l in lamps)l.enabled=active;}
}
