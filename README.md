# 13.8 Billion Years — A Journey Home

[![A blue Earth rises over the lunar horizon. Watch the film on YouTube.](docs/stills/183-Earthrise.jpg)](https://www.youtube.com/watch?v=doJY_e47sks&t=174s)

**[Watch from the beginning](https://www.youtube.com/watch?v=doJY_e47sks)** · [Creative prompt](PROMPT.md) · [Making of](docs/Making-of.md) · [Science notes](sources/research.md)

The oxygen in your next breath was forged in stars. This short film follows the light of the first stars all the way back to a blue sliver above the Moon. Give it 3 minutes and 38 seconds, preferably with headphones.

I made the film with GPT-6.3 Astra in Codex on a Mac mini M4. An Objective-C++ program sends each camera ray through a set of Metal shaders. The shaders combine procedural geometry, light transport and astronomical imagery. Nineteen scenes become 5,232 frames at 24 fps, with English titles and no narration.

## Inside four shots

| [00:46 · A bent path](https://www.youtube.com/watch?v=doJY_e47sks&t=46s) | [01:27 · Along the Sun](https://www.youtube.com/watch?v=doJY_e47sks&t=87s) |
| --- | --- |
| ![Accretion disk seen above and below the shadow](docs/stills/46-Gravity.jpg) | ![Loops of plasma above the limb](docs/stills/87-Sun.jpg) |
| [cosmos.metal](src/cosmos.metal) follows a curved light path and tests each crossing of the disk. | [sun.metal](src/sun.metal) moves bright knots along warped arches above a granular surface. |
| **[01:56 · Valles Marineris](https://www.youtube.com/watch?v=doJY_e47sks&t=116s)** | **[02:10 · The Great Red Spot](https://www.youtube.com/watch?v=doJY_e47sks&t=130s)** |
| ![A descent into a Martian canyon](docs/stills/116-Mars.jpg) | ![Cloud bands in Jupiter’s storm](docs/stills/130-Jupiter.jpg) |
| [canyon.metal](src/canyon.metal) traces a height field and tests which ridges block the Sun. | [tempest.metal](src/tempest.metal) accumulates light through a rotating volume of clouds. |

## Render your first frame

Use an Apple silicon Mac with the Xcode command line tools, Avenir Next, Baskerville and FFmpeg on your PATH. The original machine had 16 GB of unified memory. All 17 input textures are included. Run from the repository root.

```sh
bash src/compile.sh
bash src/frames.sh 400 1104 1105 1 review/gravity
open review/gravity001.jpg
```

Frame 1104 is the black hole at 46 seconds. The arguments are height, first frame, exclusive end, stride and filename prefix. Use a positive height divisible by 10. To see Earthrise, try `bash src/frames.sh 800 4176 4488 24 review/moon`.

## Render the movie

The movie commands use FFmpeg with HEVC VideoToolbox. The first command makes a small silent preview. The second renders the full silent picture at 3840 × 1600, four shutter samples per pixel, in 10-bit Rec. 709. Each run replaces its own output.

```sh
bash src/compile.sh
bash src/picture.sh 200 build/preview.mp4 0 5232 1800k
bash Render.command
```

With no audio inputs, the full movie is `build/picture.mp4`. The released soundtrack is on YouTube. Raw recordings are excluded. To use your own sound, see [audio and finishing](docs/Audio.md).

## Change the flight

- [timeline.csv](src/timeline.csv) sets shot starts and overlaps in seconds. [story.tsv](src/story.tsv) sets caption times, alignment and baseline. Preserve tabs.
- [main.mm](src/main.mm) loads textures and rasterizes the text. [common.metal](src/common.metal) supplies the star field and noise. [worlds.metal](src/worlds.metal) handles the planets, ring shadows and lunar orbit.
- [expose.metal](src/expose.metal) combines shots, adds bloom and packs the frames. The last two shots share one camera move. Keep their clock aligned when editing. The checks expect 218 seconds and 22 chapters.

## Credits and reuse

The [MIT license](LICENSE) covers the original renderer, scripts and accompanying technical documentation. The film, stills, creative prompts and audio are outside that grant.

The input images are distributed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The film and stills adapt them through AI-assisted 3D projection, lighting, compositing and color grading. Keep the credits and note your own changes.

- [Milky Way](https://www.eso.org/public/images/eso0932a/) — ESO/S. Brunier
- [M101](https://esahubble.org/images/heic0602a/) — Image: European Space Agency & NASA
- [Carina](https://esawebb.org/images/weic2205a/) — NASA, ESA, CSA, and STScI
- [Planetary maps](https://www.solarsystemscope.com/textures/) — Solar System Scope by INOVE, based on NASA data

[Sky sources and acknowledgements](sources/sky.md) · [Map sources and hashes](sources/maps.md). Time and distance are compressed. The flight is an artistic interpretation. No endorsement is implied.
