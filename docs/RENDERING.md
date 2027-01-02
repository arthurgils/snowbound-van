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

Abra **Opções → Gráficos** com **Esc**. Para reproduzir as capturas desta etapa, desative **Relevo (normal map)** e alterne **Ruído procedural**. A mudança de cor preserva geometria, colisões, normais e rugosidade.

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

Em **Opções → Gráficos**, alterne **Relevo (normal map)**. Nas duas capturas, o ruído de cor está ligado. Observe a margem de neve à esquerda, os pinheiros e a lateral da van.

| Apenas ruído de cor | Ruído de cor e normal map |
|---|---|
| [![Relevo desligado](normals/off.webp)](normals/off.webp) | [![Relevo ligado](normals/on.webp)](normals/on.webp) |

As malhas compartilham uma `NoiseTexture2D` de 512 × 512 com `as_normal_map` e `bump_strength` de 1,6. A textura deriva da mesma instância de FastNoiseLite usada pela cor, antes das rampas de contraste. A projeção triplanar local mantém os detalhes alinhados durante o movimento. O valor de `normal_scale` é 0,76 no cenário e 0,18 na van e nas rodas.

O mapa muda a resposta à luz e preserva a silhueta, a rugosidade e a colisão. Desligar **Ruído procedural** permite ver só o relevo. Para isolar os efeitos das etapas 1 e 2, desligue a rugosidade, a oclusão, o céu HDRI e as sombras suaves. Desligar os seis efeitos restaura os materiais, o céu e as sombras originais. Alternar os efeitos reutiliza as texturas existentes.

### Medição das normais em Compatibility

Usamos o mesmo procedimento da etapa 1 em Godot 4.8, 1280 × 720, MSAA 2× e Mesa llvmpipe na CPU AMD EPYC 9V74. O ruído de cor ficou ligado durante os quatro blocos. A câmera permaneceu na largada.

| Normal map | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligado | 317,02 ms | 3,15 |
| Ligado | 329,90 ms | 3,03 |

A diferença média foi de 12,88 ms por quadro (+4,1%). Os dois blocos com o mapa desligado variaram de 297,87 a 336,17 ms, amplitude maior que a diferença observada. Esta medição é inconclusiva quanto ao custo do efeito. A validação em GPU com Forward+ permanece pendente por falta de Vulkan neste ambiente.

## Etapa 3 — Rugosidade e poças

Em **Opções → Gráficos**, alterne **Rugosidade**. O controle muda o brilho dos materiais e mantém a geometria e a suspensão. As capturas mostram a primeira poça com o mesmo enquadramento, ruído de cor e normais.

| Rugosidade original | Mapa de rugosidade ativo |
|---|---|
| [![Sem o mapa](roughness/off.webp)](roughness/off.webp) | [![Com o mapa](roughness/on.webp)](roughness/on.webp) |

O canal vermelho de uma textura procedural de 512 × 512 modula a rugosidade do StandardMaterial3D. O mapa tem mipmaps e usa o mesmo ruído e as mesmas coordenadas locais da cor e das normais. A água tem relevo e contraste de cor mais suaves para manter o brilho do céu. Os filetes claros são detalhes da malha. Reflexos planares e SSR ficam para outro experimento.

| Material | Multiplicador de rugosidade |
|---|---:|
| Água | 0,13 |
| Lama | 0,44 |
| Van e rodas | 0,64 |
| Terra | 0,82 |
| Neve e restante da paisagem | 0,98 |

### Travessia

![Roda dianteira direita na primeira poça](roughness/crossing.webp)

As 16 poças têm lâmina de água plana, contorno irregular e profundidade central de 8 a 12 cm. O perfil submerso é calculado sob cada roda a partir do mesmo contorno usado na malha. Quatro molas amortecidas controlam a altura e as inclinações longitudinal e lateral da carroceria. O colisor principal continua plano e a câmera fica estável. A simulação não altera a aderência nem desloca a água.

Segurando **W** desde a largada a 60 Hz, a roda dianteira direita desceu cerca de 10 cm na primeira poça. A carroceria oscilou 2,3 cm e atingiu aproximadamente 1,5° de inclinação lateral antes de estabilizar.

### Medição da rugosidade em Compatibility

Godot 4.8, 1280 × 720, MSAA 2×, Mesa llvmpipe em CPU AMD EPYC 9V74. A câmera ficou fixa diante da primeira poça, sem HUD, com ruído de cor e normais ligados. Cada um dos quatro blocos teve cinco quadros de aquecimento e 20 medidos, na ordem desligado, ligado, ligado e desligado.

| Mapa de rugosidade | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligado | 257,60 ms | 3,88 |
| Ligado | 251,82 ms | 3,97 |

A diferença de 5,78 ms ficou dentro da variação entre os blocos. A medição em CPU é inconclusiva quanto ao custo do efeito. A validação em Forward+ depende de um ambiente com Vulkan.

## Etapa 4 — Oclusão ambiental

Alterne **Esc → Gráficos → Oclusão ambiental** na largada. Observe as bases dos pinheiros e das balizas, a região sob o para-choque e as rodas. O controle inicia ligado e salva a preferência em `graphics.occlusion`.

Em **Forward+**, o SSAO usa a profundidade e as normais visíveis na tela para sombrear as regiões de encontro das superfícies. O raio é de 1,15 m, com intensidade 1,65 e influência de 18% na luz direta. Para conferir no Godot, rode com F5 e compare os vãos entre a escada e a traseira, as caixas de roda e as camadas dos pinheiros.

As sombras de contato complementam o SSAO e também funcionam em **Compatibility**. As capturas abaixo mostram apenas a contribuição dessas sombras, com a mesma luz em cada par.

| Oclusão desligada | Oclusão ligada |
|---|---|
| [![Troncos sem contato](occlusion/off.webp)](occlusion/off.webp) | [![Sombras junto aos troncos](occlusion/on.webp)](occlusion/on.webp) |
| [![Van sem contato](occlusion/van-off.webp)](occlusion/van-off.webp) | [![Sombras sob o chassi e os pneus](occlusion/van-on.webp)](occlusion/van-on.webp) |

- A cena gera uma máscara R8 de 2048 × 2048 com mipmaps uma vez por carregamento. A projeção na neve acompanha as colinas e os barrancos. O tamanho de cada mancha varia com a altura do pinheiro. As balizas usam manchas menores.
- Um único MultiMesh acompanha a van com cinco gradientes, um para o chassi e um por pneu. Eles ficam no plano da estrada, logo acima da água, enquanto a suspensão se move.
- Em Compatibility, as energias da luz solar e da luz ambiente passaram para 0,32 e 0,73 para preservar detalhes nas áreas claras da neve. Esse ajuste independe do controle de oclusão. A iluminação de Forward+ foi preservada.

### Medição das sombras de contato em Compatibility

Godot 4.8, 1280 × 720, MSAA 2×, Mesa llvmpipe em CPU AMD EPYC 9V74. A câmera ficou na largada com o painel visível e os outros três efeitos ligados. Cada bloco teve cinco quadros de aquecimento e 20 medidos, na ordem desligado, ligado, ligado e desligado.

| Sombras de contato | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligadas | 375,42 ms | 2,66 |
| Ligadas | 372,67 ms | 2,68 |

A diferença de 2,75 ms ficou dentro da variação de 4,47 ms entre os blocos com as sombras desligadas. A medição em CPU é inconclusiva. Os testes sem janela verificam o estado do SSAO. A imagem e o custo do SSAO em GPU com Forward+ seguem pendentes por falta de Vulkan neste ambiente.

## Etapa 5 — Céu HDRI

Abra **Esc → Gráficos → Céu HDRI**. A opção começa ligada e salva a preferência em `graphics.hdri`. O menu troca entre dois recursos `Sky` já carregados. Ao desligar, o céu procedural e a iluminação ambiente por cor voltam a funcionar como na etapa 4.

| Céu procedural | Céu HDRI |
|---|---|
| [![Largada com céu procedural](hdri/off.webp)](hdri/off.webp) | [![Largada com HDRI](hdri/on.webp)](hdri/on.webp) |
| [![Primeira poça com céu procedural](hdri/water-off.webp)](hdri/water-off.webp) | [![Primeira poça com HDRI](hdri/water-on.webp)](hdri/water-on.webp) |

O `PanoramaSkyMaterial` usa um [panorama de inverno adaptado de um HDR da Poly Haven](ASSETS.md#céu-de-inverno). O céu contribui com 35% da luz ambiente para preservar o tom frio da neve e fornece os reflexos de ambiente dos materiais. A primeira poça reflete as cores e as nuvens do panorama. O reflexo de objetos locais fica para a etapa de lagos.

A luz direcional mantém a posição, a intensidade e as sombras da etapa anterior. O teste de materiais lê a textura importada na direção de `WinterSun` e verifica se a luminância do sol permanece acima de 1. A câmera de verificação apontada nessa direção também confirmou o alinhamento visual.

### Medição do céu em Compatibility

Godot 4.8, 1280 × 720, MSAA 2×, Mesa 25.0.7 llvmpipe em CPU AMD EPYC 9V74. A van ficou parada na largada com a câmera e o painel fixos e os demais efeitos ligados. Cada bloco teve cinco quadros de aquecimento e 20 medidos, na ordem procedural, HDRI, HDRI e procedural.

| Céu | Tempo médio por quadro | FPS |
|---|---:|---:|
| Procedural | 356,94 ms | 2,80 |
| HDRI | 390,00 ms | 2,56 |

O tempo médio aumentou 33,06 ms (9,3%). Os dois blocos com HDRI variaram de 364,27 a 415,73 ms, uma diferença maior que o aumento observado. A medição por software é inconclusiva quanto ao custo em GPU. A validação visual e de desempenho em Forward+ segue pendente por falta de Vulkan neste ambiente.

## Etapa 6 — Sombras suaves

Em **Esc → Gráficos → Sombras suaves**, compare as sombras projetadas pela van e pelos pinheiros. A opção inicia ligada e salva a preferência em `graphics.soft_shadows`. Os arquivos de configuração da etapa 5 mantêm as escolhas anteriores.

| Etapa 5 | Sombras suaves |
|---|---|
| [![Van com as sombras anteriores](shadows/off.webp)](shadows/off.webp) | [![Bordas suaves na pista](shadows/on.webp)](shadows/on.webp) |
| [![Pinheiros com as sombras anteriores](shadows/trees-off.webp)](shadows/trees-off.webp) | [![Bordas suaves na neve](shadows/trees-on.webp)](shadows/trees-on.webp) |

O [controle de WinterSun](../Scripts/winter_sun.gd) mantém a direção do sol alinhada ao HDRI e preserva a intensidade da luz. O alcance passa de 115 para 144 m. As quatro faixas de distância do mapa de sombras se misturam nas transições. A primeira cobre cerca de 14,4 m, incluindo a van na câmera de perseguição. As sombras distantes começam a desaparecer a cerca de 104 m.

- **Forward+** usa filtragem alta, desfoque de 1,15 e distância angular de 0,75° para variar a largura da penumbra conforme a distância entre o objeto e a superfície que recebe a sombra (PCSS).
- **Compatibility** usa filtragem alta e desfoque fixo de 2,0. As capturas acima foram feitas nesse modo.
- **Opção desligada** restaura a filtragem padrão do projeto, o alcance e as bordas da etapa 5. O filtro direcional é global e volta ao padrão ao sair da cena. A opção de oclusão controla separadamente as sombras de contato.

### Medição em Compatibility

Godot 4.8, 1280 × 720, MSAA 2× e Mesa 25.0.7 llvmpipe em CPU AMD EPYC 9V74. A câmera ficou fixa na largada, com a van parada, painel visível e os outros cinco efeitos ligados. Cada bloco teve cinco quadros de aquecimento e 20 medidos, na ordem desligado, ligado, ligado e desligado.

| Sombras suaves | Tempo médio por quadro | FPS |
|---|---:|---:|
| Desligadas | 381,01 ms | 2,62 |
| Ligadas | 421,72 ms | 2,37 |

A média aumentou 40,71 ms por quadro (10,7%) na renderização por software. A captura da largada com a opção desligada foi idêntica à da etapa 5 com HDRI ativo. A aparência e o custo da penumbra variável em GPU com Forward+ seguem pendentes por falta de Vulkan neste ambiente.

## Etapa 7 — Lagos e reflexos

Os dois lagos ficam fora da área dirigível. O primeiro aparece à esquerda na largada e o segundo à direita no retorno. A [geometria das margens](../Levels/lake.gd) também define o contorno do minimapa e a área livre de pinheiros. A pista, os colisores e as 16 poças permanecem no lugar.

| Céu | Local | Planar |
|---|---|---|
| [![Céu refletido](lakes/sky.webp)](lakes/sky.webp) | [![Reflexo com sonda](lakes/local.webp)](lakes/local.webp) | [![Reflexo com câmera espelhada](lakes/planar.webp)](lakes/planar.webp) |

As três capturas usam o mesmo enquadramento e a mesma fase de ondulação em Compatibility. O controle **Esc → Gráficos → Reflexos nos lagos** salva o modo em `graphics.lake_reflections`. O [shader](../shaders/lake.gdshader) varia a cor entre o centro e a margem, acrescenta gelo junto à neve e pausa as ondas com o jogo. Os controles de ruído, normais e rugosidade também se aplicam aos lagos.

- **Céu** usa o céu ativo como fonte de reflexão. As sondas, o SSR e a câmera espelhada ficam desligados.
- **Local** usa uma `ReflectionProbe` com projeção em caixa por lago. Cada sonda captura o cenário estático e afeta somente a água. Em Forward+, o SSR complementa as sondas com objetos visíveis na tela. Esse efeito do ambiente também pode alcançar outros materiais reflexivos enquanto o lago estiver em vista.
- **Planar** é o modo inicial. Os lagos compartilham o plano horizontal e um único `SubViewport`. A [câmera de reflexão](../Scripts/lake_reflections.gd) espelha a posição e a orientação da câmera principal. A água fica fora da captura para evitar realimentação. A textura tem metade da largura e da altura da vista, até 960 px de largura. O reflexo se mistura ao céu entre 90 e 110 m do centro do lago. A captura é suspensa se nenhuma caixa de delimitação próxima interceptar a vista.

![Segundo lago no retorno](lakes/return.webp)

### Medição em Compatibility

Godot 4.8, 1280 × 720, MSAA 2×, Mesa 25.0.7 llvmpipe em CPU AMD EPYC 9V74. Câmera fixa na largada, painel visível e seis efeitos ativos. Foram medidos 20 quadros por bloco, na ordem Céu, Local, Planar, Planar, Local e Céu. O aquecimento foi de 16 quadros para a captura das sondas no modo Local e cinco nos demais.

| Reflexos | Tempo médio por quadro | FPS |
|---|---:|---:|
| Céu | 419,30 ms | 2,38 |
| Local | 406,63 ms | 2,46 |
| Planar | 484,01 ms | 2,07 |

O modo Planar custou em média 64,71 ms a mais por quadro (+15,4%) em relação a Céu. Os blocos de Local variaram de 356,98 a 456,29 ms, portanto a medição não permite concluir que Local seja mais rápido que Céu. Os números medem a renderização por software. A aparência e o custo do SSR em Forward+ seguem pendentes por falta de Vulkan neste ambiente.

## Referências
- https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html
- https://docs.godotengine.org/en/stable/classes/class_light3d.html#class-light3d-property-light-angular-distance
- https://docs.godotengine.org/en/stable/classes/class_panoramaskymaterial.html
- https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html
- https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html
- https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html
- https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
