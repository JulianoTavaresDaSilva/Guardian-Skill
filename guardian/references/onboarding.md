# Onboarding por projeto

Ao assumir o projeto, use primeiro o contexto da sessão, o `AGENTS.md` local ou as instruções equivalentes e a documentação existente. Confirme o necessário para a próxima decisão e pergunte apenas pelas lacunas relevantes. Revalide quando mudar a sessão ou uma condição da qual a ação dependa.

## Contexto e base

1. Identifique o estado e a evolução do projeto, sua arquitetura, tecnologias, ferramentas e dependências. Consulte as instruções e decisões existentes nos pontos que afetam o trabalho.
2. Confirme projeto, repositório, checkout, remoto, branch de destino, commit completo da base e relação do HEAD com a base esperada. Verifique o estado da worktree antes de editar. Confirme a ref no destino quando a decisão depender dela. Se faltar uma base válida, peça uma base existente ou autorização para inicializar e suspenda o trabalho dependente.
3. Identifique o fluxo adotado, os comandos de validação aplicáveis e os checks exigidos. Quando houver CI, confira gatilhos e como obter os resultados vigentes para o HEAD e a base.

## Autoridade e continuidade

1. Identifique quem pode autorizar cada ação e confirme a autorização vigente para o projeto, o destino e o escopo. Confirme identidades de autor, revisores e integrador, seus papéis e as permissões efetivas para publicar branches, criar ou atualizar PR, emitir aprovação contabilizável e integrar.
2. Confira regras da organização e do repositório, proteções sobrepostas, CODEOWNERS, aprovações, checks, estratégias, eventual fila e condições de merge. Confirme se o autor pode integrar e quem deve aprovar ou integrar externamente quando houver essa exigência. Vincule as evidências à branch, à identidade e à ação.
3. Em resposta parcial, 403 ou 404, confira visibilidade, credencial e alvo antes de concluir que uma regra está ausente. Suspenda o merge enquanto houver lacuna de autoridade, permissão ou proteção. Siga o [ciclo do PR](delivery.md) para preparar e retomar a entrega.
4. Para o [encerramento](delivery.md#gate-de-encerramento), confirme a custódia, as regras de retenção e proteção e as permissões efetivas para arquivar a sessão, remover a worktree e apagar cada branch local ou remota. Verifique a autoridade de cada operação separadamente da autorização de merge.

Quando houver informação durável a atualizar, use as instruções existentes do projeto ou a referência indicada por elas. Registre decisões e fontes relevantes para a sucessão, como destino, autoridade, condições de integração, limites de custo e validações aplicáveis. Mantenha o contexto específico no projeto.
