# Guardian

Guardian é uma skill pessoal para coordenar mudanças em projetos com Codex e Orca. Ela orienta a definição do escopo, o trabalho de implementação e a revisão independente antes da integração por PR, conforme a política de cada projeto.

## Instalação no Codex

Instale a pasta [`guardian`](guardian/SKILL.md) em `~/.agents/skills/guardian`. Para instalar a partir deste repositório privado no Windows, use o `skill-installer` oficial do Codex com o Git já autenticado no GitHub.

```powershell
python "$env:USERPROFILE\.codex\skills\.system\skill-installer\scripts\install-skill-from-github.py" --repo JulianoTavaresDaSilva/Guardian-Skill --ref main --path guardian --method git --dest "$env:USERPROFILE\.agents\skills"
```

## Uso

Abra uma nova sessão do Codex no projeto e invoque `$guardian` com a tarefa que deseja coordenar.
