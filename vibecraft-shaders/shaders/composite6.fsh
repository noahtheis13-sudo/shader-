#version 330 core

in vec2 texCoord;

uniform sampler2D colortex2; // beleuchtete Szene
uniform sampler2D colortex6; // fertiger Bloom
uniform sampler2D colortex5; // breite Bloom-Stufe
uniform sampler2D noisetex;
uniform float frameTime;

out vec4 outScene; // colortex0

void main() {
    vec3 scene = texture(colortex2, texCoord).rgb;
    // Bloom-Dirt: leichte ungleichmäßige Struktur statt klinisch sauberem Glow
    float dirt = 0.75 + 0.5 * texture(noisetex, texCoord * 3.0 + frameTime * 0.01).r;
    vec3 bloom = texture(colortex6, texCoord).rgb * dirt;
    vec3 bloomWide = texture(colortex5, texCoord).rgb * dirt;
    outScene = vec4(scene + bloom * 0.6 + bloomWide * 0.5, 1.0);
}
