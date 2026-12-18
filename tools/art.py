from PIL import Image,ImageDraw,ImageFilter
import numpy as np,random,math,wave
random.seed(13);np.random.seed(13)
R=random.uniform
def noise(n,s=512):
 a=np.random.normal(0,1,(n,n)).astype('f')
 return np.array(Image.fromarray(a).resize((s,s),Image.Resampling.BICUBIC))
def save(name,a):
 Image.fromarray(np.uint8(np.clip(a,0,255))).save('game/'+name+'.png')
rough=noise(512)*13+noise(170)*7+noise(40)*5+noise(9)*9
save('grit',128+rough)
for k in range(3):
 im=Image.new('RGB',(512,512),'#ada695');d=ImageDraw.Draw(im)
 if k==1:
  d.rectangle((3,3,508,508),fill='#c0bdb3',outline='#858079',width=3)
 else:
  for j in range(32):
   for i in range(-1,11):
    x=i*51+(j%2)*25
    d.rectangle((x,16*j,x+48,16*j+13),fill=random.choice(['#c79264','#d3ac81','#dbbb99','#af7355','#e6c6a9']))
  a=np.asarray(im)
  im=Image.fromarray(np.uint8(a+(222-a.astype(float))*np.clip(noise(13)*.3+noise(65)*.13+.28,0,.8)[:,:,None]))
  d=ImageDraw.Draw(im)
 if k<2:
  d.rectangle((121,107,394,395),'#76695b')
  d.rectangle((132,104,385,380),'#eeeae1')
  for x in (145,265):
   for y in range(116,364):
    c=int(53+(364-y)*.22+8*math.sin(y*.05))
    d.line((x,y,x+105,y),(c-12,c,c+6))
   for j in range(32):
    v=random.randint(128,176)
    d.line((x+j,116,x+j,363),(v,v-3,v-8))
  d.rectangle((124,373,392,387),'#f8f6ea')
  d.rectangle((108,88,410,104),'#e9e3d5')
 save(['brick','panel','bare'][k],np.asarray(im)+rough[:,:,None]*.63)
im=Image.new('RGBA',(768,1024));d=ImageDraw.Draw(im)
for i in range(45):
 y=1000-i*17;x=384+8*math.sin(i*.15)
 d.line((x,y+20,x+2,y),'#655945',max(3,25-i//2))
for i in range(250):
 a=R(0,6.28);r=R(.35,1)**.5
 x=384+280*r*math.cos(a);y=414+330*r*math.sin(a)
 d.line((385,min(780,y+210),x,y),'#494539',int(R(2,7)))
 for j in range(320):
  u=random.gauss(x,30);v=random.gauss(y,27);s=R(3,11)
  b=R(.52,1.22)*(.86+(y-v)/150+(500-y)/1300)
  d.ellipse((u,v,u+s,v+s*.73),tuple(int(b*c) for c in (94,116,52)))
im.save('game/ash.png')
for name,secs in [('motor',1),('air',24)]:
 t=np.arange(22050*secs)/22050
 def sin(x):return np.sin(2*np.pi*x)
 def gust(n):return np.interp(t,np.linspace(0,secs,n*secs),np.random.randn(n*secs))
 a=sin(40*t)+.55*sin(80*t)+.3*sin(120*t)+.18*sin(20*t)+.22*sin(160*t)+.19*gust(900)
 if name=='air':
  a=(gust(480)*.35+gust(4000)*.06)*(.65+.26*sin(t/8))
  a+=np.exp(-((t-14)/3)**2)*(.54*gust(190)+.15*sin(87*t)+.2*gust(1500)*np.maximum(0,sin(t*4)))
  a+=.16*sin(310*t)*np.exp(-((t-12)/.65)**2)
  for x in [2,2.25,2.6,6,6.3,19,19.5]:
   u=t-x;a+=.17*sin(2850*u+2900*u*u)*np.exp(-(u/.055)**2)
 with wave.open('game/'+name+'.wav','w') as w:
  w.setparams((1,2,22050,0,'NONE',''));w.writeframes(np.int16(11500*a).tobytes())
# Gear linkage and clutch engagement
with wave.open('game/shift.wav','w') as w:
 t=np.arange(7938)/22050
 a=np.zeros_like(t)
 for onset in [0,.117]:
  u=np.maximum(0,t-onset)
  a+=(t>=onset)*np.exp(-u*38)*(.3*np.random.randn(len(t))+.58*np.sin(830*u)+.37*np.sin(530*u))
 w.setparams((1,2,22050,0,'NONE',''))
 w.writeframes(np.int16(np.clip(a,-1,1)*24800).tobytes())
