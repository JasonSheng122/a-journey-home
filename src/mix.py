"""Lay the stereo stems against the picture edit, with sample-accurate fades."""
from pathlib import Path
import numpy as np
import wave
from subprocess import run

FS = 48000
def read(name):
    with wave.open(f'assets/sound/{name}.wav', 'rb') as src:
        assert (src.getframerate(),src.getnchannels(),src.getsampwidth()) == (FS,2,2)
        return np.frombuffer(src.readframes(src.getnframes()),'<i2').reshape(-1,2).astype('f')/32768

def amp(db):
    return 10**(db/20)

def mix():
    score = read('score')
    effects = read('foley')
    assert len(score)==180*FS and len(effects)==52*FS
    # Thin orchestration and room tone should survive listening at domestic levels.
    fader = [(0,0),(3,0),(5,-3),(8,3),(13,6),(21,6),(26,2),(34,1),(42,2),(50,2),
             (54,6),(75,6),(80,3),(86,1),(113,1),(117,4),(129,2),(138,1),(146,3),
             (149,5),(154,4),(157,1),(168,1),(171,5),(178,6),(180,-36)]
    result = np.zeros((190*FS,2),dtype='f')
    for (s,g),(end,g1) in zip(fader,fader[1:]):
        part=slice(s*FS,end*FS)
        result[part] = score[part]*amp(np.linspace(g,g1,(end-s)*FS,endpoint=False))[:,None]

    # Rejoin the first score in its rest at the end of the disk shot.
    # The 32 s solar interlude spans two seconds of room on either side.
    sun=read('corona')
    assert len(sun)==32*FS
    original=result
    result=np.zeros((218*FS,2),dtype='f')
    result[:79*FS]=original[:79*FS]
    result[107*FS:]=original[79*FS:]
    ramp=np.sin(np.linspace(0,np.pi/2,FS//2))**2
    result[79*FS-len(ramp):79*FS]*=ramp[::-1,None]
    result[107*FS:107*FS+len(ramp)]*=ramp[:,None]
    sun[:len(ramp)]*=ramp[:,None]
    sun[-len(ramp):]*=ramp[::-1,None]
    result[77*FS:109*FS]+=sun*amp(1.0)

    def cue(at, start, stop, db, fadein, fadeout, speed=1, flip=False):
        clip=effects[round(FS*start):round(FS*stop)].copy()
        if flip: clip=clip[::-1].copy()
        if speed!=1:
            x=np.arange(0,len(clip),speed)
            clip=np.stack([np.interp(x,np.arange(len(clip)),c) for c in clip.T],axis=1)
        for samples in (round(FS*fadein),-round(FS*fadeout)):
            fade=np.linspace(0,np.pi*.5,abs(samples))
            ramp=np.sin(fade)**2
            if samples>0: clip[:samples]*=ramp[:,None]
            else: clip[samples:]*=ramp[::-1,None]
        at=round(at*FS)
        result[at:at+len(clip)]+=clip*amp(db)

    cue(.22,0,6,2,.1,2,.75)
    cue(12.06,30,37,1,2,2,.65,True)
    cue(22.48,30,37,4,2,2,.83)
    cue(39.36,10.1,20.46,-9,1.3,.45,.735)
    cue(65,30,37,1.5,3,2,.65,True)
    cue(74.8,30,37,7,1.5,2,.72)
    cue(79.76,11.5,20,-17,3,2,.78,True)
    cue(101.7,30,36,7,1.5,1.5,.62,True)
    cue(109.3,30,37,5,1.5,2,.78)
    cue(120.7,10.65,19.95,-14,3.9,2.4,.74)
    cue(125.3,30,37,5,1.,2.,1.18,True)
    cue(144.17,21.9,28.2,-4,.6,1.3,.87)
    cue(146.5,30,36,.5,2,1,.85)
    cue(199.66,38.4,52,10,3.9,1.50,.94)
    # The very wide score loses quiet passages on mono playback. Reduce
    # the side component, leaving its movement and the stereo image intact.
    mid=result.mean(axis=1,keepdims=True)
    result=mid+.68*(result-mid)
    gain=min(amp(2.95),amp(-1.55)/np.max(np.abs(result)))
    result*=gain
    print('Trim dB',20*np.log10(gain),'peak dB',20*np.log10(np.max(np.abs(result))))
    Path('build').mkdir(exist_ok=True)
    run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(FS),'-ac','2','-i','pipe:0',
         '-c:a','pcm_s24le','build/mix.wav'],input=result.astype('<f4').tobytes(),check=True)
if __name__=='__main__':
    mix()
