#version 330 core

in vec2 texCoord;

uniform sampler2D colortex0; // aktuelles Bild (Szene + Bloom)
uniform sampler2D colortex7; // akkumulierter Temporal-Puffer (vorheriger Frame)
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferPreviousProjection;
uniform mat4 gbufferPreviousModelView;
uniform vec2 texelSize;

out vec4 outBlur; // colortex2: TAA + Motion Blur
out vec4 outPrev; // colortex7: neue Akkumulation für den nächsten Frame

float linearizeDepth(float d, float near, float far) {
    return near * far / (far - d * (far - near));
}

void main() {
    vec3 current = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    float near = 0.05;
    float far = gbufferProjection[3][2] / (gbufferProjection[2][2] + 1.0);

    // Weltposition rekonstruieren und in den vorherigen Frame projizieren
    vec4 ndc = vec4(texCoord * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos4 = gbufferProjectionInverse * ndc;
    vec3 viewPos = viewPos4.xyz / viewPos4.w;
    vec3 worldPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;

    vec4 prevClip = gbufferPreviousProjection * gbufferPreviousModelView * vec4(worldPos, 1.0);
    vec2 prevUV = prevClip.xy / prevClip.w * 0.5 + 0.5;

    bool valid = prevUV.x > 0.0 && prevUV.x < 1.0 && prevUV.y > 0.0 && prevUV.y < 1.0 && prevClip.w > 0.0;
    vec3 hist = valid ? texture(colortex7, prevUV).rgb : current;

    // TAA: History gegen 3x3-Nachbarschaft clippen (reduziert Ghosting)
    vec3 mn = current, mx = current;
    for (int x = -1; x <= 1; x++)
        for (int y = -1; y <= 1; y++) {
            vec3 s = texture(colortex0, texCoord + vec2(x, y) * texelSize).rgb;
            mn = min(mn, s);
            mx = max(mx, s);
        }
    hist = clamp(hist, mn, mx);

    // Temporal Anti-Aliasing: Akkumulation mit kleinem Gewicht
    vec3 acc = mix(hist, current, 0.12);

    // Motion Blur: bei Kamerabewegung mit der History mischen
    float velocity = length(texCoord - prevUV) * 2.0;
    float blend = clamp(velocity * 6.0, 0.0, 0.45);
    if (depth >= 1.0) blend *= 0.3; // Himmel etwas stabiler
    vec3 result = mix(acc, hist, blend);

    outBlur = vec4(result, 1.0);
    outPrev = vec4(acc, 1.0);
}
