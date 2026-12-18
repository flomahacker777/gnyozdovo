using System.Collections.Generic;
using UnityEngine;

public sealed class DistrictSeasons : MonoBehaviour
{
    [System.Serializable]
    public struct Surface
    {
        public Renderer renderer;
        public Material summer;
        public Material winter;
    }

    public Surface[] surfaces;
    public GameObject[] foliage;
    public GameObject[] winterBranches;
    public Light[] lamps;
    public Renderer[] litPanes;
    public Color[] paneColors;
    public Material sky;
    public bool Winter { get; private set; }

    MaterialPropertyBlock block;
    int lightState = -1;

    public void ToggleWinter()
    {
        Winter = !Winter;
        foreach (var surface in surfaces)
            if (surface.renderer) surface.renderer.sharedMaterial = Winter ? surface.winter : surface.summer;
        foreach (var r in foliage) if (r) r.SetActive(!Winter);
        foreach (var r in winterBranches) if (r) r.SetActive(Winter);
    }

    public void Apply(float hour, bool rain, int quality, Light sun)
    {
        float elevation = Mathf.Sin((hour - 6f) * Mathf.PI / 12f);
        float day = Mathf.SmoothStep(0, 1, Mathf.InverseLerp(-.11f, .34f, elevation));
        float lowSun = Mathf.Clamp01(1f - Mathf.Abs(elevation) * 3f) * day;
        sun.transform.rotation = Quaternion.Euler(elevation * 48f, Mathf.Lerp(84, 265, hour / 24f), 0);
        sun.color = Color.Lerp(Color.white, new Color(1f, .69f, .43f), lowSun * .78f);
        sun.intensity = Mathf.Lerp(.018f, rain ? .48f : 1.15f, day);
        RenderSettings.ambientIntensity = Mathf.Lerp(.10f, .72f, day);
        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = Color.Lerp(new Color(.10f, .16f, .26f), new Color(.56f, .65f, .74f), day);
        RenderSettings.ambientEquatorColor = Color.Lerp(new Color(.055f, .083f, .14f), new Color(.35f, .41f, .47f), day);
        RenderSettings.ambientGroundColor = Color.Lerp(new Color(.029f, .039f, .063f), new Color(.23f, .22f, .18f), day);
        RenderSettings.fogColor = Color.Lerp(new Color(.035f, .060f, .10f), new Color(.60f, .66f, .72f), day);
        RenderSettings.fogDensity = rain ? .009f : (Winter ? .0055f : .0022f);
        if (sky)
        {
            sky.SetFloat("_Exposure", Mathf.Lerp(.045f, .62f, day));
            sky.SetColor("_Tint", Color.Lerp(new Color(.29f, .43f, .67f), new Color(.5f, .5f, .5f), day));
        }
        Shader.SetGlobalFloat("_Wetness", rain ? 1f : 0f);

        bool lightsOn = day < .38f;
        int state = lightsOn ? quality + 1 : 0;
        if (state == lightState) return;
        lightState = state;
        for (int i = 0; i < lamps.Length; i++)
            if (lamps[i]) lamps[i].enabled = lightsOn && (quality > 0 || i % 2 == 0);
        block ??= new MaterialPropertyBlock();
        for (int i = 0; i < litPanes.Length; i++)
        {
            var pane = litPanes[i];
            if (!pane) continue;
            pane.GetPropertyBlock(block);
            block.SetColor("_EmissionColor", lightsOn ? paneColors[i] : Color.black);
            pane.SetPropertyBlock(block);
        }
    }
}
