# Erzeugt die Klangvarianten fuer Gridmaster. Alles selbst berechnet, ausser aiden_papier (aus schliessen.ogg, CC0).
import numpy as np, subprocess, sys
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR=44100; R=np.random.default_rng(7); TON=sys.argv[1]
t=lambda d: np.arange(int(d*SR))/SR
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def leg(z,x,ab,g=1.):
    i=int(ab*SR); n=min(len(x),len(z)-i); z[i:i+n]+=x[:n]*g
def raum(x,lang=.25,nass=.12):
    k=t(lang); ir=lp(R.standard_normal(len(k))*np.exp(-k*6/lang),3500); ir/=np.sqrt((ir**2).sum())
    return x+nass*fftconvolve(x,ir)[:len(x)]
def ton(f,d,ab,an=.008):
    k=t(d); return np.sin(2*np.pi*f*k)*np.exp(-k/ab)*np.minimum(1,k/an)
def holz(f,d=.25):
    return ton(f,d,.045,.002)+.35*ton(f*2.76,d,.016,.002)+.12*lp(R.standard_normal(int(d*SR)),1200)*np.exp(-t(d)/.006)
def schlag(tief=75,metall=1.,d=.5):
    k=t(d); z=np.sin(2*np.pi*(tief*k+18*.03*(1-np.exp(-k/.03))))*np.exp(-k/.07)*1.2
    for f,a,g in [(340,.05,.35),(587,.045,.3),(913,.035,.22),(1430,.025,.15),(2210,.016,.1)]: z+=metall*g*np.sin(2*np.pi*f*k+R.random()*6)*np.exp(-k/a)
    return z+.5*lp(R.standard_normal(len(k)),2500)*np.exp(-k/.008)
def bogen(d,ab,hell=6500):
    """Lichtbogen: Rauschen, das 100-mal je Sekunde zuendet, dazu unregelmaessige Knacke"""
    k=t(d); netz=np.abs(np.sin(2*np.pi*50*k+.25*lp(R.standard_normal(len(k)),12)*8))**3
    flack=lp((R.random(len(k)//900+2)).repeat(900)[:len(k)],60); flack=np.clip(flack*1.9-.35,0,None)
    z=bp(R.standard_normal(len(k)),900,hell)*netz*flack
    z+=.5*bp(np.sign(np.sin(2*np.pi*100*k)),180,1800)*flack*.35
    kn=np.zeros(len(k)); p=R.integers(0,len(k),int(d*70)); kn[p]=R.uniform(-1,1,len(p))*9; z+=bp(kn,1200,7000)*.8
    z=np.tanh(z/np.abs(z).max()*5)*.75
    return z*np.exp(-k/ab)*np.minimum(1,k/.004)*np.minimum(1,(d-k)/(d*.3))
def brummen(d,an,ab,tief=1.):
    k=t(d); z=sum(g*np.sin(2*np.pi*f*k+p) for f,g,p in [(50,.25*tief,0),(100,1,.3),(200,.5,1),(300,.42,2),(400,.3,.5),(600,.2,1.4),(800,.1,.9)])
    return z*np.minimum(1,k/an)*np.exp(-np.maximum(0,k-an)/ab)*(1+.08*np.sin(2*np.pi*4.3*k))
def aus(x,ende=.06):
    n=int(ende*SR); x=x.copy(); x[-n:]*=np.linspace(1,0,n)**2; return x-x.mean()
def spitze(x,db): return x/np.abs(x).max()*10**(db/20)
def lies(n):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'{TON}/{n}.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout
    return np.frombuffer(r,np.float32).astype(float)
S={}
z=np.zeros(int(.34*SR)); leg(z,holz(196),0); leg(z,holz(262),.085,.8); S['aiden_holz']=spitze(aus(lp(z,2200)),-15)
S['aiden_tupfer']=spitze(aus(lp(ton(165,.22,.05,.006)+.3*ton(330,.22,.03,.006),900)),-15)
z=np.zeros(int(.6*SR)); leg(z,ton(220,.5,.12,.02),0); leg(z,ton(293.7,.5,.14,.02),.1,.85); S['aiden_weich']=spitze(aus(lp(raum(z,.3,.1),1500)),-17)
q=lies('schliessen'); m=int(len(q)/.8); q=np.interp(np.linspace(0,len(q)-1,m),np.arange(len(q)),q); S['aiden_papier']=spitze(aus(lp(q,2600)),-15)
z=np.zeros(int(1.0*SR)); leg(z,schlag(90,.8),0,.8); leg(z,bogen(.45,.16),.03,1.); leg(z,brummen(.9,.08,.22),.05,.2); S['leitung_funke']=aus(raum(z),.2)
z=np.zeros(int(1.9*SR)); leg(z,schlag(80,.7),0,.7); leg(z,bogen(1.3,.5,7000),.02,.9); leg(z,brummen(1.8,.35,.45),.08,.17); S['leitung_bogen']=aus(raum(z,.35,.15),.35)
z=np.zeros(int(1.8*SR)); leg(z,schlag(85,1.1),0,.9); leg(z,schlag(110,.8),.07,.4); leg(z,bogen(.18,.05),.07,.6); leg(z,brummen(1.7,.18,.5),.09,.55); S['leitung_summen']=aus(raum(z),.35)
d=2.6;k=t(d); f=28+72*(1-np.exp(-k/.65)); ph=2*np.pi*np.cumsum(f)/SR
tur=sum(g*np.sin(n*ph) for n,g in [(1,.9),(2,.6),(3,.3),(5,.12),(8,.05)]); wind=bp(R.standard_normal(len(k)),250,1100)*.35*np.clip(f/100,0,1)
z=(tur*.5+wind)*np.minimum(1,k/.5)*np.where(k>1.5,np.exp(-(k-1.5)/.42),1); leg(z,schlag(62,1.),1.15,.9); leg(z,bogen(.35,.09),1.17,.6); S['kraftwerk_hochlauf']=aus(raum(z,.4,.15),.4)
z=np.zeros(int(2.1*SR)); leg(z,schlag(55,1.2,.7),0,1.2); leg(z,schlag(70,1.,.6),.16,.8); leg(z,bogen(.7,.2,5500),.17,1.2); leg(z,brummen(1.9,.3,.5,2.5),.2,.6); S['kraftwerk_schalter']=aus(raum(z,.5,.2),.4)
for n,x in S.items():
    x=np.tanh(spitze(x,6))*.7 if not n.startswith('aiden') else x
    wavfile.write(n+'.wav',SR,(np.clip(x,-1,1)*32767).astype(np.int16))
    if not n.startswith('aiden'):
        subprocess.run(['ffmpeg','-y','-v','error','-i',n+'.wav','-af','loudnorm=I=-21:TP=-4:LRA=11','-ar',str(SR),'-ac','1','n.wav']); subprocess.run(['mv','n.wav',n+'.wav'])
