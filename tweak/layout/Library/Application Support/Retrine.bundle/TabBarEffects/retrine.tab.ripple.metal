fragment float4 cloverFragment(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    Pane pane = paneAt(pos,f);
    if (pane.clip <= 0.f) return float4(0.f);
    float rim = 1.f-smoothstep(.8f,3.f,pane.edge);
    float bevel = 1.f-smoothstep(1.f,11.f,pane.edge);
    float2 q = pane.screen-pane.center;
    float stretch = pane.span.w>f.railRect.w+12.f ? 1.12f : 2.75f;
    float radius = length(float2(q.x,q.y*stretch));
    float travel = radius/73.f-f.time*.74f;
    float crest = (1.f-f.playing)*(1.f-smoothstep(0.f,.13f,abs(travel-round(travel))));
    float echo = 0;
    for (int i=0;i<3;++i) {
        float left = f.barHits[i];
        if (left<=0.f) continue;
        float offset = radius-33.f-(1.f-left)*pane.span.z;
        float gain = smoothstep(0.f,.28f,left)*f.paramSlots.w;
        crest += gain*(1.f-smoothstep(0.f,13.f,abs(offset)));
        echo += gain*(1.f-smoothstep(0.f,8.f,abs(offset+19.f)));
    }
    float age = f.railSelection.z;
    float pulse = (1.f-smoothstep(0.f,18.f,abs(radius-age*300.f)))*saturate(1.f-age/1.35f);
    float energy = crest+.4f*echo+pulse+f.beat*f.paramSlots.w*(1.f-smoothstep(60.f,138.f,radius));
    float spill = 1.f-smoothstep(0.f,.5f*pane.span.z,abs(pane.screen.x-pane.span.x-.5f*pane.span.z));
    float alpha = .08f*bevel+(.12f+.32f*bevel+.2f*rim)*energy+.26f*rim*spill;
    float3 tint = mix(mix(f.color0.rgb,f.color1.rgb,saturate(echo)),f.paramSlots.rgb,.08f);
    float3 ink = mix(tint,float3(1.f),saturate(.24f*crest*bevel+.28f*pulse));
    alpha = min(.9f,alpha)*pane.clip;
    return float4(ink*alpha,alpha);
}
