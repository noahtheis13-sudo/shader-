#version 330 core

in vec2 texCoord;

uniform sampler2D colortex3; // rohe SSAO
uniform vec2 texelSize;

out vec4 outAO; // colortex1: geblurte AO (Normalen werden nicht mehr gebraucht)

void main() {
    float sum = 0.0;
    for (int x = -1; x <= 1; x++)
        for (int y = -1; y <= 1; y++)
            sum += texture(colortex3, texCoord + vec2(x, y) * texelSize * 1.5).r;
    outAO = vec4(sum / 9.0, 0.0, 0.0, 1.0);
}
