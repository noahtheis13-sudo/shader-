#version 330 core

in vec2 texCoord;

uniform sampler2D colortex2;
uniform vec3 sunPosition;

out vec4 outBright; // colortex4

void main() {
    vec3 c = texture(colortex2, texCoord).rgb;
    float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
    // Adaptiver Threshold: nachts glüht schon weniger Licht in den Bloom
    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    float threshold = mix(1.05, 0.6, dayFactor);
    float w = smoothstep(threshold, threshold + 0.7, luma);
    outBright = vec4(c * w, 1.0);
}
