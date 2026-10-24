shader_type canvas_item;
// Sample existing art in local surface space: camera scrolling never moves the grain.
// Geometry, opacity, untextured lighting and label coverage keep their original shape.
uniform float pixel_size : hint_range(1.0, 4.0) = 2.0;
uniform float color_steps : hint_range(8.0, 40.0) = 24.0;
uniform float saturation : hint_range(0.0, 1.0) = 0.90;
varying vec2 surface_position;
varying vec4 surface_tint;

void vertex() {
    surface_position = VERTEX;
    surface_tint = COLOR;
}

vec4 premultiplied_sample(vec4 sample_color) {
    return vec4(sample_color.rgb * sample_color.a, sample_color.a);
}

void fragment() {
    vec4 original = COLOR;
    vec2 dx = dFdx(surface_position);
    vec2 dy = dFdy(surface_position);
    float determinant = dx.x * dy.y - dx.y * dy.x;
    // Godot's white fallback texture represents vector fills and soft light gradients.
    if (max(TEXTURE_PIXEL_SIZE.x, TEXTURE_PIXEL_SIZE.y) < 0.02 && abs(determinant) > 0.00001) {
        vec2 cell = (floor(surface_position / pixel_size) + vec2(0.5)) * pixel_size;
        vec2 offset = cell - surface_position;
        vec2 screen_offset = vec2(offset.x * dy.y - offset.y * dy.x,
                                 dx.x * offset.y - dx.y * offset.x) / determinant;
        vec2 uv_dx = dFdx(UV);
        vec2 uv_dy = dFdy(UV);
        vec2 centre = UV + uv_dx * screen_offset.x + uv_dy * screen_offset.y;
        vec2 step_x = (uv_dx * dy.y - uv_dy * dx.y) * pixel_size * 0.26 / determinant;
        vec2 step_y = (uv_dy * dx.x - uv_dx * dy.x) * pixel_size * 0.26 / determinant;
        vec4 samples = premultiplied_sample(texture(TEXTURE, centre - step_x - step_y))
                     + premultiplied_sample(texture(TEXTURE, centre + step_x - step_y))
                     + premultiplied_sample(texture(TEXTURE, centre - step_x + step_y))
                     + premultiplied_sample(texture(TEXTURE, centre + step_x + step_y));
        if (samples.a > 0.04) {
            vec3 pigment = samples.rgb / samples.a;
            float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
            float band = floor(value * color_steps + 0.5) / color_steps;
            vec3 clustered = pigment * (band / max(value, 0.0001));
            // Keep a little continuous shading in pale plaster; avoid hard contour bands.
            clustered = mix(pigment, clustered, 0.82);
            clustered = mix(vec3(dot(clustered, vec3(0.2126, 0.7152, 0.0722))), clustered, saturation);
            COLOR.rgb = clamp(clustered, vec3(0.0), vec3(1.0)) * surface_tint.rgb;
        }
    }
    COLOR.a = original.a;
}
