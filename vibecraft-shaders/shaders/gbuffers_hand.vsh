#version 330 core

in vec3 vaPosition;
in vec4 vaColor;
in vec2 vaUV0;
in vec4 vaUV2;
in vec3 vaNormal;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform vec2 taaOffset;

out vec2 texCoord;
out vec4 color;
out vec2 lmCoord;
out vec3 viewNormal;

void main() {
    texCoord = vaUV0;
    color = vaColor;
    lmCoord = vaUV2.xy;
    viewNormal = mat3(modelViewMatrix) * vaNormal;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    gl_Position.xy += taaOffset * gl_Position.w;
}
