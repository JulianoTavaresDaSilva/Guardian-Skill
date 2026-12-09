# Workers

Use o menor número de workers suficiente, com até três simultâneos, incluindo revisores. Todo worker atua em worktree isolada e confirma workspace, branch, base e instruções antes de começar, inclusive em revisão somente leitura. Quem edita usa branch própria. O worker preserva o trabalho existente e responde ao Guardian sem subdelegar nem fazer merge.

Dê a cada worker apenas o contexto necessário para agir, com objetivo, escopo autorizado, destino, base, entregável e validações pertinentes. Descubra as skills disponíveis no ambiente de destino e use o catálogo já exposto quando disponível.

Quando a revisão independente for exigida, encaminhe-a a um worker que não implementou a mudança. Use o revisor solicitado se ele atender a esse critério. Informe o escopo, os SHAs da base e do HEAD e os critérios de revisão. Peça que examine o diff diretamente e forme seu próprio parecer. Siga os [critérios de entrega](delivery.md) para revisão no HEAD final e validação sobre a base vigente.

## Modelo e esforço

Escolha um modelo convencional adequado à tarefa, considerando risco, disponibilidade e consumo. Lua, Terra e Sol são exemplos. Use modelos premium, como Astra, Fable e equivalentes, somente a pedido ou com autorização explícita aplicável. Use a categoria confirmada para o modelo no destino e exclua opções de categoria desconhecida da seleção autônoma.

Use `low` para tarefas mecânicas, `medium` como ponto de partida para revisão simples e `high` quando o risco ou a complexidade justificarem. Escolha o menor esforço suportado que baste, com teto Extra High, inclusive para modelos premium. Max, Ultra e níveis equivalentes acima desse teto são vedados.

Confirme a combinação efetiva de agente, modelo e esforço no catálogo do destino e a forma de aplicá-la no [guia do Orca](orca.md). Respeite os limites do agente e da rota de lançamento. Se a seleção explícita estiver indisponível, use uma configuração existente comprovadamente compatível, inclusive o padrão efetivo. Quando faltar uma opção confirmada, comunique a limitação que impede o despacho.

## Acompanhar a entrega

Peça atualizações quando ajudarem a resolver problemas ou dependências. No relato final, o worker informa o que entregou, branch, base, commit, validações executadas e lacunas relevantes. Preserve diagnósticos, repasse evidências úteis e reaproveite resultados que ainda se apliquem ao escopo, à base, ao HEAD e ao ambiente.
