shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform float blur_amount : hint_range(0.0, 10.0) = 2.0;
uniform float Darkness : hint_range(0.0, 1.0) = 0.1;

uniform float R : hint_range(0.0, 1.0) = 0.0;
uniform float G : hint_range(0.0, 1.0) = 0.0;
uniform float B : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec3 color = textureLod(
        SCREEN_TEXTURE,
        SCREEN_UV,
        blur_amount
    ).rgb;

    color.r = max(0.0, color.r + R - Darkness);
    color.g = max(0.0, color.g + G - Darkness);
    color.b = max(0.0, color.b + B - Darkness);

    COLOR = vec4(color, 1.0);
}
