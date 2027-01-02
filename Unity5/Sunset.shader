Shader "PhoHo/Sunset" {
 SubShader {
  Tags { "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
  Cull Off ZWrite Off
  Pass {
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "UnityCG.cginc"
   struct Sky {float4 pos:SV_POSITION; float3 dir:TEXCOORD0;};
   Sky vert(float4 pos:POSITION) {
       Sky o;
       o.pos=UnityObjectToClipPos(pos);
       o.dir=pos.xyz;
       return o;
   }
   half4 frag(Sky i):SV_Target {
       half3 d=normalize(i.dir);
       half3 sky=lerp(half3(1,.65,.44),half3(.78,.38,.54),smoothstep(0,.31,d.y));
       sky=lerp(sky,half3(.18,.22,.43),smoothstep(.25,.85,d.y));
       half r=distance(d,normalize(half3(.62,.32,.82)));
       return half4(sky+half3(1,.79,.55)*(.48*exp(-r*7)+1-smoothstep(.032,.037,r)),1);
   }
   ENDCG
  }
 }
}
