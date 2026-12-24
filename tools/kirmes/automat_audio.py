"""Keine neue Tonerzeugung: Ausschnitte/Retime von vorhandenen Spieltönen."""
from pathlib import Path
import wave
from array import array
ROOT=Path(__file__).resolve().parents[2]/'assets/audio'
def edit(source,dest,start,end,rate_factor=1.,fade=.10):
    with wave.open(str(ROOT/(source+'.wav')),'rb') as f:
        rate=f.getframerate(); channels=f.getnchannels()
        if f.getsampwidth()!=2:raise ValueError('Existing audio must be signed PCM16')
        f.setpos(min(f.getnframes(),round(start*rate)))
        length=min(f.getnframes()-f.tell(),round((end-start)*rate))
        samples=array('h',f.readframes(length))
    tail=max(1,round(rate*fade)); n=len(samples)//channels
    for i in range(n):
        gain=min(1.,i/max(1,round(rate*.018)),(n-i)/tail)
        for c in range(channels):
            k=i*channels+c;samples[k]=round(samples[k]*gain)
    with wave.open(str(ROOT/(dest+'.wav')),'wb') as f:
        f.setnchannels(channels);f.setsampwidth(2);f.setframerate(round(rate*rate_factor));f.writeframes(samples.tobytes())
edit('musik_buden','automat_gewinn',0.,60/110*4,1.,.14)
edit('horn','automat_niete',0.,1.10,.74,.15)
edit('chef_pa9','automat_chef',2.45,5.55,1.,.13)
