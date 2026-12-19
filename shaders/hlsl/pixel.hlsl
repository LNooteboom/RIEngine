struct ps_in
{
	float4 projPos : SV_POSITION;
	float3 viewPos : POS;
	float3 normal : NORM;
	float2 uv : UV;
	float4 color : COL;
};

struct ps_light
{
    float3 pos;
    float4 dir;
    float4 color;
    float ambient;
    float diffuse;
    float specular;
    float range;
    int type;
    int interp;
    int spotInterp;
    int unused;
};
struct ps_texture
{
    float2 pos;
    float2 scale;
};

#define N_LIGHTS 16
#define N_TEXTURES 8

cbuffer ps_constants : register(b0)
{
    ps_texture tex[N_TEXTURES];
    float4 args1;
    float4 args2;
    float4 color1;
    float4 color2;
}

cbuffer ps_light_constants : register(b1)
{
    ps_light lights[N_LIGHTS];
    float fog_min;
    float fog_max;
    float unused1;
    float unused2;
    float3 fog_color;
}

SamplerState my_sampler : register(s0);
texture2D base_texture : register(t0);
texture2D texture1 : register(t1);

float4 std2d_main(ps_in input) : SV_TARGET
{
	return base_texture.Sample(my_sampler, input.uv) * input.color;
}

float interpFac(float v, int type)
{
    float v2 = v * v;
    if (type == 0)
        return v;
    if (type == 1)
        return v2;
    if (type == 2)
        return v2 * v;
    if (type == 3)
        return v2 * v2;
    if (type == 7)
        return 3.0f * v2 - 2.0f * v2 * v;
    if (type == 14)
        return step(0.9, v);

    return 0;
}

float3 calc_light(ps_light light, float3 normal, float3 viewPos)
{
    if (light.type == 1) {
        float diff = light.diffuse * max(0, dot(normal, normalize(-light.dir.xyz)));
        return (light.ambient + diff) * light.color.xyz;
    } else if (light.type == 2)
    {
        float distance = length(light.pos - viewPos);
        if (distance < light.range) {
            float diff = light.diffuse * max(0, dot(normal, normalize(light.pos - viewPos)));
            float attn = 1.0f - interpFac(distance / light.range, light.interp);
            return light.color.xyz * ((light.ambient + diff) * attn);
        }
        return float3(0, 0, 0);
    } else if (light.type == 3)
    {
        float distance = length(light.pos - viewPos);
        if (distance < light.range) {
            float3 lightDir = normalize(light.pos - viewPos);
            float diff = light.diffuse * max(0, dot(normal, lightDir));
            float attn = 1.0f - interpFac(distance / light.range, light.interp);

            float ang = dot(lightDir, -light.dir.xyz);
            attn *= 1.0f - interpFac(1.0f - saturate((ang - light.dir.w) / (1.0f - light.dir.w)), light.spotInterp);

            return light.color.xyz * ((light.ambient + diff) * attn);
        }
        return float3(0, 0, 0);
    }
    return float3(0, 0, 0);
}

float3 calc_lights(float3 normal, float3 viewPos)
{
    float3 norm = normalize(normal);
    float3 color = float3(0, 0, 0);
    
    for (int i = 0; i < N_LIGHTS; i++)
    {
        if (lights[i].type > 0) {
            color += calc_light(lights[i], normal, viewPos);
        }
    }
    return color;
}

float3 do_fog(float3 color, float z)
{
    return lerp(color, fog_color, saturate((abs(z) - fog_min) / (fog_max - fog_min)));
}

float4 std3d(ps_in input)
{
    float4 base = base_texture.Sample(my_sampler, input.uv * tex[0].scale + tex[0].pos) * float4(2, 2, 2, 1) * input.color;
    float3 color = base.xyz * calc_lights(input.normal, input.viewPos);
    color = do_fog(color, input.viewPos.z);
    return float4(color, base.w);
}
float4 std3d_main(ps_in input) : SV_TARGET
{
    return std3d(input);
}
float4 std3d_clip_main(ps_in input) : SV_Target
{
    float4 col = std3d(input);
    if (col.w < 0.5)
        discard;
    return float4(col.xyz, 1);
}


float4 post3d_main(ps_in input) : SV_Target
{
    float4 base = base_texture.Sample(my_sampler, input.uv * tex[0].scale + tex[0].pos);
    float4 col = float4(pow(abs(base.xyz), 1.0f / 2.2f) * input.color.xyz, base.w * input.color.w);
    return saturate(col);
}

float4 water_ps(ps_in input) : SV_TARGET
{
    float displacement = texture1.Sample(my_sampler, input.uv * tex[1].scale + tex[1].pos).r * args1.x;
    float4 base = base_texture.Sample(my_sampler, input.uv * tex[0].scale + tex[0].pos + displacement) * float4(2, 2, 2, 1) * input.color;
    float3 color = base.xyz * calc_lights(input.normal, input.viewPos);
    color = do_fog(color, input.viewPos.z);
    return float4(color, base.w);
}