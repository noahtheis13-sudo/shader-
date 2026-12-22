#version 330 core

in vec3 vaPosition;
in vec4 vaColor;
in vec2 vaUV0;

uniform mat4 modelViewMatrix;
uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec2 taaOffset;

out vec2 texCoord;
out vec4 color;

void main() {
    texCoord = vaUV0;
    color = vaColor;

    vec4 viewPos = modelViewMatrix * vec4(vaPosition, 1.0);
    vec4 worldPos = gbufferModelViewInverse * viewPos;
    vec4 shadowViewPos = shadowModelView * worldPos;
    gl_Position = shadowProjection * shadowViewPos;
    gl_Position.xy += taaOffset * gl_Position.w;
}
