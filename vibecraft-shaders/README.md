# VibeCraft Shaders

Ein komplettes Shaderpack fr **Iris Shaders** (getestet fr Iris 3.x / Minecraft 1.20.6+).

## Installation
1. Pack als ZIP packen (Inhalt: `pack.mcmeta` + `shaders/`-Ordner auf oberster Ebene).
2. In Minecraft: Optionen -> Video-Einstellungen -> Shader-Pakete -> Ordner ffnen.
3. ZIP hineinlegen und in Iris auswhlen.

## Features
- **PCSS**-Schatten: Blocker-Suche bestimmt Penumbra-Breite, winkelabhngiger Bias
- **TAA** (Temporal Anti-Aliasing mit History-Clipping gegen Ghosting)
- PBR-hnliches Lighting (Hemisphren-Ambiente, Sonne/Mond, GGX-Specular)
- Waving fr Pflanzen/Gras
- Regenpftzen (ber Iris-`wetness`), die ebene Flchen spiegeln
- Wasser: animierte Wellen-Normale, Fresnel, Screen-Space-Reflexionen, **Refraktion** der Szene dahinter, Sonnenglanz, Ksten-Schaum, **Regentropfen-Ringe**
- **Pftzen spiegeln den Himmel** (Fresnel-Reflexion bei Regen)
- **Mondlicht wirft Schatten**, **Wolkenschatten auf dem Wasser**
- Sanfte **Oberflchenwellen** im Wasser (Vertex-Displacement)
- Eigenes **Partikel-Programm** (`gbuffers_textured`): Feuer/Funken leuchten und fttern den Bloom
- Eigenes **Beacon-Strahl-Programm** (`gbuffers_beaconbeams`)
- **Echte Transparenz** fr Glas/Transluzenz (Alpha wird durchgereicht)
- Sonnenzugewandte **Wolken-Helligkeit** + **Cirrus-Schleierwolken**, **farbige Sterne**, **Sonnen-Corona**
- **Mondkrater** und **Mondphasen**, **doppelter Regenbogen**, **Mondglanz auf Wasser**
- **Mond-Godrays** nachts, **animierter Noise-Hhennebel**, **Rim-Light** auf Entities
- **Bloom-Dirt** (unregelmiger Glow), **Regentropfen-Rippel auf Pftzen**, **vertikaler+horizontaler Sonnen-Streak**, **Sttigungs-Boost**, **Wasser-Absorption nach Tiefe**

## Profile
- `vibecraft-shaders` = **High** (Standard)
- `vibecraft-shaders-performance` = **Performance** (SSAO 8 Taps, Godrays 12, PCF statt PCSS, kein POM, DoF 4)
- `vibecraft-shaders-ultra` = **Ultra** (POM 20, Godrays 32, SSR 32, DoF 12, extra breiter Bloom)
- **Parallax-Occlusion-Mapping** auf opaken Blcken, **TAA-Jitter** (`taaOffset`), **Schatten-Distanz-Fade**
- Wasser frbt sich **tiefenabhngig** (flach = trkis, tief = dunkelblau)
- **SSAO-Blur** (eigener Pass), **adaptiver Bloom-Threshold** (nachts empfindlicher), **Unterwasser-Godrays**
- Animierter Himmel: Gradient, Sonne + Glow, Mond **mit Phasen**, funkelnde Sterne, **Sternschnuppen**, **Milchstrae**, **Aurora Borealis**, **Regenbogen bei Regen**, Sonnenauf-/Untergangs-Glow, prozedurale Wolken, Regen-Overlay
- **Wolkenschatten** auf dem Terrain, **Fackel-Flackern**, Detail-Normalen
- **Unterwasser-Caustics** + bluliche Tnung, **Ksten-Schaum** am Wasser
- SSAO (16-Tap, ortsbasiert mit Noise-Rotation)
- Volumetrisches Licht / Godrays (24-Schritt-March gegen die Shadowmap) + **Hhennebel**
- Bloom (Brightpass + separabler 9-Tap-Gauss-Blur, 2 Stufen)
- **Motion Blur** (Temporal Reprojection mit vorherigem Frame, kombiniert mit TAA)
- Depth of Field (8-Tap-Bokeh, Fokus ~12 m)
- ACES Filmic Tonemapping + Gamma
- FXAA, **chromatische Aberration**, **anamorpher Sonnen-Streak** + **Lens-Flare-Geister**, **CAS-Schrfung**, **Teal-Orange Color-Grading**, Vignette, Filmkorn + **Bayer-Dithering**, **Unterwasser-Verzerrung**
- Bloom mit verbreitertem Blur-Radius + **zweiter breiter Bloom-Stufe** (2 Mips) fr weichen Glow
- **Exposure nach Tageszeit** (nachts dunkler, tags heller)

## Pass-Struktur
`shadow -> gbuffers_* -> composite1 (SSAO) -> composite2 (AO+Volumetrics+Hhennebel) -> composite3-5 (Bloom) -> composite6 (Combine) -> composite7 (Motion Blur) -> final (DoF+ACES+FXAA+CA+Streak)`
