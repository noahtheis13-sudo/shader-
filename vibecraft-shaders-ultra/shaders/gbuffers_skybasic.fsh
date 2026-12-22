#version 330 core

in vec3 viewDir;

uniform sampler2D noisetex;
uniform vec3 sunPosition;
uniform vec3 fogColor;
uniform float frameTime;
uniform float rainStrength;
uniform float worldTime;

out vec4 outScene;
out vec4 outNormal;
out vec4 outParams;

float hash13(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}

void main() {
    vec3 dir = normalize(viewDir);
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    float nightFactor = 1.0 - dayFactor;

    // Himmelsgradient
    vec3 dayTop = vec3(0.18, 0.38, 0.75);
    vec3 dayHor = vec3(0.65, 0.78, 0.92);
    vec3 nightTop = vec3(0.01, 0.02, 0.05);
    vec3 nightHor = vec3(0.06, 0.08, 0.14);
    vec3 top = mix(nightTop, dayTop, dayFactor);
    vec3 hor = mix(nightHor, dayHor, dayFactor);

    // Sonnenauf-/Untergangs-Glow am Horizont in Sonnenrichtung
    vec3 sunDirH = normalize(sunPosition);
    float horizonSun = pow(max(dot(dir, sunDirH), 0.0), 3.0);
    float sunset = clamp(1.0 - abs(sunPosition.y) * 0.35, 0.0, 1.0);
    hor = mix(hor, vec3(1.0, 0.45, 0.18), horizonSun * sunset * 0.7);

    vec3 col = mix(hor, top, pow(clamp(dir.y, 0.0, 1.0), 0.6));

    // Sonne mit Glow
    vec3 sunDir = normalize(sunPosition);
    float sunDot = max(dot(dir, sunDir), 0.0);
    col += vec3(1.0, 0.85, 0.6) * pow(sunDot, 800.0) * 4.0 * dayFactor; // Kern
    col += vec3(1.0, 0.8, 0.55) * pow(sunDot, 64.0) * 0.10 * dayFactor; // Corona
    col += vec3(1.0, 0.8, 0.55) * pow(sunDot, 8.0) * 0.25 * dayFactor;  // Glow

    // Mond (gegenueber der Sonne) mit Phasen
    vec3 moonDir = -sunDir;
    float moonDot = max(dot(dir, moonDir), 0.0);
    col += vec3(0.8, 0.85, 1.0) * pow(moonDot, 900.0) * 1.5 * nightFactor;
    col += vec3(0.5, 0.6, 0.9) * pow(moonDot, 20.0) * 0.08 * nightFactor;
    // Phase: dunkle Scheibe schiebt sich seitlich vor den Mond (~29.5 Tage Zyklus)
    float phase = fract(worldTime / 708000.0);
    float shift = (phase - 0.5) * 0.22;
    float dark = pow(max(dot(dir, normalize(moonDir + vec3(shift, 0.0, 0.0))), 0.0), 1200.0);
    col -= vec3(0.8, 0.85, 1.0) * dark * 0.95 * nightFactor;
    // Mondkrater: Noise-Struktur auf der Mondscheibe
    if (moonDot > 0.9993 && nightFactor > 0.3) {
        float crater = texture(noisetex, dir.xz / (1.0 - moonDot) * 0.02 + 3.7).r;
        col *= 1.0 - smoothstep(0.55, 0.85, crater) * 0.35;
    }

    // Sterne (nur nachts, funkeln leicht)
    if (nightFactor > 0.05 && dir.y > 0.0) {
        vec3 sp = dir * 220.0;
        vec3 cell = floor(sp);
        float star = hash13(cell);
        if (star > 0.992) {
            float twinkle = 0.6 + 0.4 * sin(frameTime * 3.0 + star * 100.0);
            // Farbvariation: weiß/blau bis warm
            vec3 starTint = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.9, 0.7), hash13(cell + 1.7));
            col += starTint * twinkle * nightFactor * smoothstep(0.0, 0.15, dir.y);
        }
    }

    // Sternschnuppen: kurzer, heller Streifen am Nachthimmel
    if (nightFactor > 0.3 && dir.y > 0.0) {
        float tt = fract(frameTime * 0.045);
        vec2 spos = vec2(hash13(vec3(tt * 91.7, 3.1, 7.7)), hash13(vec3(tt * 57.3, 9.2, 1.3)) * 0.7 + 0.2);
        float d = length(dir.xz / (dir.y + 0.25) - spos);
        float trail = smoothstep(0.09, 0.0, d) * smoothstep(0.0, 0.03, tt) * smoothstep(0.14, 0.07, tt);
        col += vec3(0.9, 0.95, 1.0) * trail * nightFactor * 1.8;
    }

    // Milchstraße: schwaches Sternenband in der Nacht
    if (nightFactor > 0.05 && dir.y > 0.0) {
        float mw = texture(noisetex, dir.xz / (dir.y + 0.35) * 0.4 + frameTime * 0.002).r;
        col += vec3(0.5, 0.6, 0.85) * mw * 0.06 * nightFactor * smoothstep(0.0, 0.25, dir.y);
    }

    // Aurora Borealis: tanzende grüne/violette Bänder
    if (nightFactor > 0.4 && dir.y > 0.05) {
        vec2 auv = vec2(dir.x * 2.0 + frameTime * 0.05, dir.y * 4.0 - frameTime * 0.02);
        float band = texture(noisetex, auv).r;
        float curtain = smoothstep(0.45, 0.9, band) * smoothstep(0.05, 0.3, dir.y) * smoothstep(1.0, 0.4, dir.y);
        vec3 auroraCol = mix(vec3(0.1, 1.0, 0.4), vec3(0.6, 0.2, 1.0), band);
        col += auroraCol * curtain * nightFactor * 0.35;
    }

    // Regenbogen: farbige Bögen um den Antisolarpunkt (~40-42 Grad), bei Regen + tiefem Sonnenstand
    if (rainStrength > 0.1 && sunPosition.y > 0.02 && sunPosition.y < 0.5 && dir.y > 0.0) {
        float cosA = dot(dir, normalize(-sunPosition));
        float w = 0.004;
        float red   = smoothstep(0.743 - w, 0.743, cosA) * (1.0 - smoothstep(0.743, 0.743 + w, cosA));
        float green = smoothstep(0.754 - w, 0.754, cosA) * (1.0 - smoothstep(0.754, 0.754 + w, cosA));
        float blue  = smoothstep(0.766 - w, 0.766, cosA) * (1.0 - smoothstep(0.766, 0.766 + w, cosA));
        col += vec3(red, green, blue) * rainStrength * 0.5;

        // Sekundärer (doppelter) Regenbogen bei ~51 Grad, schwächer und farbgespiegelt
        float cosB = cosA;
        float w2 = 0.006;
        float r2 = smoothstep(0.698 - w2, 0.698, cosB) * (1.0 - smoothstep(0.698, 0.698 + w2, cosB));
        float g2 = smoothstep(0.710 - w2, 0.710, cosB) * (1.0 - smoothstep(0.710, 0.710 + w2, cosB));
        float b2 = smoothstep(0.722 - w2, 0.722, cosB) * (1.0 - smoothstep(0.722, 0.722 + w2, cosB));
        col += vec3(b2, g2, r2) * rainStrength * 0.18; // Farben gespiegelt
    }

    // Horizont-Nebel
    col = mix(fogColor * (1.0 - rainStrength * 0.5), col, smoothstep(-0.05, 0.25, dir.y));
    col *= 1.0 - rainStrength * 0.35;

    outScene = vec4(col, 1.0);
    outNormal = vec4(0.5, 1.0, 0.5, 1.0); // nach oben
    outParams = vec4(1.0, 0.0, 1.0, 0.0);
}
