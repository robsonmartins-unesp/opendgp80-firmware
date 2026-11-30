# OpenDGP-80 - Tarefa para criar subrotina de escrita em eeprom

- Considere as regras descritas em @AGENTS.md e os skills descritos em @prompts/skills.md
- Crie uma nova rotina no Programa Monitor (`src/odgp80.asm`) que:
    R1. Receba um dado (ou bloco da RAM), endereço de início e fim (ou size) e possa escrever na área livre de usuário da EEPROM (`1000H`a `1FFFH`). Verifique qual a melhor abordagem para os parâmetros (se indicar um size, se indicar endereços de início e fim de um bloco, ou se gravar um único byte no acumulador e assim deixar o chamador fazer loop se quiser escrever um bloco).
    R2. Use os requisitos de timing de uma 28C64 (tempo de pulso, etc). Pode usar a da ATMEL como referência.
    R3. Essa rotina deve poder ser usada em um programa de usuário que queira persistir dados na EEPROM.
- Premissas:
    P1. Não crie nada com endereços que conflite com rotinas já existentes no Programa Monitor (e no Programa Monitor original do DGP-80);
    P2. Não desloque endereços de nenhuma subrotina já existente.
    P3. Impeça a área entre `0000H` a `0FFFH` da EEPROM de ser gravada. Não aceite esses endereços como destino.
    P4. Ao ter a rotina pronta, verifique no `.lst` gerado os endereços reais de cada linha, e atualize os comentários à direita (que informam o endereço de cada linha).
    P5. Deverão ser criados testes em `tests/` para cobrir esse novo código gerado.
    P6. Atualize a documentação pertinente.
    P7. Se houver algum impedimento, reporte, e ofereça alternativas.
