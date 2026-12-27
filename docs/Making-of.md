# The long way back

I remember what it was like to finish watching a film about the universe and want to go outside. That impulse shaped the last minute of this film.

At the beginning there is light everywhere. After the universe cools, a single high note and a point of light come out of the dark. Generations of stars make and scatter oxygen. One cloud of enriched gas and dust gives rise to our Sun. On the far side of the last planet, the music falls away. For a few seconds we have only a small light to steer by.

The first sign of home is a sliver of blue. Then the shadow of night turns just far enough for lights to appear on land. Listen past the last piano notes.

## Building the journey

**The first star.** A seeded three-dimensional noise field supplies density inside the gas. At each point along the camera ray, the renderer estimates illumination from a young star and the fraction of light that would make it through the intervening dust. The star slowly lines up with the nucleus of a galaxy.

**A bend in the light.** We approximate a nonrotating black hole. For each sightline the shader follows inverse radius as the angle changes, using a second-order numerical integration in Schwarzschild radius units. It checks where the path crosses the thin accretion disk and samples the sky if the ray escapes. Light can reach the camera from several parts of the disk. Differential orbital motion and a directional brightness gradient suggest hot material turning toward us. Exposure, color, photon-ring enhancement and field of view are artistic choices.

**The surface of the Sun.** The camera turns until it grazes the curved photosphere. Short-lived bright threads trace the limb. In a local tangent frame, bundles of warped curves carry bright knots along magnetic arches. The warm palette combines features that a telescope would see at different wavelengths.

**A descent on Mars.** From orbit a long dark mark becomes visible near the equator. As the camera reaches it, the view passes into three-dimensional terrain. An irregular height field with branching ridges gives way to a steep escarpment. The shader traces each view ray, refines the surface crossing and tests for sunlight at increasing distances. Dust softens distant walls. The camera pitches up as the floor comes into view.

**The Great Red Spot.** A heading change brings the spot on the planetary map to the middle of the frame. The lens then banks into a moving three-dimensional cloud layer. Neighboring parts of the storm rotate at different speeds. Each sightline accumulates color and opacity from the near clouds to the distance. Two extra samples toward the Sun model shading by nearby billows. The emerging curve of the storm gives way to the arc of Saturn's rings.

**The rings.** A ray can strike Saturn, cross its rings or miss both. A second ray from a sunlit point on the planet samples the same radial opacity profile. The shadows and the thin lines retain their relationship as the camera descends. The close ice is a separate, seeded population of fragments with perspective, depth and individual rotation.

**Earthrise.** The Earth subtends about 1.9 degrees from the Moon. A long lens frames that view as the local horizon turns. The camera continues toward Earth, passing through the scale change without a cut. City lights, reflected sunlight on water, a layer of clouds and their displaced shadows are shaded separately.

**The negative.** Each output pixel integrates four samples across the image plane and shutter interval. A floating-point light buffer feeds a multiscale bloom pass before tone mapping, grain and a direct conversion to 10-bit Rec. 709 video. The picture was computed locally using an Apple M4. The source contains no prerecorded video frames.

## What is imagined

This is an artistic flight. The thermal opening gives visible contrast to tiny fluctuations. The camera does not observe a literal explosion from outside the universe. The Milky Way panorama, Hubble image of M101 and Webb infrared view of Carina supply different visual references. They do not form one continuous measured region. Carina suggests stellar nurseries in general. The film makes no claim that the Sun formed there.

Time, orbital speeds, apparent sizes, exposure and viewpoints change for the story. The lunar landscape combines a Moon map with procedural impact relief. The canyon geography, cloud rotation, magnetic arches and rapid changes in perspective are artistic interpretations. The hot solar image combines light from several layers of the atmosphere. The ice giants have enhanced contrast, especially around Neptune's storms. Earth's maps combine observations taken at different times. The sounds evoke the sensation of the journey, including the final shore. They are original generated sounds.

[Scientific references](../sources/research.md) · [Image credits](../sources/sky.md) · [Planetary textures](../sources/maps.md)
