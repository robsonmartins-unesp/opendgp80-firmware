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
| 0x2800-0x9FFF | SRAM            | RAM do usuário                      |
| 0xA000-0xFFFF | Expansão        | Expansão                            |

Valores bootstrap do monitor:
- Valor inicial do Ponteiro de Pilha: `0x27B0`.
- Variáveis do monitor residem em `0x27C8`-`0x27E6` (veja os equates abaixo).
- Ponto de entrada: `START` em `0x0069`.
- Rotina de gravação na EEPROM: `0x9F00`-`0x9F0E`.

## Variáveis de RAM do monitor / equates

| Rótulo  | Endereço | Significado                          |
|---------|----------|--------------------------------------|
| ADDR0   | 0x27C8   | Endereço de execução (vetor BP)      |
| ADDR1   | 0x27CA   | Endereço do ponto de parada 1        |
| ADDR2   | 0x27CC   | Endereço do ponto de parada 2        |
| BYTE1   | 0x27CE   | Byte salvo do BP 1                   |
| BYTE2   | 0x27CF   | Byte salvo do BP 2                   |
| BUFDI   | 0x27D0   | Buffer de display (6 bytes)          |
| BUFKEY  | 0x27D6   | Buffer de teclado                    |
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
| WREER   | 0x9F00   | Rotina de escrita na EEPROM          |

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
| 0x60-0x6F     | USART 82C51             | usado pelo monitor para carga automática USB (CHKLD/LDUSB) |
| 0x70-0x7F     | PPI 82C55               | usado pelo gravador EPROM (GEP32)                                |

## Catálogo de sub-rotinas

A tabela usa o rótulo de entrada chamável como nome da rotina. “Preservado”
significa que a rotina salva e restaura o registrador antes do retorno; flags
só são listadas quando representam um resultado relevante para o chamador.

| Nome | Endereço | Descrição | Parâmetros de entrada | Valor de retorno | Registradores modificados | Flags afetadas |
|------|----------|-----------|------------------------|------------------|---------------------------|----------------|
| START | 0x0069 | Inicializa pilha, buffer de display, variáveis do monitor e entra na varredura. | nenhum | Não retorna; entra em `SCAN1`. | AF, BC, HL, SP | varia |
| SCAN1 | 0x0098 | Executa a varredura contínua dos seis dígitos e do teclado. | RAM do monitor inicializada | Não retorna normalmente. | AF, HL | varia |
| RST6 | 0x00CA | Serviço `RST 30H`: salva estado da CPU, restaura bytes de breakpoints e volta à varredura. | Pilha contém PC interrompido; estado de BP na RAM. | Estado salvo em `0x27BA`-`0x27FF`. | todos | todas |
| KEY0 | 0x015B | Lê a amostra de confirmação e controla o estado de debounce/liberação. | `BUFKEY`, `FLAG`, `KEY`; porta `0x20`. | Atualiza `KEY`, `FLAG` e `BUFKEY+1`. | AF, B, HL | Z, C |
| KEY3 | 0x0183 | Procura um byte bruto da matriz em `TBKEY`. | A = amostra bruta. | Continua com tecla convertida ou limpa estado. | AF, B, HL | Z, C |
| KEY8 | 0x01C1 | Marca uma tecla como confirmada e a despacha para `LVL0`-`LVL5`. | `LVL`, `KEY`, `FLAG`. | Transição para nível de comando. | AF | Z |
| LVL0 | 0x01E2 | Aceita um comando do monitor e inicializa seu estado. | `KEY`. | Atualiza `CMD`, `LVL`, `CNT` e display. | AF, B, HL | Z, C |
| LVL1 | 0x0247 | Recebe quatro dígitos de endereço e muda para a etapa do comando selecionado. | `KEY`, `CNT`, `CMD`, `ADDR`. | Endereço/estado atualizados; pode chamar `RT1`. | AF, BC, DE, HL | varia |
| LVL2 | 0x02DE | Recebe dígitos de dado e executa INS, SUB, OUT ou escrita em registrador. | `KEY`, `CNT`, `CMD`, `DATA`. | Memória, I/O, registrador ou estado atualizado. | AF, BC, DE, HL | varia |
| LVL3 | 0x0369 | Trata navegação DSP, seleção XRG e entrada de breakpoint/execução EXEC. | `CMD`, `KEY`, estado do monitor. | Estado atualizado ou transferência para `LVL37`. | AF, BC, DE, HL | varia |
| LVL37 | 0x0430 | Salva endereço não-EXEC no slot indicado por `CNTAD`; ignora quando os dois slots de breakpoint estão ativos. | `KEY`, `CNTAD`, `ADDR`. | Atualiza `ADDR0`/`ADDR1`/`ADDR2`, `CNTAD`, `LVL`, `CNT`. | AF, B, DE, HL | Z, C |
| LVL39 | 0x0471 | Salva endereço EXEC, restaura registradores do usuário e instala `RST 30H` nos breakpoints ativos. | `ADDR`, `CNTAD`, `ADDR1`, `ADDR2`, imagem de registradores salva. | Transfere para `ADDR0`; `BYTE1`/`BYTE2` preservam bytes substituídos. | todos | todas |
| LVL4 | 0x04F0 | Trata seleção/exibição de registrador alternado XRG'. | `KEY`, imagem de registradores alternados. | Atualiza `REG`, `LVL`, `CNT` e display. | AF, BC, HL | varia |
| LVL5 | 0x0548 | Recebe dois dígitos hexadecimais da porta para IN e OUT. | `KEY`, `CNT`, `CMD`. | Atualiza `PORT`, estado e, opcionalmente, `DATA`. | AF, BC, HL | varia |
| RT1 | 0x05A7 | Lê o byte no endereço representado por `ADDR` e atualiza o display de dados. | `ADDR`. | `DATA` e `BUFDI` atualizados. | AF, HL | varia |
| MNAD | 0x05B6 | Converte quatro dígitos hexadecimais de `ADDR` em endereço de 16 bits. | `ADDR[0:4]`. | HL = endereço decodificado. | AF, HL (DE preservado) | varia |
| MNDT | 0x05D3 | Converte dois dígitos hexadecimais de `DATA` em um byte. | `DATA[0:2]`. | A = byte decodificado. | AF (HL preservado) | varia |
| DSAD | 0x05E0 | Divide HL em quatro dígitos hexadecimais de endereço. | HL = valor de 16 bits. | `ADDR[0:4]` atualizado. | AF (DE preservado) | varia |
| DSDT | 0x0603 | Divide A em dois dígitos hexadecimais de dado. | A = valor de byte. | `DATA[0:2]` atualizado. | AF | varia |
| CNVDS | 0x0616 | Converte dígitos de `ADDR` e `DATA` em seis bytes de 7 segmentos. | `ADDR`, `DATA`. | `BUFDI[0:6]` atualizado. | AF, BC, DE, HL (preservados no retorno) | varia |
| CNVAD | 0x0622 | Converte somente dígitos de `ADDR` para 7 segmentos. | `ADDR`. | `BUFDI[0:4]` atualizado. | AF, BC, DE, HL (preservados no retorno) | varia |
| CNVDT | 0x0639 | Converte somente dígitos de `DATA` para 7 segmentos. | `DATA`. | `BUFDI[4:6]` atualizado. | AF, BC, DE, HL (preservados no retorno) | varia |
| CNV | 0x0650 | Converte um dígito hexadecimal em byte de 7 segmentos. | DE -> dígito fonte; BC -> destino. | Byte convertido gravado em `(BC)`. | AF, BC, DE, HL | Z |
| CHKLD | 0x08B6 | Verifica o bit /DSR da porta de status do 82C51 (botão LOAD da E51-USB). Salta para LDUSB quando /DSR ativo. | nenhum | Não retorna se /DSR ativo; retorna via RET se inativo. | AF | C |
| LDUSB | 0x08C3 | Recebe programa via 82C51 e grava na RAM a partir de 0x2800. Protocolo: tamanho de 2 bytes big-endian + dados. Salta para 0x2800 após conclusão. Aborta para SCAN1 se tamanho é 0 ou > 0x7800. | nenhum | Não retorna; salta para 0x2800 em caso de sucesso ou SCAN1 em caso de aborto. | todos | varia |
| SERINI | 0x091D | Inicializa 82C51 em modo 16x, 8N1, Tx+Rx habilitados. | nenhum | nenhum. | AF | varia |
| SERRX | 0x0926 | Aguarda RxRDY (bit 1 do status) e lê um byte da porta de dados do 82C51. | nenhum | A = byte recebido. | AF | Z |
| DELAY | 0x0661 | Produz o atraso curto da varredura. | nenhum | nenhum. | AF (preservado no retorno) | preservadas |
| ATDSP | 0x066B | Envia os seis bytes do buffer para uma varredura do display. | `BUFDI`. | Portas do display atualizadas. | AF, BC, HL (preservados no retorno) | preservadas |
| DSPHL | 0x068E | Mostra HL como dígitos de endereço e realiza uma varredura. | HL = endereço. | `ADDR`, `BUFDI` e portas atualizados. | AF, BC, DE, HL | varia |
| DSPAC | 0x0698 | Mostra A como dígitos de dado e realiza uma varredura. | A = byte. | `DATA`, `BUFDI` e portas atualizados. | AF, BC, DE, HL | varia |
| INKEY | 0x06A2 | Amostra colunas do teclado com checagem de estabilidade e converte tecla válida. | porta `0x20`; matriz do teclado. | A = tecla convertida ou `0xFF`. | AF (BC, DE, HL preservados) | Z, C |
| SETSG | 0x06F1 | Converte amostra bruta e coluna via `TBKEY`. | A = amostra bruta; C = coluna 1 ou 2. | A = código da tecla ou `0xFF`. | AF, HL | Z, C |
| GETKEY | 0x070A | Aguarda liberação e depois uma tecla válida, mantendo o display em varredura. | matriz do teclado e `BUFDI`. | A = tecla convertida. | AF, BC, DE, HL | varia |
| TIME | 0x071F | Produz atraso aproximado de 100 ms mantendo o display em varredura. | `BUFDI`. | nenhum. | BC (preservado no retorno) | preservadas |
| WRIT | 0x0800 | Grava 1 KiB da SRAM `0x2000` em uma 2732A pela GEP32A. | DE = endereço base da EPROM; buffer SRAM. | Não retorna; salta ao monitor. | todos | todas |
| DELAYE | 0x0860 | Produz o atraso do ciclo de escrita da EPROM. | nenhum | nenhum. | BC (preservado no retorno) | preservadas |
| READ | 0x086D | Lê 1 KiB de uma 2732A pela GEP32A para a SRAM `0x2000`. | DE = endereço base da EPROM. | Não retorna; salta ao monitor. | todos | todas |
| DELAY2 | 0x08B0 | Produz o atraso do ciclo de leitura da EPROM. | nenhum | nenhum. | AF | Z |
| WRITEE | 0x092F | Escreve um byte na EEPROM na área do usuário (`0x1000`-`0x1FFF`). Rejeita endereços fora dessa faixa. O stub da rotina de gravação é copiado para a RAM (`0x9F00`) antes da execução, de modo que nenhuma busca de instrução ocorra da EEPROM enquanto ela está ocupada com o ciclo interno de gravação. | A = byte de dado, HL = endereço de destino (`0x1000`-`0x1FFF`) | CY=0 sucesso, CY=1 rejeitado; memória gravada em caso de sucesso | AF, BC, DE, HL (preservados no retorno) | CY |

O despacho por nível de comando (`LVL0`-`LVL5`) fica em `0x01E2`-`0x05A4` e a
decodificação de teclado (`KEY0`-`KEY8`) em `0x015B`-`0x01C7`.
