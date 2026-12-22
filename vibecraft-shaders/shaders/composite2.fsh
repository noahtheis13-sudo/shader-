#version 330 core

in vec2 texCoord;

uniform sampler2D colortex0; // Szene
uniform sampler2D colortex1; // geblurte SSAO (von composite9)
uniform sampler2D depthtex0;
uniform sampler2D shadowtex0;
uniform sampler2D noisetex;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform float rainStrength;
uniform float frameTime;
uniform int isEyeInWater;

out vec4 outLit; // colortex2

float linearizeDepth(float d, float near, float far) {
    return near * far / (far - d * (far - near));
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void main() {
    vec3 scene = texture(colortex0, texCoord).rgb;
    float ao = texture(colortex1, texCoord).r;
    float depth = texture(depthtex0, texCoord).r;

    float near = 0.05;
    float far = gbufferProjection[3][2] / (gbufferProjection[2][2] + 1.0);
    float viewDist = depth >= 1.0 ? far : linearizeDepth(depth, near, far);

    vec4 ndc = vec4(texCoord * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos4 = gbufferProjectionInverse * ndc;
    vec3 viewPos = viewPos4.xyz / viewPos4.w;
    vec3 worldPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;

    // Volumetrisches Licht / Godrays Richtung Sonne
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    vec3 rayDir = normalize(viewPos);
    float density = 0.045 * (1.0 - rainStrength * 0.6);
    float accum = 0.0;
    float jitter = hash12(texCoord * 913.7 + frameTime) * 0.5;
    float stepLen = min(viewDist, 60.0) / 24.0;
    for (int i = 0; i < 24; i++) {
        float t = (float(i) + jitter) * stepLen;
        vec3 sp = worldPos + (gbufferModelViewInverse * vec4(rayDir * t, 0.0)).xyz;
        vec4 spos = shadowProjection * shadowModelView * vec4(sp, 1.0);
        vec3 proj = spos.xyz / spos.w * 0.5 + 0.5;
        if (proj.x < 0.0 || proj.x > 1.0 || proj.y < 0.0 || proj.y > 1.0 || proj.z < 0.0 || proj.z > 1.0) continue;
        float sd = texture(shadowtex0, proj.xy).r;
        accum += (proj.z <= sd + 0.002) ? 1.0 : 0.0;
    }
    float nightFactor = clamp(-sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    float godray = accum / 24.0 * density * viewDist * (dayFactor * 0.6 + nightFactor * 0.15); // auch Mond-Godrays

    vec3 fogTint = mix(fogColor * 0.7, vec3(1.0, 0.9, 0.7), dayFactor);
    if (isEyeInWater != 0) {
        // Unterwasser: Godrays werden blau-grün und dichter
        fogTint = mix(fogTint, vec3(0.04, 0.22, 0.3), 0.8);
        godray *= 1.6;
    }
    vec3 lit = scene * ao + fogTint * godray;

    // Höhennebel: dichter am Boden, leicht animiert durch Noise
    float heightFog = clamp(1.0 - worldPos.y / 80.0, 0.0, 1.0);
    float fogNoise = texture(noisetex, worldPos.xz * 0.01 + frameTime * 0.01).r;
    lit = mix(lit, fogColor * (0.7 + 0.3 * dayFactor), heightFog * (0.22 + 0.16 * fogNoise) * (1.0 - rainStrength * 0.5));

    outLit = vec4(lit, 1.0);
}
