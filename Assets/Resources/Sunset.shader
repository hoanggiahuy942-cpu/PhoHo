Shader "PhoHo/Sunset"
{
    SubShader {
        Tags { "RenderPipeline"="UniversalPipeline" "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
        Cull Off ZWrite Off
        Pass {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            struct SkyVertex {
                float4 pos : SV_POSITION;
                float3 dir : TEXCOORD0;
            };
            SkyVertex vert(float4 vertex : POSITION) {
                SkyVertex o;
                o.pos = TransformObjectToHClip(vertex.xyz);
                o.dir = vertex.xyz;
                return o;
            }
            half4 frag(SkyVertex input) : SV_Target {
                float3 d = normalize(input.dir);
                float r = distance(d,normalize(float3(.62,.187,.82)));
                float3 sky = lerp(float3(1.32,.406,.205),float3(.33,.09,.28),smoothstep(.02,.34,d.y));
                sky = lerp(sky,float3(.145,.4,.595),smoothstep(.22,.68,d.y));
                float cloud = sin(d.y*99+2.5*sin(d.x*6+_Time.y*.022)+sin(d.z*21))
                    +.7*sin(d.y*176+d.x*7+_Time.y*.08)+.45*sin(d.y*276+d.z*23);
                sky += float3(.18,.106,.05)*smoothstep(.96,2.2,cloud)*smoothstep(.06,.2,d.y);
                sky += float3(1,.57,.13)*exp(-6.2*r)*.76;
                return half4(lerp(sky,float3(1,.974,.75),1-smoothstep(.054,.059,r)),1);
            }
            ENDHLSL
        }
    }
}
