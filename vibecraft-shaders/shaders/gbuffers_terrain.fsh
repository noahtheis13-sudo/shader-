#version 330 core

in vec2 texCoord;
in vec4 color;
in vec2 lmCoord;
in vec3 viewNormal;
in vec3 worldPos;
in vec4 shadowPos;

uniform sampler2D gtexture;
uniform sampler2D shadowtex0;
uniform sampler2D noisetex;
uniform mat4 gbufferModelView;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform float rainStrength;
uniform float wetness;
uniform float alphaTestRef;
uniform float frameTime;
uniform int isEyeInWater;

out vec4 outScene;   // colortex0: HDR Szene
out vec4 outNormal;  // colortex1: View-Normale + AO
out vec4 outParams;  // colortex2: Roughness, Emissive, SkyLight, -

// PCSS: Blocker-Suche bestimmt die Penumbra-Breite, danach gefilterter PCF
float shadowPCSS(vec4 sp, float bias) {
    vec3 proj = sp.xyz / sp.w * 0.5 + 0.5;
    if (proj.x < 0.0 || proj.x > 1.0 || proj.y < 0.0 || proj.y > 1.0 || proj.z > 1.0) return 1.0;
    vec2 texel = 1.0 / vec2(textureSize(shadowtex0, 0));

    // 1) Blocker-Suche (5x5): durchschnittliche Blocker-Distanz
    float blockerSum = 0.0;
    float blockers = 0.0;
    for (int x = -2; x <= 2; x++)
        for (int y = -2; y <= 2; y++) {
            float d = texture(shadowtex0, proj.xy + vec2(x, y) * texel * 2.0).r;
            if (proj.z - bias > d) { blockerSum += d; blockers += 1.0; }
        }
    if (blockers < 0.5) return 1.0;
    float avgBlocker = blockerSum / blockers;

    // 2) Penumbra aus Distanz zwischen Empfänger und Blocker
    float penumbra = clamp((proj.z - avgBlocker) * 300.0, 1.0, 6.0);

    // 3) PCF mit variabler Filterbreite
    float shadow = 0.0;
    for (int x = -2; x <= 2; x++)
        for (int y = -2; y <= 2; y++) {
            float d = texture(shadowtex0, proj.xy + vec2(x, y) * texel * penumbra).r;
            shadow += (proj.z - bias <= d) ? 1.0 : 0.0;
        }
    return shadow / 25.0;
}

void main() {
    vec3 V = normalize(-(gbufferModelView * vec4(worldPos, 1.0)).xyz);
    float dist = length((gbufferModelView * vec4(worldPos, 1.0)).xyz);

    // Parallax Occlusion Mapping (nur für opake Flächen; Height aus Luminanz)
    vec2 pomUV = texCoord;
    vec4 texBase = texture(gtexture, texCoord);
    if (texBase.a >= alphaTestRef) {
        vec3 N0 = normalize(viewNormal);
        vec3 T = normalize(cross(N0, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0));
        vec3 B = cross(N0, T);
        vec3 vTS = vec3(dot(V, T), dot(V, B), dot(V, N0));
        vec2 p = vTS.xy / max(vTS.z, 0.1) * 0.05;
        float stepDepth = 1.0 / 12.0;
        float curDepth = 0.0;
        vec2 dUV = p / 12.0;
        float h = dot(texture(gtexture, pomUV).rgb, vec3(0.299, 0.587, 0.114));
        for (int i = 0; i < 12; i++) {
            if (curDepth >= h) break;
            pomUV -= dUV;
            curDepth += stepDepth;
            h = dot(texture(gtexture, pomUV).rgb, vec3(0.299, 0.587, 0.114));
        }
    }
    vec4 tex = texture(gtexture, pomUV) * color;
    if (tex.a < alphaTestRef) discard;

    vec3 N = normalize(viewNormal);
    // Detail-Normale aus Noise (günstige Oberflächenstruktur)
    vec3 detail = texture(noisetex, worldPos.xz * 0.5 + worldPos.y * 0.25).rgb * 2.0 - 1.0;
    N = normalize(N + detail * 0.08);
    vec3 sunView = normalize(mat3(gbufferModelView) * sunPosition);
    float ndotl = max(dot(N, sunView), 0.0);

    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    float nightFactor = clamp(-sunPosition.y / 15.0 + 0.5, 0.0, 1.0);

    float skyLight = lmCoord.x;
    float blockLight = lmCoord.y;
    bool emissive = blockLight > 0.85 && ndotl < 0.01;

    // Basis-Ambiente (Hemisphaere)
    vec3 skyAmb = mix(vec3(0.10, 0.12, 0.16), vec3(0.35, 0.45, 0.60), dayFactor) * (0.6 + 0.4 * skyLight);
    vec3 groundAmb = vec3(0.08, 0.07, 0.06) * (0.5 + 0.5 * skyLight);
    vec3 ambient = mix(groundAmb, skyAmb, N.y * 0.5 + 0.5);

    // Sonne + Mond
    vec3 sunCol = vec3(1.0, 0.85, 0.65) * 2.2 * dayFactor;
    vec3 moonCol = vec3(0.6, 0.7, 1.0) * 0.35 * nightFactor;

    float slopeBias = 0.005 + 0.02 * (1.0 - abs(N.y));
    float shadow = shadowPCSS(shadowPos, slopeBias);
    // Schatten faden mit Distanz aus (spart Artefakte in der Ferne)
    shadow = mix(shadow, 1.0, smoothstep(90.0, 150.0, dist));

    // Wolkenschatten: weiche Abdunklung des Sonnenlichts durch ziehende Wolken
    float cloud = texture(noisetex, worldPos.xz * 0.004 + frameTime * vec2(0.0025, 0.0015)).r;
    float cloudShadow = smoothstep(0.5, 0.85, cloud) * dayFactor * (1.0 - rainStrength * 0.7);
    shadow *= 1.0 - cloudShadow * 0.65;

    vec3 direct = sunCol * ndotl * shadow + moonCol * max(dot(N, -sunView), 0.0) * shadow;

    // Fackellicht: warmes, leicht flackerndes Blocklicht
    float flicker = 0.88 + 0.12 * sin(frameTime * 13.0 + worldPos.x * 7.3 + worldPos.z * 5.1);
    vec3 torch = vec3(1.0, 0.62, 0.3) * pow(blockLight, 3.0) * 1.1 * flicker;
    direct += torch;

    // Regenpfuetzen: nasse, ebene Flaechen werden glaenzend
    float puddle = wetness * step(0.7, N.y) * skyLight;
    float roughness = mix(0.85, 0.05, puddle);

    // Specular (GGX-Approx)
    vec3 H = normalize(sunView + V);
    float specPow = mix(32.0, 512.0, 1.0 - roughness);
    float spec = pow(max(dot(N, H), 0.0), specPow) * (1.0 - roughness) * shadow * dayFactor;

    // Pfützen spiegeln den Himmel ( Fresnel-artig )
    vec3 skyRefl = mix(vec3(0.05, 0.07, 0.12), vec3(0.45, 0.6, 0.85), dayFactor);
    float puddleRefl = puddle * pow(1.0 - max(dot(N, V), 0.0), 3.0);
    // Regentropfen-Rippel auf den Pfützen
    puddleRefl *= 1.0 - 0.3 * rainStrength * (0.5 + 0.5 * sin(frameTime * 6.0 + worldPos.x * 8.0 + worldPos.z * 8.0));

    vec3 col = tex.rgb * (ambient + direct);
    col += skyRefl * puddleRefl * 0.7;
    col += vec3(1.0, 0.9, 0.7) * spec * tex.rgb * 0.5;
    if (emissive) col = tex.rgb * 2.5;

    // Nebel
    float fogF = 1.0 - exp(-dist * dist * 0.00004 * (1.0 + rainStrength * 2.0));
    vec3 fogCol = mix(fogColor, fogColor * 0.6, rainStrength);
    col = mix(col, fogCol, clamp(fogF, 0.0, 1.0));

    // Unterwasser: Caustics + bläuliche Tönung
    if (isEyeInWater != 0) {
        vec2 cauv = worldPos.xz * 0.35 + frameTime * vec2(0.06, 0.045);
        float caustic = pow(texture(noisetex, cauv).r + texture(noisetex, cauv * 1.7 + frameTime * 0.08).r, 2.0);
        col += vec3(0.1, 0.35, 0.4) * caustic * 0.6 * skyLight;
        col = mix(col, vec3(0.02, 0.12, 0.18), 0.35);
        float uwFog = 1.0 - exp(-dist * 0.08);
        col = mix(col, vec3(0.01, 0.1, 0.16), clamp(uwFog, 0.0, 1.0));
    }

    float ao = 0.4 + 0.6 * skyLight;
    outScene = vec4(col, tex.a); // Alpha durchreichen: Glas/Transluzenz bleibt transparent
    outNormal = vec4(N * 0.5 + 0.5, ao);
    outParams = vec4(roughness, emissive ? 1.0 : 0.0, skyLight, 0.0);
}
