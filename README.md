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
| Esc | Abrir ou fechar o menu de opções |

O velocímetro mostra km/h e indica a ré. A seta no mapa acompanha a posição e a direção da van. Se ficar preso de frente para a neve, dê ré para sair.

## Opções

Clique em **Opções** no canto superior direito ou pressione **Esc**. O jogo pausa e a van continua visível. Para retomar a partida, use **Voltar à estrada** ou **Esc**.

| Gráficos | Controles |
|---|---|
| [![Opções gráficas](docs/options/graphics.webp)](docs/options/graphics.webp) | [![Comandos da van](docs/options/controls.webp)](docs/options/controls.webp) |

Em **Gráficos**, ative ou desative o ruído procedural, o relevo, a rugosidade, a oclusão ambiental, o céu HDRI e as sombras suaves de forma independente. A cena muda na hora. O jogo salva as escolhas em `user://graphics.cfg` e as recupera na próxima partida. Os seis efeitos começam ativos na primeira execução. O modo de reflexo dos lagos também fica salvo.

Em **Controles**, consulte os comandos da van. Para navegar pelo teclado, use as setas laterais com as abas em foco, **Tab** para mudar o foco e **Enter** para selecionar.

## Estrutura

As pastas seguem a organização usada no protótipo Forge.

- `Assets/Models` contém modelos importados.
- `Assets/Skies` contém o panorama HDR e a licença da imagem de origem.
- `Assets/Source` contém fontes reproduzíveis de arte.
- `Scenes` contém cenas do Godot.
- `Levels` contém lógica e recursos de percurso.
- `Scripts` contém comportamento de gameplay e interface.
- `shaders` contém os efeitos de água dos lagos e de contato na neve.
- `tests` contém testes automatizados.

## Versão 0.1.0

A direção é arcade. A câmera acompanha a van por trás e as margens limitam o trajeto. As faixas no chão representam marcas fixas de pneus. Não há deformação de neve, aderência variável, áudio ou clima dinâmico nesta etapa.

### Poças e suspensão

Segure **W** a partir da largada. A primeira das 16 poças fica 12 m à frente, no caminho das rodas direitas. A suspensão responde à profundidade de cada roda e a carroceria se inclina levemente. A câmera e o colisor principal permanecem no plano da pista. Pressione **R** para repetir a travessia.

Em **Opções → Gráficos → Rugosidade**, compare o brilho da terra, da lama e da água com a partida pausada. A opção preserva as poças e o movimento da suspensão.

### Oclusão ambiental

Na largada, abra **Esc → Gráficos → Oclusão ambiental** e observe a neve junto aos troncos e às balizas à direita. A van também ganha sombras de contato sob o chassi e os quatro pneus. Em Forward+, a opção ativa ainda o SSAO, que sombreia frestas e superfícies próximas entre si.

### Céu HDRI

![Luz do céu de inverno sobre a van](docs/hdri/van.webp)

Em **Esc → Gráficos → Céu HDRI**, compare as nuvens acima das montanhas, a luz sobre a neve e o reflexo na primeira poça. Desligar a opção restaura o céu procedural e a cor ambiente da etapa anterior. O panorama já vem no projeto e funciona offline.

### Sombras suaves

Alterne **Esc → Gráficos → Sombras suaves** com a van parada. Observe a borda da sombra à direita da van e as sombras dos pinheiros na neve. A opção também prolonga o alcance das sombras do sol nas curvas. Desligá-la restaura as sombras da etapa 5. A oclusão ambiental continua independente.

### Lagos e reflexos

![Primeiro lago à esquerda da estrada](docs/lakes/drive.webp)

Na largada, siga com **W** e observe o lago à esquerda antes da primeira curva. O segundo aparece à direita na volta pelo outro lado do vale. Os dois aparecem em azul no minimapa.

Em **Esc → Gráficos → Reflexos nos lagos**, clique ou pressione **Enter** para percorrer os três modos. O painel abre do lado oposto ao lago para facilitar a comparação.

| Modo | O que aparece na água |
|---|---|
| Céu | Reflexo do céu atual, sem captura local. |
| Local | Sonda de reflexão da margem, com SSR adicional em Forward+. |
| Planar (padrão) | Uma câmera espelhada acompanha a vista e reflete os pinheiros e as montanhas. |

Para reduzir o custo de renderização, experimente **Local** ou **Céu**. A [comparação dos modos](docs/RENDERING.md#etapa-7--lagos-e-reflexos) mostra o primeiro lago no mesmo enquadramento. As poças e a suspensão continuam independentes dessa opção.

## Verificação

Com o Godot no PATH, rode os comandos a partir da raiz do repositório.

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/drive_test.gd
godot --headless --path . --fixed-fps 60 --script tests/surface_noise_test.gd
godot --headless --path . --fixed-fps 60 --script tests/options_menu_test.gd
godot --headless --path . --fixed-fps 60 --script tests/lakes_test.gd
```

Os testes verificam direção, rodas, câmera, reinício, colisões, suspensão nas poças, o alinhamento do sol e as 192 combinações de efeitos e modos de reflexo. Também verificam a câmera espelhada, a pausa, a navegação no menu e a recuperação das preferências. Para conferir o teclado e a imagem em Forward+, execute também com F5.

## Projeto

- [Design e escopo](docs/GDD.md)
- [Experimentos gráficos](docs/RENDERING.md)
- [Origem dos modelos e do panorama HDR](docs/ASSETS.md)
- [Fluxo dos agentes](docs/AGENTS.md) e [instruções](AGENTS.md)
- [Padrões de contribuição e revisão por PR](CONTRIBUTING.md)
