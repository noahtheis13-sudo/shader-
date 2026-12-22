#version 330 core

in vec2 texCoord;
in vec4 color;

uniform sampler2D gtexture;

out vec4 outScene;
out vec4 outNormal;
out vec4 outParams;

// Partikel (Feuer, Funken, etc.) leuchten selbst und gehen ungefiltert in den Bloom
void main() {
    vec4 tex = texture(gtexture, texCoord) * color;
    outScene = vec4(tex.rgb * 2.2, tex.a);
    outNormal = vec4(0.5, 1.0, 0.5, 1.0);
    outParams = vec4(0.5, 1.0, 1.0, 0.0);
}
