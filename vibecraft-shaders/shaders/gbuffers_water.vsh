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
uniform float frameTime;
uniform vec2 taaOffset;

out vec2 texCoord;
out vec4 color;
out vec2 lmCoord;
out vec3 viewNormal;
out vec3 viewPos;
out vec3 worldPos;

void main() {
    texCoord = vaUV0;
    color = vaColor;
    lmCoord = vaUV2.xy;
    viewNormal = mat3(modelViewMatrix) * vaNormal;

    // Sanfte Oberflächenwellen direkt im Vertex
    vec3 wp0 = vaPosition;
    wp0.y += sin(frameTime * 1.5 + vaPosition.x * 0.3 + vaPosition.z * 0.35) * 0.03
            + sin(frameTime * 2.3 + vaPosition.z * 0.5) * 0.015;

    vec4 vp = modelViewMatrix * vec4(wp0, 1.0);
    viewPos = vp.xyz;
    worldPos = (gbufferModelViewInverse * vp).xyz;
    gl_Position = projectionMatrix * vp;
    gl_Position.xy += taaOffset * gl_Position.w;
}
