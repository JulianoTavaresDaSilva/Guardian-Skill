# Changelog

## 0.1.0-alpha.3

Versão preliminar.

- Inventário somente de leitura para Codex desktop e perfis gerenciados do Orca, com conferência de origem, versão e SHA-256 em sessões efetivas de Guardian e worker.
- O instalador e a suíte de `08c974e6ce794abc30f6fbee4dffdc7fc66a8a41` foram exercitados em Windows PowerShell 5.1 com ZIPs sintéticos de hashes verificados. O ensaio cobriu rollback com reposição de cache, desativação com histórico e recuperação com estados de fase simulados e bloqueios reais de renomeação no scratch. Queda de energia, encerramento real do processo entre renomeações e falha real na renomeação final de ativação ficaram fora do ensaio. [Evidência da suíte](tests/scenarios.md#teste-local-do-instalador-windows)
- O commit `32387822ca5b7242992fd25927e42079629d9739` implementa nas instruções da Guardian a liberação de dependências técnicas, o gate de qualidade e o gate de encerramento. As decisões de liberação e limpeza foram simuladas em mesa. Os efeitos reais de remoção continuam pendentes. [Cenários de aceite](tests/scenarios.md#aceite-da-alpha3)
- Descoberta nos catálogos reais, adoção, demais gates de execução e isolamento do Worker Reviewer nativo seguem pendentes. O Guardian registra o digest final do pacote na execução candidata.

## 0.1.0-alpha.2

Versão preliminar.

- Padrões para reaproveitar evidência vigente, direcionar leituras, reduzir a saída de ferramentas e delegar quando o benefício justificar a coordenação, com os gates de revisão e integração preservados.
- Desativação de uma instalação gerenciada intacta com um único registro de versão. A operação verifica o cache, o recibo e a árvore e preserva a skill e o recibo para recuperação fora da descoberta. A reinstalação usa um ZIP confiável.
- Exemplo de ZIP local vinculado ao SHA revisado da versão e comando para executar o teste automatizado do instalador no Windows PowerShell 5.1. A confirmação de descoberta, versão e desativação em sessões efetivas continua pendente.
- **Gate da estável.** Comprovar no Worker Reviewer nativo o bloqueio técnico de escrita local e remota nos caminhos expostos pela rota de revisão, com escalada desativada. Demonstrar leitura do diff e retorno de veredito auditável vinculado ao despacho e ao HEAD revisado.

## 0.1.0-alpha.1

Código preliminar ainda em desenvolvimento. A alpha foi integrada à `main` no GitHub, sem publicação de release nem alterações de perfis. A adoção em projetos consumidores segue em aberto.

- Núcleo Guardian com quatro camadas, onboarding por projeto, transição com worker implementador e Guardian revisor, revisão independente vinculada ao HEAD final e decisão de integração por PR conforme a autorização local.
- Documentação de operação no Orca e Codex, uso progressivo, instalação versionada, inspeção de falhas e procedimento para montar um ZIP de teste a partir do Git.
- Instalador manual para Windows com SHA-256 do pacote, manifesto por arquivo, atualização para versão de maior precedência SemVer com formato compatível e rollback para a versão imediatamente anterior gerenciada.

### Evidência e pendências

- **Windows PowerShell 5.1.** Validador inicial exercitado localmente. Em diretório descartável, foram conferidos a estrutura e os hashes do ZIP do README e o recibo da instalação. O ensaio também atualizou para um pacote sintético `1.0.0` e restaurou a `0.1.0-alpha.1` pelo cache, com conferência dos arquivos restaurados.
- **Orca 1.4.280 e Codex CLI 0.172.0.** Versões observadas no ambiente de trabalho local. A avaliação independente leu a Guardian do Git e usou entradas fictícias para decisões sobre mudança de HEAD e base, autorização por projeto e recuperação de despacho. A evidência comportamental vale para esses cenários simulados. [Cenários e escopo da evidência](tests/scenarios.md)
- **CI hospedada.** O job `Validate repository` passou no run [`46188084360`](https://github.com/JulianoTavaresDaSilva/Guardian-Skill/actions/runs/46188084360) do PR #1, com HEAD `9fde8eeee97900718485d13b4271014bcbadf202`, base `cd3f2b0e672185b7cce4f2011d6e06828b4cfafd` e merge `e90283aed950d05210dc33d79a4d876bdc21085b`. A validação da alpha passou no run [`46188251353`](https://github.com/JulianoTavaresDaSilva/Guardian-Skill/actions/runs/46188251353) do PR #2, com HEAD `2bb186e62e496a78dd6f758c052ecf5c18db3722`, base `e90283aed950d05210dc33d79a4d876bdc21085b` e merge `c2dd35638766762768603ae86029d3bff1938c2e`.
- **Gates em aberto.** As execuções desses PRs deixam em aberto a comprovação do Modo 2 com CI vencida em fluxo real, das regras de organização e da descoberta, versão e comportamento da Guardian instalada nas sessões efetivas dos projetos e de seus workers, incluindo verificação após rollback.
- **Gate da estável.** Comprovar no Worker Reviewer nativo o bloqueio técnico de escrita local e remota nos caminhos expostos pela rota de revisão, com escalada desativada. Demonstrar leitura do diff e retorno de veredito auditável vinculado ao despacho e ao HEAD revisado.

### Projetos consumidores

A adoção começa por um piloto autorizado e um PR separado por projeto. Confirme a versão efetivamente carregada, o digest, a política e a autoridade locais. Execute as validações do projeto e registre a versão anterior e seu checksum para rollback, quando houver instalação gerenciada anterior. Depois de restaurar, confirme a descoberta em novas sessões e repita as validações. A NextMotive segue fora desta entrega.
