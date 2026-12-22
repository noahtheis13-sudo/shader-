#version 330 core

in vec2 texCoord;
in vec4 color;
in vec2 lmCoord;
in vec3 viewNormal;

uniform sampler2D gtexture;

out vec4 outScene;
out vec4 outNormal;
out vec4 outParams;

void main() {
    vec4 tex = texture(gtexture, texCoord) * color;
    vec3 N = normalize(viewNormal);
    vec3 ambient = vec3(0.4, 0.42, 0.48) * (0.5 + 0.5 * lmCoord.x);
    vec3 col = tex.rgb * (ambient + vec3(0.3, 0.28, 0.25) * lmCoord.y);
    outScene = vec4(col, tex.a);
    outNormal = vec4(N * 0.5 + 0.5, 1.0);
    outParams = vec4(0.6, 0.0, 1.0, 0.0);
}
