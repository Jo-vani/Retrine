fragment float4 cloverFragment(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    Pane pane = paneAt(pos,f);
    if (pane.clip <= 0.f) return float4(0.f);
    float2 span = pane.span.zw, local = pane.screen - pane.span.xy;
    float rim = 1.f-smoothstep(.8f,3.f,pane.edge);
    float bevel = 1.f-smoothstep(1.f,11.f,pane.edge);
    float t = f.time*.54f*f.paramSlots.y;
    float4 phase = float4(0,1.7f,3.2f,5.1f)+t*float4(1,-.8f,1.3f,-1.1f);
    float4 x = local.x-span.x*(.5f+.46f*cos(phase));
    bool paired = f.miniRect.z>0;
    float4 height = paired ? .5f+.46f*sin(1.6f*phase) : float4(1,0,1,0);
    float4 y = (local.y-span.y*height)*(paired ? 1.25f : 3.15f)+9.f*sin(1.6f*phase);
    float4 field = (1160.f+f.bass*620.f+f.beat*1740.f)/(x*x+y*y+340.f);
    float total = dot(field,float4(1.f));
    float blend = (field.z+field.w)/total;
    float wave = length(pane.screen-pane.center)-230.f*f.railSelection.z;
    total += (1.f-smoothstep(0.f,1.1f,f.railSelection.z))*1550.f/(wave*wave+360.f);
    float3 ink = mix(f.color0.rgb,f.color1.rgb,smoothstep(.24f,.76f,blend));
    float body = smoothstep(.42f,1.85f,total);
    float lip = 1.f-smoothstep(.02f,.22f,abs(total-1.15f));
    float alpha = (body*(.11f+(.45f+.43f*f.beat)*bevel)+lip*(.08f+.42f*bevel)+rim*(.08f+.27f*body))*f.paramSlots.x;
    ink = mix(ink,float3(1.f),.28f*lip*bevel+.18f*rim);
    alpha = min(.9f,alpha)*pane.clip;
    return float4(ink*alpha,alpha);
}
