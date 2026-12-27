"""Require the delivery files to decode completely and meet the editorial contract."""
import json, subprocess, sys
from pathlib import Path

outputs=[('4K.mov',3840,1600,'hevc','yuv420p10le','pcm_s24le'),('HD.mp4',1920,800,'h264','yuv420p','aac')]
for label,w,h,codec,pixfmt,sound in outputs:
    path=Path('deliverables')/('A-Journey-Home-V2-'+label)
    obj=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-show_format','-show_chapters','-of','json',str(path)]))
    v,a=obj['streams'][:2]
    print(path.name, v['codec_name'], v['pix_fmt'], v.get('color_space'),v.get('color_transfer'),v.get('color_primaries'),v['nb_frames'],a['codec_name'],len(obj['chapters']),flush=True)
    assert (v['width'],v['height'],v['codec_name'],v['pix_fmt'])==(w,h,codec,pixfmt)
    assert v['r_frame_rate']=='24/1' and int(v['nb_frames'])==5232
    assert v['color_space']==v['color_primaries']==v['color_transfer']=='bt709'
    assert a['codec_name']==sound and a['channels']==2 and a['sample_rate']=='48000'
    for track in (v,a,obj['format']):
        assert abs(float(track['duration'])-218)<.042
    assert len(obj['chapters'])==22 and obj['chapters'][-1]['tags']['title']=='Image credits'
    subprocess.run(['ffmpeg','-nostdin','-v','error','-xerror','-hwaccel','videotoolbox','-i',str(path),'-map','0:v:0','-map','0:a:0','-f','null','-'],check=True)
    print('Full decode OK',flush=True)
