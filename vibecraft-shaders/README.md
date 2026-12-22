# VibeCraft Shaders

Ein komplettes Shaderpack für **Iris Shaders** (getestet für Iris 3.x / Minecraft 1.20.6+).

## Installation
1. Pack als ZIP packen (Inhalt: `pack.mcmeta` + `shaders/`-Ordner auf oberster Ebene).
2. In Minecraft: Optionen -> Video-Einstellungen -> Shader-Pakete -> Ordner öffnen.
3. ZIP hineinlegen und in Iris auswählen.

## Features
- **PCSS**-Schatten: Blocker-Suche bestimmt Penumbra-Breite, winkelabhängiger Bias
- **TAA** (Temporal Anti-Aliasing mit History-Clipping gegen Ghosting)
- PBR-ähnliches Lighting (Hemisphären-Ambiente, Sonne/Mond, GGX-Specular)
- Waving für Pflanzen/Gras
- Regenpfützen (über Iris-`wetness`), die ebene Flächen spiegeln
- Wasser: animierte Wellen-Normale, Fresnel, Screen-Space-Reflexionen, **Refraktion** der Szene dahinter, Sonnenglanz, Küsten-Schaum, **Regentropfen-Ringe**
- **Pfützen spiegeln den Himmel** (Fresnel-Reflexion bei Regen)
- **Mondlicht wirft Schatten**, **Wolkenschatten auf dem Wasser**
- Sanfte **Oberflächenwellen** im Wasser (Vertex-Displacement)
- Eigenes **Partikel-Programm** (`gbuffers_textured`): Feuer/Funken leuchten und füttern den Bloom
- Eigenes **Beacon-Strahl-Programm** (`gbuffers_beaconbeams`)
- **Echte Transparenz** für Glas/Transluzenz (Alpha wird durchgereicht)
- Sonnenzugewandte **Wolken-Helligkeit** + **Cirrus-Schleierwolken**, **farbige Sterne**, **Sonnen-Corona**
- **Mondkrater** und **Mondphasen**, **doppelter Regenbogen**, **Mondglanz auf Wasser**
- **Mond-Godrays** nachts, **animierter Noise-Höhennebel**, **Rim-Light** auf Entities
- **Bloom-Dirt** (unregelmäßiger Glow), **Regentropfen-Rippel auf Pfützen**, **vertikaler+horizontaler Sonnen-Streak**, **Sättigungs-Boost**, **Wasser-Absorption nach Tiefe**

## Profile
- `vibecraft-shaders` = **High** (Standard)
- `vibecraft-shaders-performance` = **Performance** (SSAO 8 Taps, Godrays 12, PCF statt PCSS, kein POM, DoF 4)
- `vibecraft-shaders-ultra` = **Ultra** (POM 20, Godrays 32, SSR 32, DoF 12, extra breiter Bloom)
- **Parallax-Occlusion-Mapping** auf opaken Blöcken, **TAA-Jitter** (`taaOffset`), **Schatten-Distanz-Fade**
- Wasser färbt sich **tiefenabhängig** (flach = türkis, tief = dunkelblau)
- **SSAO-Blur** (eigener Pass), **adaptiver Bloom-Threshold** (nachts empfindlicher), **Unterwasser-Godrays**
- Animierter Himmel: Gradient, Sonne + Glow, Mond **mit Phasen**, funkelnde Sterne, **Sternschnuppen**, **Milchstraße**, **Aurora Borealis**, **Regenbogen bei Regen**, Sonnenauf-/Untergangs-Glow, prozedurale Wolken, Regen-Overlay
- **Wolkenschatten** auf dem Terrain, **Fackel-Flackern**, Detail-Normalen
- **Unterwasser-Caustics** + bläuliche Tönung, **Küsten-Schaum** am Wasser
- SSAO (16-Tap, ortsbasiert mit Noise-Rotation)
- Volumetrisches Licht / Godrays (24-Schritt-March gegen die Shadowmap) + **Höhennebel**
- Bloom (Brightpass + separabler 9-Tap-Gauss-Blur, 2 Stufen)
- **Motion Blur** (Temporal Reprojection mit vorherigem Frame, kombiniert mit TAA)
- Depth of Field (8-Tap-Bokeh, Fokus ~12 m)
- ACES Filmic Tonemapping + Gamma
- FXAA, **chromatische Aberration**, **anamorpher Sonnen-Streak** + **Lens-Flare-Geister**, **CAS-Schärfung**, **Teal-Orange Color-Grading**, Vignette, Filmkorn + **Bayer-Dithering**, **Unterwasser-Verzerrung**
- Bloom mit verbreitertem Blur-Radius + **zweiter breiter Bloom-Stufe** (2 Mips) für weichen Glow
- **Exposure nach Tageszeit** (nachts dunkler, tags heller)

## Pass-Struktur
`shadow -> gbuffers_* -> composite1 (SSAO) -> composite2 (AO+Volumetrics+Höhennebel) -> composite3-5 (Bloom) -> composite6 (Combine) -> composite7 (Motion Blur) -> final (DoF+ACES+FXAA+CA+Streak)`
