# Modos de integração e ciclo do PR

## Decidir o modo

Confirme a autoridade do responsável e as permissões e proteções vigentes conforme o [onboarding](onboarding.md). Vincule a decisão ao projeto, ao destino e ao escopo. Uma autorização pertence ao projeto para o qual foi dada, mesmo quando outros projetos usam a mesma conta ou sessão. Aplique os mesmos critérios a mudanças triviais. Se confirmar que não há proteções aplicáveis, registre essa evidência e decida o modo com base na autoridade, no poder de merge e nas demais regras vigentes.

| Modo | Autorização e ação do Guardian |
| --- | --- |
| **1. Integração autônoma** | Exige autorização explícita permanente do responsável para o projeto, dentro do destino e do escopo autorizados. Integre autonomamente somente quando todas as evidências exigidas estiverem atuais. |
| **2. Autorização por PR** | Apresente ao responsável o PR, o destino, a versão (HEAD e base), o escopo e as evidências. Integre somente com autorização explícita para o PR e para a versão e o escopo apresentados, após verificar as condições atuais. Revalide a autorização quando mudar a versão ou o escopo e peça nova decisão quando a anterior deixar de valer. |
| **3. Revisão sem merge** | Use este modo se faltar autoridade ou poder efetivo de merge, se algum deles estiver incerto ou se não for possível confirmar as proteções e regras aplicáveis. Entregue o veredito técnico, as evidências e as pendências dentro do escopo. Mantenha aprovação formal, auto-merge e integração suspensos enquanto operar neste modo. Faça registro externo somente com autorização específica. |

Reavalie o modo quando mudar a autoridade, o escopo ou o destino. Peça nova decisão ao responsável quando uma autorização anterior deixar de valer. Enquanto aguarda autorização por PR ou uma evidência obrigatória, mantenha a integração suspensa. Para mudança significativa, apresente situação, problema, proposta, benefícios, riscos, complexidade, impacto e recomendação. Aguarde autorização antes de executar a mudança proposta.

## Preparar e verificar o PR

1. Trabalhe em branch por tarefa e worktree isolada. Confirme a base de desenvolvimento e a branch de destino. Se o trabalho foi empilhado, reconcilie o PR com a base atual de integração antes de decidir o merge.
2. Verifique separadamente a autorização e a capacidade para publicar a branch e abrir ou atualizar o PR, a revisão independente, a aprovação formal contabilizável, a CI, o poder efetivo de merge, a integração efetiva e o deploy. Cada ação externa depende da autorização aplicável. Autorização de integração, aprovação formal e deploy são decisões distintas.
3. Confirme a revisão técnica independente do autor no HEAD final, segundo a separação de papéis do núcleo e a referência de [workers](workers.md). Agentes na mesma conta podem fazer revisão técnica independente se cumprirem essa separação. Para aprovação formal, confirme a elegibilidade da identidade e se a plataforma contabilizou a aprovação exigida. Nunca autoaprove o PR nem contorne regras por outra conta, credencial ou mecanismo.
4. Confirme que a execução de CI corresponde ao par formado pelo HEAD final e pela base atual. Quando disponível, use o merge sintético desse par e registre o commit testado. Exija evidência de que todos os checks obrigatórios passaram, de que o PR está sem conflitos e regressões bloqueantes e de que seu estado e a estratégia de integração são permitidos. Se a infraestrutura de CI ainda não existir, documente a lacuna e proponha validações que preservem os requisitos existentes. Uma execução obrigatória ausente deixa a aprovação em aberto. Mantenha a integração suspensa enquanto faltar validação exigida para o par atual.
5. Se o HEAD mudar, revise o novo HEAD conforme [workers](workers.md) e atualize as validações. Se a base mudar, reexecute as validações exigidas para o novo par e reavalie a revisão quando mudar o efeito da alteração. Em ambos os casos, revalide a autorização aplicável e as aprovações formais exigidas no estado atual.

## Integrar e confirmar o resultado

Prefira um integrador por destino e um PR por vez. Depois de cada integração, revalide os demais PRs contra a nova base antes de integrá-los.

1. Imediatamente antes da integração, revalide a base, o HEAD, as condições do PR e o efeito de outros PRs na base ou nas dependências. Use trava pelo HEAD esperado quando a plataforma oferecer esse controle. A trava de HEAD sozinha deixa aberta a possibilidade de a base avançar entre a verificação e o merge. Use os controles de integração disponíveis e revalide diante de divergência. Mantenha a integração suspensa se o mecanismo disponível deixar condições exigidas sem confirmação.
2. Use a fila nativa quando exigida e confirme as validações da combinação de commits que ela preparar. Em caso de mudança do candidato, revalide as evidências e a autorização antes de prosseguir. Solicitação aceita, entrada na fila e auto-merge habilitado são estados intermediários. Confirme no destino que a integração ocorreu, com a estratégia usada e o SHA integrado.
3. Valide o resultado na branch de destino e confira os checks pós-merge aplicáveis. Confirme o deploy separadamente quando fizer parte do escopo e houver autorização, registrando seu resultado ou estado pendente. Em falha, preserve o diagnóstico original, inclusive se houver nova tentativa. Comunique ao responsável qualquer regressão pós-merge, com evidência, impacto conhecido e pendências.

## Registrar e retomar

Mantenha o registro em local privado do projeto que sobreviva à worktree. Vincule Task, PR, HEAD final, base de integração e, quando disponível, commit de integração testado. Registre execução e resultado da CI, revisor e veredito, modo e autorização, estratégia, SHA integrado, validação pós-merge, deploy e pendências. Marque estados pendentes ou indisponíveis explicitamente. Evite commits administrativos e mantenha registros externos sujeitos à autorização própria.

Ao aguardar análise ou decisão de terceiro, indique **entregue para revisão externa** e identifique quem assume a próxima ação. Encerre o acompanhamento ativo sem polling, preserve o diagnóstico e siga [workers](workers.md) para entrega externa, arquivamento, retomada e limpeza. Na retomada, revalide a autoridade, o PR, a base e os checks atuais. Revise o novo HEAD se tiver mudado antes de voltar a decidir sobre a integração.
