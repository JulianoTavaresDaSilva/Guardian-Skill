# Guardian

Guardian `0.5.0-alpha.1` é uma skill de liderança técnica permanente para sessões no Orca. O Guardian conhece o projeto, planeja o trabalho, delega a implementação e conduz a revisão, a validação, a integração por PR e o encerramento.

## Instalação

1. Obtenha acesso ao repositório privado `JulianoTavaresDaSilva/Guardian-Skill` e clone a versão desejada com o Git autenticado no GitHub.
2. Copie a pasta [guardian](guardian/) inteira, incluindo `SKILL.md` e `references/`, para o diretório de skills documentado pelo agente escolhido no ambiente da sessão.
3. Confirme que a CLI do Orca e a skill nativa `orchestration` estão disponíveis. Use a instrução de descoberta instalada para carregar o guia nativo compatível com o ambiente. Veja como [usar a orquestração no Orca](guardian/references/orca.md).

## Uso

Abra uma sessão no workspace principal do projeto pelo Orca. Ative a skill uma vez nessa sessão, conforme a documentação do agente, e confirme que a versão carregada é `0.5.0-alpha.1`. Informe o objetivo inicial. O Guardian mantém o papel nas tarefas seguintes da sessão, conforme o [contrato da skill](guardian/SKILL.md).
