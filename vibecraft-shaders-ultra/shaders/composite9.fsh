#version 330 core

in vec2 texCoord;

uniform sampler2D colortex3; // rohe SSAO
uniform vec2 texelSize;

out vec4 outAO; // colortex1: geblurte AO (Normalen werden nicht mehr gebraucht)

void main() {
    float sum = 0.0;
    for (int x = -2; x <= 2; x++)
        for (int y = -2; y <= 2; y++)
            sum += texture(colortex3, texCoord + vec2(x, y) * texelSize * 1.5).r;
    outAO = vec4(sum / 25.0, 0.0, 0.0, 1.0);
}
