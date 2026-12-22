#version 330 core

in vec2 texCoord;

uniform sampler2D colortex1; // Normale + AO
uniform sampler2D depthtex0;
uniform sampler2D noisetex;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform vec2 texelSize;

out vec4 outAO; // colortex3

float linearizeDepth(float d, float near, float far) {
    return near * far / (far - d * (far - near));
}

const vec3 KERNEL[16] = vec3[](
    vec3(0.53, 0.31, 0.76), vec3(-0.44, 0.62, 0.64), vec3(0.71, -0.55, 0.48),
    vec3(-0.82, -0.19, 0.55), vec3(0.19, -0.79, 0.60), vec3(-0.36, -0.86, 0.38),
    vec3(0.88, 0.22, 0.38), vec3(-0.60, 0.48, -0.62), vec3(0.05, 0.91, -0.41),
    vec3(-0.13, -0.35, -0.92), vec3(0.49, -0.61, -0.59), vec3(-0.95, 0.18, 0.26),
    vec3(0.33, 0.79, -0.53), vec3(-0.57, 0.05, 0.81), vec3(0.25, -0.97, -0.17),
    vec3(-0.08, 0.44, 0.90)
);

void main() {
    float depth = texture(depthtex0, texCoord).r;
    if (depth >= 1.0) { outAO = vec4(1.0); return; }

    float near = 0.05;
    float far = gbufferProjection[3][2] / (gbufferProjection[2][2] + 1.0);
    float viewDist = linearizeDepth(depth, near, far);

    vec4 ndc = vec4(texCoord * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos4 = gbufferProjectionInverse * ndc;
    vec3 viewPos = viewPos4.xyz / viewPos4.w;

    vec3 normal = texture(colortex1, texCoord).rgb * 2.0 - 1.0;
    normal = normalize(normal);

    vec2 noiseUV = texCoord * (textureSize(depthtex0, 0) / 4.0);
    vec3 rand = texture(noisetex, noiseUV).rgb * 2.0 - 1.0;

    // Tangenten-Basis um die Normale
    vec3 tangent = normalize(rand - normal * dot(rand, normal));
    vec3 bitangent = cross(normal, tangent);
    mat3 tbn = mat3(tangent, bitangent, normal);

    float radius = clamp(1.2 - viewDist * 0.02, 0.3, 1.2);
    float occlusion = 0.0;
    for (int i = 0; i < 16; i++) {
        vec3 samplePos = viewPos + tbn * KERNEL[i] * radius;
        vec4 proj = gbufferProjection * vec4(samplePos, 1.0);
        vec2 suv = proj.xy / proj.w * 0.5 + 0.5;
        float sampleDepth = linearizeDepth(texture(depthtex0, suv).r, near, far);
        float rangeCheck = smoothstep(0.0, 1.0, radius / abs(viewDist - sampleDepth));
        occlusion += (sampleDepth >= -samplePos.z + 0.025 ? 1.0 : 0.0) * rangeCheck;
    }
    float ao = 1.0 - occlusion / 16.0;
    ao = pow(clamp(ao, 0.0, 1.0), 1.6);

    outAO = vec4(ao, 0.0, 0.0, 1.0);
}
