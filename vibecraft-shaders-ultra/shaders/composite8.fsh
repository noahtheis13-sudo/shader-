#version 330 core

in vec2 texCoord;

uniform sampler2D colortex6; // fertiger Bloom
uniform vec2 texelSize;

out vec4 outWide; // colortex5: extra breite Bloom-Stufe

void main() {
    vec3 sum = texture(colortex6, texCoord).rgb * 0.4;
    vec2 o1 = texelSize * 4.0;
    vec2 o2 = texelSize * 9.0;
    sum += (texture(colortex6, texCoord + o1).rgb + texture(colortex6, texCoord - o1).rgb
          + texture(colortex6, texCoord + vec2(o1.x, -o1.y)).rgb + texture(colortex6, texCoord + vec2(-o1.x, o1.y)).rgb) * 0.12;
    sum += (texture(colortex6, texCoord + o2).rgb + texture(colortex6, texCoord - o2).rgb
          + texture(colortex6, texCoord + vec2(o2.x, -o2.y)).rgb + texture(colortex6, texCoord + vec2(-o2.x, o2.y)).rgb) * 0.035;
    outWide = vec4(sum, 1.0);
}
