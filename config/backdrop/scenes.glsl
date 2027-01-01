// The moving backgrounds of `noctra backdrop`, written so that kitty (slang) and Ghostty (GLSL) both read them.
// lib/backdrop.sh puts the colours of the theme in front and mixes the result with the text.
// p: place, 0 to 1 from the lower left. wide: width by height. time: seconds. Each returns light.

float chance(float2 p) { return frac(sin(dot(p, float2(127.1f, 311.7f))) * 43758.5453f); }

float cloud(float2 p) {
    float2 i = floor(p), f = frac(p);
    f = f * f * (3.0f - 2.0f * f);
    return lerp(lerp(chance(i), chance(i + float2(1.0f, 0.0f)), f.x), lerp(chance(i + float2(0.0f, 1.0f)), chance(i + float2(1.0f, 1.0f)), f.x), f.y);
}

float clouds(float2 p) { return cloud(p) * 0.55f + cloud(p * 2.1f + 7.3f) * 0.3f + cloud(p * 4.3f + 3.1f) * 0.15f; }

// Small lights on a grid, each at its own place and with its own rhythm.
float lights(float2 p, float time, float seed, float size) {
    float2 i = floor(p), f = frac(p);
    float r = chance(i + seed);
    float2 at = float2(0.2f, 0.2f) + 0.6f * float2(chance(i + seed + 11.0f), chance(i + seed + 23.0f));
    return r > 0.55f ? smoothstep(size, 0.0f, length(f - at)) * (0.55f + 0.45f * sin(time * (0.4f + r) + r * 40.0f)) : 0.0f;
}

float3 aurora(float2 p, float wide, float time) {
    float3 sum = float3(0.0f, 0.0f, 0.0f);
    for (int i = 0; i < 3; i++) {
        float n = float(i);
        float line = 0.5f + n * 0.14f + 0.16f * (cloud(float2(p.x * wide * 0.9f + n * 5.0f, time * 0.05f + n)) - 0.5f) * 2.0f;
        float above = p.y - line;
        float curtain = above > 0.0f ? exp(-above * 5.5f) : exp(above * 26.0f);
        float folds = 0.45f + 0.55f * cloud(float2(p.x * wide * 7.0f + n * 9.0f + time * 0.08f, time * 0.12f));
        sum += lerp(GREEN, i == 1 ? CYAN : PURPLE, clamp(above * 2.6f + 0.15f * n, 0.0f, 1.0f)) * curtain * folds * 0.62f;
    }
    return sum + SPARK * lights(float2(p.x * wide, p.y) * 14.0f, time, 3.0f, 0.05f) * smoothstep(0.35f, 1.0f, p.y) * 0.5f;
}

float3 space(float2 p, float wide, float time) {
    float2 q = float2((p.x - 0.5f) * wide, p.y - 0.5f);
    float fog = clouds(q * 2.0f + time * 0.012f), other = clouds(q * 1.6f - time * 0.01f + 20.0f);
    float3 sum = PURPLE * smoothstep(0.45f, 0.95f, fog) * 0.42f + BLUE * smoothstep(0.5f, 0.95f, other) * 0.3f + PINK * smoothstep(0.6f, 1.0f, fog * other * 2.0f) * 0.12f;
    for (int i = 0; i < 4; i++) {
        // Layers that come closer and begin again.
        float depth = frac(time * 0.018f + float(i) * 0.25f);
        sum += lerp(SPARK, i == 1 ? YELLOW : CYAN, 0.35f) * lights(q * lerp(16.0f, 2.5f, depth) + float(i) * 31.0f, time, float(i), 0.05f) * smoothstep(0.0f, 0.25f, depth) * smoothstep(1.0f, 0.75f, depth) * 0.9f;
    }
    return sum;
}

float3 pond(float2 p, float wide, float time) {
    float2 q = float2(p.x * wide, p.y) * 5.0f;
    float light = 0.0f;
    float2 w = q;
    // Light on the ground of moving water.
    for (int i = 0; i < 4; i++) {
        float n = float(i) + 1.0f;
        w = q + float2(cos(time * 0.22f / n - w.x) + sin(time * 0.3f + w.y), sin(time * 0.25f / n - w.y) + cos(time * 0.2f + w.x));
        light += 1.0f / length(float2(q.x / (sin(w.x + time * 0.3f) + 1.35f), q.y / (cos(w.y + time * 0.3f) + 1.35f)) * 0.55f + 0.001f);
    }
    light = pow(clamp(1.35f - 1.1f / (0.4f + light * 0.55f), 0.0f, 1.0f), 3.0f);
    float caustic = pow(1.0f - abs(2.0f * clouds(w * 0.55f + time * 0.06f) - 1.0f), 7.0f);
    return lerp(BLUE, CYAN, p.y) * (0.07f + 0.05f * p.y) + CYAN * (caustic * 0.34f + light * 0.04f);
}

float3 snow(float2 p, float wide, float time) {
    float3 sum = BLUE * 0.05f * p.y;
    for (int i = 0; i < 5; i++) {
        float n = float(i), size = 5.0f + n * 3.2f;
        float2 q = float2(p.x * wide + sin(time * 0.3f + p.y * 3.0f + n * 2.0f) * 0.03f, p.y + time * (0.075f - n * 0.009f)) * size;
        float2 cell = floor(q);
        float2 at = float2(0.25f, 0.25f) + 0.5f * float2(chance(cell + n), chance(cell + n + 40.0f));
        float near = 1.0f - n * 0.16f;
        sum += SPARK * smoothstep(0.1f, 0.02f, length(frac(q) - at)) * step(0.45f, chance(cell + n + 80.0f)) * near * 0.5f;
    }
    return sum;
}

float3 embers(float2 p, float wide, float time) {
    float heat = clouds(float2(p.x * wide * 2.6f, p.y * 2.2f - time * 0.28f)) * smoothstep(0.5f, 0.0f, p.y);
    float3 sum = lerp(RED, ORANGE, clamp(heat * 1.4f, 0.0f, 1.0f)) * smoothstep(0.18f, 0.9f, heat) * 0.75f + RED * 0.1f * smoothstep(0.7f, 0.0f, p.y);
    for (int i = 0; i < 4; i++) {
        float n = float(i), size = 7.0f + n * 3.0f;
        float2 q = float2(p.x * wide + sin(time * 0.5f + p.y * 5.0f + n) * 0.04f, p.y - time * (0.05f + n * 0.014f)) * size;
        sum += lerp(ORANGE, YELLOW, n * 0.3f) * lights(q, time * 3.0f, n * 7.0f, 0.07f) * smoothstep(1.0f, 0.15f, p.y) * 0.8f;
    }
    return sum;
}
