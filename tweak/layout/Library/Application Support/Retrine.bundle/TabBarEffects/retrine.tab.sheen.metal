fragment float4 cloverFragment(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    Pane pane = paneAt(pos,f);
    if (pane.clip <= 0.f) return float4(0.f);
    float2 span = pane.span.zw, local = pane.screen-pane.span.xy;
    float rim = 1.f-smoothstep(.8f,3.f,pane.edge);
    float bevel = 1.f-smoothstep(1.f,11.f,pane.edge);
    float remaining = max(f.barHits.x,max(f.barHits.y,f.barHits.z));
    float phase = f.playing>.5f ? .18f+.82f*smoothstep(0.f,.53f,1.f-remaining) : fract(.22f+f.time*.31f);
    if (f.playing>.5f && fract(f.beatCount*.5f)>.25f) phase=1.f-phase;
    float travel = f.railSelection.z<.86f ? f.railSelection.z/.86f : phase;
    if (f.railSelection.z<.86f && f.railSelection.x>f.railSelection.y) travel=1.f-travel;
    float width = min(f.paramSlots.w*(1.f+.53f*f.beat),span.x*.6f);
    float offset = local.x-.58f*(local.y-.5f*span.y);
    float x = (offset-mix(-width-16.f,span.x+width+16.f,travel))/width;
    float glare = 1.f-smoothstep(0.f,1.f,abs(x));
    float glint = 1.f-smoothstep(0.f,.10f,abs(x+.3f));
    float second = 1.f-smoothstep(0.f,.065f,abs(x-.32f));
    float3 tint = mix(f.color0.rgb,f.color1.rgb,smoothstep(-.6f,.6f,x));
    float3 ink = mix(mix(tint,f.paramSlots.rgb,.1f*bevel),float3(1.f),.68f*glint);
    float alpha = rim*(.12f+.4f*f.beat+.55f*glare)+(.14f+.46f*bevel)*(glare+.6f*glint+.35f*second);
    alpha = min(.95f,alpha)*pane.clip;
    return float4(ink*alpha,alpha);
}
