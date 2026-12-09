# Entrega por PR

Revise no HEAD final se a mudança atende ao pedido, está correta e trata os riscos relevantes. Devolva problemas ao worker e revise a correção. Faça validações proporcionais à mudança e satisfaça os requisitos do projeto para o HEAD final sobre a base vigente. Reaproveite os resultados ainda válidos e refaça as verificações afetadas por mudanças no HEAD ou na base.

Providencie revisão técnica independente quando as regras locais, a autoria ou o risco exigirem. Documentação de arquitetura, regras ou políticas escrita pelo Guardian exige revisão independente por um worker.

## Integração

Conduza a mudança por PR para `main` ou outro destino autorizado, conforme as regras do projeto. Preserve as proteções. Push direto à branch de destino, autoaprovação e contorno de requisitos são proibidos. O veredito técnico avalia a mudança. A aprovação formal depende de uma identidade elegível e da contagem pela plataforma.

O Guardian faz o merge assim que a autorização vigente cobrir essa ação, houver permissão efetiva e os requisitos do PR estiverem satisfeitos, sem novo pedido ou confirmação.

Se faltar aprovação externa ou o merge couber a terceiros, deixe o PR aberto e pronto para a ação externa, preserve os recursos necessários e retome ao receber um sinal de mudança, sem polling. Na retomada, confirme o estado atual do PR e reavalie as condições de integração se ele ainda estiver aberto.

## Confirmação e encerramento

Confirme no destino que o merge ocorreu, inclusive quando feito por terceiros, e que o conteúdo integrado corresponde ao revisado. Em squash ou rebase, confirme a equivalência das mudanças mesmo com SHAs diferentes. Confira as validações pós-merge aplicáveis.

Após verificar o merge, o Guardian limpa as branches de entrega local e remota assim que as condições abaixo estiverem satisfeitas, sem novo pedido ou confirmação para remoções já autorizadas.

Antes de remover worktrees ou branches locais e remotas, confirme que a sessão foi encerrada com histórico preservado, a worktree está limpa, os recursos foram liberados, nenhuma dependência precisa deles e há permissão para cada remoção. Retenha recursos ainda necessários, em risco ou cuja remoção segura esteja incerta. Use somente remoção segura, sem forçar.

Imediatamente antes de excluir uma branch, confira as pontas local e remota e confirme que os commits nelas estão integrados ou seguramente preservados. Condicione a exclusão ao SHA conferido quando houver suporte. Retenha a branch se alguma ponta mudar ou ficar incerta.

Comunique o resultado, as validações relevantes e as pendências, incluindo quem precisa agir quando houver uma ação externa.
