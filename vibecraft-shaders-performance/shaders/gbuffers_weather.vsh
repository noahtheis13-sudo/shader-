#version 330 core

in vec3 vaPosition;

uniform mat4 projectionMatrix;
uniform mat4 gbufferModelView;

out vec3 viewDir;
out vec2 texCoord;

void main() {
    viewDir = (gbufferModelView * vec4(vaPosition, 1.0)).xyz;
    texCoord = vaPosition.xy * 0.5 + 0.5;
    gl_Position = projectionMatrix * vec4(vaPosition.xy, 0.0, 1.0);
}
