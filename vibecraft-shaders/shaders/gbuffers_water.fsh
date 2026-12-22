#version 330 core

in vec2 texCoord;
in vec4 color;
in vec2 lmCoord;
in vec3 viewNormal;
in vec3 viewPos;
in vec3 worldPos;

uniform sampler2D gtexture;
uniform sampler2D noisetex;
uniform sampler2D depthtex0;
uniform sampler2D colortex0;
uniform mat4 gbufferModelView;
uniform mat4 gbufferProjection;
uniform vec3 sunPosition;
uniform vec3 fogColor;
uniform float frameTime;
uniform float rainStrength;
uniform int isEyeInWater;

out vec4 outScene;
out vec4 outNormal;
out vec4 outParams;

float linearizeDepth(float d, float near, float far) {
    return near * far / (far - d * (far - near));
}

void main() {
    vec4 tex = texture(gtexture, texCoord) * color;

    // Animierte Wellen-Normale aus zwei scrollenden Noise-Layern
    vec2 uv1 = worldPos.xz * 0.08 + frameTime * vec2(0.03, 0.021);
    vec2 uv2 = worldPos.xz * 0.05 - frameTime * vec2(0.017, 0.026);
    vec3 n1 = texture(noisetex, uv1).rgb * 2.0 - 1.0;
    vec3 n2 = texture(noisetex, uv2).rgb * 2.0 - 1.0;
    vec3 N = normalize(viewNormal + (mat3(gbufferModelView) * (n1 + n2)) * 0.25);

    vec3 V = normalize(-viewPos);
    float fresnel = pow(1.0 - max(dot(N, V), 0.0), 5.0);
    fresnel = mix(0.04, 1.0, fresnel);

    // Screen-Space-Reflexion: reflektierten Strahl marched gegen Tiefenpuffer
    vec3 R = reflect(-V, N);
    vec3 reflColor = vec3(0.5, 0.65, 0.8);
    float stepScale = 0.08;
    vec3 marchPos = viewPos;
    for (int i = 0; i < 24; i++) {
        marchPos += R * stepScale;
        vec4 clip = gbufferProjection * vec4(marchPos, 1.0);
        vec2 suv = clip.xy / clip.w * 0.5 + 0.5;
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0 || clip.w < 0.0) break;
        float sceneDepth = linearizeDepth(texture(depthtex0, suv).r, 0.05, 512.0);
        float rayDepth = -marchPos.z;
        if (rayDepth > sceneDepth && rayDepth - sceneDepth < 0.4) {
            reflColor = texture(colortex0, suv).rgb;
            break;
        }
        stepScale *= 1.15;
    }

    // Himmelsfarbe als Fallback-Reflexion
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    vec3 skyRefl = mix(vec3(0.05, 0.07, 0.12), vec3(0.45, 0.6, 0.85), dayFactor);

    // Tiefen-basierte Wasserfarbe: flach = hell/türkis, tief = dunkelblau
    float dist = length(viewPos);
    float sceneDepth = linearizeDepth(texture(depthtex0, texCoord).r, 0.05, 512.0);
    float waterDepth = clamp(sceneDepth - dist, 0.0, 8.0);
    float shallow = 1.0 - waterDepth / 8.0;
    vec3 waterCol = mix(vec3(0.02, 0.09, 0.14), vec3(0.08, 0.38, 0.45), shallow * (0.4 + 0.6 * lmCoord.x));

    // Refraktion: verzerrter Blick auf die Szene hinter dem Wasser
    vec2 refrUV = clamp(texCoord + (n1.xz + n2.xz) * 0.05, 0.001, 0.999);
    vec3 refrCol = texture(colortex0, refrUV).rgb * vec3(0.45, 0.65, 0.75);
    if (isEyeInWater == 0) refrCol *= 0.6;
    refrCol *= exp(-waterDepth * 0.25); // Absorption: tiefer = dunkler/blauer

    vec3 col = mix(refrCol, reflColor, fresnel);
    col = mix(col, waterCol, 0.15);

    // Sonnenglanz (mit Wolkenschatten abgedunkelt)
    vec3 sunView = normalize(mat3(gbufferModelView) * sunPosition);
    vec3 H = normalize(sunView + V);
    float spec = pow(max(dot(N, H), 0.0), 600.0) * dayFactor;
    float cloudW = texture(noisetex, worldPos.xz * 0.004 + frameTime * vec2(0.0025, 0.0015)).r;
    spec *= 1.0 - smoothstep(0.5, 0.85, cloudW) * dayFactor * 0.6;
    col += vec3(1.0, 0.9, 0.7) * spec * 2.0;

    // Mondgllanz nachts
    float nightFactor = clamp(-sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    vec3 moonView = -sunView;
    vec3 Hm = normalize(moonView + V);
    float moonSpec = pow(max(dot(N, Hm), 0.0), 900.0) * nightFactor;
    col += vec3(0.7, 0.8, 1.0) * moonSpec * 1.5;

    // Nebel im Wasser
    float fogF = 1.0 - exp(-dist * 0.02 * (1.0 + rainStrength));
    col = mix(col, fogColor, clamp(fogF, 0.0, 1.0));

    // Küsten-Schaum: wo die Wassertiefe auf die Szenentiefe trifft
    float shore = smoothstep(0.7, 0.0, abs(sceneDepth - dist));
    float foamNoise = texture(noisetex, worldPos.xz * 0.8 + frameTime * 0.12).r;
    col = mix(col, vec3(0.9, 0.95, 1.0), shore * (0.4 + 0.6 * foamNoise) * 0.7);

    // Unterwasser-Tönung
    if (isEyeInWater != 0) {
        col = mix(col, vec3(0.01, 0.1, 0.16), 0.3);
    }

    // Regentropfen-Ringe auf der Wasseroberfläche
    if (rainStrength > 0.01) {
        vec2 cell = floor(worldPos.xz * 3.0);
        float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
        vec2 center = cell + 0.5 + (h - 0.5) * 0.4;
        float age = fract(frameTime * 1.4 + h);
        float r = length(worldPos.xz * 3.0 - center);
        float ring = smoothstep(0.45, 0.0, abs(r - age * 0.45)) * (1.0 - age);
        col += vec3(0.10, 0.12, 0.14) * ring * rainStrength;
    }

    outScene = vec4(col, mix(0.65, 0.9, fresnel));
    outNormal = vec4(N * 0.5 + 0.5, 1.0);
    outParams = vec4(0.05, 0.0, lmCoord.x, 1.0);
}
