Shader "PhoHo/Character" {
    Properties {
        _BaseMap("Albedo",2D)="white"{}
        _BaseColor("Tint",Color)=(1,1,1,1)
        _BumpMap("Normal",2D)="bump"{}
        _Rough("Roughness",2D)="white"{}
        _RoughChannel("Map channel",Vector)=(1,0,0,0)
        _Roughness("Roughness",Range(0,1))=.86
        _SurfaceId("Cloth, skin, eyes, hair",Float)=0
        _VertexModel("Vertex palette",Float)=0
        _InvertRough("Smoothness map",Float)=0
    }
    SubShader {
        Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
        Pass {
            Tags { "LightMode"="UniversalForward" }
            Cull Off
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
            TEXTURE2D(_BumpMap); SAMPLER(sampler_BumpMap);
            TEXTURE2D(_Rough); SAMPLER(sampler_Rough);
            CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            half4 _BaseColor,_RoughChannel;
            half _SurfaceId,_VertexModel,_Roughness,_InvertRough;
            CBUFFER_END
            struct A {float4 p:POSITION; half3 n:NORMAL; half4 t:TANGENT; half4 c:COLOR; float2 uv:TEXCOORD0;};
            struct V {float4 pos:SV_POSITION; float3 ws:TEXCOORD0; half3 n:TEXCOORD1; half4 t:TEXCOORD2; half4 c:COLOR; float2 uv:TEXCOORD3;};
            V vert(A a){
                V o;
                o.ws=TransformObjectToWorld(a.p.xyz);
                o.pos=TransformWorldToHClip(o.ws);
                o.n=TransformObjectToWorldNormal(a.n);
                o.t=half4(TransformObjectToWorldDir(a.t.xyz,false),a.t.w*GetOddNegativeScale());
                o.uv=TRANSFORM_TEX(a.uv,_BaseMap);
                o.c=half4(SRGBToLinear(a.c.rgb),a.c.a);
                return o;
            }
            half4 frag(V i):SV_Target {
                half kind=_SurfaceId;
                half4 albedo=_BaseColor;
                half rough=_Roughness;
                half3 n=normalize(i.n);
                if(_VertexModel>.5h){
                    kind=round(i.c.a*3);
                    albedo.rgb*=i.c.rgb;
                    rough=kind==1?.52h:kind==2?.05h:.87h;
                }else{
                    albedo*=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,i.uv);
                    if(kind==3)clip(albedo.a-.5h);
                    half roughSample=dot(SAMPLE_TEXTURE2D(_Rough,sampler_Rough,i.uv),_RoughChannel);
                    rough*=lerp(roughSample,1-roughSample,_InvertRough);
                    if(kind==0)rough=clamp(rough,.8h,.95h);
                    if(kind==1)rough=clamp(rough,.37h,.66h);
                    if(kind==2)rough=.05h;
                    if(abs(i.t.w)>.1h){
                        half3 map=UnpackNormal(SAMPLE_TEXTURE2D(_BumpMap,sampler_BumpMap,i.uv));
                        n=normalize(mul(map,half3x3(i.t.xyz,cross(n,i.t.xyz)*i.t.w,n)));
                    }
                }
                half3 v=GetWorldSpaceNormalizeViewDir(i.ws);
                half3 key=normalize(half3(.62h,.33h,.82h));
                half3 rim=normalize(half3(-.49h,.28h,.82h));
                half3 sky=lerp(half3(.36,.21,.14),half3(.46,.5,.81),n.y*.5h+.5h);
                half nl=saturate(dot(n,key));
                half grazing=Pow4(1-saturate(dot(n,v)));
                half3 rgb=albedo.rgb*(sky+half3(1.6,.81,.44)*nl);
                rgb+=half3(1.24,.36,.23)*grazing*saturate(dot(rim,n));
                half spec=pow(saturate(dot(n,SafeNormalize(v+key))),lerp(112.h,8.h,rough));
                rgb+=half3(1,.68,.39)*spec*(1-rough)*.26h;
                if(kind==1)rgb+=.25h*half3(1,.37,.24)*(grazing+.32h*saturate(-dot(n,key)));
                if(kind==2){
                    half3 reflection=GlossyEnvironmentReflection(reflect(-v,n),i.ws,.05h,1.h);
                    rgb+=reflection*(.16h+.84h*grazing)+2.7h*spec;
                }
                return half4(rgb,1);
            }
            ENDHLSL
        }
    }
}
