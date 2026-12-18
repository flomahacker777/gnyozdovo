import numpy as np,wave
rate=22050
n=rate*5
t=np.arange(n)/rate
f=np.fft.rfftfreq(n,1/rate)
spectrum=np.fft.rfft(np.random.default_rng(67).normal(size=n))
spectrum*=.62*np.exp(-((f-254)/163)**2)+.18*np.exp(-((f-1060)/730)**2)+.068*np.exp(-((f-3850)/1750)**2)
audio=np.fft.irfft(spectrum)*(.74+.14*np.sin(2*np.pi*6.2*t)+.06*np.sin(2*np.pi*13*t))
with wave.open('game/tyres.wav','wb') as w:
 w.setparams((1,2,rate,n,'NONE',''))
 w.writeframes((audio*31000).clip(-32766,32766).astype('<i2').tobytes())
