# Orquestração no Orca

Use a orquestração nativa. Siga a instrução de descoberta instalada para resolver o executável da sessão e carregar o guia versionado com `skills get orchestration`, onde suportado. Consulte no guia do host de destino as referências necessárias para lançar, retomar ou encerrar workers.

Descubra agentes instalados e consulte o catálogo de modelos e esforços do agente e do provedor disponíveis no destino. A escolha de agente e provedor independe do Codex. Confira também o que a rota de lançamento permite aplicar no host e workspace escolhidos. Siga as restrições do guia instalado, inclusive sobre quando pode indicar um modelo explicitamente. Confirme a combinação efetiva e comunique limitações com seu impacto e a alternativa disponível.

Organize o trabalho em um Run. Provisione worktrees pelo mecanismo nativo e execute em paralelo tarefas independentes dentro do limite de [workers](workers.md). Use dependências automáticas quando a conclusão bastar para iniciar a próxima tarefa. Quando a próxima etapa depender de um resultado aprovado, libere-a após revisar a entrega.

Acompanhe pelos eventos do Orca. Use `ask` e `reply` para dúvidas do worker e `worker_done` para entregar o resultado ao coordenador. Siga as ações de retomada ou recuperação do guia e dos recibos. Reutilize uma sessão compatível pelo mecanismo nativo, preservando o contexto necessário e evitando tentativas duplicadas.

O aceite de `worker_done` confirma a entrega da tarefa. Confira o encerramento da sessão e a liberação dos recursos pelo Orca antes de aplicar o [encerramento da entrega](delivery.md#confirmação-e-encerramento). Preserve o histórico, o trabalho e os diagnósticos se a execução ou a custódia estiver incerta.
