using System.Collections.Generic;
using System.Linq;
using UnityEditor;
using UnityEngine;

public static partial class WorldBuilder
{
    static readonly List<GameObject> seasonFoliage = new();
    static readonly List<GameObject> seasonBranches = new();
    static readonly List<Light> eveningLights = new();
    static readonly List<Renderer> eveningPanes = new();
    static readonly List<Color> eveningColors = new();

    static void ResetSeasonObjects()
    {
        seasonFoliage.Clear();
        seasonBranches.Clear();
        eveningLights.Clear();
        eveningPanes.Clear();
        eveningColors.Clear();
    }

    static void RegisterWinterTree(Transform root, GameObject summerTree)
    {
        seasonFoliage.Add(summerTree);
        var winterRoot = NewDetail(root, "Leafless winter crown");
        var branches = Model("tree", root.position, summerTree.transform.rotation, summerTree.transform.localScale, winterRoot.transform);
        var lod = winterRoot.AddComponent<LODGroup>();
        lod.SetLODs(new[] { new LOD(.017f, branches.GetComponentsInChildren<Renderer>()) });
        lod.RecalculateBounds();
        winterRoot.SetActive(false);
        seasonBranches.Add(winterRoot);
    }

    static DistrictSeasons CreateSeasons(Material sky)
    {
        var config = NewDetail(world, "Seasons and exterior lighting").AddComponent<DistrictSeasons>();
        var surfaces = new List<DistrictSeasons.Surface>();
        var variants = new Dictionary<(Material, bool), Material>();
        var shader = Shader.Find("Gnezdovo/Snow Surface");
        if (!shader) throw new System.InvalidOperationException("The Gnezdovo snow surface shader is missing.");
        foreach (var renderer in world.GetComponentsInChildren<MeshRenderer>())
        {
            var filter = renderer.GetComponent<MeshFilter>();
            if (!filter || !filter.sharedMesh) continue;
            var mesh = filter.sharedMesh;
            string asset = AssetDatabase.GetAssetPath(mesh);
            if (!asset.StartsWith("Assets/Generated/")) continue;
            string key = System.IO.Path.GetFileNameWithoutExtension(asset);
            bool road = key.StartsWith("road");
            bool roof = key.StartsWith("roof") && (key == "roof18" || key == "roof19");
            if (!road && !roof && !key.StartsWith("terrain_") && key != "mikei_forecourt" &&
                key != "library_walk" && key != "minsk_courtyard_walk") continue;
            var summer = renderer.sharedMaterial;
            bool ruts = road && !renderer.name.Contains("sidewalk") && !renderer.name.Contains("path") &&
                        !renderer.name.Contains("footway");
            if (!variants.TryGetValue((summer, ruts), out var winter))
            {
                winter = new Material(shader);
                winter.name = "Snow " + summer.name + (ruts ? " with ruts" : "");
                winter.SetTexture("_BaseMap", summer.GetTexture("_BaseMap"));
                winter.SetFloat("_PackedRoad", ruts ? 1f : 0f);
                AssetDatabase.CreateAsset(winter, "Assets/Generated/snow_" + variants.Count + ".mat");
                variants.Add((summer, ruts), winter);
            }
            surfaces.Add(new DistrictSeasons.Surface { renderer = renderer, summer = summer, winter = winter });
        }
        config.sky = sky;
        config.surfaces = surfaces.ToArray();
        config.foliage = seasonFoliage.ToArray();
        config.winterBranches = seasonBranches.ToArray();
        config.lamps = eveningLights.ToArray();
        config.litPanes = eveningPanes.ToArray();
        config.paneColors = eveningColors.ToArray();
        return config;
    }

    static void NightPane(Renderer renderer, Color light)
    {
        var material = renderer.sharedMaterial;
        material.EnableKeyword("_EMISSION");
        material.SetColor("_EmissionColor", Color.black);
        eveningPanes.Add(renderer);
        eveningColors.Add(light);
    }

    static void Fixture(Transform parent, string name, Vector3 p, Vector3 aim, Color color,
                        float range, float intensity, float angle)
    {
        var bulb = Block(parent, name + " diffuser", p, Quaternion.LookRotation(aim),
                         new Vector3(.20f, .22f, .08f), Mat("light_diffuser", new Color(.59f,.61f,.58f)));
        NightPane(bulb.GetComponent<Renderer>(), color * 3.2f);
        var light = NewDetail(parent, name).AddComponent<Light>();
        light.type = LightType.Spot;
        light.transform.SetPositionAndRotation(p + aim.normalized * .065f, Quaternion.LookRotation(aim));
        light.color = color;
        light.range = range;
        light.intensity = intensity;
        light.spotAngle = angle;
        light.enabled = false;
        eveningLights.Add(light);
    }
}
