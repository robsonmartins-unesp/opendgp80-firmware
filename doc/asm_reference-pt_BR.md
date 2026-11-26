# OpenDGP-80 Monitor Program - Referência de Assembly

Este documento descreve os arquivos-fonte Assembly Z80 localizados em `src/`.
Ele deve ser mantido sincronizado com o código-fonte: toda nova rotina ou
módulo adicionado a `src/*.asm` deve ser documentado aqui (e em
`doc/asm_reference.md`).

## Visão geral da arquitetura

O Programa Monitor é o firmware armazenado na EEPROM (ROM) que assume o
controle do OpenDGP-80 ao ligar ou pressionar RESET. Após inicializar o
ponteiro de pilha e as variáveis de display/teclado, ele entra em um loop de
varredura perpétuo de display/teclado. As teclas pressionadas no teclado
hexadecimal de 16 teclas são interpretadas de acordo com o nível de software
atual (LVL) e despachadas para o comando correspondente (IN, OUT, XRG, XRG',
INS, DSP, SUB, EXEC).

Organização dos fontes:
- `src/odgp80.asm`: ponto de entrada do Programa Monitor (`START` em
  `0x0069`; vetor de reset em `0x0000` salta para `START`).

## Mapa de memória

| Faixa         | Região          | Uso                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Programa Monitor (usa 0x0000-0x08B5)|
| 0x1000-0x1FFF | EEPROM (ROM)    | Usuário (não usado pelo monitor)    |
| 0x2000-0x277F | SRAM            | RAM do usuário                      |
| 0x2780-0x27FF | SRAM            | Variáveis e pilha do Monitor        |
| 0x2800-0xFFFF | SRAM / expansão | Usuário / expansão                  |

Valores bootstrap do monitor:
- Valor inicial do Ponteiro de Pilha: `0x27B0`.
- Variáveis do monitor residem em `0x27C8`-`0x27E6` (veja os equates abaixo).
- Ponto de entrada: `START` em `0x0069`.

## Variáveis de RAM do monitor / equates

| Rótulo  | Endereço | Significado                          |
|---------|----------|--------------------------------------|
| ADDR0   | 0x27C8   | Endereço de execução (vetor BP)      |
| ADDR1   | 0x27CA   | Endereço do ponto de parada 1        |
| ADDR2   | 0x27CC   | Endereço do ponto de parada 2        |
| BYTE1   | 0x27CE   | Byte salvo do BP 1                   |
| BYTE2   | 0x27CF   | Byte salvo do BP 2                   |
| BUFDI   | 0x27D0   | Buffer de display (6 bytes)          |
| BUFKEY   | 0x27D6   | Buffer de teclado                    |
| CNT     | 0x27D8   | Contador de dígitos                  |
| LVL     | 0x27D9   | Nível de software (estado do comando)|
| CMD     | 0x27DA   | Comando em execução                  |
| REG     | 0x27DB   | Valor do registro                    |
| FLAG    | 0x27DC   | Flag de teclado                      |
| KEY     | 0x27DD   | Tecla pressionada                    |
| CNTAD   | 0x27DE   | Contador de endereços                |
| VSCAN   | 0x27DF   | Valor da varredura                   |
| ADDR    | 0x27E0   | Dígitos do endereço (4 bytes)        |
| DATA    | 0x27E4   | Dígitos do dado (2 bytes)            |
| PORT    | 0x27E6   | Endereço da porta de I/O             |

Equates de comando: `IN=6`, `OUT=7`, `XRGL=8`, `SUB=9`, `XRG=0x0A`, `INS=0x0B`,
`DSP=0x0C`, `INC=0x0D`, `DEC=0x0E`, `EXEC=0x0F`.

Equates de tabela: `TBSEG=0x0010` (7 segmentos), `TBREG=0x0020` (desloc. de
registro), `TBMSG=0x0040` (mensagens de registro), `TBKEY=0x004C`
(conversão de teclado).

## Mapa de portas de I/O

| Porta(s)      | Dispositivo             | Uso pelo monitor                     |
|---------------|-------------------------|--------------------------------------|
| 0x00-0x0F     | Dados do display        | Dados de segmento para um dígito     |
| 0x10-0x1F     | Varredura do display / teclado | Seleção de dígito/coluna      |
| 0x20-0x2F     | Leitura do teclado      | Leitura da matriz do teclado         |
| 0x30-0x5F     | Livre para expansão     | não usado                            |
| 0x60-0x6F     | USART 82C51             | não usado pelo monitor               |
| 0x70-0x7F     | PPI 82C55               | usado pelo gravador EPROM (GEP32)    |

## Catálogo de sub-rotinas

| Nome   | Rótulo  | Endereço | Parâmetros de entrada               | Valor de retorno           | Registradores modificados | Flags afetadas |
|--------|---------|----------|-------------------------------------|----------------------------|---------------------------|----------------|
| START  | START   | 0x0069   | nenhum                              | nenhum (entra no loop)     | AF, HL, SP                | todas          |
| RST6   | RST6    | 0x00CA   | nenhum                              | nenhum (executa programa)  | todos                     | todas          |
| INKEY  | INKEY   | 0x06A2   | nenhum                              | A = tecla ou 0xFF          | AF, BC, DE, HL            | Z              |
| GETKEY  | GETKEY   | 0x70A    | nenhum                              | A = valor da tecla         | AF, BC, DE, HL            | Z              |
| SETSG  | SETSG   | 0x6F1    | A = tecla bruta, C = coluna         | A = tecla convert./0xFF    | AF, HL                    | Z              |
| ATDSP  | ATDSP   | 0x66B    | nenhum                              | nenhum (varredura única)   | AF, BC, HL                | nenhuma        |
| DSPHL  | DSPHL   | 0x68E    | HL = valor do endereço              | nenhum                     | AF, BC, HL                | nenhuma        |
| DSPAC  | DSPAC   | 0x698    | A = valor do dado                   | nenhum                     | AF, BC, HL                | nenhuma        |
| DELAY  | DELAY   | 0x661    | nenhum                              | nenhum (atraso curto)      | AF                        | nenhuma        |
| RT1   | RT1    | 0x5A7    | nenhum                              | ADDR/DATA mostrados        | AF, HL                    | nenhuma        |
| MNAD  | MNAD   | 0x5B6    | nenhum                              | HL = endereço de ADDR      | AF, DE, HL                | nenhuma        |
| MNDT  | MNDT   | 0x5D3    | nenhum                              | A = byte de DATA           | AF, HL                    | nenhuma        |
| DSAD  | DSAD   | 0x5E0    | HL = valor                          | dígitos de ADDR            | AF, DE                    | nenhuma        |
| DSDT  | DSDT   | 0x603    | A = valor                           | dígitos de DATA            | AF                        | nenhuma        |
| CNVDS  | CNVDS   | 0x616    | nenhum                              | BUFDI de ADDR+DATA         | AF, BC, DE, HL            | nenhuma        |
| CNVAD  | CNVAD   | 0x622    | nenhum                              | BUFDI de ADDR              | AF, BC, DE, HL            | nenhuma        |
| CNVDT  | CNVDT   | 0x639    | nenhum                              | BUFDI+4 de DATA            | AF, BC, DE, HL            | nenhuma        |
| CNV    | CNV     | 0x650    | DE = dígito, BC = destino buffer    | byte do buffer             | AF, BC, DE, HL            | nenhuma        |
| TIME  | TIME   | 0x71F    | nenhum                              | nenhum (~100 ms de atraso) | BC                        | nenhuma        |
| WRIT   | WRIT    | 0x0800   | DE = end. inicial da EPROM          | nenhum (volta ao monitor)  | todos                     | todas          |
| READ   | READ    | 0x086D   | DE = end. inicial da EPROM          | nenhum (volta ao monitor)  | todos                     | todas          |
| DELAYE | DELAYE  | 0x0860   | nenhum                              | nenhum (atraso escrita)    | BC                        | nenhuma        |
| DELAY2 | DELAY2  | 0x08B0   | nenhum                              | nenhum (atraso leitura)    | AF                        | nenhuma        |

O despacho por nível de comando (`LVL0`-`LVL5`) fica em `0x01E2`-`0x05A4` e a
decodificação de teclado (`KEY0`-`KEY8`) em `0x015B`-`0x01C7`.
