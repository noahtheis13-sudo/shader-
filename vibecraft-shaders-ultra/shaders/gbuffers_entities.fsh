#version 330 core

in vec2 texCoord;
in vec4 color;
in vec2 lmCoord;
in vec3 viewNormal;
in vec3 worldPos;
in vec4 shadowPos;

uniform sampler2D gtexture;
uniform sampler2D shadowtex0;
uniform mat4 gbufferModelView;
uniform vec3 sunPosition;
uniform float alphaTestRef;
uniform float frameTime;

out vec4 outScene;
out vec4 outNormal;
out vec4 outParams;

float shadowPCF(vec4 sp, float bias) {
    vec3 proj = sp.xyz / sp.w * 0.5 + 0.5;
    if (proj.x < 0.0 || proj.x > 1.0 || proj.y < 0.0 || proj.y > 1.0 || proj.z > 1.0) return 1.0;
    float shadow = 0.0;
    vec2 texel = 1.0 / vec2(textureSize(shadowtex0, 0));
    for (int x = -1; x <= 1; x++)
        for (int y = -1; y <= 1; y++) {
            float d = texture(shadowtex0, proj.xy + vec2(x, y) * texel).r;
            shadow += (proj.z - bias <= d) ? 1.0 : 0.0;
        }
    return shadow / 9.0;
}

void main() {
    vec4 tex = texture(gtexture, texCoord) * color;
    if (tex.a < alphaTestRef) discard;

    vec3 N = normalize(viewNormal);
    vec3 sunView = normalize(mat3(gbufferModelView) * sunPosition);
    float ndotl = max(dot(N, sunView), 0.0);
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);

    vec3 ambient = vec3(0.25, 0.28, 0.34) * (0.4 + 0.6 * lmCoord.x);
    vec3 sunCol = vec3(1.0, 0.85, 0.65) * 2.0 * dayFactor;
    float shadow = shadowPCF(shadowPos, 0.008);
    float flicker = 0.88 + 0.12 * sin(frameTime * 13.0 + worldPos.x * 7.3 + worldPos.z * 5.1);
    vec3 torch = vec3(1.0, 0.62, 0.3) * pow(lmCoord.y, 3.0) * 1.1 * flicker;
    vec3 col = tex.rgb * (ambient + sunCol * ndotl * shadow + torch);

    // Rim-Light: Kanten leicht aufhellen für plastischeren Look (V = Blickrichtung in View-Space)
    vec3 V = vec3(0.0, 0.0, 1.0);
    float rim = pow(1.0 - abs(dot(N, V)), 3.0);
    col += vec3(0.4, 0.45, 0.55) * rim * (0.3 + 0.7 * lmCoord.x) * dayFactor;

    outScene = vec4(col, tex.a);
    outNormal = vec4(N * 0.5 + 0.5, lmCoord.x);
    outParams = vec4(0.6, 0.0, lmCoord.x, 0.0);
}
