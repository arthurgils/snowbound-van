# Registro de assets

## Camper

Modelo original do projeto Snowbound Van criado pelo agente de modelagem no Blender 4.3.2. A fonte é [Assets/Source/van.py](../Assets/Source/van.py) e o arquivo importado pelo Godot é [Assets/Models/van.glb](../Assets/Models/van.glb). A geometria e as cores foram criadas no projeto, sem modelos ou texturas de terceiros. Nenhuma licença de redistribuição separada foi declarada.

Para recriar o GLB, execute na raiz do repositório com o Blender no PATH. O comando substitui o modelo exportado.

```sh
blender -b --factory-startup --python-exit-code 1 -P Assets/Source/van.py
```

No Godot, uma unidade equivale a um metro. A frente aponta para −Z e o eixo Y aponta para cima. A origem fica no chão, entre os eixos. As rodas usam pivôs locais em X ±0,89 m, Y 0,36 m e Z ±1,45 m. Preserve os nomes WheelFL, WheelFR, WheelRL e WheelRR para a animação.

## Cenário

A estrada, as árvores, as balizas e as montanhas são geradas por [valley.gd](../Levels/valley.gd) com sementes fixas. A [prévia](first-drive.jpg) foi renderizada no Blender com a cena exportada do Godot e a câmera inicial.

As 16 poças e as bordas de lama são malhas originais geradas por `valley.gd` com a semente 942. O mapa de rugosidade é criado em [surface_noise.gd](../Scripts/surface_noise.gd) com FastNoiseLite. As imagens da etapa 3 são capturas do Godot. Nenhum recurso de terceiros foi adicionado.

As máscaras de contato da neve e da van são geradas por [occlusion.gd](../Scripts/occlusion.gd). O [shader da neve](../shaders/snow_contacts.gdshader) e as máscaras são originais do projeto. As imagens da etapa 4 foram capturadas no Godot, sem recursos externos.

## Céu de inverno

O [panorama do jogo](../Assets/Skies/winter.exr) deriva de `sunrise.exr`, de Greg Zaal, da [Poly Haven](https://polyhaven.com/license). A imagem de origem acompanha o Blender 4.3.2 em `datafiles/studiolights/world/` sob [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). O [aviso original](../Assets/Skies/license.txt) foi copiado dessa pasta. O SHA-256 do EXR de origem é `b97206217e29763d62d9a65ad2d7058460acfb4824659e7a59f5bde374f21937`.

O [gerador](../Assets/Source/winter_sky.gd) usa a parte do céu acima das árvores, substitui o campo por uma cor de neve abaixo do horizonte e acrescenta nuvens procedurais com semente fixa. O disco solar foi reposicionado para coincidir com a luz direcional da cena. O arquivo final é um OpenEXR linear de 1024 × 512, com 16 bits de ponto flutuante por canal RGB. As capturas da etapa 5 são do Godot.

### Reprodução opcional

No Blender 4.3.2, abra `sunrise.exr` no editor de imagens e salve uma cópia em Radiance HDR, sem aplicar a transformação de exibição. Esse passo evita a compressão do EXR original, incompatível com o importador deste projeto. Para gerar novamente o panorama, execute na raiz do projeto com o caminho da cópia.

```sh
godot --headless --path . --script Assets/Source/winter_sky.gd -- /caminho/para/sunrise.hdr
godot --headless --path . --import
```

## Lagos

As margens, os rochedos com neve e a malha de água são originais do projeto e gerados em [lake.gd](../Levels/lake.gd). O [shader dos lagos](../shaders/lake.gdshader) calcula a ondulação e a faixa de gelo sem texturas externas. Os reflexos usam a cena e o céu já existentes. As imagens da etapa 7 e do menu foram capturadas no Godot 4.8.
