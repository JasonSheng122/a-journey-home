# A score in three pieces

The original soundtrack was made with OpenAI Sound. The [score](../sources/prompts/score.json), [effects](../sources/prompts/foley.json) and [solar interlude](../sources/prompts/corona.json) requests document the creative direction. New generations will sound different.

The first score has a rest where the solar encounter now begins. The [mixer](../src/mix.py) opens that rest, inserts 32 seconds and overlaps two seconds on either side. The flight grows by 28 seconds while the piano still lands on the return to Earth.

## Supply your own recordings

Place three stereo 48 kHz, signed 16-bit PCM WAV files under `assets/sound/`. Use material you can share. Keep these files local.

| File | Exact length | Purpose |
| --- | ---: | --- |
| score.wav | 180 s | Main score |
| foley.wav | 52 s | Effects reel sampled in sections |
| corona.wav | 32 s | Interlude from 01:17 to 01:49 |

Use Python 3 with NumPy and FFmpeg with ffprobe, libx264 and VideoToolbox. Run from the repository root. The original build used NumPy 2.0.2 and FFmpeg 8.1.

```sh
bash Render.command
python3 src/verify_audio.py
```

With all three stems present the script mixes, renders and decodes both editions under `deliverables/`. The 4K master has 24-bit PCM sound and the HD copy has AAC. Audio checks were tuned for the original mix. To inspect only the picture, run `python3 src/review.py build/picture.mp4 review/final` on a full-length render.
