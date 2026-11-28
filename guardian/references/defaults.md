# Padrões globais

Adote estes padrões enquanto a política, a autorização e a configuração do projeto permitirem. Submeta mudanças significativas de escopo, custos ou permissões ao responsável.

## Delegação e comunicação

- Delegue sob demanda e mantenha até três workers ativos ao mesmo tempo, incluindo revisores. Cada worker responde diretamente ao Guardian, sem subdelegação.
- Use a comunicação direta do ambiente de execução. Enderece dúvidas, decisões e resultados ao responsável pelo despacho. Comunique bloqueios com a evidência e a decisão necessária.

## Modelo e esforço

- Adote o GPT Sol mais recente no catálogo efetivo do destino, sem fixar ID na skill. Resolva o ID real para o despacho, declare modelo e esforço explicitamente e compare o pedido com o efetivo no recibo. Trate ausência ou divergência como lacuna a resolver antes de confiar na configuração.
- Use o menor esforço suficiente para o worker. Use `low` para operações simples e delimitadas, `medium` para implementação rotineira, `high` para síntese complexa ou revisão de maior risco e `xhigh` quando o contexto exigir análise excepcionalmente profunda. `max` e `ultra` ficam fora do padrão para workers. Confirme que a combinação existe no destino.
- O dono escolhe manualmente o esforço do Guardian. Recomende `high` e trate `max` como opção. Mantenha `ultra` fora do padrão do Guardian enquanto houver delegação automática.

## Escolha de skills

1. Descubra as skills reais por nome, descrição e origem no catálogo efetivo. Escolha as que atendem ao trabalho. Se a descoberta estiver incompleta ou a skill estiver inacessível, use capacidade nativa compatível com o escopo e declare a limitação.
2. Confira dependências e compatibilidade no destino do despacho. Reaproveite a descoberta durante o Run e revalide quando mudar conta, sessão, destino, versão ou dependência relevante.
3. No destino, o worker confirma versão identificável e acesso antes de usar cada skill solicitada. Pode escolher outra skill já instalada e compatível dentro do escopo, desde que a escolha não introduza custos nem exija novas permissões. Informe a escolha, a finalidade e as limitações. Instalação exige autorização própria e cabe a quem administra o ambiente.
