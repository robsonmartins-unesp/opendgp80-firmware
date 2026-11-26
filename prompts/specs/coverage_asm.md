# OpenDGP-80 - Tarefa de implementar um relatório de medição de cobertura de teste do Programa Monitor

- Considere as regras descritas em @AGENTS.md e os skills descritos em @prompts/skills.md
- Estenda `tests/odgp80_emu.py` para registrar quais endereços de ROM foram passados durante a execução da suíte de testes pelo emulador.
- Faça uma comparação com o arquivo list `build/odgp80.lst` gerado na compilação, de forma a verificar quais endereços foram executados e quais não foram, e assim gerar um relatório de cobertura.
- O relatório de cobertura deverá conter o percentual, e quais endereços não foram cobertos (se possível mostrar número de linha e trecho do assembly).
- Esse relatório deve ser um print() na tela ao se executar `make test`.