#version 330 core

in vec3 viewDir;
in vec2 texCoord;

uniform sampler2D noisetex;
uniform float frameTime;
uniform float rainStrength;

out vec4 outScene;

void main() {
    if (rainStrength < 0.01) discard;

    // Fallende Regentropfen als streifige Noise-Spur
    vec2 uv = texCoord * vec2(40.0, 12.0) + vec2(0.0, frameTime * 28.0);
    float streak = texture(noisetex, uv).r;
    float rain = smoothstep(0.72, 0.95, streak) * rainStrength;

    vec3 col = mix(vec3(0.6, 0.7, 0.8), vec3(0.3, 0.35, 0.45), rainStrength);
    outScene = vec4(col * rain * 0.35, rain * 0.25);
}
