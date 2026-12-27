"""Decode every frame locally. Make a time-ordered proof strip and flag outliers."""
from pathlib import Path
import subprocess, sys
import numpy as np
source, dest=sys.argv[1:3]
Path(dest).mkdir(exist_ok=True,parents=True)
process=subprocess.Popen(['ffmpeg','-loglevel','error','-xerror','-hwaccel','videotoolbox','-i',source,
  '-vf','scale=288:120:flags=area:in_color_matrix=bt709','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
frames=[]
measurements=[]
prev=None
def sheet(frames,number):
    tile=np.zeros((10*122,6*290,3),np.uint8)+26
    for i,f in enumerate(frames):
        row,col=divmod(i,6)
        tile[122*row:122*row+120,290*col:290*col+288]=f
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-s','1740x1220','-pix_fmt','rgb24','-i','-',
      '-frames:v','1','-q:v','2',f'{dest}/reel-{number:02d}.jpg'],input=tile.tobytes(),check=True)
for idx in range(5232):
    data=process.stdout.read(288*120*3)
    frame=np.frombuffer(data,np.uint8).reshape(120,288,3)
    value=frame.astype('f')
    diff=0 if prev is None else np.mean(np.abs(value-prev))
    measurements.append((idx/24,np.mean(value),np.max(value),diff))
    prev=value
    if idx%6==3:
        frames.append(frame)
    if idx%360==359:
        sheet(frames,idx//360)
        frames=[]
if frames: sheet(frames,14)
assert not process.stdout.read(1) and process.wait()==0
a=np.asarray(measurements)
np.savetxt(dest+'/motion.csv',a,delimiter=',',fmt='%.5f',header='sec,mean,peak,delta')
print('Total frames',len(a))
for n in range(0,218,10):
    b=a[n*24:n*24+240]
    x=b[b[:,3].argmax()]
    print(f'{n:03d}  light {b[:,1].min():4.1f}–{b[:,1].max():4.1f}   largest change {x[3]:4.2f} at {x[0]:.2f}')
