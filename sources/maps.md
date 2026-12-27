# Planetary textures

**Credit for the film and any public description**

Planetary maps adapted from [Solar System Scope](https://www.solarsystemscope.com/textures/) by INOVE, based on NASA data. Licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Projected onto 3D geometry, lit and color graded for the film.

## Origin and limits

Downloaded on 26 December 2026. Solar System Scope describes these as visualizations based on NASA imagery and elevation data, with enhanced colors and artistic fill in unmapped regions. Its Earth textures incorporate NASA Blue Marble imagery. These layers come from different viewing conditions and dates. Together they describe an imagined flight, without implying a simultaneous observation or endorsement by the source organizations.

The [license](https://creativecommons.org/licenses/by/4.0/) permits adaptation and reuse, including commercial use. Keep the credit, source, license link and a note of changes with shared copies or in the accompanying description. This license applies to the maps themselves. The original files below have been renamed without changing the image data.

## Download manifest

Paths are relative to `assets/maps/`. The dimensions refer to the image files, including three files whose URLs suggest a larger image than the server supplies.

| Local file | Original file | Dimensions | Use |
| --- | --- | --- | --- |
| `earth.jpg` | [8k_earth_daymap.jpg](https://www.solarsystemscope.com/textures/download/8k_earth_daymap.jpg) | 8192 × 4096 | Daytime surface |
| `clouds.jpg` | [8k_earth_clouds.jpg](https://www.solarsystemscope.com/textures/download/8k_earth_clouds.jpg) | 8192 × 4096 | Cloud coverage, bright for dense clouds |
| `night.jpg` | [8k_earth_nightmap.jpg](https://www.solarsystemscope.com/textures/download/8k_earth_nightmap.jpg) | 8192 × 4096 | City lights over a dark blue background |
| `specular.tif` | [8k_earth_specular_map.tif](https://www.solarsystemscope.com/textures/download/8k_earth_specular_map.tif) | 8192 × 4096 | Water mask, white for water |
| `moon.jpg` | [8k_moon.jpg](https://www.solarsystemscope.com/textures/download/8k_moon.jpg) | 8192 × 4096 | Lunar terrain |
| `mercury.jpg` | [8k_mercury.jpg](https://www.solarsystemscope.com/textures/download/8k_mercury.jpg) | 8192 × 4096 | Mercury |
| `venus.jpg` | [4k_venus_atmosphere.jpg](https://www.solarsystemscope.com/textures/download/4k_venus_atmosphere.jpg) | 4096 × 2048 | Venusian cloud deck |
| `mars.jpg` | [8k_mars.jpg](https://www.solarsystemscope.com/textures/download/8k_mars.jpg) | 8192 × 4096 | Mars |
| `jupiter.jpg` | [8k_jupiter.jpg](https://www.solarsystemscope.com/textures/download/8k_jupiter.jpg) | 4096 × 2048 | Jovian atmosphere |
| `saturn.jpg` | [8k_saturn.jpg](https://www.solarsystemscope.com/textures/download/8k_saturn.jpg) | 4096 × 2048 | Saturnian atmosphere |
| `ring.png` | [8k_saturn_ring_alpha.png](https://www.solarsystemscope.com/textures/download/8k_saturn_ring_alpha.png) | 8192 × 500 | Radial profile of Saturn's main rings, with alpha channel |
| `uranus.jpg` | [2k_uranus.jpg](https://www.solarsystemscope.com/textures/download/2k_uranus.jpg) | 2048 × 1024 | Uranus |
| `neptune.jpg` | [2k_neptune.jpg](https://www.solarsystemscope.com/textures/download/2k_neptune.jpg) | 2048 × 1024 | Neptune, enhanced storm contrast |
| `sun.jpg` | [8k_sun.jpg](https://www.solarsystemscope.com/textures/download/8k_sun.jpg) | 4096 × 2048 | Solar texture |

## Notes for further shots

- Spherical maps use equirectangular projection. With the origin at the top left, the Great Red Spot lies near normalized coordinates (0.366, 0.615).
- The ring image runs from the inner edge on the left to the outer edge on the right. Alpha varies very little vertically. A radius in Saturn equatorial radii of roughly `1.16 + 1.18 * u` places the outer edges of rings B and A near 1.95 and 2.27 respectively. This fit uses observed breaks at `u = 0.672` and `u = 0.9404` and the [NASA Saturnian Rings Fact Sheet](https://nssdc.gsfc.nasa.gov/planetary/factsheet/satringfact.html). The map is an artistic opacity profile.
- The source texture for Neptune has a strong cobalt cast. [Oxford's summary of work by Irwin and colleagues](https://www.ox.ac.uk/news/2024-01-05-new-images-reveal-what-neptune-and-uranus-really-look-0) describes a more subtle difference in visible color between the two ice giants.

## File verification

All fourteen original files were decoded and checked against the dimensions above. To verify the local copies from the project root, run the following command.

```sh
shasum -a 256 --check <<'MAPS'
88ab060b6e7d241cfc590c69f528fab2b3247b738d40124cb590999a6fe44abc  assets/maps/earth.jpg
c792eca228989d36ebb45d3ea6ff1198be5e21a25d70d2fbcb2124ffd14ba7f5  assets/maps/clouds.jpg
9894e83a585a22c1c425e7ca4f987a9ba625bf08ecee45d3c9dcacae3c2ad5f7  assets/maps/night.jpg
194e67ef7f14dd50b402a1a6f8c7ed55810e16515b95f7736091951efe8dc3fb  assets/maps/specular.tif
d1875bcec83588ca25e4802e576f6bb9f88b39e1e403cb41ff55867419c54796  assets/maps/moon.jpg
5c8bd885ae3571c6ba2cd34b3446b9c6d767e314bf0ee8c1d5c147cadd388fc3  assets/maps/mercury.jpg
a14aeba3c6ad7a56f989bb32008dec548077aeded420495b34df98f2dc14ba91  assets/maps/venus.jpg
4cc52149924abc6ae507d63032f994e1d42a55cb82c09e002d1a567ff66c23ee  assets/maps/mars.jpg
0bd844bf20822c4e3e80882b077859833c0dac44c7e4e1e0cd63d1b1b6d43085  assets/maps/jupiter.jpg
0d39a4a490c87c3edabe00a3881a29bb3418364178c79c534fe0986e97e09853  assets/maps/saturn.jpg
f1f826933c9ff87d64ecf0518d6256b8ed990b003722794f67e96e3d2b876ae4  assets/maps/ring.png
d15239d46f82d3ea13d2b260b5b29b2a382f42f2916dae0694d0387b1204a09d  assets/maps/uranus.jpg
cb42ea82709741d28b0af44d8b283cbc6dbd0c521a7f0e1e1e010ade00977df6  assets/maps/neptune.jpg
f22b1cfb306ddce72a7e3b628668a0175b745038ce6268557cb2f7f1bdf98b9d  assets/maps/sun.jpg
MAPS
```
