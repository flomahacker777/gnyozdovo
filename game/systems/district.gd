extends RefCounted

const ROOT="res://district/"
const OFFSET=Vector2(680,320)
const SCALE=3

static func read(relative):
 return JSON.parse_string(FileAccess.get_file_as_string(ROOT+relative))

static func load_map():
 var d=read("index.json")
 for key in ["roads","rails","fences","holes","trees","buildings"]:d[key]=[]
 for id in d.sectors:
  var zone=read(id+"/geometry.json")
  for key in zone:d[key].append_array(zone[key])
  d.trees.append_array(read(id+"/vegetation.json"))
 # Pad IDs also index the original per-building ambient atlas.
 for h in d.buildings:h.tile=int(h.get("pad",127))
 return d

static func stamp(target,points,width,color,brushes):
 var diameter=maxi(2,roundi(width*SCALE))
 var r=diameter*.5
 var key=Vector2i(diameter,int(color.r))
 if not brushes.has(key):
  var brush=Image.create_empty(diameter,diameter,false,Image.FORMAT_RGBA8)
  for y in diameter:
   for x in diameter:
    if Vector2(x+.5-r,y+.5-r).length_squared()<=r*r:brush.set_pixel(x,y,color)
  brushes[key]=brush
 var brush=brushes[key]
 var rect=Rect2i(0,0,diameter,diameter)
 var prev
 for pair in points:
  var at=(Vector2(pair[0],pair[1])+OFFSET)*SCALE-Vector2.ONE*r
  if prev!=null:
   var steps=maxi(1,ceili(prev.distance_to(at)/maxf(1.,r*.42)))
   for j in steps+1:
    target.blit_rect_mask(brush,brush,rect,Vector2i(prev.lerp(at,float(j)/steps).round()))
  prev=at

static func routes(d):
 # The terrain keeps its baked AO. Street widths and paint come directly from sector data.
 var img=Image.create_empty(1024*SCALE,768*SCALE,false,Image.FORMAT_RGBA8)
 var brushes={}
 for unpaved in [true,false]:
  for road in d.roads:
   if (road[0] in ["path","track","1-й Минский тупик"])!=unpaved:continue
   stamp(img,road[2],road[1],Color.GREEN if unpaved else Color.RED,brushes)
 for path in d.rails:stamp(img,path,4.5,Color.RED,brushes)
 img.convert(Image.FORMAT_RG8)
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)
