# Fluxo de agentes

O coordenador recebe o prompt, define critérios, distribui tarefas e integra alterações. Os papéis abaixo podem ser executados em sequência ou por subagentes quando autorizados e disponíveis.

| Papel | Responsabilidade | Área preferencial |
|---|---|---|
| game | Direção, física arcade, câmera e cenas | Scenes/, Scripts/ |
| rendering | Materiais, iluminação e efeitos | shaders/, materials/ |
| assets | Modelagem Blender, exportação e licenças | Assets/Models, Assets/Source |
| qa | Testes headless, regressão e relatório visual | tests/, docs/ |

Evitar edição simultânea da mesma cena ou recurso. O coordenador resolve dependências e realiza integração. Testes visuais exigem inspeção de uma execução gráfica. A configuração de papéis depende do suporte do cliente Codex. Neste ambiente a delegação depende de autorização explícita para a tarefa.
