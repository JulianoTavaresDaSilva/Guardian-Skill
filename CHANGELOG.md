# Changelog

## 0.1.0-alpha.1

Código preliminar ainda em desenvolvimento. Este registro acompanha o conteúdo em revisão, sem rollout para projetos consumidores.

- Núcleo Guardian com quatro camadas, onboarding por projeto, transição com worker implementador e Guardian revisor, revisão independente vinculada ao HEAD final e decisão de integração por PR conforme a autorização local.
- Documentação de operação no Orca e Codex, uso progressivo, instalação versionada, inspeção de falhas e procedimento para montar um ZIP de teste a partir do Git.
- Instalador manual para Windows com SHA-256 do pacote, manifesto por arquivo, atualização para versão de maior precedência SemVer com formato compatível e rollback para a versão imediatamente anterior gerenciada.

### Evidência e pendências

- **Windows PowerShell 5.1.** Validador inicial exercitado localmente. Em diretório descartável, foram conferidos a estrutura e os hashes do ZIP do README e o recibo da instalação. O ensaio também atualizou para um pacote sintético `1.0.0` e restaurou a `0.1.0-alpha.1` pelo cache, com conferência dos arquivos restaurados.
- **Orca 1.4.280 e Codex CLI 0.172.0.** Versões observadas no ambiente de trabalho local. A avaliação independente leu a Guardian do Git e usou entradas fictícias para decisões sobre mudança de HEAD e base, autorização por projeto e recuperação de despacho. A evidência comportamental vale para esses cenários simulados. [Cenários e escopo da evidência](tests/scenarios.md)
- **Gates em aberto.** Primeira execução hospedada de `Validate repository` e comprovação de descoberta, versão e comportamento da Guardian instalada nas sessões efetivas dos projetos e de seus workers, incluindo verificação após rollback.
- **Gate da estável.** Comprovar no Worker Reviewer nativo o bloqueio técnico de escrita local e remota nos caminhos expostos pela rota de revisão, com escalada desativada. Demonstrar leitura do diff e retorno de veredito auditável vinculado ao despacho e ao HEAD revisado.

### Projetos consumidores

A adoção começa por um piloto autorizado e um PR separado por projeto. Confirme a versão efetivamente carregada, o digest, a política e a autoridade locais. Execute as validações do projeto e registre a versão anterior e seu checksum para rollback, quando houver instalação gerenciada anterior. Depois de restaurar, confirme a descoberta em novas sessões e repita as validações. A NextMotive segue fora desta entrega.
