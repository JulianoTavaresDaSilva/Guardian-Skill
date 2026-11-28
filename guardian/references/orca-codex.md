# Integração Orca e Codex

## Descobrir e confirmar execução

- Localize skills e modelos no catálogo efetivo e, quando aplicável, nos metadados da conta gerenciada selecionada. Use a origem e a descrição para identificar a skill real. Catálogo e metadados indicam opções disponíveis para seleção. Confirme o acesso, a versão da skill e as dependências na sessão de destino que fará o trabalho. Use a alternativa autorizada se a descoberta for incompleta e registre a lacuna.
- Resolva o executável Orca desta sessão conforme a instrução de descoberta instalada. Carregue o guia nativo versionado de `orchestration` pelo subcomando `skills get orchestration` quando disponível. Consulte as referências do próprio guia sob demanda e o `--help` do comando para sintaxe disponível. Preserve a distinção entre ambiente local e host pareado. Use os mecanismos e flags confirmados para aquela versão, sem copiar guias de skills externas para esta skill.
- Use um Run exclusivo para o trabalho coordenado. Registre os IDs de Run, Task e Dispatch. O Task descreve o trabalho e o Dispatch identifica uma tentativa ou atribuição. Confira no recibo o destino efetivo, incluindo host e workspace, além de agente, modelo e esforço pedidos e efetivos. Confira a base e o acesso às skills dentro da sessão. Se o recibo omitir um campo, consulte uma evidência de execução autorizada ou registre-o como não confirmado.

## Coordenar e recuperar

- Use o DAG nativo apenas para dependências estritamente técnicas conforme [workers](workers.md). Um Task bem-sucedido pode liberar seus dependentes mesmo quando `worker_done` relata problemas. Mantenha tarefas que exigem uma entrega aprovada fora dessa liberação automática e despache-as pelo Guardian após veredito explícito favorável.
- Inicie os trabalhos independentes elegíveis dentro do limite de três workers, com a provisão de worktrees em série. Siga a ação `next` do recibo quando presente. Ao esgotar o trabalho disponível, encerre o turno e aguarde eventos do Orca. Retome pelo guia nativo ao receber o evento. Execute `check` somente quando o aviso de retomada indicar esse comando.
- Use `ask` para dúvida ao coordenador e `reply` para a resposta. Siga o fluxo de espera e retomada do guia. Envie `worker_done` com o resultado e as evidências, vinculado ao Task e ao Dispatch. Use a confirmação da ferramenta para considerar o relato entregue. Quando a ferramenta retornar uma ação de recuperação, siga-a com os identificadores existentes e preserve o conteúdo original do envio.
- Diferencie falha de lançamento, falha durante a execução e estado incerto. No lançamento, inspecione etapa, erro e recursos residuais. Após o início, verifique resultado, diagnóstico, último estado e o trabalho já produzido. Em estado incerto, confira a identidade do Dispatch e a liveness na inspeção de worker indicada pelo guia. Silêncio, timeout ou liveness não verificável são insuficientes para concluir que o worker saiu.
- Use a recuperação documentada para a versão instalada e o mesmo Task quando autorizada. Confirme que a tentativa anterior terminou ou foi tratada pelo mecanismo apropriado antes de reatribuir. Preserve histórico e recursos em custódia incerta e conte a tentativa no limite de workers até esclarecer execução e custódia. Se o limite impedir novo despacho, aguarde o evento ou a decisão necessária. Só retome quando puder evitar execução duplicada, com o estado do checkout e da tentativa anterior entendido e os gates vigentes atendidos.
- Se precisar trocar de sessão, preserve alterações, branch, HEAD e diagnósticos em meios autorizados. Registre o Run, o Task, o Dispatch, a base, as decisões, as validações pendentes e quem detém a execução. Retome em sessão confirmada com o mínimo de contexto necessário e verifique a continuidade com o guia da versão instalada.

## Evidência e revisão

Classifique as evidências conforme o alcance da verificação.

- **Comprovada.** Observação direta no ambiente, identidade, versão e ação relevantes, com evidência reproduzível ou recibo.
- **Documentada.** Descrita em fonte aplicável, com execução ainda não observada no destino.
- **Simulada.** Exercitada com mocks ou condições controladas, válida para o cenário simulado.
- **Experimental.** Observada em teste exploratório, com condições e limites registrados, ainda sem confirmação suficiente para uso como gate.
- **Não suportada.** Fora das capacidades confirmadas para o destino e a versão. Indique a fonte desse limite. Uma capacidade ainda não verificada permanece desconhecida.

O Worker Reviewer nativo somente leitura segue o gate da liberação estável. Na rota efetiva de revisão, comprove que o revisor consegue ler o diff e devolver um veredito auditável, vinculado ao despacho e ao HEAD. Comprove também o bloqueio técnico de escrita local e remota no escopo da revisão, com escalada de permissões desativada. Avalie os caminhos de escrita por shell, rede, conectores e navegador conforme as capacidades expostas nessa rota. Um sandbox local isolado, por si só, é evidência apenas sobre o isolamento local. Enquanto faltar prova suficiente no destino, aplique a transição do núcleo com worker implementador e Guardian revisor.

## Telemetria opcional

Se o ambiente expuser métricas autorizadas, registre por sessão ou agente a entrada sem cache, a entrada em cache, a saída e o tempo, com a unidade e fonte. Mostre raciocínio como subconjunto da saída quando discriminado, evitando dupla contagem. Marque valores ausentes como indisponíveis. Esses contadores, isoladamente, não estabelecem ocupação de contexto nem custo.
