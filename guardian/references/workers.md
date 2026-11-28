# Workers

## Preparar o despacho

Forneça um despacho autocontido com Run, projeto, destino e base exata, objetivo, entregável, escopo, arquivos e interfaces permitidos. Inclua dependências e limites de edição, critérios de aceitação, comandos de validação, modelo e esforço explícitos. Para cada skill, inclua origem, finalidade, versão esperada quando conhecida e alternativa autorizada. Peça evidências suficientes para o Guardian confirmar o resultado, como HEAD completo, diff, validações e lacunas.

Provisione os ambientes de edição isolados em série por repositório, especialmente no Windows. Execute em paralelo só trabalhos independentes com arquivos, interfaces e recursos compatíveis com essa execução. Isole portas e temporários quando puderem colidir. O worker confirma checkout, base, instruções e dependências antes de editar. Preserve alterações preexistentes e reporte divergências que afetem o escopo.

Quando a Guardian estiver ativa na coordenação, o worker confirma a descoberta, o acesso e a versão da própria skill Guardian em sua sessão. A ativação na sessão do Guardian deixa essa verificação em aberto no worker. Se algum ponto ficar sem confirmação, registre a lacuna e a alternativa autorizada, quando houver.

## Aceitar e revisar

- O worker reporta pelo canal do despacho o que fez, o que verificou e o que falta. Inclui branch, base, HEAD, arquivos, validações com resultados e diagnóstico relevante. Registre a intenção e as evidências sem expor credenciais.
- Informe por skill a origem, a versão identificável, o acesso confirmado, o uso efetivo e a finalidade do uso. Registre também as skills solicitadas que ficaram indisponíveis ou sem uso e as lacunas de confirmação.
- O Guardian inspeciona o resultado e aceita as evidências antes de abrir um gate dependente. Um despacho concluído pode relatar falhas descobertas. Se a aceitação depender do veredito, mantenha o gate sob controle do Guardian mesmo que a ferramenta considere o Task concluído.
- Atribua a revisão a alguém independente do autor e conforme a separação de papéis do núcleo. Avalie o diff contra a base atual, confira a CI e os demais checks obrigatórios vigentes, e emita veredito com achados e evidência vinculada ao HEAD completo. Reabra a revisão após mudança relevante no conteúdo, base, requisitos ou contexto. Se apenas a identidade do HEAD mudar, confirme o conteúdo e renove o veredito para o novo HEAD com as validações vigentes.

## Entregar, retomar e limpar

- Ao entregar um PR para terceiros, registre PR, destino, branch, HEAD, veredito, pendências e quem assume a próxima ação. Preserve a branch e encerre o acompanhamento ativo sem polling. Quando houver novo pedido ou evento, retome com resumo mínimo do estado, da autoridade, dos resultados e da próxima ação.
- Preserve histórico, alterações, commits e diagnósticos antes de limpar. Arquivar a sessão preserva o registro para retomada quando suportado. Remover a worktree libera o checkout. Apagar a branch remove uma referência aos commits. Excluir a conversa pode eliminar o registro do trabalho. Verifique o efeito e a autorização de cada operação separadamente.
- Antes de remover worktree ou branch, confira alterações locais, commits sem referência segura, PRs e trabalhos dependentes. Para squash ou rebase, confirme que o conteúdo foi integrado comparando a mudança entregue com a base de destino e o registro da integração. Mantenha os recursos que ainda sustentem trabalho ou evidência.
