float oval(float2 p,float2 radii) { return (length(p/radii)-1.f)*min(radii.x,radii.y); }
float coverage(float d) { return 1.f-smoothstep(-.56f,.56f,d); }
float perch(float mid,float4 glass,float side) {
    return mid+(mid>glass.x+glass.z*.78f ? -side : side);
}
fragment float4 cloverFragment(float4 pos [[position]],constant Frame &f [[buffer(0)]]) {
    Pane pane = paneAt(pos,f);
    if (pane.clip<=0.f) return float4(0.f);
    bool split = f.railSelection.w>=1;
    float4 glass = split ? f.splitRect : f.railRect;
    float side = clamp(glass.w*.39f,12.f,28.f);
    float scale = clamp((glass.w*.6f-14.f)/52.f,.29f,.56f);
    float x = perch(pane.center.x,glass,side);
    float t = saturate(f.railSelection.z/.48f);
    if (!split && f.railOrigin>=0.f)
        x = mix(perch(glass.x+glass.z*f.railOrigin,glass,side),x,smoothstep(0.f,1.f,t));
    float leap = 32.f*t*(1.f-t);
    scale *= 1.f-1.4f*t*(1.f-t);
    float bounce = f.paramSlots.w*f.playing*(4.3f*f.beat+.35f*sin(4.f*f.time));
    float2 delta = pane.screen-float2(x,glass.y+glass.w-min(20.f,glass.w*.34f)+leap+bounce);
    float2 q = delta/scale;
    float4 wakeColor = float4(0.f);
    if (f.miniRect.z>0.f) {
        float radius = length(delta);
        float trail = beatFront(radius,14.f,pane.span.z,f);
        float arc = soft((radius-13.f-230.f*f.railSelection.z)/4.f);
        float shine = saturate(trail+arc)*(.09f+.6f*soft(pane.edge/6.f));
        float3 tint = mix(f.color0.rgb,f.color1.rgb,saturate(radius/160.f));
        wakeColor = float4(tint*shine,shine)*pane.clip;
    }
    if (pane.mini || abs(q.x)>28.f || abs(q.y)>24.f) return wakeColor;
    float2 plane = float2(.97f*q.x-.24f*q.y,.24f*q.x+.97f*q.y);
    float ring = coverage(abs(oval(plane,float2(22.f,7.5f)))-1.15f);
    float angle = f.time*1.9f;
    float moon = coverage(length(plane-float2(22.f*cos(angle),7.5f*sin(angle)))-3.1f);
    float3 gold = f.color1.rgb;
    float3 glow = saturate(mix(f.color0.rgb,f.paramSlots.rgb,.08f)+.16f*f.beat);
    float alpha = max(ring,moon);
    float3 ink = mix(glow,gold,moon);
    float2 a = float2(abs(q.x),q.y);
    float ear = max(max(a.x-13.f,7.f-a.y),.73f*(a.y-15.f)-a.x+9.f);
    ear = max(ear,a.y-15.f-.38f*(a.x-13.f));
    float face = min(oval(q,float2(15.f,12.8f)),ear);
    float3 fur = mix(.12f*f.color0.rgb,(.42f+.21f*f.beat)*gold,saturate(q.y/25.f+.5f));
    fur = mix(fur,gold,coverage(ear+1.65f)*smoothstep(8.8f,10.6f,q.y));
    float eye = oval(a-float2(5.9f,1.2f),float2(1.65f,2.75f));
    if (f.playing<.5f || fract(f.time*.31f)<.045f)
        eye=max(abs(a.y-.22f*(a.x-5.9f)*(a.x-5.9f))-.62f,abs(a.x-5.9f)-2.4f);
    fur=mix(fur,glow,coverage(eye));
    fur=mix(fur,gold,coverage(a.x+abs(a.y+1.9f)-1.65f));
    fur=mix(fur,glow,.55f*coverage(oval(a-float2(9.2f,-2.f),float2(2.1f,1.1f))));
    float border=coverage(face-1.75f);
    ink=mix(ink,mix(glow,fur,coverage(face)),border);
    alpha=max(alpha,border);
    if (plane.y<0.f) ink=mix(ink,glow,ring);
    if (sin(angle)<0.f) ink=mix(ink,gold,moon);
    return float4(ink*alpha,alpha)*pane.clip+wakeColor*(1.f-alpha);
}
