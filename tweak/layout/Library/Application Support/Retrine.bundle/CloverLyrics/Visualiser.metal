#include <metal_stdlib>
using namespace metal;

struct CloverLine {
    float4 rect;
    float2 size;
    float scale, fade;
    float4 texRect;
    float texelsPerPoint, em, index, kind, distance, state, singing, opacity;
    float start, end, duration, now, progress, sungEnd, seed, side, align, blur;
    float wordCount, rowCount, activeWord, lineTiming, parts, pad;
    float2 velocity;
    float nextStart, prevEnd;
};
struct Frame {
    float2 viewSize;
    float time, progress, beat, bass, mid, treble;
    float reduceMotion, trackSeed, aspect, inBreak;
    float4 paramSlots[2];
    float4 color0, color1, color2;
    float artworkReady, pixelRatio, anchor, em;
};
struct Surface {
    float4 position [[position]];
    float2 point [[user(loc0)]];
};
vertex Surface cloverLineVertex(uint id [[vertex_id]], constant Frame& f [[buffer(0)]],
                                constant CloverLine& line [[buffer(1)]]) {
    float2 p = line.texRect.xy + line.texRect.zw * float2(float(id & 1u), float(id >> 1u));
    float2 clip = (line.rect.xy + p * line.scale) / f.viewSize * 2.f - 1.f;
    return Surface{float4(clip.x, -clip.y, 0.f, 1.f), p};
}
vertex Surface cloverBackgroundVertex(uint id [[vertex_id]]) {
    float2 uv = float2(float((id << 1u) & 2u), float(id & 2u));
    return Surface{float4(uv.x * 2.f - 1.f, 1.f - uv.y * 2.f, 0.f, 1.f), uv};
}
float centre(constant Frame& f) {
    float top = f.anchor > 0.f ? f.anchor + .62f*f.em : .42f*f.viewSize.y;
    return saturate(top / max(1.f,f.viewSize.y));
}
float bell(float x) { return exp2(-x*x); }
float spread(float3 c) { return max(c.x,max(c.y,c.z)) - min(c.x,min(c.y,c.z)); }
float3 sleeve(constant Frame& f, float3 base, float amount, bool text) {
    float3 a = f.color0.rgb, b = f.color1.rgb, c = f.color2.rgb;
    float3 pick = spread(a) > spread(b) ? a : b;
    if (spread(c) > spread(pick)) pick = c;
    float vivid = spread(pick);
    float3 hue = (pick - min(pick.x,min(pick.y,pick.z))) / max(.001f,vivid);
    float weight = f.artworkReady * f.paramSlots[1].y * smoothstep(.025f,.22f,vivid);
    return mix(base,text ? hue : .34f+.53f*hue,weight*amount);
}
fragment float4 cloverLineFragment(Surface in [[stage_in]], constant Frame& f [[buffer(0)]],
            constant CloverLine& line [[buffer(1)]],
            texture2d<float> cloverGlyphTexture [[texture(0)]],
            texture2d<uint> cloverWordTexture [[texture(1)]],
            texture2d<float> cloverLineDataTexture [[texture(2)]]) {
    constexpr sampler s(filter::linear, address::clamp_to_edge);
    float2 uv = saturate((in.point - line.texRect.xy) / line.texRect.zw);
    uint2 size = uint2(cloverWordTexture.get_width(), cloverWordTexture.get_height());
    uint id = cloverWordTexture.read(min(uint2(uv * float2(size)), size - 1u)).x;
    float4 bounds = cloverLineDataTexture.read(uint2(id, 0u));
    uint flags = uint(cloverLineDataTexture.read(uint2(id, 1u)).z);
    bool plain = line.lineTiming < .5f;
    bool timed = !plain && id < 255u && bounds.w > bounds.z + .001f;
    bool still = f.reduceMotion > .5f;
    bool reading = plain || (line.opacity > .99f && line.singing < .5f);
    float focus = plain ? 0.f : line.singing * (1.f - f.inBreak);
    float elapsed = line.now - line.duration;
    if (!reading && !still && line.duration > 0.f && elapsed >= 0.f) {
        float gap = line.nextStart - line.end;
        float hold = gap > 0.f && gap <= 1.25f ? gap : 0.f;
        focus = 1.f - smoothstep(hold, hold + .36f, elapsed);
    }
    float age = line.now - bounds.z;
    float span = max(.001f, bounds.w - bounds.z);
    float fill = timed ? step(0.f,age) : 1.f;
    if (timed && !still && focus > 0.f) {
        float x = saturate((in.point.x - bounds.x) / max(.001f, bounds.y - bounds.x));
        if ((flags & 4u) != 0u) x = 1.f - x;
        float feather = clamp(.24f * line.em / max(1.f, bounds.y - bounds.x), .055f, .32f);
        float head = mix(-feather, 1.f + feather, saturate(age/span));
        float sweep = smoothstep(-feather, feather, head - x);
        fill = mix(smoothstep(0.f,min(.075f,span*.65f),age), sweep, smoothstep(.08f,.22f,span));
    }
    float height = max(1.f,f.viewSize.y);
    float offset = abs(line.rect.y + .5f*line.rect.w - centre(f)*height);
    offset = max(0.f,offset - .5f*max(0.f,line.rect.w - 1.24f*line.em));
    float proximity = 1.f-smoothstep(.06f,1.32f,offset/max(4.3f*line.em,.17f*height));
    float incoming = (!reading && !still && f.inBreak < .5f && line.now < 0.f)
        ? smoothstep(-.40f,0.f,line.now) : 0.f;
    float ink = reading ? (plain ? .95f : .83f) : (line.now < 0.f ? .405f : .19f)*proximity;
    float diffuse = (still || reading) ? 0.f : (1.f-focus)*(1.f-incoming);
    float4 mask = cloverGlyphTexture.sample(s,uv);
    float coverage = mix(mask.x,mix(mask.y,mask.z,.23f+.77f*(1.f-proximity)),diffuse);
    float opacity = mix(mix(ink,timed ? .56f : .83f,incoming),mix(.56f,1.f,fill),focus);
    float alpha = coverage*opacity*line.fade;
    float3 color = float3(1.f);
    if (focus > 0.f && alpha > .001f)
        color = sleeve(f,color,.13f*focus*(.45f+.55f*fill),true);
    return float4(color*alpha,alpha);
}
fragment float4 cloverBackgroundFragment(Surface in [[stage_in]], constant Frame& f [[buffer(0)]],
                                         texture2d<float> cloverSoundTexture [[texture(3)]]) {
    constexpr sampler linearTap(filter::linear, address::clamp_to_edge);
    float2 uv = in.point;
    float drive = (1.f - f.reduceMotion) * f.paramSlots[1].x;
    float power = f.paramSlots[0].w;
    float3 accent = sleeve(f,f.paramSlots[0].rgb,1.f,false);
    float middle = centre(f);
    float delta = uv.y-middle;
    float distanceY = delta / max(.2f,delta < 0.f ? middle : 1.f-middle);
    float fade = 1.f-smoothstep(.06f,1.f,abs(distanceY));
    float side = abs(2.f*uv.x-1.f);
    float3 base = float3(.008f,.009f,.011f) + power*accent*.21f*fade;
    power *= f.paramSlots[1].z;
    if (power < .001f || fade < .001f) return float4(base,1.f);
#if defined(Trace)
    float x = .04f+.92f*uv.x;
    float pcm = 0.f;
    for (int i=-2; i<=2; ++i) {
        float w = i == 0 ? .375f : (abs(i) == 1 ? .25f : .0625f);
        pcm += w*cloverSoundTexture.sample(linearTap,float2(x+.013f*float(i),.75f)).x;
    }
    float t = drive*f.time;
    float roll = sin(x*5.8f-t*.77f)*(.075f+.064f*f.bass*drive);
    float curl = cos(x*8.8f+t*.53f)*(.036f+.039f*f.mid*drive);
    float d = distanceY-(.19f+roll+curl+.085f*drive*pcm);
    float echo = distanceY-(.21f-.73f*roll+.7f*curl);
    float light = .15f*bell(d/.042f) + .095f*bell(d/.15f) + .10f*bell(echo/.088f);
    float3 silver = mix(accent,float3(.96f,.96f,.94f),.23f);
    return float4(base+power*silver*light*fade*(.51f+.49f*side),1.f);
#elif defined(Levels)
    float x = uv.x*16.f-.5f;
    float light = 0.f;
    for (int i=-2; i<=2; ++i) {
        float slot = floor(x)+float(i);
        float bin = (2.f + 122.f*saturate((slot+.5f)/16.f))/256.f;
        float band = cloverSoundTexture.sample(linearTap,float2(bin,.25f)).x*drive;
        float d = distanceY-(.31f-.45f*band);
        float bar = smoothstep(-.086f,.105f,d)*(1.f-smoothstep(.25f,.67f,distanceY));
        light += bell((x-slot)/.61f)*((.083f+.18f*band)*bar + (.066f+.105f*band)*bell(d/.071f));
    }
    return float4(base + power*mix(accent,float3(.98f,.90f,.79f),.14f)*light*fade*(.66f+.34f*side),1.f);
#else
    float2 p = float2(uv.x-.5f,delta/max(.29f,min(1.f,f.aspect)));
    float r = length(p);
    if (r < .16f || r > 1.2f) return float4(base,1.f);
    float a = atan2(p.y,p.x);
    float t = drive*f.time*.29f;
    float bin = (64.f + 60.f*cos(a+.5f))/256.f;
    float freq = drive*cloverSoundTexture.sample(linearTap,float2(bin,.25f)).x;
    float d = r-(.425f + .06f*f.bass*drive + .032f*sin(3.f*a+t) + .039f*freq);
    float arc = .5f+.5f*cos(2.f*a-t);
    float light = (.117f*bell(d/.143f) + .136f*bell(d/.054f))*(.25f+.75f*arc);
    light += .069f*bell((d-.135f*cos(2.f*a+t))/.086f);
    float3 pearl = mix(accent,float3(1.f,.98f,.91f),.22f*arc);
    return float4(base+power*pearl*light*fade*smoothstep(.16f,.36f,r),1.f);
#endif
}
