# Orquestração no Orca

## Descobrir e confirmar execução

- Resolva o executável Orca da sessão pela instrução de descoberta instalada e carregue o guia nativo versionado com `skills get orchestration` onde suportado. Consulte as referências do guia sob demanda e confirme a sintaxe e as capacidades pelo `--help` efetivo. Distinga o host do Run do host de execução, inclusive em ambiente pareado. [Orquestração no Orca](https://orca.dev/docs/cli/orchestration) · [Skills do Orca](https://orca.dev/docs/cli/skills)
- Identifique os agentes disponíveis no host ou workspace de destino com `agent installed` e consulte o catálogo do agente com `agent models`, onde suportados. O ID do agente seleciona o runtime. O ID do modelo pertence ao catálogo do provedor acessível por esse runtime. Confira separadamente a disponibilidade no catálogo e a permissão de aplicar modelo e esforço na rota de lançamento, inclusive em chat ou terminal. Se o guia instalado reservar `--model` para quando o usuário indicar um modelo, respeite esse limite onde ele vigorar. A presença da flag no help confirma a sintaxe. Para decidir se pode usá-la ou se deve recorrer a um perfil existente ou padrão efetivo, verifique as condições da rota e os [padrões](defaults.md#modelo-e-esforço).
- Use um Run exclusivo para o trabalho coordenado. Registre os IDs de Run, Task e Dispatch. O Task descreve o trabalho e o Dispatch identifica uma tentativa ou atribuição. Confira no recibo o destino efetivo, incluindo host e workspace, o tipo de sessão e o agente, modelo e esforço pedidos e efetivos. Confira a base e o acesso às skills dentro da sessão. Se o recibo omitir um campo, busque evidência autorizada ou registre a lacuna e seu impacto. Use uma alternativa nativa do Orca autorizada e confirmada ou suspenda a etapa que dependa da capacidade ausente ou incerta.

## Coordenar e recuperar

- Use o DAG nativo para as dependências técnicas que atendam aos critérios de [workers](workers.md) e libere separadamente as que exigem aprovação técnica.
- Inicie os trabalhos independentes elegíveis dentro do limite de três workers, com a provisão de worktrees em série. Siga a ação `next` do recibo quando presente. Ao esgotar o trabalho disponível, encerre o turno e aguarde eventos do Orca. Retome pelo guia nativo ao receber o evento. Execute `check` somente quando o aviso de retomada indicar esse comando.
- Use `ask` para dúvida ao coordenador e `reply` para a resposta. Siga o fluxo de espera e retomada do guia. Envie `worker_done` com o resultado e as evidências, vinculado ao Task e ao Dispatch. O aceite confirma a entrega do relato. Verifique separadamente se a sessão fechou automaticamente ou foi encerrada pelo mecanismo nativo e se a custódia foi liberada. Quando a ferramenta retornar uma ação de recuperação, siga-a com os identificadores existentes e preserve o conteúdo original do envio.
- Diferencie falha de lançamento, falha durante a execução e estado incerto. No lançamento, inspecione etapa, erro e recursos residuais. Após o início, verifique resultado, diagnóstico, último estado e o trabalho já produzido. Em estado incerto, confira a identidade do Dispatch e a liveness na inspeção de worker indicada pelo guia. Silêncio, timeout ou liveness não verificável são insuficientes para concluir que o worker saiu.
- Use a recuperação documentada para a versão instalada e o mesmo Task quando autorizada. Confirme que a tentativa anterior terminou ou foi tratada pelo mecanismo apropriado antes de reatribuir. Preserve histórico e recursos em custódia incerta e conte a tentativa no limite de workers até esclarecer execução e custódia. Se o limite impedir novo despacho, aguarde o evento ou a decisão necessária. Só retome quando puder evitar execução duplicada, com o estado do checkout e da tentativa anterior entendido e os gates vigentes atendidos.
- Se precisar trocar de sessão, preserve alterações, branch, HEAD e diagnósticos em meios autorizados. Registre o Run, o Task, o Dispatch, a base, as decisões, as validações pendentes e quem detém a execução. Retome em sessão confirmada com o mínimo de contexto necessário e verifique a continuidade com o guia da versão instalada.
- Ao reaproveitar uma sessão ou repetir um despacho, reconfirme agente, modelo e esforço efetivos antes de atribuir trabalho. Use o mecanismo nativo de arquivamento ou encerramento conforme o guia, a custódia e o [gate de encerramento](delivery.md#gate-de-encerramento).

## Evidência

Classifique as evidências conforme o alcance da verificação.

- **Comprovada.** Observação direta no ambiente, identidade, versão e ação relevantes, com evidência reproduzível ou recibo.
- **Documentada.** Descrita em fonte aplicável, com execução ainda não observada no destino.
- **Simulada.** Exercitada com mocks ou condições controladas, válida para o cenário simulado.
- **Experimental.** Observada em teste exploratório, com condições e limites registrados, ainda sem confirmação suficiente para uso como gate.
- **Não suportada.** Fora das capacidades confirmadas para o destino e a versão. Indique a fonte desse limite. Uma capacidade ainda não verificada permanece desconhecida.

## Telemetria opcional

Se o ambiente expuser métricas autorizadas, registre por sessão ou agente a entrada sem cache, a entrada em cache, a saída e o tempo, com a unidade e fonte. Mostre raciocínio como subconjunto da saída quando discriminado, evitando dupla contagem. Marque valores ausentes como indisponíveis. Esses contadores, isoladamente, não estabelecem ocupação de contexto nem custo.
