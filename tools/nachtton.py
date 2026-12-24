"""Originale, deterministische Kirmes-Musik und Geräuschkulissen. Python + numpy.
Optional --sprache /pfad/zu/espeak-ng erzeugt die deutschen Chef-Durchsagen.
Die Ausgabe des Synthesizers wird mit Lautsprecherklang, Verzerrung und Echo bearbeitet.
"""
from pathlib import Path
import argparse, subprocess, tempfile, wave
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly

ROOT = Path(__file__).resolve().parents[1] / "assets/audio"
R = 24000
rng = np.random.default_rng(20261224)

def tt(seconds):
    return np.arange(round(seconds * R)) / R

def save(name, y, peak=.75):
    y = np.asarray(y, dtype=np.float64)
    y = y / max(np.abs(y).max(), 1.e-6) * peak
    with wave.open(str(ROOT / (name + ".wav")), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((y.clip(-1, 1)*32767).astype("<i2").tobytes())

def noise(seconds, low, high, periodic=False):
    t = tt(seconds)
    n = len(t)
    f = np.fft.rfftfreq(n, 1/R)
    y = np.fft.rfft(rng.normal(size=n))
    y *= (1 / (1 + (low/np.maximum(f,1))**6)) / (1 + (f/high)**6)
    return np.fft.irfft(y, n)

def env(t, a=.018, d=.08):
    return np.clip(t/a,0,1)*np.clip((len(t)/R-t)/d,0,1)

def instrument(note, length, kind):
    t = tt(length)
    f = 440*2**((note-69)/12)
    ph = 2*np.pi*f*t
    if kind == "reed":
        wobble = .16*np.sin(2*np.pi*5.2*t)
        y = sum(np.sin(k*(ph+wobble))/k**1.5 for k in (1,2,3,4,5,7))
        y += .22*np.sin(ph*1.003)
        y *= .89+.11*np.sin(2*np.pi*4.8*t)
        return y*env(t,.025,.05)
    if kind == "bell":
        y = sum(a*np.sin(ph*k)*np.exp(-t*d) for k,a,d in
          [(1,1,3),(2.01,.32,5),(3.01,.14,8),(4.17,.085,14)])
        return y*env(t,.005,.07)
    if kind == "piano":
        y = sum(np.sin(ph*k*(1+.0002*k*k))*np.exp(-t*(4+k*.7))/k**1.3 for k in range(1,7))
        return y*env(t,.004,.07)
    if kind == "bass":
        return (.8*np.sin(ph)+.28*np.sin(2*ph)+.1*np.sin(3*ph))*env(t,.018,.12)*np.exp(-1.6*t)
    return (np.sin(ph)+.24*np.sin(2*ph)+.16*np.sin(3*ph))*env(t,.055,.12)

def music(name, bpm, metre, roots, melody, lead, style):
    beat=60/bpm
    bar=beat*metre
    secs=len(roots)*bar
    y=np.zeros(round(secs*R))
    def add(at, note, duration, kind, gain):
        s=instrument(note,duration,kind)*gain
        offset=round(at*R)
        idx=(np.arange(len(s))+offset)%len(y)
        np.add.at(y,idx,s)
    for i,(root,minor) in enumerate(roots):
        start=i*bar
        third=3 if minor else 4
        chord=[root+12,root+12+third,root+19]
        for j in range(metre):
            at=start+beat*j
            if j==0 or (metre==4 and j==2):
                add(at,root-12 if j==0 else root-5,.73*beat,"bass",.8)
            else:
                for n in chord:
                    add(at,n,.69*beat,"piano" if style=="rag" else "reed",.16)
        notes=melody[i%len(melody)]
        for j,offset in enumerate(notes):
            if offset is not None:
                add(start+j*bar/len(notes),root+24+offset,.93*bar/len(notes),lead,.72)
        if style in ("rag","march"):
            hit=noise(.11,400,5300)*np.exp(-tt(.11)*36)*.08
            for j in range(metre):
                idx=(np.arange(len(hit))+round((start+j*beat)*R))%len(y)
                np.add.at(y,idx,hit)
    # The loop contains tails from the preceding cycle as well.
    y=.89*y+.062*np.roll(y,round(.073*R))+.032*np.roll(y,round(.146*R))
    y=sosfilt(butter(2,[100,5200],btype="bandpass",fs=R,output="sos"),np.tile(y,2))[-len(y):]
    save(name,np.tanh(y*.7),.68)

major=[(48,False),(48,False),(53,False),(48,False),(55,False),(55,False),(48,False),(48,False)]
minor=[(45,True),(45,True),(50,True),(45,True),(52,False),(48,False),(52,False),(45,True)]
music("musik_rad",100,3,major,[(7,4,2),(4,7,9),(7,4,0),(2,4,7),(9,7,4),(2,7,4),(7,4,2),(0,None,0)],"reed","waltz")
music("musik_hilde",146,4,major,[(0,4,7,9,7,4,2,4),(7,None,4,2,0,4,7,None),(0,3,4,7,9,7,4,3),(2,4,7,None,4,2,0,None)],"piano","rag")
music("musik_spuk",78,4,minor,[(0,None,6,3),(7,None,8,None),(0,3,6,None),(7,3,0,None)],"bell","spook")
music("musik_buden",110,4,major,[(4,4,7,7),(9,7,4,None),(2,4,7,4),(0,None,4,7)],"reed","march")
music("musik_hof",97,4,[(43,False),(48,False),(50,False),(43,False)]*2,[(0,None,4,7),(7,5,4,2),(0,4,7,10),(7,None,0,None)],"piano","rag")
music("musik_tor",122,3,major,[(0,7,9),(7,4,0),(4,7,4),(2,None,0)],"bell","waltz")
music("musik_wurm",132,3,major,[(0,4,7),(9,7,4),(0,4,7),(4,2,0),(7,11,7),(4,2,7),(7,4,2),(0,None,0)],"reed","waltz")

def mechanical(name, hz, speed, low, high):
    t=tt(3)
    y = sum(np.sin(2*np.pi*hz*k*t+k)*(.22/k) for k in range(1,8))
    y += noise(3,low,high)*.6*(.45+.55*np.maximum(0,np.cos(2*np.pi*speed*t))**8)
    save(name,y,.62)

mechanical("rad_getriebe",36,5,60,2200)
mechanical("hilde_rollen",64,18,100,3500)
mechanical("spuk_motor",52,7,50,1200)
mechanical("cart_motor",40,10,70,1800)
t=tt(4)
save("bachlauf",.75*noise(4,180,5200)*(.8+.2*np.sin(t*np.pi*2))+ .25*noise(4,90,600),.63)
t=tt(.55)
save("tape_riss",noise(.55,800,5500)*(.35+.65*np.sin(2*np.pi*29*t)**2)*env(t,.025,.12))
t=tt(.8)
save("kettenklang",sum(.2*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,d in [(207,8),(361,12),(716,8),(1481,15),(2187,14)]) + .45*noise(.8,400,5000)*np.exp(-t*36))
t=tt(.65)
save("sicherung",noise(.65,900,6500)*np.exp(-t*18)+.6*noise(.65,60,220)*np.exp(-t*8))
t=tt(1.0)
f=95+24*np.sin(2*np.pi*3*t)
ph=2*np.pi*np.cumsum(f)/R
save("wildschwein",env(t,.065,.16)*(np.tanh(2.4*np.sin(ph))+.7*noise(1,130,1400))*(.8+.2*np.sin(2*np.pi*8*t)),.7)
t=tt(2.8)
save("windboee",noise(2.8,45,2500)*np.sin(np.pi*t/2.8)**1.5,.65)

LINES = [
    "Achtung, Aushilfen. Schichtbeginn. Die Gäste sind keine Ersatzteile. Noch nicht.",
    "Stromausfall. Hauptsicherung am Hof. Bitte nicht mit nassen Händen.",
    "Der TÜV ist da. Ihr habt nichts gesehen, ich habe nichts gesehen.",
    "Junggesellenabschied am Eingang. Viel Vergnügen. Oder so.",
    "Wildschwein auf dem Platz. Das ist keine neue Attraktion.",
    "Sturmwarnung. Bitte alle festhalten. Vor allem die Einnahmen.",
    "Wer jetzt dreißig Euro reinholt, bekommt fünfunddreißig Euro Bonus.",
    "Kostenloses Panzertape am Hof. Das ist nicht vom Laster gefallen.",
    "Zwei Sitze sind locker. Kann passieren. Dürfte nicht passieren.",
    "Feierabend. Zur Abrechnung. Die guten Ausreden könnt ihr gleich mitbringen.",
    "Stromausfall. Notsicherung beim Drehwurm. Das schafft ihr auch alleine.",
    "Der Ansager wurde eingespart. Ich war im Angebot.",
    "Der TÜV ist da. Ihr habt nichts gesie, gesehen. Ich auch nicht.",
    "Sturmwarnung. Bitte alle festhalten. Vor allem die Einnah, die Einnahmen.",
    "Feierabend. Zur Ab, Abrechnung. Die guten Ausreden könnt ihr gleich mitbringen.",
]

def speech(executable):
    for i,line in enumerate(LINES):
        with tempfile.TemporaryDirectory() as d:
            raw=Path(d)/"raw.wav"
            subprocess.run([executable,"-v","de+m3","-s","153","-p","35","-w",str(raw),line],check=True)
            with wave.open(str(raw),"rb") as w:
                rate=w.getframerate()
                y=np.frombuffer(w.readframes(w.getnframes()),dtype="<i2").astype(float)/32768
            gcd=np.gcd(rate,R)
            y=resample_poly(y,R//gcd,rate//gcd)
            y=sosfilt(butter(3,[260,3150],btype="bandpass",fs=R,output="sos"),y)
            y=np.tanh(y*2.7)
            y=np.pad(y,(round(.12*R),round(.23*R)))
            y+=.1*np.roll(y,round(.085*R))
            t=np.arange(len(y))/R
            y+=noise(len(y)/R,600,2700)*.023*env(t,.07,.1)
            save(f"chef_pa{i}",y,.83)

def smoke_fx():
    # Entirely original game effects; independent deterministic random seed.
    global rng
    prior=rng
    rng=np.random.default_rng(20261225)
    t=tt(.30)
    save("kippenklick",noise(.30,800,5400)*np.exp(-t*48)+.22*noise(.30,120,1100)*np.exp(-t*30),.75)
    t=tt(.85)
    save("rauch_atem",noise(.85,220,2100)*np.sin(np.pi*t/.85)**1.4,.62)
    t=tt(1.05)
    y=np.zeros_like(t)
    for start,length in [(0.,.28),(.36,.25),(.71,.22)]:
        n=len(tt(length))
        offset=round(start*R)
        u=tt(length)
        burst=(noise(length,180,3500)+.18*np.sin(2*np.pi*(122*u+4*u*u)))*env(u,.02,.12)*np.exp(-u*3)
        y[offset:offset+n]+=burst
    save("husten",y,.84)
    t=tt(3.0)
    y=.34*noise(3.,130,2500)
    for at in rng.uniform(.03,2.95,29):
        length=.03+rng.uniform(0.,.025)
        burst=noise(length,1400,7500)*np.exp(-tt(length)*70)*rng.uniform(.10,.30)
        idx=(np.arange(len(burst))+round(at*R))%len(y)
        np.add.at(y,idx,burst)
    save("brand_knistern",y,.64)
    rng=prior

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--sprache")
    args=p.parse_args()
    if args.sprache:
        speech(args.sprache)
    smoke_fx()
    print("Originale Kirmes-Klangkulisse fertig.")
