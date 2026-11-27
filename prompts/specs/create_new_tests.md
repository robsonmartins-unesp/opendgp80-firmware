# OpenDGP-80 - Tarefa de criar novos testes do Programa Monitor e aumentar cobertura

- Considere as regras descritas em @AGENTS.md e os skills descritos em @prompts/skills.md
- Aumente a cobertura de testes do Programa Monitor `src/odgp80.asm`, criando novos testes em `tests/`.
- Crie testes que simulem os comandos (INS/DSP/SUB/EXEC/XRG) através do teclado, e captem as respostas.
- Também crie testes para a parte da gravação de EPROM GEP32A (a partir de 0800H), simulando uma EPROM 2732A externa (ligada ao conector B, saídas da PPI) sendo lida/gravada.
- A ideia é com esses novos testes aumentar a cobertura o máximo possível.
- Reporte ao final quais áreas de ROM não conseguiram ser cobertas pelos testes e quais os próximos passos para fazer essa cobertura chegar próxima a 100%.
