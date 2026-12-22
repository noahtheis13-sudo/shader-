#version 330 core

in vec3 vaPosition;

uniform mat4 projectionMatrix;
uniform mat4 gbufferModelView;

out vec3 viewDir;

void main() {
    viewDir = (gbufferModelView * vec4(vaPosition, 1.0)).xyz;
    vec4 pos = projectionMatrix * vec4(vaPosition.xy, 1.0, 1.0);
    gl_Position = pos.xyww; // immer auf far plane
}
