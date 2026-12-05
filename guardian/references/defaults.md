# Padrões globais

## Delegação e comunicação

- Dimensione o paralelismo com o menor número de workers suficiente para o trabalho. Conte revisores e tentativas com execução ou custódia incerta no limite de três. Cada worker responde ao Guardian.
- Use a comunicação nativa do Orca. Faça despachos breves com objetivo, escopo, restrições e evidência esperada. Resuma resultados, evidências e pendências. Em bloqueios, informe o que foi confirmado e a decisão necessária.
- Evite polling, repetição de contexto e delegação sem benefício. Reaproveite sessões e evidências que ainda correspondam ao escopo, HEAD, base e ambiente. Revalide quando houver mudança relevante, lacuna ou exigência vigente.
- Comece pelos arquivos, referências e trechos necessários à decisão. Limite a saída aos dados úteis e indique onde consultar o diagnóstico completo quando necessário.

## Modelo e esforço

- O usuário escolhe exclusivamente o modelo e o esforço do Guardian, sem limites impostos pela skill. Alterações globais ou de perfis exigem autorização.
- Para workers, classifique cada modelo pelo catálogo efetivo do destino. Se o catálogo omitir a categoria, consulte metadados ou documentação oficial aplicável ao ID. Lua, Terra e Sol são exemplos de modelos convencionais. Astra e Fable são exemplos de modelos de capacidade máxima ou premium. Classifique pela evidência vigente e deixe opções de categoria desconhecida fora da seleção autônoma.
- Priorize um modelo convencional compatível, considerando capacidade, complexidade, risco, disponibilidade, tokens, custo e eficiência. Use modelo premium ou de capacidade máxima apenas com pedido ou autorização explícita que cubra a tarefa. Se houver benefício significativo, explique-o ao sugerir a opção. Mantenha autorizações pontuais restritas ao escopo concedido e respeite os limites de custo e segurança.
- Use o menor esforço suficiente entre Low, Medium, High e Extra High. Max, Ultra e níveis equivalentes acima de Extra High são proibidos para workers, inclusive com modelos premium. Confirme o significado e as opções no destino. Nomes, valores de configuração e sintaxe de flags, por si sós, são insuficientes para estabelecer equivalência.
- Antes de iniciar, reutilizar ou repetir um despacho, confirme agente, ID exato do modelo, esforço e opções válidas no destino. Verifique separadamente se a [rota nativa de lançamento](orca.md#descobrir-e-confirmar-execução) permite aplicar essa combinação. Entre as rotas confirmadas, considere um perfil existente ou padrão efetivo compatível quando a seleção explícita estiver indisponível. Registre a combinação e sua evidência. Se nenhuma rota confirmada atender à política, informe a limitação e suspenda apenas o despacho dependente. Use as opções já autorizadas sem pedir nova autorização de rotina ou alterar a configuração.

## Skills

- Para Guardian e workers, consulte primeiro nome e descrição no catálogo efetivo. Leia a skill completa apenas quando pertinente. Confirme origem, acesso, versão identificável e dependências no destino. Reaproveite a descoberta até mudar uma condição relevante.
- O worker pode escolher skills adicionais disponíveis, compatíveis e dentro do escopo. Se uma skill estiver indisponível, use uma alternativa autorizada e informe a lacuna. O uso de skills respeita as permissões vigentes. Instalar, atualizar ou copiar skills externas exige autorização.
