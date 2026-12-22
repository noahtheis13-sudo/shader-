#version 330 core

in vec3 viewDir;

uniform sampler2D noisetex;
uniform vec3 sunPosition;
uniform float frameTime;
uniform float rainStrength;

out vec4 outScene;

float cloudNoise(vec2 p) {
    float n = 0.0;
    float amp = 0.55;
    for (int i = 0; i < 4; i++) {
        n += texture(noisetex, p).r * amp;
        p = p * 2.1 + vec2(17.3, 9.1);
        amp *= 0.5;
    }
    return n;
}

void main() {
    vec3 dir = normalize(viewDir);
    if (dir.y < 0.02) discard;

    // Wolken auf eine Ebene projizieren
    float t = 320.0 / dir.y;
    vec2 cloudUV = dir.xz * t * 0.0016 + frameTime * vec2(0.004, 0.002);
    float n = cloudNoise(cloudUV);
    float cover = smoothstep(0.55 - rainStrength * 0.15, 0.75 - rainStrength * 0.15, n);

    // Cirrus: hohe, dünne Schleierwolken als zweite Schicht
    vec2 cirrusUV = dir.xz * t * 0.0006 + frameTime * vec2(0.008, 0.005);
    float cirrus = smoothstep(0.6, 0.9, cloudNoise(cirrusUV)) * smoothstep(0.02, 0.15, dir.y);
    cover = max(cover, cirrus * 0.4);

    float dayFactor = clamp(sunPosition.y / 15.0 + 0.5, 0.0, 1.0);
    // Sonnenzugewandte Seite der Wolken heller
    float facing = clamp(dot(normalize(dir), normalize(sunPosition)), 0.0, 1.0);
    vec3 lit = mix(vec3(0.25, 0.26, 0.3), vec3(1.0, 0.98, 0.95), dayFactor) * (0.75 + 0.45 * facing * dayFactor);
    vec3 shade = mix(vec3(0.1, 0.1, 0.14), vec3(0.55, 0.58, 0.65), dayFactor);
    vec3 col = mix(shade, lit, smoothstep(0.4, 0.9, n)) * (1.0 - rainStrength * 0.4);

    outScene = vec4(col, cover * 0.85);
}
