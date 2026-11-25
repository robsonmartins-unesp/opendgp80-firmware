# OpenDGP-80 Monitor Program - Referência de Assembly

Este documento descreve os arquivos-fonte Assembly Z80 localizados em `src/`.
Ele deve ser mantido sincronizado com o código-fonte: toda nova rotina ou
módulo adicionado a `src/*.asm` deve ser documentado aqui (e em
`doc/asm_reference-pt_BR.md`).

## Visão geral da arquitetura

O Programa Monitor é o firmware armazenado na EEPROM (ROM) que assume o
controle do OpenDGP-80 ao ligar ou pressionar RESET. Esta versão bootstrap
contém um único arquivo-fonte mínimo, `src/odgp80.asm`, implementando um teste
de fumaça:

1. Inicializa o Ponteiro de Pilha.
2. Escreve um byte de assinatura na SRAM.
3. Para a CPU.

Organização dos fontes:
- `src/odgp80.asm`: ponto de entrada bootstrap (`START` em `0x0000`).

## Mapa de memória

| Faixa         | Região          | Uso                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Programa Monitor                    |
| 0x1000-0x1FFF | EEPROM (ROM)    | Usuário (bootstrap: não usado)      |
| 0x2000-0x277F | SRAM            | RAM do usuário                      |
| 0x2780-0x27FF | SRAM            | Variáveis e pilha do Monitor (TBD)  |
| 0x2800-0xFFFF | SRAM / expansão | Usuário / expansão (bootstrap: não usado) |

Valores bootstrap:
- Valor inicial do Ponteiro de Pilha: `0x27B0` (área de pilha do Monitor).
- Endereço do byte de assinatura: `0x2000` (área de usuário da SRAM).
- Valor do byte de assinatura: `0xA5`.

## Mapa de portas de I/O

| Porta(s)      | Dispositivo             | Uso bootstrap          |
|---------------|-------------------------|------------------------|
| 0x00-0x0F     | Dados do display        | TBD                    |
| 0x10-0x1F     | Varredura do display / teclado | TBD            |
| 0x20-0x2F     | Leitura do teclado      | TBD                    |
| 0x30-0x5F     | Livre para expansão     | TBD                    |
| 0x60-0x6F     | USART 82C51             | TBD                    |
| 0x70-0x7F     | PPI 82C55               | TBD                    |

## Catálogo de sub-rotinas

| Nome  | Rótulo  | Parâmetros de entrada | Valor de retorno | Registradores modificados | Flags afetadas |
|-------|---------|-----------------------|------------------|---------------------------|----------------|
| START | 0x0000  | nenhum                | nenhum (HALT)    | AF, HL, SP                | nenhum         |