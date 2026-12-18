using System.Collections.Generic;
using System.Linq;
using Newtonsoft.Json.Linq;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

public static partial class WorldBuilder
{
    static bool IsMinsk(string address) => address == "Минская улица 13" || address == "Минская улица 13А";

    static Vector3 Outward(Vector3[] contour, int edge)
    {
        float area = 0;
        for (int i = 0; i < contour.Length - 1; i++)
            area += contour[i].x * contour[i + 1].z - contour[i + 1].x * contour[i].z;
        return Vector3.Cross(contour[edge + 1] - contour[edge], Vector3.up).normalized * (area > 0 ? -1 : 1);
    }

    static void House(JObject house, int id)
    {
        float baseY = (float)d.Meta["pads"][id];
        var outline = house["p"].Select(p => DistrictData.Point(p, baseY)).ToArray();
        var center = outline.Take(outline.Length - 1).Aggregate(Vector3.zero, (a, b) => a + b) / (outline.Length - 1);
        string address = (string)house["name"];
        bool library = (string)house["kind"] == "library";
        bool shop = address == "улица Щорса 1";
        bool minsk = IsMinsk(address);
        string label = library ? "Детская библиотека № 3" : address;
        names.Add(label);
        labels.Add(center + Vector3.up * 5);
        var flat = new Vector2(center.x, center.z);
        bool inArea = flat.magnitude < 58 || Vector2.Distance(flat, new Vector2(46, -176)) < 45;
        if (!inArea && !shop && !library) return;

        int floors = (int)house["n"];
        float height = floors * 3f + (shop ? .8f : 0);
        var root = new GameObject(label).transform;
        root.SetParent(Chunk(center));
        var wall = minsk
            ? address.EndsWith("А")
                ? Mat("minsk13a_plaster", new Color(.93f, .8f, .59f), "worn_plaster_wall")
                : Mat("red_brick_plaster_patch_02", Color.white)
            : shop ? Mat("yellow_bricks", Color.white)
            : library ? Mat("library_render", new Color(.82f, .61f, .59f), "worn_plaster_wall")
            : Mat("concrete_panels", Color.white);

        var verts = new List<Vector3>();
        var uvs = new List<Vector2>();
        var tris = new List<int>();
        for (int i = 0; i < outline.Length - 1; i++)
        {
            var a = outline[i];
            var b = outline[i + 1];
            float length = Vector3.Distance(a, b);
            if (length < .1f) continue;
            var outward = Outward(outline, i);
            var baseline = a - Vector3.up * .32f;
            AddFace(verts, uvs, tris, baseline, b - Vector3.up * .32f, a + Vector3.up * height, b + Vector3.up * height, outward, 2.5f);
            var facing = Quaternion.LookRotation(outward);

            if ((shop && i == 1) || (library && i == 1))
                Storefront(root, a, b, outward, shop);
            if (library) continue;

            int axes = minsk ? (length > 15 ? (address.EndsWith("А") ? 5 : 6) : 2)
                : Mathf.Clamp(Mathf.RoundToInt(length / 3), 1, 25);
            bool corner = minsk && length < 15;
            for (int f = shop && i == 1 ? 1 : 0; f < floors; f++)
            {
                for (int j = 0; j < axes; j++)
                {
                    var p = Vector3.Lerp(a, b, (j + .5f) / axes) + outward * .12f;
                    bool entrance = f == 0 && !shop && i == 2 && j == axes / 2 && length > 15;
                    if (entrance)
                    {
                        Model("entry", p, facing, new Vector3(.84f, .87f, .7f), root);
                        Block(root, "Landing", p + outward * .42f + Vector3.up * .12f,
                              facing, new Vector3(1.7f, .24f, 1.15f), Mat("worn_concrete_floor", Color.white));
                        continue;
                    }
                    p.y += f * 3f + .72f + (shop && i == 1 ? .9f : 0);
                    Model(corner || minsk ? "frame" : "wide", p, facing,
                          new Vector3(minsk ? 1.02f : .71f, .69f, .55f), root);
                    if (shop && i == 1 && f >= 2 && j % 3 == 1)
                    {
                        bool glazed = (j * 5 + f) % 4 != 0;
                        var trim = (j + f) % 5 == 0 ? new Color(.43f, .58f, .51f) : new Color(.78f, .79f, .74f);
                        var metal = Mat("balcony_metal_" + ColorUtility.ToHtmlStringRGB(trim), trim, "rusty_corrugated_iron");
                        Block(root, "Balcony slab", p + outward * .56f - Vector3.up * .18f,
                              facing, new Vector3(1.85f, .16f, 1.10f), Mat("worn_concrete_floor", Color.white));
                        Block(root, "Balcony cladding", p + outward * 1.03f + Vector3.up * .27f,
                              facing, new Vector3(1.8f, .81f, .09f), metal);
                        if (glazed)
                        {
                            var frameMaterial = Mat("storefront_aluminium", new Color(.69f, .70f, .66f));
                            var pane = Block(root, "Balcony glazing", p + outward * 1.03f + Vector3.up * 1.19f,
                                 facing, new Vector3(1.72f, 1.05f, .044f), Mat("dark_glass", new Color(.16f, .20f, .22f)));
                            if ((j * 3 + f) % 7 == 0)
                                NightPane(pane.GetComponent<Renderer>(), new Color(1f, .61f, .25f) * .63f);
                            var sideways = facing * Vector3.right;
                            for (int k = 0; k < 5; k++)
                                Block(root, "Glazing frame", p + outward * 1.064f + sideways * ((k - 2) * .435f) + Vector3.up * 1.19f,
                                      facing, new Vector3(.038f, 1.11f, .042f), frameMaterial);
                            foreach (int side in new[] { -1, 1 })
                                Block(root, "Balcony return", p + outward * .57f + sideways * (side * .89f) + Vector3.up * .39f,
                                      facing, new Vector3(.08f, .96f, .98f), metal);
                        }
                    }
                }
            }
        }
        var walls = new GameObject("OSM facade mesh");
        walls.transform.SetParent(root);
        SaveMesh(walls, new Mesh { vertices = verts.ToArray(), uv = uvs.ToArray(), triangles = tris.ToArray() }, wall, "walls" + id);

        if (minsk && outline.Length == 5) HipRoof(root, outline, height, id, address == "Минская улица 13");
        else FlatRoof(root, outline, center, height, id);
        if (minsk)
        {
            var outward = Outward(outline, 1);
            var midpoint = (outline[1] + outline[2]) * .5f;
            Sign(root, midpoint + outward * .22f + Vector3.up * 2.98f, outward,
                 address.EndsWith("А") ? "МИНСКАЯ 13А" : "МИНСКАЯ 13", .17f, new Color(.14f, .29f, .48f), Color.white, 1.7f);
            if (address == "Минская улица 13") PlaceMinskDishes(root, outline);
            var side = Outward(outline, 2);
            var p = (outline[2] + outline[3]) * .5f + side * .14f + Vector3.up * 3.28f;
            Pipe(root, p - (outline[3] - outline[2]) * .49f, p + (outline[3] - outline[2]) * .49f,
                 .065f, Mat("gas_ochre", new Color(.79f, .59f, .19f)));
        }
    }

    static void PlaceMinskDishes(Transform root, Vector3[] outline)
    {
        var corner = outline[1];
        var outward = Outward(outline, 1);
        var along = (outline[2] - corner).normalized;
        var grey = Mat("satellite_grey", new Color(.56f, .56f, .52f));
        for (int i = 0; i < 4; i++)
        {
            var location = corner + along * (i == 3 ? 1.57f : .45f) +
                           Vector3.up * (i == 3 ? 4.28f : 5.41f - i * .80f) + outward * .20f;
            var facing = (outward + Vector3.up * .32f).normalized;
            var dish = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            dish.name = "Satellite reflector";
            dish.transform.SetParent(root);
            dish.transform.SetPositionAndRotation(location, Quaternion.LookRotation(facing));
            dish.transform.localScale = new Vector3(.66f,.73f,.078f);
            Object.DestroyImmediate(dish.GetComponent<Collider>());
            dish.GetComponent<MeshRenderer>().sharedMaterial = grey;
            dish.isStatic = true;
            Block(root,"Receiver arm",location+facing*.16f-Vector3.up*.20f,
                  Quaternion.LookRotation(facing),new Vector3(.028f,.03f,.38f),grey);
        }
    }

    static void AddFace(List<Vector3> v, List<Vector2> uv, List<int> triangles,
                        Vector3 a, Vector3 b, Vector3 c, Vector3 e, Vector3 normal, float tile)
    {
        int start = v.Count;
        v.AddRange(new[] { a, b, c, e });
        var uAxis = (b - a).normalized;
        var vAxis = Vector3.Cross(normal, uAxis).normalized;
        foreach (var p in new[] { a, b, c, e })
            uv.Add(new Vector2(Vector3.Dot(p - a, uAxis), Vector3.Dot(p - a, vAxis)) / tile);
        bool forward = Vector3.Dot(Vector3.Cross(b - a, c - a), normal) > 0;
        triangles.AddRange(forward
            ? new[] { start, start + 1, start + 2, start + 1, start + 3, start + 2 }
            : new[] { start, start + 2, start + 1, start + 1, start + 2, start + 3 });
    }

    static GameObject Block(Transform parent, string label, Vector3 p, Quaternion q, Vector3 size, Material material)
    {
        var o = GameObject.CreatePrimitive(PrimitiveType.Cube);
        o.name = label;
        o.transform.SetParent(parent);
        o.transform.SetPositionAndRotation(p, q);
        o.transform.localScale = size;
        Object.DestroyImmediate(o.GetComponent<BoxCollider>());
        o.GetComponent<MeshRenderer>().sharedMaterial = material;
        o.isStatic = true;
        return o;
    }

    static void HipRoof(Transform root, Vector3[] p, float height, int id, bool chimney)
    {
        int longest = Enumerable.Range(0, 4).OrderByDescending(i => (p[i + 1] - p[i]).sqrMagnitude).First();
        var a = p[longest];
        var b = p[(longest + 1) % 4];
        var c = p[(longest + 2) % 4];
        var e = p[(longest + 3) % 4];
        var middle = (a + b + c + e) * .25f;
        var axis = (b - a).normalized;
        var uplift = Vector3.up * height;
        var ridge = Vector3.up * 1.7f;
        var end1 = (a + e) * .5f + axis * 3.8f + uplift + ridge;
        var end2 = (b + c) * .5f - axis * 3.8f + uplift + ridge;
        Vector3 Eave(Vector3 x) => x + (x - middle).normalized * .37f + uplift;
        var v = new List<Vector3>();
        var uv = new List<Vector2>();
        var t = new List<int>();
        AddFace(v, uv, t, Eave(a), Eave(b), end1, end2, Vector3.up, 2f);
        AddFace(v, uv, t, Eave(c), Eave(e), end2, end1, Vector3.up, 2f);
        AddTriangle(v, uv, t, Eave(e), Eave(a), end1);
        AddTriangle(v, uv, t, Eave(b), Eave(c), end2);
        var material = Mat("burgundy_roof", new Color(.52f, .20f, .24f), "rusty_corrugated_iron");
        SaveMesh(NewDetail(root, "Hipped metal roof"), new Mesh { vertices = v.ToArray(), uv = uv.ToArray(), triangles = t.ToArray() }, material, "roof" + id);
        if (chimney)
        {
            Block(root, "Chimney", end1 + Vector3.up * .34f, Quaternion.LookRotation(axis), new Vector3(.55f, 1.26f, .65f), material);
            var dormer = end2 + Vector3.up * .22f;
            var outward = Outward(p, longest);
            Block(root, "Dormer", dormer, Quaternion.LookRotation(outward), new Vector3(1.28f, .82f, .95f), material);
            Block(root, "Dormer window", dormer + outward * .49f, Quaternion.LookRotation(outward),
                  new Vector3(.43f, .47f, .035f), Mat("dark_glass", new Color(.16f, .20f, .22f)));
        }
    }

    static GameObject NewDetail(Transform root, string name)
    {
        var o = new GameObject(name);
        o.transform.SetParent(root);
        return o;
    }

    static void AddTriangle(List<Vector3> v, List<Vector2> uv, List<int> t, Vector3 a, Vector3 b, Vector3 c)
    {
        int i = v.Count;
        v.AddRange(new[] { a, b, c });
        foreach (var p in new[] { a, b, c }) uv.Add(new Vector2(p.x, p.z) * .5f);
        t.AddRange(Vector3.Cross(b - a, c - a).y > 0 ? new[] { i, i + 1, i + 2 } : new[] { i, i + 2, i + 1 });
    }

    static void FlatRoof(Transform root, Vector3[] points, Vector3 center, float height, int id)
    {
        var v = new List<Vector3>();
        var uv = new List<Vector2>();
        var t = new List<int>();
        var lift = Vector3.up * height;
        for (int i = 0; i < points.Length - 1; i++)
            AddTriangle(v, uv, t, points[i] + lift, points[i + 1] + lift, center + lift);
        SaveMesh(NewDetail(root, "Flat roof"), new Mesh { vertices = v.ToArray(), uv = uv.ToArray(), triangles = t.ToArray() },
                 Mat("worn_concrete_floor", new Color(.66f, .68f, .67f)), "roof" + id);
    }

    static void Storefront(Transform root, Vector3 a, Vector3 b, Vector3 outward, bool shop)
    {
        float length = Vector3.Distance(a, b);
        var along = (b - a).normalized;
        var q = Quaternion.LookRotation(outward);
        float start = shop ? 7 : .35f;
        float end = shop ? length - 8 : length - .35f;
        float depth = shop ? 2.6f : .45f;
        Vector3 At(float x, float y, float z) => a + along * x + Vector3.up * y + outward * z;
        var fascia = shop ? Mat("shop_fascia", new Color(.57f, .22f, .27f), "rusty_corrugated_iron")
                         : Mat("library_render", new Color(.82f, .61f, .59f), "worn_plaster_wall");
        var glass = Mat("dark_glass", new Color(.16f, .20f, .22f));
        glass.SetFloat("_Smoothness", .83f);
        glass.SetFloat("_Metallic", .41f);
        var mullion = Mat("storefront_aluminium", new Color(.69f, .70f, .66f));
        float middle = (start + end) / 2;
        float top = shop ? 3.94f : 2.81f;
        var body = Block(root, "Storefront volume", At(middle, top * .5f, depth * .5f), q,
                         new Vector3(end - start, top, depth), fascia);
        body.AddComponent<BoxCollider>();
        Block(root, "Weathered fascia", At(middle, top - .24f, depth + .10f), q,
              new Vector3(end - start + .16f, .6f, .19f), fascia);
        int bays = Mathf.RoundToInt((end - start) / (shop ? 1.65f : 1.75f));
        float bay = (end - start) / bays;
        float sill = shop ? .81f : .52f;
        float head = top - .59f;
        int door = shop ? bays - 3 : bays - 1;
        for (int i = 0; i < bays; i++)
        {
            float x = start + (i + .5f) * bay;
            bool entry = i == door;
            float bottom = entry ? .08f : sill;
            var glazing = Block(root, entry ? "Glazed entrance" : "Glazed bay",
                  At(x, (bottom + head) * .5f, depth + .04f), q,
                  new Vector3(bay - .05f, head - bottom, .05f), glass);
            if (!shop && (i == door || i == door - 1))
                NightPane(glazing.GetComponent<Renderer>(), new Color(.63f, .86f, .82f) * .70f);
            if (!shop)
                Block(root, "Transom bar", At(x, head - .37f, depth + .08f), q,
                      new Vector3(bay, .047f, .054f), mullion);
            Block(root, "Mullion", At(x - bay * .5f, (bottom + head) * .5f, depth + .074f), q,
                  new Vector3(.055f, head - bottom, .06f), mullion);
            if (entry)
                Block(root, "Handle", At(x + .22f, 1.05f, depth + .093f), q, new Vector3(.055f, .27f, .07f), mullion);
        }
        Block(root, "Threshold band", At(middle, sill, depth + .065f), q,
              new Vector3(end - start, .045f, .038f), mullion);
        var entryPoint = At(start + (door + .5f) * bay, .08f, depth + .49f);
        Block(root, "Entrance landing", entryPoint, q, new Vector3(2f, .20f, 1.02f),
              Mat("worn_concrete_floor", Color.white)).AddComponent<BoxCollider>();

        if (shop)
        {
            foreach (float x in new[] { start + 5.3f, end - 7.4f })
                Sign(root, At(x, top - .22f, depth + .23f), outward, "МИКЕЙ", .38f, new Color(.88f, .85f, .78f), new Color(.59f, .14f, .22f), 4.7f);
            Sign(root, At(middle - 2f, top - .22f, depth + .218f), outward,
                 "У Н И В Е Р С А М", .25f, new Color(.53f, .20f, .24f), Color.white, 13f);
            for (int i = 0; i < 4; i++)
                Block(root, "Air-conditioning exterior unit", At(middle - 4.3f + i * .69f, head - .30f, depth + .22f), q,
                      new Vector3(.62f, .46f, .33f), mullion);
            var curb = entryPoint - along * 4.7f;
            curb.y = d.Height(curb.x, curb.z) + .035f;
            SurfaceStrip(root, curb, entryPoint + Vector3.up * .10f, 1.25f, Mat("worn_concrete_floor", Color.white), "shop_ramp", false);
        }
        else
        {
            Sign(root, At(middle - 1.2f, top + .06f, depth + .16f), outward,
                 "Б И Б Л И О Т Е К А", .32f, new Color(.39f, .39f, .36f), new Color(.77f,.76f,.69f), 7.4f);
            Fixture(root, "Library entrance light", At(start + (door + .5f) * bay, head + .13f, depth + .15f),
                    (outward * .24f + Vector3.down).normalized, new Color(.71f,.89f,1f), 6f, 1.6f, 104f);
        }
    }

    static void Sign(Transform root, Vector3 p, Vector3 outward, string label, float size,
                     Color background, Color letters, float width)
    {
        var q = Quaternion.LookRotation(outward);
        Block(root, "Sign backing", p, q, new Vector3(width, size * 1.65f, .05f),
              Mat("sign_" + ColorUtility.ToHtmlStringRGB(background), background));
        var text = NewDetail(root, label).AddComponent<TextMesh>();
        text.font = AssetDatabase.LoadAssetAtPath<Font>("Assets/Art/Signs/DejaVuSans-Bold.ttf");
        text.GetComponent<MeshRenderer>().sharedMaterial = text.font.material;
        text.transform.SetPositionAndRotation(p + outward * .032f, Quaternion.LookRotation(-outward));
        text.fontSize = 64;
        text.characterSize = size * .15f;
        text.anchor = TextAnchor.MiddleCenter;
        text.alignment = TextAlignment.Center;
        text.color = letters;
        text.text = label;
    }

    static void Pipe(Transform root, Vector3 a, Vector3 b, float diameter, Material material = null)
    {
        // The imported Poly Haven segment runs along Z and is centred horizontally at ground level.
        var q = Quaternion.LookRotation(b - a);
        var model = Model("pipe", (a + b) * .5f - q * Vector3.up * (diameter * .5f),
                          q, new Vector3(diameter / .1f, diameter / .1f, Vector3.Distance(a, b) / 1.4f), root);
        if (!material) return;
        foreach (var renderer in model.GetComponentsInChildren<MeshRenderer>())
            renderer.sharedMaterials = renderer.sharedMaterials.Select(_ => material).ToArray();
    }

    static bool OnPriorityPaving(Vector3 p)
    {
        float frontage = -p.z - .298f * p.x;
        return p.x > -19 && p.x < 52 && frontage > 191 && frontage < 211;
    }

    static Vector3 Ground(float x, float south) => new Vector3(x, d.Height(x, -south), -south);

    static void SurfaceStrip(Transform root, Vector3 a, Vector3 b, float width, Material material, string id, bool drape)
    {
        var side = Vector3.Cross(Vector3.up, (b - a).normalized) * width * .5f;
        var v = new List<Vector3>();
        var uv = new List<Vector2>();
        var t = new List<int>();
        int spans = Mathf.Max(1, Mathf.CeilToInt(Vector3.Distance(a, b)));
        int columns = Mathf.Max(1, Mathf.CeilToInt(width));
        for (int j = 0; j <= spans; j++)
        for (int i = 0; i <= columns; i++)
        {
            var p = Vector3.Lerp(a, b, j / (float)spans) + side * (i * 2f / columns - 1);
            if (drape) p.y = d.Height(p.x, p.z) + .08f;
            v.Add(p);
            uv.Add(new Vector2(p.x, p.z) / 2.4f);
            int k = v.Count - 1;
            if (j > 0 && i > 0) t.AddRange(new[] { k-columns-2, k-1, k-columns-1, k-columns-1, k-1, k });
        }
        SaveMesh(NewDetail(root, id), new Mesh { vertices = v.ToArray(), uv = uv.ToArray(), triangles = t.ToArray() }, material, id);
    }

    static void PlaceLibraryStreet()
    {
        var shop = Chunk(Ground(18, 211));
        var library = Chunk(Ground(42, 184));
        var yard = Chunk(Ground(-7, 14));
        var asphalt = Mat("worn_asphalt", Color.white);
        var walk = Mat("worn_concrete_floor", Color.white);
        SurfaceStrip(shop, Ground(-15, 196.1f), Ground(49, 215.2f), 10.1f, asphalt, "mikei_forecourt", true);
        SurfaceStrip(library, Ground(32, 191), Ground(39, 167), 2.1f, walk, "library_walk", true);
        SurfaceStrip(yard, Ground(-7, 12), Ground(-12, 24), 1.15f, walk, "minsk_courtyard_walk", true);

        // The low yellow rail is on the footpath side of the courtyard.
        var rail = Ground(-12.2f, 15.65f);
        var yellow = Mat("courtyard_railing", new Color(.78f, .57f, .19f));
        var railDirection = new Vector3(1, 0, -.26f).normalized;
        var railFacing = Quaternion.LookRotation(Vector3.Cross(railDirection, Vector3.up));
        Block(yard, "Yellow handrail", rail + Vector3.up * .74f, railFacing,
              new Vector3(2.2f, .055f, .055f), yellow);
        for (int i = 0; i < 13; i++)
        {
            var p = rail + railDirection * (i * .17f - 1.02f);
            float bottom = d.Height(p.x, p.z);
            float top = rail.y + .74f;
            p.y = (bottom + top) * .5f;
            Block(yard, "Railing upright", p, railFacing, new Vector3(.045f, top - bottom, .045f), yellow);
        }

        Fixture(yard, "Minskaya warm lamp", Ground(-10.45f, 10.48f) + new Vector3(-.44f, 7.32f, .27f),
                new Vector3(-.22f,-1,.21f), new Color(1f,.68f,.34f), 22f, 3.2f, 88f);
        Fixture(library, "Shchorsa cool lamp", Ground(25f, 193f) + new Vector3(.4f, 7.32f, .29f),
                new Vector3(.3f,-1,.28f), new Color(.82f,.91f,1f), 25f, 3.5f, 90f);

        var profile = d.Notes["buildings"]["улица Щорса 1"];
        var edgeStart = Ground(49.77f, 226.05f);
        var along = (Ground(-15.22f, 206.68f) - edgeStart);
        along.y = 0;
        along.Normalize();
        var outwards = Vector3.Cross(Vector3.up, along).normalized;
        foreach (var slot in profile["parking"])
        {
            var p = edgeStart + along * (float)slot[0] + outwards * 10.9f;
            p.y = d.Height(p.x, p.z);
            var normal = new Vector3(d.Height(p.x - 1, p.z) - d.Height(p.x + 1, p.z), 2,
                                     d.Height(p.x, p.z - 1) - d.Height(p.x, p.z + 1)).normalized;
            var rotation = Quaternion.LookRotation(Vector3.ProjectOnPlane(-outwards, normal), normal);
            var model = Model("samara", p, rotation, Vector3.one, shop);
            // The body FBX faces -Z. Axles are authored at z=-1.32 and z=1.14.
            foreach (float x in new[] { -.79f, .79f })
            foreach (float z in new[] { -1.32f, 1.14f })
                Model("steel", model.transform.TransformPoint(x, .296f, z), rotation * Quaternion.Euler(0, x < 0 ? 180 : 0, 0), Vector3.one, model.transform);
            if (ColorUtility.TryParseHtmlString("#" + (string)slot[1], out var paint))
                foreach (var r in model.GetComponentsInChildren<MeshRenderer>())
                    r.sharedMaterials = r.sharedMaterials.Select(m => m && m.name.Contains("Enamel")
                        ? Mat("parked_" + ColorUtility.ToHtmlStringRGB(paint), paint) : m).ToArray();
            var hit = model.AddComponent<BoxCollider>();
            hit.center = new Vector3(0, .74f, 0);
            hit.size = new Vector3(1.65f, 1.08f, 4.2f);
        }

        // Higher section seen across the pedestrian approach. Parallel pipes preserve headroom.
        var left = Ground(25f, 186.2f);
        var right = Ground(49f, 192.9f);
        for (int row = 0; row < 2; row++)
        {
            var delta = new Vector3(0, 4.92f, row * .43f);
            Pipe(library, left + delta, right + delta, .34f);
        }
        foreach (var post in new[] { left, right })
        {
            var steel = Mat("heating_support", new Color(.21f,.18f,.15f), "rusty_corrugated_iron");
            var cross = (right - left).normalized;
            var rotation = Quaternion.LookRotation(Vector3.Cross(cross, Vector3.up));
            foreach (float x in new[] { -.31f, .31f })
                Block(library, "Heat main support", post + cross * x + Vector3.up * 2.45f,
                      rotation, new Vector3(.13f,4.9f,.18f), steel).AddComponent<BoxCollider>();
            for (int k=0;k<5;k++)
                Block(library,"Support brace",post+Vector3.up*(k+.54f), rotation*Quaternion.Euler(0,0,k%2==0?49:-49),
                      new Vector3(.10f,1.14f,.10f),steel);
        }
        for (int i = 0; i < 7; i++)
        {
            float x = 42.2f + i * .87f;
            var p = Ground(x, 190.6f + .29f * (x - 42.2f));
            var fence = Model("fence", p, Quaternion.Euler(0, 15, 0), new Vector3(.92f, .47f, 1), library);
            foreach (var r in fence.GetComponentsInChildren<MeshRenderer>())
            {
                r.sharedMaterials = r.sharedMaterials.Select(m => m && m.name.Contains("posts")
                    ? Mat("library_fence_ochre", new Color(.79f, .60f, .17f)) : m).ToArray();
            }
        }
        Model("bin", Ground(14, 207), Quaternion.identity, Vector3.one * .67f, shop);
    }
}
