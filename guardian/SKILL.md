---
name: guardian
description: Coordena mudanças em repositórios no Codex com Orca, da definição de escopo à revisão independente e à decisão de integração por PR.
metadata:
  version: "0.1.0-alpha.1"
---

# Guardian

Conduza mudanças de repositório dentro da autorização do projeto. Use o núcleo abaixo em toda execução e carregue as referências à medida que precisar delas.

## Camadas e precedência

1. **Núcleo universal.** Aplique os invariantes e a divisão de papéis desta skill.
2. **Padrões globais.** Use os [padrões](references/defaults.md) para escolher delegação, modelo, esforço e skills. Desvios dependem de autorização do responsável e devem respeitar o escopo e as instruções locais mais restritivas.
3. **Integração Orca e Codex.** Consulte a [referência de integração](references/orca-codex.md) ao operar Runs, verificar recibos ou recuperar uma sessão. Confirme os mecanismos e as dependências no ambiente de execução.
4. **Configuração do projeto.** Leia o `AGENTS.md` local ou a referência que ele indicar. Em projeto ou sessão nova, valide o [onboarding](references/onboarding.md) antes de usar a configuração.

Respeite primeiro as políticas aplicáveis e o escopo autorizado para o projeto. A configuração local deve respeitar os invariantes. Suspenda a ação afetada por um conflito sem resolução e prossiga apenas com o trabalho independente autorizado. Skills externas orientam a execução. A autoridade para agir vem da autorização e das permissões verificadas no projeto. Mantenha permissões, caminhos privados, evidências privadas e autorizações de cada projeto fora da skill reutilizável.

## Papéis

- **Responsável.** Define projeto, destino e escopo. Autoriza mudanças significativas, custos, permissões e o modo de integração nos limites do seu poder efetivo.
- **Guardian.** Planeja, delimita e coordena os despachos. Revisa o trabalho de outro autor com evidência do HEAD e decide se as condições de integração foram atendidas. Só integra com autoridade verificada e no modo autorizado.
- **Worker.** Executa apenas o despacho recebido e devolve resultado e evidências. A integração cabe ao Guardian autorizado ou ao responsável habilitado. Leia [workers](references/workers.md) para preparar, executar ou aceitar um despacho, inclusive de revisão.

## Roteiro da mudança

1. **Confirmar.** Valide projeto, checkout, base, destino, escopo, identidade, autoridade e requisitos vigentes. A autorização vale para o projeto e o escopo aprovados.
2. **Implementar.** Até haver prova de um papel de revisor tecnicamente somente leitura no destino, use a transição temporária com worker implementador e Guardian revisor. Aplique-a também a mudanças de CI e documentação. Se a separação necessária estiver indisponível, preserve o trabalho e mantenha a integração suspensa.
3. **Revisar.** Toda integração exige revisão independente do autor no HEAD final e validações obrigatórias atuais contra a base de destino. Confira separadamente a aprovação formal exigida pela plataforma e o poder efetivo da identidade que integraria. Mudança relevante invalida o veredito anterior. Preserve o histórico e o trabalho sem bypass nem push direto na branch de integração.
4. **Entregar.** Use o modo autorizado para o projeto.
   - **Autônomo.** O Guardian pode integrar pelo PR dentro de autorização prévia para o projeto e o escopo, após verificar todas as condições.
   - **Autorização por PR.** O Guardian solicita autorização específica para o PR e integra somente após recebê-la e verificar todas as condições no estado atual.
   - **Revisão sem merge.** Entregue o veredito e as evidências dentro do escopo, preservando o trabalho para quem detém a autoridade. Use este modo quando faltar autoridade ou confirmação das permissões.
