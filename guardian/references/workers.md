# Workers

## Preparar o despacho

Forneça um despacho autocontido com Run, projeto, destino e base exata, objetivo, entregável, escopo, arquivos e interfaces permitidos. Inclua dependências e limites de edição, critérios de aceitação, comandos de validação, modelo e esforço explícitos. Para cada skill, inclua origem, finalidade, versão esperada quando conhecida e alternativa autorizada. Peça evidências suficientes para o Guardian confirmar o resultado, como HEAD completo, diff, validações e lacunas.

Provisione os ambientes de edição isolados em série por repositório, especialmente no Windows. Com os ambientes prontos, execute em paralelo os trabalhos independentes com arquivos, interfaces e recursos compatíveis, dentro do limite de workers. Isole portas e temporários quando puderem colidir. O worker confirma checkout, base, instruções e dependências antes de editar. Preserve alterações preexistentes e reporte divergências que afetem o escopo.

Quando a Guardian estiver ativa na coordenação, o worker confirma a descoberta, o acesso e a versão da própria skill Guardian em sua sessão. A ativação na sessão do Guardian deixa essa verificação em aberto no worker. Se algum ponto ficar sem confirmação, registre a lacuna e a alternativa autorizada, quando houver.

## Aceitar e revisar

- O worker reporta pelo canal do despacho o que fez, o que verificou e o que falta. Inclui branch, base, HEAD, arquivos, validações com resultados e diagnóstico relevante. Registre a intenção e as evidências sem expor credenciais.
- Informe por skill a origem, a versão identificável, o acesso confirmado, o uso efetivo e a finalidade do uso. Registre também as skills solicitadas que ficaram indisponíveis ou sem uso e as lacunas de confirmação.
- Use dependências nativas apenas para pré-requisitos técnicos em que a conclusão do Task basta para iniciar o dependente, inclusive quando o relato contém falhas. Se o dependente exigir entrega aprovada, deixe-o fora da liberação automática por `worker_done`. O Guardian inspeciona o resultado, aceita as evidências e libera esse trabalho após veredito explícito favorável no estado vigente. Despache os trabalhos independentes elegíveis sem esperar esse veredito.
- Atribua a revisão a alguém independente do autor e conforme a separação de papéis do núcleo. Avalie o diff contra a base atual, confira a CI e os demais checks obrigatórios vigentes, e emita veredito com achados e evidência vinculada ao HEAD completo. Reabra a revisão após mudança relevante no conteúdo, base, requisitos ou contexto. Se apenas a identidade do HEAD mudar, confirme o conteúdo e renove o veredito para o novo HEAD com as validações vigentes.

## Entregar, retomar e limpar

- Ao entregar um PR para terceiros, registre PR, destino, branch, HEAD, veredito, pendências e quem assume a próxima ação. Preserve as branches e demais recursos necessários e encerre o acompanhamento ativo sem polling. Quando houver novo pedido ou evento, retome com resumo mínimo do estado, da autoridade, dos resultados e da próxima ação.
- Após a integração, siga o [gate de encerramento](delivery.md#gate-de-encerramento). Preserve histórico, alterações, commits e diagnósticos. Use o arquivamento que preserve o histórico quando suportado. A exclusão da conversa pode eliminar o registro do trabalho.
