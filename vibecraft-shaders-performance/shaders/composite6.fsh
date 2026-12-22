#version 330 core

in vec2 texCoord;

uniform sampler2D colortex2; // beleuchtete Szene
uniform sampler2D colortex6; // fertiger Bloom
uniform sampler2D colortex5; // breite Bloom-Stufe

out vec4 outScene; // colortex0

void main() {
    vec3 scene = texture(colortex2, texCoord).rgb;
    vec3 bloom = texture(colortex6, texCoord).rgb;
    vec3 bloomWide = texture(colortex5, texCoord).rgb;
    outScene = vec4(scene + bloom * 0.6 + bloomWide * 0.5, 1.0);
}
