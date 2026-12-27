# Teste de integração Codex e Godot

Cena descartável para validar abertura, edição e execução do Godot. Não faz parte da versão oficial.

Abra `project.godot` no Godot 4.8 e pressione F5. Use WASD ou setas para mover o cubo e R para reiniciar.

Para validar pelo terminal, execute nesta pasta

```sh
godot --headless --editor --import --quit
godot --headless --path . --quit-after 120
```

Experimente pedir ao Codex uma mudança de cor em `main.tscn` e verificar o resultado com F5. Se o Codex estiver em outra máquina, sincronize os commits antes de abrir o projeto localmente.
