# Snowbound Van

Dirija uma camper por uma estrada de montanha entre pinheiros, neve e curvas de terra. O passeio segue um circuito de cerca de 990 m, sem cronômetro ou competição.

![Van na estrada entre pinheiros nevados](docs/first-drive.jpg)

*Prévia da cena inicial renderizada no Blender a partir da geometria exportada pelo Godot. A iluminação e a névoa do jogo diferem da prévia. O painel aparece durante a execução.*

## Como jogar

1. Abra o gerenciador de projetos do Godot 4.8 e selecione **Importar**.
2. Selecione [project.godot](project.godot). O projeto em `experiments/codex-smoke` continua separado para o teste do cubo.
3. Aguarde a importação do modelo e pressione **F5**. O GLB já vem no repositório. O Blender é necessário apenas para recriar o modelo.

| Tecla | Ação |
| --- | --- |
| W ou ↑ | Acelerar |
| A / D ou ← / → | Virar |
| S ou ↓ | Frear e, mantendo a tecla, dar ré |
| Espaço | Frear até parar |
| R | Reposicionar a van e a câmera no início |
| N | Alternar o ruído de cor |
| M | Alternar o relevo aparente dos materiais (normal map) |

O velocímetro mostra km/h e indica a ré. A seta no mapa acompanha a posição e a direção da van. Se ficar preso de frente para a neve, dê ré para sair.

## Estrutura

As pastas seguem a organização usada no protótipo Forge.

- `Assets/Models` contém modelos importados.
- `Assets/Source` contém fontes reproduzíveis de arte.
- `Scenes` contém cenas do Godot.
- `Levels` contém lógica e recursos de percurso.
- `Scripts` contém comportamento de gameplay e interface.
- `tests` contém testes automatizados.

## Versão 0.1.0

A direção é arcade. A pista é plana, com colisões nas margens e uma câmera que acompanha a van por trás. As faixas no chão representam marcas fixas de pneus. Não há deformação de neve, aderência variável, áudio ou clima dinâmico nesta etapa.

Os dois [efeitos gráficos](docs/RENDERING.md) começam ligados e funcionam de forma independente. Para comparar o relevo, pare a van e pressione **M**. Observe a luz nas margens de neve à esquerda e na lateral da van. Com **N** e **M** desligados, a cena volta aos materiais originais.

## Verificação

Com o Godot no PATH, rode os comandos a partir da raiz do repositório.

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/drive_test.gd
godot --headless --path . --fixed-fps 60 --script tests/surface_noise_test.gd
```

Os testes verificam direção, rodas, câmera, reinício, colisões e as quatro combinações de **N** e **M**. Para conferir o teclado e a imagem em Forward+, execute também com F5.

## Projeto

- [Design e escopo](docs/GDD.md)
- [Experimentos gráficos](docs/RENDERING.md)
- [Origem dos modelos e reprodução no Blender](docs/ASSETS.md)
- [Fluxo dos agentes](docs/AGENTS.md) e [instruções](AGENTS.md)
- [Padrões de contribuição e revisão por PR](CONTRIBUTING.md)
