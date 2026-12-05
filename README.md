# Guardian

Guardian é uma skill de liderança técnica para sessões no Orca. Na versão `0.3.0-alpha.1`, o Guardian coordena workers que implementam código, revisa e valida as entregas e conduz a integração por PR conforme a autoridade efetiva do projeto.

## Configuração

1. Obtenha acesso de leitura ao repositório privado `JulianoTavaresDaSilva/Guardian-Skill` e clone a versão desejada com o Git autenticado no GitHub.
2. Consulte a documentação do agente escolhido e copie a pasta [guardian](guardian/SKILL.md) inteira, com `SKILL.md` e `references/`, para o diretório de descoberta de skills documentado para esse agente no ambiente da sessão.
3. Confirme que a CLI do Orca está acessível nesse ambiente e que a skill nativa `orchestration` está disponível para o agente. Use a instrução de descoberta instalada para resolver o executável e carregar o guia com `skills get orchestration`. Consulte [Orquestração no Orca](https://orca.dev/docs/cli/orchestration) e [Skills do Orca](https://orca.dev/docs/cli/skills).

## Uso

Abra uma sessão do agente no projeto pelo Orca. Use a sintaxe de ativação documentada pelo agente, que pode variar entre agentes. Confirme na sessão que `guardian` aparece no catálogo e que o agente carregou o `SKILL.md` da origem e versão esperadas. Use um pedido como este.

> Use a skill guardian para assumir a liderança técnica deste projeto, confirmar o fluxo de integração e coordenar a próxima mudança.

Antes do primeiro despacho, confirme que a sessão carregou o guia nativo e que o agente e o host de destino oferecem as capacidades necessárias. Use o [procedimento do Orca](guardian/references/orca.md).
