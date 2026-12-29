# Experimentos gráficos

Usar Forward+ como alvo inicial. Medir tempo de quadro e FPS na mesma câmera e trecho antes e depois. Registrar GPU, resolução, versão, capturas e custo de cada efeito. Preferir alternadores para comparação.

| Etapa | Recurso | Caminho no Godot |
|---|---|---|
| 1 | Ruído procedural | FastNoiseLite para terreno e variação de materiais |
| 2 | Normais | Normal map no material para relevo aparente |
| 3 | Rugosidade | Mapas PBR para neve, lama e água molhada |
| 4 | Oclusão | SSAO e sombras ou manchas de contato sob árvores |
| 5 | Céu HDRI | PanoramaSkyMaterial com HDR licenciado |
| 6 | Sombras suaves | Ajustar luz direcional, distância e filtragem |
| 7 | Lagos | SSR e probes como primeira aproximação, testar câmera espelhada com viewport para reflexão planar |
| 8 | Dispersão | Materiais com espalhamento subsuperficial para neve e neblina atmosférica |
| 9 | Neve | GPUParticles3D com área limitada à câmera |
| 10 | Faróis | SpotLight3D e fog volumétrico com injeção de luz |
| 11 | Cor | Tonemapping, exposição e ajustes de cor |
| 12 | Motion blur | Experimento de pós-processamento com histórico de câmera ou vetores de movimento, validando artefatos |

Normal map não deforma o terreno. Para sulcos ou afundamento dos pneus, testar deslocamento da malha ou trilhas com decals e ajustar colisão se necessário. SSR não mostra objetos fora da tela. Reflexão planar dedicada exige renderização adicional. Motion blur de objeto exige dados de movimento apropriados e integração específica. Verificar suporte e custo na versão escolhida.

## Etapa 1 — Ruído procedural

O efeito começa ligado. Pressione **N** para alternar o ruído de cor ou ajuste `Noise Enabled` em `Main` antes de iniciar. Para reproduzir as capturas desta etapa, desligue também o relevo com **M**. A mudança de cor preserva geometria, colisões, normais e rugosidade.

| Sem ruído | Com ruído |
|---|---|
| [![Materiais originais](noise/off.webp)](noise/off.webp) | [![Variações na terra, na neve e na van](noise/on.webp)](noise/on.webp) |

[surface_noise.gd](../Scripts/surface_noise.gd) gera duas texturas repetíveis de 512 × 512 com FastNoiseLite, semente 1704 e seis oitavas. Os mipmaps suavizam o detalhe à distância. A projeção triplanar usa coordenadas locais para que a textura acompanhe a van e a rotação de cada roda. Os materiais preservam as cores dos vértices e o GLB original.

| Grupo | Repetição | Contraste em `_prepare` |
|---|---:|---:|
| Planície, pista, margens, montanhas, pinheiros e balizas | 14 m | 0,24 |
| Carroceria, bagagem e rodas | 2,8 m | 0,13 |

### Medição em Compatibility

Godot 4.8 estável, 1280 × 720, MSAA 2×, Mesa 25.0.7 llvmpipe em CPU AMD EPYC 9V74. Com a van parada na largada, câmera e HUD fixos, foram medidos quatro blocos de 20 quadros na ordem desligado, ligado, ligado e desligado. Os cinco quadros iniciais de cada bloco ficaram fora da medição.

| Estado | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligado | 235,75 ms | 4,24 |
| Ligado | 275,11 ms | 3,63 |

O acréscimo médio foi de 39,36 ms por quadro (+16,7%) em renderização por software. A neve sob luz direta perde parte da variação nas áreas mais claras. O ambiente não oferecia GPU com Vulkan. A comparação visual e de desempenho em Forward+ continua pendente.

## Etapa 2 — Normal map

Pressione **M** para alternar o relevo aparente ou ajuste `Normals Enabled` em `Main` antes de iniciar. Nas duas capturas, o ruído de cor está ligado. Observe a margem de neve à esquerda, os pinheiros e a lateral da van.

| Apenas ruído de cor | Ruído de cor e normal map |
|---|---|
| [![Relevo desligado](normals/off.webp)](normals/off.webp) | [![Relevo ligado](normals/on.webp)](normals/on.webp) |

As sete malhas compartilham uma `NoiseTexture2D` de 512 × 512 com `as_normal_map` e `bump_strength` de 1,6. A textura deriva da mesma instância de FastNoiseLite usada pela cor, antes das rampas de contraste. A projeção triplanar local mantém os detalhes alinhados durante o movimento. O valor de `normal_scale` é 0,76 no cenário e 0,18 na van e nas rodas.

O mapa muda a resposta à luz e preserva a silhueta, a rugosidade e a colisão. Desligar **N** permite ver só o relevo. Desligar ambos os efeitos restaura os materiais originais. Alternar os efeitos reutiliza as texturas existentes.

### Medição das normais em Compatibility

Usamos o mesmo procedimento da etapa 1 em Godot 4.8, 1280 × 720, MSAA 2× e Mesa llvmpipe na CPU AMD EPYC 9V74. O ruído de cor ficou ligado durante os quatro blocos. A câmera permaneceu na largada.

| Normal map | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligado | 317,02 ms | 3,15 |
| Ligado | 329,90 ms | 3,03 |

A diferença média foi de 12,88 ms por quadro (+4,1%). Os dois blocos com o mapa desligado variaram de 297,87 a 336,17 ms, amplitude maior que a diferença observada. Esta medição é inconclusiva quanto ao custo do efeito. A validação em GPU com Forward+ permanece pendente por falta de Vulkan neste ambiente.

## Referências
- https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html
- https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html
- https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html
- https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
