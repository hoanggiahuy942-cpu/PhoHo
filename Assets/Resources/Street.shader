Shader "PhoHo/Street"
{
    Properties { [Enum(UnityEngine.Rendering.CullMode)] _Cull("Cull",Float)=2 }
    SubShader {
        Cull [_Cull]
        Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
        Pass {
            Tags { "LightMode"="UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma multi_compile _ LIGHTMAP_ON
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            struct A {float3 p:POSITION; float3 n:NORMAL; float4 c:COLOR; float2 uv:TEXCOORD1; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct V {float4 pos:SV_POSITION; float3 ws:TEXCOORD0; half3 n:TEXCOORD1; half4 c:COLOR; float2 lm:TEXCOORD2; half3 ambient:TEXCOORD3;};
            V vert(A i){
                UNITY_SETUP_INSTANCE_ID(i);
                V o;
                o.ws=TransformObjectToWorld(i.p);
                o.pos=TransformWorldToHClip(o.ws);
                o.n=TransformObjectToWorldNormal(i.n);
                o.lm=i.uv*unity_LightmapST.xy+unity_LightmapST.zw;
                o.c=half4(SRGBToLinear(i.c.rgb),i.c.a);
                o.ambient=half3(.42,.33,.49)+saturate(dot(o.n,normalize(half3(.62,.43,.82))))*half3(1.53,.79,.43);
                if(o.ws.x>400)o.ambient=half3(.98,.84,.76);
                return o;
            }
            half4 frag(V i):SV_Target {
                #if defined(LIGHTMAP_ON)
                    half3 gi=SampleLightmap(i.lm,i.n);
                #else
                    half3 gi=i.ambient;
                #endif
                half3 rgb=i.c.rgb*gi;
                float3 delta=i.ws-_WorldSpaceCameraPos;
                float len=length(delta);
                half3 d=delta/max(len,.001);
                half3 sun=normalize(half3(.62,.187,.82));
                half3 horizon=half3(1.32,.406,.205);
                if(i.c.a>.9h)rgb+=3.8h*i.c.rgb;
                else if(i.c.a>.5h){
                    float2 p=i.ws.xz;
                    float t=_Time.y;
                    half wave=.63*sin(dot(p,float2(1.5,4.3))+t)+.37*sin(p.y*7.3-p.x*1.65-t);
                    half3 n=normalize(half3(.045*sin(p.x*2.3+t),1,wave*.092));
                    half3 r=reflect(d,n);
                    half fresnel=Pow4(1-saturate(dot(n,-d)));
                    rgb=lerp(half3(.018,.135,.196),horizon,.18+.72*fresnel);
                    rgb+=half3(3.5,1.1,.3)*pow(saturate(dot(r,sun)),130.h);
                }
                else if(i.c.a>.2h){
                    float2 p=i.ws.xz;
                    half wet=smoothstep(-.9,.9,sin(p.x*.7+sin(p.y*1.73))+.5*sin(p.y*3.+p.x*.71));
                    half3 r=reflect(d,half3(0,1,0));
                    half fr=.1h+.9h*Pow4(1-saturate(-d.y));
                    half3 sky=lerp(horizon,half3(.21,.07,.31),saturate(r.y*3));
                    rgb=lerp(rgb,sky,wet*fr*.34);
                    rgb+=half3(1.5,.43,.21)*wet*pow(saturate(dot(r,sun)),54.h);
                }
                half haze=smoothstep(9.,_ProjectionParams.z*.93,len);
                return half4(lerp(rgb,horizon,haze*haze),1);
            }
            ENDHLSL
        }
        Pass {
            Name "Meta"
            Tags { "LightMode"="Meta" }
            Cull Off
            HLSLPROGRAM
            #pragma vertex metaVert
            #pragma fragment metaFrag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/MetaInput.hlsl"
            struct A { float4 p:POSITION; float2 uv:TEXCOORD1; float2 uv2:TEXCOORD2; half4 c:COLOR; };
            struct V { float4 pos:SV_POSITION; half4 c:COLOR; };
            V metaVert(A i) {
                V o;
                o.pos=MetaVertexPosition(i.p,i.uv,i.uv2,unity_LightmapST,unity_DynamicLightmapST);
                o.c=half4(SRGBToLinear(i.c.rgb),i.c.a);
                return o;
            }
            half4 metaFrag(V i):SV_Target {
                MetaInput m=(MetaInput)0;
                m.Albedo=i.c.rgb;
                m.Emission=i.c.rgb*step(.9h,i.c.a)*3.8h;
                return MetaFragment(m);
            }
            ENDHLSL
        }
    }
}
