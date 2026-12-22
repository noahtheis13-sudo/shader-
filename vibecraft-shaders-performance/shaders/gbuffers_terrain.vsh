#version 330 core

in vec3 vaPosition;
in vec4 vaColor;
in vec2 vaUV0;
in vec4 vaUV2;
in vec3 vaNormal;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform float frameTime;
uniform vec2 taaOffset;

out vec2 texCoord;
out vec4 color;
out vec2 lmCoord;
out vec3 viewNormal;
out vec3 worldPos;
out vec4 shadowPos;

const float WAVING_SPEED = 0.6;

void main() {
    texCoord = vaUV0;
    color = vaColor;
    lmCoord = vaUV2.xy;
    viewNormal = mat3(modelViewMatrix) * vaNormal;

    vec4 wp = gbufferModelViewInverse * modelViewMatrix * vec4(vaPosition, 1.0);

    // Waving: nur oberseitennahe Normalen (Pflanzen, Gras) schwanken leicht
    if (vaNormal.y > 0.5) {
        float t = frameTime * WAVING_SPEED;
        float sway = sin(t + wp.x * 0.35 + wp.z * 0.27) * 0.035
                   + sin(t * 1.7 + wp.z * 0.5) * 0.02;
        wp.x += sway;
        wp.z += sway * 0.6;
    }

    worldPos = wp.xyz;
    shadowPos = shadowProjection * shadowModelView * wp;
    gl_Position = projectionMatrix * gbufferModelView * wp;
    gl_Position.xy += taaOffset * gl_Position.w;
}
