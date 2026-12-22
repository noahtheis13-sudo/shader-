#version 330 core

in vec2 vaPosition;

out vec2 texCoord;

void main() {
    texCoord = vaPosition * 0.5 + 0.5;
    gl_Position = vec4(vaPosition, 0.0, 1.0);
}
