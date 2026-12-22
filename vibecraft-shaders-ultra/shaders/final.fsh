#version 330 core

in vec2 texCoord;

uniform sampler2D colortex2; // Szene + Bloom + TAA/Motion Blur
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferModelView;
uniform vec3 sunPosition;
uniform vec2 texelSize;
uniform float frameTime;
uniform float frameCounter;
uniform int isEyeInWater;

out vec4 fragColor;

float linearizeDepth(float d, float near, float far) {
    return near * far / (far - d * (far - near));
}

// ACES Filmic Tonemapping (Narkowicz)
vec3 aces(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// 4x4 Bayer-Matrix für ordered Dithering (reduziert Banding)
float bayer4(vec2 px) {
    int x = int(mod(px.x, 4.0));
    int y = int(mod(px.y, 4.0));
    const float B[16] = float[](
        0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
        3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
    return (B[x + y * 4] + 0.5) / 16.0;
}

vec3 sampleDoF(vec2 uv, float coc) {
    if (coc < 0.5) return texture(colortex2, uv).rgb;
    vec3 sum = texture(colortex2, uv).rgb;
    float r = texelSize.x * coc * 0.02;
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 2.399963;
        vec2 off = vec2(cos(a), sin(a)) * r * (1.0 + float(i) * 0.35);
        sum += texture(colortex2, uv + off).rgb;
    }
    return sum / 13.0;
}

void main() {
    // Unterwasser: wabernde Verzerrung des Bildes
    vec2 uv = texCoord;
    if (isEyeInWater != 0) {
        uv += vec2(sin(uv.y * 40.0 + frameTime * 3.0), cos(uv.x * 40.0 + frameTime * 2.4)) * 0.004;
    }

    float near = 0.05;
    float far = gbufferProjection[3][2] / (gbufferProjection[2][2] + 1.0);
    float depth = texture(depthtex0, uv).r;
    float dist = linearizeDepth(depth, near, far);

    // Depth of Field: Fokus bei ~12m
    float coc = clamp((dist - 12.0) / 60.0, -1.0, 1.0) * 6.0;
    vec3 hdr = sampleDoF(uv, abs(coc));

    // Chromatische Aberration (radial)
    vec2 ca = (uv - 0.5) * 0.004;
    hdr.r = texture(colortex2, uv + ca).r;
    hdr.b = texture(colortex2, uv - ca).b;

    // FXAA
    vec3 rgbNW = texture(colortex2, uv + vec2(-1.0, -1.0) * texelSize).rgb;
    vec3 rgbNE = texture(colortex2, uv + vec2(1.0, -1.0) * texelSize).rgb;
    vec3 rgbSW = texture(colortex2, uv + vec2(-1.0, 1.0) * texelSize).rgb;
    vec3 rgbSE = texture(colortex2, uv + vec2(1.0, 1.0) * texelSize).rgb;
    vec3 rgbM = hdr;
    vec3 luma = vec3(0.299, 0.587, 0.114);
    float lNW = dot(rgbNW, luma), lNE = dot(rgbNE, luma);
    float lSW = dot(rgbSW, luma), lSE = dot(rgbSE, luma);
    float lM = dot(rgbM, luma);
    float lMin = min(lM, min(min(lNW, lNE), min(lSW, lSE)));
    float lMax = max(lM, max(max(lNW, lNE), max(lSW, lSE)));
    vec2 dir = vec2(-((lNW + lNE) - (lSW + lSE)), ((lNW + lSW) - (lNE + lSE)));
    float dirReduce = max((lNW + lNE + lSW + lSE) * 0.25 * 0.125, 1.0 / 128.0);
    float rcpDir = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirReduce);
    dir = clamp(dir * rcpDir, vec2(-8.0), vec2(8.0)) * texelSize;
    vec3 fxaa = 0.5 * (texture(colortex2, uv + dir * (1.0 / 3.0 - 0.5)).rgb
                    + texture(colortex2, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
    fxaa = mix(hdr, fxaa, clamp(lMax - lMin, 0.0, 1.0) > 0.03 ? 1.0 : 0.0);

    // Anamorpher Sonnen-Streak
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    vec4 sunClip = gbufferProjection * gbufferModelView * vec4(normalize(sunPosition), 0.0);
    vec2 sunUV = sunClip.xy / sunClip.w * 0.5 + 0.5;
    if (sunClip.w > 0.0 && dayFactor > 0.05) {
        float streak = 0.0;
        for (int i = -6; i <= 6; i++) {
            vec2 suv = vec2(sunUV.x + float(i) * texelSize.x * 14.0, uv.y);
            if (suv.x < 0.0 || suv.x > 1.0) continue;
            streak += texture(colortex2, suv).g;
            vec2 suvV = vec2(uv.x, sunUV.y + float(i) * texelSize.y * 14.0); // vertikaler Streak
            if (suvV.y >= 0.0 && suvV.y <= 1.0) streak += texture(colortex2, suvV).g * 0.6;
        }
        fxaa += vec3(1.0, 0.85, 0.6) * streak / 21.0 * 0.12 * dayFactor;

        // Lens-Flare-Geister: farbige Lichtflecken auf der Achse Sonne -> Bildmitte
        vec2 toCenter = 0.5 - sunUV;
        for (int i = 1; i <= 5; i++) {
            vec2 g = sunUV + toCenter * float(i) * 0.32;
            float d = length((uv - g) / (texelSize * 260.0));
            float ghost = smoothstep(0.6, 0.0, d);
            fxaa += vec3(1.0, 0.55 + 0.08 * float(i), 0.3) * ghost * 0.025 * dayFactor;
        }
    }

    // CAS-Schärfung: leichter Kontrast-Sharpen über 4-Nachbarn
    vec3 nb = texture(colortex2, uv + vec2(0.0, texelSize.y)).rgb
            + texture(colortex2, uv - vec2(0.0, texelSize.y)).rgb
            + texture(colortex2, uv + vec2(texelSize.x, 0.0)).rgb
            + texture(colortex2, uv - vec2(texelSize.x, 0.0)).rgb;
    fxaa += clamp((fxaa * 4.0 - nb) * 0.25, vec3(-0.04), vec3(0.04));

    // Exposure nach Tageszeit: nachts dunkler, tags heller
    float exposure = mix(0.45, 1.2, clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0));

    // Tonemapping + Gamma
    vec3 mapped = aces(fxaa * 1.15 * exposure);
    mapped = pow(mapped, vec3(1.0 / 2.2));

    // Teal-Orange Color-Grading
    vec3 lumaW = vec3(0.299, 0.587, 0.114);
    float l = dot(mapped, lumaW);
    mapped = mix(mapped, mapped * vec3(0.88, 1.0, 1.12), (1.0 - l) * 0.18); // Schatten -> Teal
    mapped = mix(mapped, mapped * vec3(1.08, 1.0, 0.88), l * 0.18);           // Lichter -> Warm

    // Sättigung leicht anheben
    float satL = dot(mapped, lumaW);
    mapped = mix(vec3(satL), mapped, 1.08);

    // Vignette
    vec2 q = uv - 0.5;
    mapped *= 1.0 - dot(q, q) * 0.55;

    // Unterwasser-Farbton
    if (isEyeInWater != 0) mapped = mix(mapped, mapped * vec3(0.4, 0.8, 1.0), 0.35);

    // Filmkorn + Bayer-Dithering gegen Banding
    float grain = hash12(uv * (1920.0 + frameCounter) + frameTime) - 0.5;
    float dither = bayer4(uv / texelSize) - 0.5;
    mapped += (grain * 0.012) + (dither * 1.5 / 255.0);

    fragColor = vec4(mapped, 1.0);
}
