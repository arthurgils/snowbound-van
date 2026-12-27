# Contribuição

## Fluxo
1. Atualize main e crie uma branch curta, como feat/vehicle-camera ou docs/rendering.
2. Faça uma alteração coesa e valide o que foi afetado.
3. Use commits no padrão Conventional Commits.
4. Abra um pull request (PR, equivalente ao merge request) para main.
5. Revise o diff e os resultados antes de integrar. Prefira squash merge quando disponível.

## Commits
Formato `tipo(escopo): descrição`. O escopo é opcional. Use mensagens curtas em inglês, no imperativo.

Tipos usuais: feat, fix, docs, refactor, test, chore, build, ci, perf.

Exemplos
- `docs: define rendering roadmap`
- `feat(vehicle): add arcade steering`
- `fix(camera): smooth follow on slopes`

Mudanças incompatíveis usam `!` após o tipo ou escopo e explicação no rodapé `BREAKING CHANGE:`.

## Revisão
Descreva objetivo, escopo, testes e limitações. Inclua capturas para alterações visuais. Registre origem e licença de assets. Não inclua credenciais, caches ou exportações pesadas sem necessidade.

## Godot e Blender
Versione fontes de cenas e recursos. Não versione .godot/. Preserve arquivos .uid e .import gerados ao lado dos assets quando aplicável. Exporte modelos em GLB e mantenha fontes Blender quando necessárias para edição.
