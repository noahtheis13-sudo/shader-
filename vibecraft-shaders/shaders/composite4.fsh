#version 330 core

in vec2 texCoord;

uniform sampler2D colortex4;
uniform vec2 texelSize;

out vec4 outBlur; // colortex5, horizontal

void main() {
    vec3 sum = texture(colortex4, texCoord).rgb * 0.227027;
    vec2 o1 = vec2(texelSize.x * 2.7692307692);
    vec2 o2 = vec2(texelSize.x * 6.4615384615);
    sum += texture(colortex4, texCoord + o1).rgb * 0.3162162162;
    sum += texture(colortex4, texCoord - o1).rgb * 0.3162162162;
    sum += texture(colortex4, texCoord + o2).rgb * 0.0702702703;
    sum += texture(colortex4, texCoord - o2).rgb * 0.0702702703;
    outBlur = vec4(sum, 1.0);
}
