# OpenDGP-80 - Tarefa de reengenharia do Programa Monitor do DGP-80

- Considere as regras descritas em @AGENTS.md e os skills descritos em @prompts/skills.md
- Faça uma reengenharia do Programa Monitor original do DGP-80:
    - Traga todo o conteúdo do arquivo `reference/dgp80/dgp80.asm` **sobrescrevendo completamente** o código stub que existe hoje no `src/odgp80.asm`. Mantenha apenas o cabeçalho original deste arquivo.
    Então todo o código do arquivo referência deverá ser migrado para `src/odgp80.asm`.
    - Vai ser necessário traduzir os comentários para o inglês.
    - Vai ser necessário trocar os labels e equates de português (como por exemplo END0 = ENDEREÇO 0) para o inglês (exemplo: ADDR0), mantendo a regra de tamanho máximo de caracteres dos labels especificada nos skills. Onde tiver TEC significa TECLA (em português). Exemplos: TEC21, INTEC, etc.
    - Mantenha os comentários à direita no arquivo (endereços de memória para cada linha) alinhados. Exemplos:
Isto está correto (alinhado):    
```assembly
      ;063D
      ;0640 
      ;0643
```
Isto está errado (desalinhado):    
```assembly
      ;063D
     ;0640 
      ;0643
```
    - Após essa reengenharia, verifique se o arquivo gerado `src/odgp80.asm` está correto em termos de escrita de comentários e labels em inglês (nada deve sobrar em português).
    - Após essa reengenharia, verifique se o arquivo gerado `src/odgp80.asm` compila corretamente.
    - Use o `z80asm` para compilar temporariamente `reference/dgp80/dgp80.asm` e compare o `.bin` gerado com o gerado pela compilação de `src/odgp80.asm`. Os dois devem ser idênticos (byte-a-byte).
    - Após essa reengenharia, ajuste e escreva novos testes em `/tests` para testar esse novo programa monitor. Vai ser necessário criar mapeamento de memória e de I/Os no emulador, conforme o hardware/programa.
    - Após essa reengenharia, ajuste toda a documentação.
