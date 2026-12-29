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

As máscaras de contato da neve e da van são geradas por [occlusion.gd](../Scripts/occlusion.gd). O [shader da neve](../shaders/snow_contacts.gdshader) e as máscaras são originais do projeto. As imagens da etapa 4 e do menu foram capturadas no Godot, sem recursos externos.
