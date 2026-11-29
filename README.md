# Guardian

Guardian é uma skill para o Codex assumir a liderança técnica de um projeto durante a sessão. Com Orca, coordena workers que implementam código, revisa e valida as entregas e conduz a integração por PR conforme a autoridade do projeto.

## Configuração

Com o Git autenticado no GitHub, peça ao `$skill-installer` do Codex para instalar a pasta [guardian](guardian/SKILL.md) do repositório privado JulianoTavaresDaSilva/Guardian-Skill, na ref `main`, pelo método `git`. Informe `~/.agents/skills` como destino (`--dest`), a raiz de descoberta de skills do usuário.

## Uso

Abra uma sessão do Codex no projeto e use um prompt como este.

> Use $guardian para assumir a liderança técnica deste projeto, confirmar o fluxo de integração existente e coordenar a próxima mudança.
