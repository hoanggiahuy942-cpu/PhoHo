Shader "PhoHo/ClearCoat Mobile"
{
    Properties {
        _BaseMap("Albedo",2D)="white"{}
        [Normal] _NormalMap("Tangent normal",2D)="bump"{}
        _MetalSmooth("Metallic (R), Smoothness (A)",2D)="white"{}
        _Metallic("Metallic",Range(0,1))=.42
        _Smoothness("Smoothness",Range(0,1))=.76
        _Coat("Clear coat",Range(0,1))=1
    }
    SubShader {
        Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
        Pass {
            Tags { "LightMode"="UniversalForward" }
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
            TEXTURE2D(_NormalMap); SAMPLER(sampler_NormalMap);
            TEXTURE2D(_MetalSmooth); SAMPLER(sampler_MetalSmooth);
            CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            half _Metallic, _Smoothness, _Coat;
            CBUFFER_END
            struct A { float3 p:POSITION; float3 n:NORMAL; float4 t:TANGENT; float4 c:COLOR; float2 uv:TEXCOORD0; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct V { float4 pos:SV_POSITION; float3 ws:TEXCOORD0; half3 n:TEXCOORD1; half4 t:TEXCOORD2; float2 uv:TEXCOORD3; half4 c:COLOR; };
            V vert(A i){
                UNITY_SETUP_INSTANCE_ID(i);
                V o;
                o.ws=TransformObjectToWorld(i.p);
                o.pos=TransformWorldToHClip(o.ws);
                o.n=TransformObjectToWorldNormal(i.n);
                o.t=half4(TransformObjectToWorldDir(i.t.xyz),i.t.w*GetOddNegativeScale());
                o.uv=TRANSFORM_TEX(i.uv,_BaseMap);
                o.c=half4(SRGBToLinear(i.c.rgb),i.c.a);
                return o;
            }
            half4 frag(V i):SV_Target {
                half3 baseColor=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv).rgb*i.c.rgb;
                half3 normalTS=UnpackNormal(SAMPLE_TEXTURE2D(_NormalMap,sampler_NormalMap,i.uv));
                half2 ms=SAMPLE_TEXTURE2D(_MetalSmooth,sampler_MetalSmooth,i.uv).ra;
                half3 n=normalize(mul(normalTS,half3x3(i.t.xyz,cross(i.n,i.t.xyz)*i.t.w,i.n)));
                half3 v=GetWorldSpaceNormalizeViewDir(i.ws);
                half3 l=normalize(half3(.62,.21,.82));
                half3 h=SafeNormalize(v+l);
                half nv=saturate(dot(n,v));
                half nh=saturate(dot(n,h));
                half body=saturate(i.c.a*2);
                half metal=_Metallic*ms.x*body;
                half smoothness=ms.y*_Smoothness*lerp(.37h,1.h,body);
                half3 env=GlossyEnvironmentReflection(reflect(-v,n),i.ws,1-smoothness,1);
                half3 f0=lerp(half3(.04,.04,.04),baseColor,metal);
                half3 sun=half3(1.55,.68,.31);
                half3 rgb=baseColor*(1-metal)*(max(SampleSH(n),half3(.16,.12,.19))+sun*saturate(dot(n,l)));
                rgb+=env*(f0+(1-f0)*Pow4(1-nv));
                half coat=_Coat*body*(.04h+.96h*Pow4(1-nv));
                // Use the existing cubemap sample for the top coat, plus a narrow sun highlight.
                rgb=lerp(rgb,env+sun*pow(nh,128.h)*11.h,coat);
                rgb+=baseColor*step(.94h,i.c.a)*3.5h;
                return half4(rgb,1);
            }
            ENDHLSL
        }
    }
}
