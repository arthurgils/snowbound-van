# Registro de assets

## Camper

Modelo original do projeto Snowbound Van criado pelo agente de modelagem no Blender 4.3.2. A fonte é [art/van.py](../art/van.py) e o arquivo importado pelo Godot é [game/van.glb](../game/van.glb). A geometria e as cores foram criadas no projeto, sem modelos ou texturas de terceiros. Nenhuma licença de redistribuição separada foi declarada.

Para recriar o GLB, execute na raiz do repositório com o Blender no PATH. O comando substitui o modelo exportado.

```sh
blender -b --factory-startup --python-exit-code 1 -P art/van.py
```

No Godot, uma unidade equivale a um metro. A frente aponta para −Z e o eixo Y aponta para cima. A origem fica no chão, entre os eixos. As rodas usam pivôs locais em X ±0,89 m, Y 0,36 m e Z ±1,45 m. Preserve os nomes WheelFL, WheelFR, WheelRL e WheelRR para a animação.

## Cenário

A estrada, as árvores, as balizas e as montanhas são geradas por [valley.gd](../game/valley.gd) com sementes fixas. A [prévia](first-drive.jpg) foi renderizada no Blender com a cena exportada do Godot e a câmera inicial.
