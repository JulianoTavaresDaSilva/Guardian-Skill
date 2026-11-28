# Onboarding por projeto

Valide o contexto antes do primeiro despacho e sempre que a sessão ou a configuração relevante mudar. Uma instalação por ambiente pode servir a vários projetos, com validação independente em cada sessão.

## Confirmar contexto e base

1. Identifique o projeto, as instruções locais, o checkout, o repositório e o remoto corretos. Confirme branch de destino, commit inicial completo e relação entre o HEAD do checkout e a base esperada. Valide o estado de trabalho antes de editar. Uma referência remota local não substitui a confirmação atual no destino quando a ação depender dela.
2. Se não houver base válida, peça ao responsável que autorize a inicialização ou indique uma base existente. Aguarde a decisão para o trabalho que depende dela.
3. Verifique ferramentas e dependências, comandos de build, lint e testes aplicáveis, CI e seus gatilhos. Identifique quais verificações são obrigatórias e como obter os resultados vigentes para a base e o HEAD relevantes.

## Confirmar autoridade

1. Identifique as contas e credenciais efetivas, os papéis e os limites de cada identidade. Verifique separadamente quem pode criar ou atualizar PR, emitir aprovação contabilizável e efetivamente integrar no destino.
2. Consulte as regras aplicáveis do repositório e da organização, inclusive proteções de branch e regras que se sobrepõem. Confira `CODEOWNERS` e suas aprovações exigidas, checks obrigatórios, estratégias permitidas de merge e eventual fila de integração. Vincule as evidências à branch, identidade e ação analisadas.
3. Em caso de resposta `403`, `404` ou parcial, apure com evidência se houve limitação de visibilidade, credencial insuficiente, alvo incorreto ou ausência confirmada. Trate a causa indeterminada como desconhecida. Se a integração depender de permissões ou regras ainda não confirmadas, use revisão sem merge.
4. Para o [encerramento](delivery.md#gate-de-encerramento), verifique separadamente da autorização de merge a autorização e a capacidade efetiva de arquivar a sessão, remover a worktree, apagar a branch local e apagar a branch remota. Confirme a custódia dos recursos e as regras vigentes de retenção e proteção.

## Registrar no projeto

Mantenha um `AGENTS.md` enxuto ou uma referência dele para a configuração do projeto. Registre o comando local de validação, o destino, o modo e a autoridade de integração, os budgets ou limites de custo e as pendências. Inclua a base quando exigida pelo trabalho e a fonte das regras verificadas. Mantenha identidades, configurações, instruções, caminhos e evidências do projeto no seu próprio contexto, sem copiar credenciais para o registro ou empacotar informações privadas na skill.
