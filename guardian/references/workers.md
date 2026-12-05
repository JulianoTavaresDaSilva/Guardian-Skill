# Workers

## Preparar o despacho

Forneça um despacho autocontido com Run, projeto, destino e base exata, objetivo, entregável, escopo, arquivos e interfaces permitidos. Inclua dependências e limites de edição, critérios de aceitação, comandos de validação e a combinação confirmada de agente, ID do modelo e esforço conforme os [padrões](defaults.md#modelo-e-esforço). Para cada skill, inclua origem, finalidade, versão esperada quando conhecida e alternativa autorizada. Peça evidências suficientes para o Guardian confirmar o resultado, como HEAD completo, diff, validações e lacunas.

Provisione os ambientes de edição isolados em série por repositório, especialmente no Windows. Com os ambientes prontos, execute em paralelo os trabalhos independentes com arquivos, interfaces e recursos compatíveis, dentro do limite de workers. Isole portas e temporários quando puderem colidir. O worker confirma checkout, base, instruções e dependências antes de editar. Preserve alterações preexistentes e reporte divergências que afetem o escopo.

O despacho define a responsabilidade e os limites do worker. Para skills pertinentes ao despacho, siga os [padrões de descoberta e seleção](defaults.md#skills). A disponibilidade em outra sessão ainda exige confirmação no destino.

## Aceitar e revisar

- O worker reporta pelo canal do despacho o resultado, branch, base, HEAD, arquivos, validações, diagnóstico e pendências. Inclua as skills usadas e indique origem, versão identificável e lacunas relevantes. Preserve o diagnóstico sem expor dados sensíveis.
- Use dependências nativas apenas para pré-requisitos técnicos em que a conclusão do Task basta para iniciar o dependente, inclusive quando o relato contém falhas. Se o dependente exigir entrega aprovada, deixe-o fora da liberação automática por `worker_done`. O Guardian inspeciona o resultado, aceita as evidências e libera esse trabalho após veredito explícito favorável no estado vigente. Despache os trabalhos independentes elegíveis sem esperar esse veredito.
- O Guardian revisa, valida e emite o veredito técnico das entregas dos workers. Encaminhe os achados ao worker responsável e revise a correção. Quando a documentação de autoria do Guardian exigir revisão independente, atribua-a a um worker que não seja autor da mudança. A revisão exigida fica pendente até haver um revisor independente.
- Avalie o diff contra a base atual e vincule os achados, as validações aplicáveis e o veredito ao HEAD completo. Reabra a revisão após mudança relevante no conteúdo, base, requisitos ou contexto. Se mudar apenas o SHA, confirme o conteúdo e renove o veredito com as validações vigentes.

## Entregar, retomar e limpar

- Ao entregar um PR para terceiros, registre PR, destino, branch, HEAD, base, veredito, pendências e quem assume a próxima ação. Preserve as branches e demais recursos necessários e aguarde sem polling. Quando houver sinal relevante, siga a [retomada do PR](delivery.md#registrar-e-retomar).
- Após a integração, siga o [gate de encerramento](delivery.md#gate-de-encerramento). Preserve histórico, alterações, commits e diagnósticos. Use o arquivamento que preserve o histórico quando suportado. A exclusão da conversa pode eliminar o registro do trabalho.
