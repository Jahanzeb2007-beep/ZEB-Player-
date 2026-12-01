#include <flutter/runtime_effect.glsl>

uniform vec4 c0;
uniform vec4 c1;
uniform vec4 c2;
uniform vec4 c3;
uniform vec4 c4;
uniform vec4 c5;
uniform vec4 c6;
uniform vec4 c7;
uniform vec4 c8;
uniform vec4 c9;
uniform vec4 c10;
uniform vec4 c11;
uniform vec4 c12;
uniform vec4 c13;
uniform vec4 c14;
uniform vec4 c15;

uniform vec2 uSize;
uniform vec4 uRect;
uniform float uThickness;
uniform float uIntensity;

out vec4 fragColor;

vec4 topColor(float position) {
    float p = clamp(position, 0.0, 0.9999) * 4.0;

    if (p < 1.0) return mix(c0, c1, fract(p));
    if (p < 2.0) return mix(c1, c2, fract(p));
    if (p < 3.0) return mix(c2, c3, fract(p));

    return mix(c3, c3, fract(p));
}

vec4 rightColor(float position) {
    float p = clamp(position, 0.0, 0.9999) * 4.0;

    if (p < 1.0) return mix(c4, c5, fract(p));
    if (p < 2.0) return mix(c5, c6, fract(p));
    if (p < 3.0) return mix(c6, c7, fract(p));

    return c7;
}

vec4 bottomColor(float position) {
    float p = clamp(position, 0.0, 0.9999) * 4.0;

    if (p < 1.0) return mix(c8, c9, fract(p));
    if (p < 2.0) return mix(c9, c10, fract(p));
    if (p < 3.0) return mix(c10, c11, fract(p));

    return c11;
}

vec4 leftColor(float position) {
    float p = clamp(position, 0.0, 0.9999) * 4.0;

    if (p < 1.0) return mix(c12, c13, fract(p));
    if (p < 2.0) return mix(c13, c14, fract(p));
    if (p < 3.0) return mix(c14, c15, fract(p));

    return c15;
}

void main() {
    vec2 point = FlutterFragCoord().xy;

    float left = uRect.x;
    float top = uRect.y;
    float right = uRect.z;
    float bottom = uRect.w;

    bool insideX = point.x >= left && point.x <= right;
    bool insideY = point.y >= top && point.y <= bottom;

    // The glow is only drawn outside the video rectangle.
    if (insideX && insideY) {
        fragColor = vec4(0.0);
        return;
    }

    float distanceTop = abs(point.y - top);
    float distanceRight = abs(point.x - right);
    float distanceBottom = abs(point.y - bottom);
    float distanceLeft = abs(point.x - left);

    float nearestDistance = 100000.0;
    vec4 edgeColor = vec4(0.0);

    if (point.y < top && insideX && distanceTop < nearestDistance) {
        nearestDistance = distanceTop;
        edgeColor = topColor((point.x - left) / max(right - left, 1.0));
    }

    if (point.x > right && insideY && distanceRight < nearestDistance) {
        nearestDistance = distanceRight;
        edgeColor = rightColor((point.y - top) / max(bottom - top, 1.0));
    }

    if (point.y > bottom && insideX && distanceBottom < nearestDistance) {
        nearestDistance = distanceBottom;
        edgeColor = bottomColor((point.x - left) / max(right - left, 1.0));
    }

    if (point.x < left && insideY && distanceLeft < nearestDistance) {
        nearestDistance = distanceLeft;
        edgeColor = leftColor((point.y - top) / max(bottom - top, 1.0));
    }

    // Use the nearest edge color around the four corners.
    if (nearestDistance > uThickness) {
        float dx = max(max(left - point.x, 0.0), point.x - right);
        float dy = max(max(top - point.y, 0.0), point.y - bottom);

        nearestDistance = length(vec2(dx, dy));

        if (point.x < left && point.y < top) {
            edgeColor = mix(
                topColor(0.0),
                leftColor(0.0),
                0.5
            );
        } else if (point.x > right && point.y < top) {
            edgeColor = mix(
                topColor(1.0),
                rightColor(0.0),
                0.5
            );
        } else if (point.x > right && point.y > bottom) {
            edgeColor = mix(
                rightColor(1.0),
                bottomColor(1.0),
                0.5
            );
        } else if (point.x < left && point.y > bottom) {
            edgeColor = mix(
                bottomColor(0.0),
                leftColor(1.0),
                0.5
            );
        }
    }

    if (nearestDistance > uThickness) {
        fragColor = vec4(0.0);
        return;
    }

    float fade = 1.0 - smoothstep(
        0.0,
        max(uThickness, 1.0),
        nearestDistance
    );

    float alpha = edgeColor.a * fade * uIntensity;

    float a = clamp(alpha, 0.0, 1.0);

    // Flutter expects premultiplied colour.
    fragColor = vec4(edgeColor.rgb * a, a);
}
