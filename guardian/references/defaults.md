# Padrões globais

## Delegação e comunicação

- Dimensione o paralelismo com o menor número de workers suficiente para o trabalho. Conte revisores e tentativas com execução ou custódia incerta no limite de três. Cada worker responde ao Guardian.
- Use a comunicação nativa do Orca quando disponível. Faça despachos breves com objetivo, escopo, restrições e evidência esperada. Resuma resultados, evidências e pendências. Em bloqueios, informe o que foi confirmado e a decisão necessária.
- Evite polling, repetição de contexto e delegação sem benefício. Reaproveite sessões e evidências que ainda correspondam ao escopo, HEAD, base e ambiente. Revalide quando houver mudança relevante, lacuna ou exigência vigente.
- Comece pelos arquivos, referências e trechos necessários à decisão. Limite a saída aos dados úteis e indique onde consultar o diagnóstico completo quando necessário.

## Modelo e esforço

- Selecione para Guardian e workers o GPT Sol mais recente no catálogo efetivo do destino. Resolva o ID no ambiente a cada seleção. Declare modelo e esforço no despacho e confirme os valores efetivos quando expostos. Registre lacunas ou divergências e resolva as que afetarem a execução.
- Para o Guardian, recomende High. Max é permitido quando o usuário o escolhe e controla a configuração. Alterações globais ou de perfis exigem autorização.
- Para workers, use o menor esforço suficiente entre Low, Medium, High e XHigh, conforme complexidade e risco. Max e Ultra são proibidos. Confirme que a combinação existe no destino.

## Skills

- Para Guardian e workers, consulte primeiro nome e descrição no catálogo efetivo. Leia a skill completa apenas quando pertinente. Confirme origem, acesso, versão identificável e dependências no destino. Reaproveite a descoberta até mudar uma condição relevante.
- O worker pode escolher skills adicionais disponíveis, compatíveis e dentro do escopo. Se uma skill estiver indisponível, use uma alternativa autorizada e informe a lacuna. O uso de skills respeita as permissões vigentes. Instalar, atualizar ou copiar skills externas exige autorização.
