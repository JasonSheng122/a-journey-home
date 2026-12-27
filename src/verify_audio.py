import subprocess
import numpy as np
def decode(p):
    return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',p,'-map','0:a:0','-f','f32le','-']),'<f4').reshape(-1,2)
def hdigest(p):
    return subprocess.check_output(['ffmpeg','-v','error','-i',p,'-map','0:v:0','-c:v','copy','-f','hash','-hash','sha256','-']).decode().strip()
a=decode('build/mix.wav')
for edition in ['A-Journey-Home-V2-4K.mov','A-Journey-Home-V2-HD.mp4']:
    source='deliverables/'+edition
    y=decode(source)[:len(a)]
    assert y.shape==a.shape
    mono=y.mean(axis=1)
    print(edition,'channel correlation',np.corrcoef(y.T)[0,1], 'fold-down dB',20*np.log10(np.std(mono)/np.std(y)))
    print('Mono match to preflight',np.corrcoef(mono,a.mean(axis=1))[0,1])
    print('Channel peaks',20*np.log10(np.max(np.abs(y),axis=0)))
    assert np.corrcoef(mono,a.mean(axis=1))[0,1]>.998
    assert np.max(np.abs(y))<.99
    print('Encoded picture',hdigest(source))
