import numpy as np,json
from PIL import Image,ImageDraw
d=json.load(open('game/map.json'))
# One cell per building, fractures and rain streaks in local wall coordinates.
rng=np.random.default_rng(413)
n=256
atlas=Image.new('L',(4096,4096),193)
for i,h in enumerate(d['buildings']):
 assert i<256
 a=np.zeros((n,n))
 for w,k,f in [(8,6,16),(110,8,11),(256,256,7)]:
  a+=np.asarray(Image.fromarray(rng.normal(0,f,(k,w)).astype('f')).resize((n,n),Image.Resampling.BICUBIC))
 y,x=np.mgrid[:n,:n]
 a+=203-50*np.exp(-y/12)-87*np.exp((y-n)/16)
 for j in range(18):
  u,v=rng.integers(0,n,2)
  a-=rng.uniform(10,45)*np.exp(-abs(x-u)/rng.uniform(.8,5)-abs(y-v)/30)
 img=Image.fromarray(np.uint8(a.clip(55,255)))
 pen=ImageDraw.Draw(img)
 for j in range(3):
  u,v=rng.integers(0,n,2)
  for k in range(17):
   p=u+rng.integers(-2,3),v+2
   pen.line((u,v,*p),fill=105)
   u,v=p
 atlas.paste(img,(i%16*n,i//16*n))
atlas.save('game/weather.png')
print(i+1)
import csv
observed={
'Минская улица 13':('13, yard, path, junction','двухэтажный кирпичный дом, 6 осей с запада, пара на торце, 4 тарелки, бордовая кровля'),
'Минская улица 13А':('path, parking','жёлтая штукатурка, белые переплёты, 2 окна на торце'),
'Минская улица 15':('15, yard','красный кирпич, голубой козырёк, водосток, кондиционер'),
'Минская улица 9А':('parking','пятиэтажка за контейнерами, деревья'),
'Минская улица 21':('21','светлый кирпич, балконные экраны'),
'Минская улица 3':('east','глухой торец'),
'1-й Минский тупик 5':('lane','цоколь, дорога и забор напротив'),
'library':('library','розовая пристройка и надпись БИБЛИОТЕКА'),
'post':('post','почта и ЧАЙ, КОФЕ, расположение пристройки оценочное'),
'shop':('shops','оранжевый фасад и жёлтая вывеска'),
'garage':('junction','светлый кирпич, красная решётка, серые ворота')}
with open('objects.csv','w',encoding='utf-8-sig') as file:
 out=csv.writer(file,delimiter=';')
 out.writerow(['Индекс map.json','Адрес','Тип','Этажи модели','X начала контура','Z начала контура','Кадры','Наблюдения по видимой части. Размеры и износ оценочные'])
 for i,h in enumerate(d['buildings']):
  out.writerow([i,h['name'],h['kind'],h['n'],*h['p'][0],*observed.get(h["name"] if h["n"]>1 else "",observed.get(h['kind'],('','Облик не проверен')))])
