#version 330 core

in vec2 texCoord;
in vec4 color;

uniform sampler2D gtexture;
uniform float alphaTestRef;

out vec4 fragColor;

void main() {
    vec4 tex = texture(gtexture, texCoord) * color;
    if (tex.a < alphaTestRef) discard;
    fragColor = vec4(1.0);
}
