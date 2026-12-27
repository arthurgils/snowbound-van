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

## Referências
- https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html
- https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html
- https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html
- https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
