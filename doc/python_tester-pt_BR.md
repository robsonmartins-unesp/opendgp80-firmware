# OpenDGP-80 Monitor Program - Referência do Tester Python

Este documento descreve os arquivos de teste Python localizados em `tests/`.
Ele deve ser mantido sincronizado com o código de teste: toda alteração no
tester ou fixtures em `tests/*.py` deve ser refletida aqui (e em
`doc/python_tester.md`).

## Arquitetura da emulação headless

A suíte de testes usa o pacote Python `z80` (emulador Z80/i8080) para executar
o binário compilado do Programa Monitor (`build/odgp80.bin`) em uma máquina
Z80 headless, sem exigir hardware real. O emulador modela o mapa de memória e
o mapa de portas de I/O do OpenDGP-80 conforme o `reference/README.md`
Capítulo 5 e o `reference/COMPATIBILITY.md`.

Fluxo:
1. `make build` monta `src/odgp80.asm` com `z80asm` em
   `build/odgp80.bin`.
2. `OpenDGP80Emulator.load_binary()` carrega a imagem binária no espaço de
   endereços emulado via `Z80Machine.set_memory_block()` e define `pc` para o
   endereço de entrada (`0x0000`).
3. `OpenDGP80Emulator.run()` limita a execução com `ticks_to_stop`
   (proteção contra loops infinitos, já que o monitor roda um loop de
   varredura perpétuo) e chama `Z80Machine.run()`.
4. A suíte pytest é organizada por função do monitor: monitor/inicialização e
   utilitários, despacho de comandos do teclado, conversão/saída de display e
   o programador de EPROM GEP32A.

## Mapa de memória (modelado em `tests/odgp80_emu.py`)

| Faixa         | Região          | Uso                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Programa Monitor                    |
| 0x2000-0x277F | SRAM            | RAM do usuário                      |
| 0x2780-0x27FF | SRAM            | Variáveis e pilha do Monitor        |

Constantes-chave: `ADDR_ROM_START/END`, `ADDR_SRAM_USER_START/END`,
`ADDR_MONITOR_VARS_START/END`, `ADDR_STACK_INIT` (0x27B0),
`ADDR_TEST_SENTINEL` (0x2800), `ADDR_START` (0x0000), `ADDR_INKEY` (0x06A2) e
`ADDR_GETKEY` (0x070A).

## Mapa de portas de I/O

| Porta(s)      | Dispositivo             | Comportamento do emulador           |
|---------------|-------------------------|-------------------------------------|
| 0x00-0x0F     | Dados do display        | gravações de saída registradas      |
| 0x10-0x1F     | Varredura display/teclado | gravações de saída registradas   |
| 0x20-0x2F     | Leitura do teclado      | retorna `keyboard_value` (padrão 0xFF) |
| 0x60-0x6F     | USART 82C51             | barramento aberto (0xFF)            |
| 0x70-0x7F     | PPI 82C55               | gravações de saída registradas      |

Observação: no Z80, `OUT (n),A` coloca o acumulador no barramento de endereços
superior, de modo que a porta capturada de 16 bits é `(A << 8) | n`; a porta
real é o byte baixo (`port & 0xFF`).

Constantes-chave: `PORT_DISPLAY_DATA` (0x00), `PORT_DISPLAY_SCAN_KEYBOARD`
(0x10), `PORT_KEYBOARD_READ` (0x20), `PORT_USART_DATA` (0x60),
`PORT_USART_CONTROL` (0x61), `PORT_PPI_PORT_A` (0x70),
`PORT_PPI_PORT_B` (0x71), `PORT_PPI_PORT_C` (0x72), `PORT_PPI_CONTROL` (0x73).

## Referência da API pública

Classe `OpenDGP80Emulator` (em `tests/odgp80_emu.py`):

- `__init__(max_steps=DEFAULT_MAX_STEPS)`: cria um `Z80Machine`, instala os
  callbacks de entrada/saída de I/O e reseta as listas de captura de I/O.
- `set_keyboard(value)`: define o valor retornado pelas leituras da porta de
  teclado (0xFF = nenhuma tecla pressionada).
- `set_keyboard_sequence(values)`: define uma fila de valores retornados pelas
  leituras sucessivas da porta de teclado (0x20). Quando a fila é esgotada,
  as leituras retornam `keyboard_value` (padrão 0xFF = nenhuma tecla). Use
  isto para modelar pressionar e soltar teclas enquanto o loop de varredura
  do monitor roda.
- `set_input_handler(port, handler)`: instala um handler de entrada customizado
  para uma dada porta. O handler é chamado com ``(port)`` e deve retornar o
  byte lido. Ele tem precedência sobre o comportamento padrão de barramento
  aberto / teclado.
- `set_output_handler(port, handler)`: instala um handler de saída customizado
  para uma dada porta. O handler é chamado com ``(port, value)`` a cada
  gravação, além de registrar a gravação em ``io_writes``. Útil para modelar
  dispositivos externos (e.g. uma EPROM 2732A no conector B do PPI).
- `load_binary(data, base_address=0x0000)`: carrega uma imagem binária na
  memória e define `pc`.
- `run(max_steps=None) -> int`: define `ticks_to_stop` como ``max_steps`` (ou
  como o `max_steps` do emulador, se não fornecido) e executa
  `Z80Machine.run()`, retornando a máscara de eventos.
- `run_until_halt_or_limit()`: alias para `run()`.
- `halted (propriedade)`: se a CPU está no estado HALT.
- `pc (propriedade)`: valor atual do contador de programa.
- `sp (propriedade)`: valor atual do ponteiro de pilha.
- `accumulator (propriedade)`: valor atual do registrador acumulador (A).
- `read_memory(address) -> int`: lê um byte da memória emulada.
- `write_memory(address, value)`: grava um byte na memória emulada.
- `_push_address(address)`: coloca um endereço de 16 bits (little-endian) no
  ponteiro de pilha atual, usado para construir um endereço de retorno sentinela.
- `io_reads`: lista de portas de entrada lidas (capturadas pelo callback de entrada).
- `io_writes`: lista de pares `(porta, valor)` de saída (capturados pelo callback
  de saída). `porta` é o endereço de porta de 16 bits do Z80; o número real da
  porta é ``porta & 0xFF`` (o Z80 coloca o acumulador no barramento de endereços
  superior para `OUT (C),A`).

Hooks de I/O:
- `_on_input(port) -> int`: registra a porta; se uma sequência de teclado está
  ativa, consome e retorna o próximo valor; caso contrário retorna
  `keyboard_value` para a porta 0x20, senão `0xFF` (barramento aberto).
  Handlers customizados instalados via `set_input_handler` têm precedência.
- `_on_output(port, value)`: registra o par `(porta, valor)` e invoca qualquer
  handler customizado instalado via `set_output_handler`.

Limites de ciclo / passo:
- `max_steps` mapeia para `Z80Machine.ticks_to_stop` (um limite de ticks). Quando
  o limite é atingido, `run()` retorna com o evento `_TICKS_LIMIT_HIT` definido,
  impedindo execução desenfreada do loop de varredura perpétuo do monitor.

## Relatório de cobertura de Assembly

A suíte de testes mede quais endereços de instrução da ROM são executados durante
a suíte de testes. **O relatório é impresso uma vez ao final de cada execução de
`make test`** (via o hook `pytest_sessionfinish` em `tests/conftest.py`),
permitindo que desenvolvedores vejam quais endereços do monitor são (ou não são)
exercidos por *toda* a suíte de testes.

A cobertura é **acumulada entre todos os testes da sessão**. No início da
sessão, a fixture autouse analisa os endereços executáveis de
`build/odgp80.lst` e configura a instrumentação do emulador. Cada chamada
normal a `OpenDGP80Emulator.run()` instala breakpoints apenas nos endereços
ainda não cobertos, registra cada ponto de fetch de PC alcançado, limpa o
breakpoint e continua o mesmo cenário até HALT ou o limite de ticks. Assim, a
cobertura corresponde ao cenário realmente validado pelo teste, em vez de uma
segunda execução a partir do estado final da CPU.

Fluxo de cobertura:

1. `tests/conftest.py` define `accumulated_executed` (`set[int]`) com escopo de
   sessão e ativa a instrumentação por `configure_coverage()`.
2. Toda chamada normal a `OpenDGP80Emulator.run()` contribui automaticamente
   os endereços de instrução da ROM alcançados.
3. Ao final da sessão, `pytest_sessionfinish` analisa o arquivo `.lst` e imprime
   um único relatório mostrando o percentual total de endereços de instrução
   executados por pelo menos um teste.

Funções em `tests/odgp80_emu.py`:

- `parse_lst(lst_path)`: analisa o arquivo `.lst` do `z80asm` em
  `{address: (line_number, snippet)}` para instruções executáveis (linhas apenas
  de dados como `DEFB`, `EQU`, `ORG` são excluídas).
- `configure_coverage(candidate_addresses, accumulated)`: ativa ou desativa a
  coleta de sessão usada por `OpenDGP80Emulator.run()`.
- `record_coverage(machine, candidate_addresses, accumulated, max_steps)`:
  helper de baixo nível para cenários de coleta isolados; os testes pytest
  normais usam a instrumentação de sessão.
- `generate_coverage_report(lst_path, executed, total_addresses)`: constrói
  uma string de relatório legível com o percentual de cobertura e uma lista de
  endereços não cobertos (com número de linha do arquivo de listagem e trecho
  de assembly).

## Organização dos arquivos de teste

| Arquivo | Finalidade |
|---------|------------|
| `tests/conftest.py` | Nome obrigatório de configuração pytest. Define a fixture de sessão `accumulated_executed`, ativa a instrumentação de cobertura e imprime o relatório final da ROM. Deve manter o nome `conftest.py` para descoberta automática pelo pytest. |
| `tests/odgp80_emu.py` | Wrapper Z80 headless; mapa compartilhado de hardware, opcodes Z80, equates de comando/rotina/RAM do Monitor Program, hooks de teclado/PPI, sentinelas e helpers de cobertura da ROM. |
| `tests/test_monitor.py` | Reset/inicialização, loop de varredura, restauração de breakpoints por RST6, temporização, utilitários e limite de execução. |
| `tests/test_keyboard.py` | Confirmação de matriz KEY0-KEY8, caminhos LVL0-LVL5, estado EXEC/breakpoints, navegação, XRG/XRG', IN/OUT, `INKEY` e `GETKEY`. |
| `tests/test_display.py` | `CNV`, `CNVDS`, `CNVAD`, `CNVDT` e helpers de saída (`ATDSP`, `DSPHL`, `DSPAC`). |
| `tests/test_gep32a.py` | Ciclos PPI de `WRIT`/`READ` do GEP32A/2732A e transferência SRAM/EPROM. |
| `tests/test_eeprom.py` | Sub-rotina de gravação EEPROM `WRITEE` (0x092F) e atraso `EEDLY`: gravações válidas, rejeição de endereço, preservação de registradores (incluindo BC e DE), caminho completo de sucesso, ciclo de atraso. O stub de gravação é copiado para a RAM antes da execução, de modo que nenhuma busca de instrução ocorra da EEPROM durante o ciclo interno de gravação. |
| `tests/test_usb_load.py` | Sub-rotina USB LOAD: polling de /DSR por CHKLD, SERINI, SERRX, integração LDUSB (tamanho + dados → RAM → JP 0x2800), aborta em tamanho inválido. |

## Catálogo de testes

Testes parametrizados aparecem uma vez abaixo; cada conjunto de parâmetros é
executado pelo pytest como um caso independente.

### `tests/test_monitor.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_binary_exists` | artefato de build | `build/odgp80.bin` existe após o build. |
| `test_entry_point_initializes_sp` | `START` | Inicializa SP em `0x27B0`. |
| `test_monitor_scan_loop_performs_display_io` | `SCAN1`-`SCAN4` | Escreve continuamente nas portas de dado e varredura/display-teclado. |
| `test_rst6_saves_and_restores_registers` | `RST6` | Alcança o caminho de retorno ao monitor após salvar estado. |
| `test_rst30_vector_enters_rst6_from_user_program` | `RST 30H`, `RST6` | Um `RST 30H` na SRAM do usuário entra no vetor ROM e salva o PC de usuário interrompido. |
| `test_rst6_restores_two_breakpoint_bytes` | `RST6`, `WAIT` | Restaura os dois bytes de breakpoint e limpa `CNTAD`. |
| `test_time_provides_delay` | `TIME` | Entra na rotina de atraso que preserva o display. |
| `test_mnad_builds_address_from_digits` | `MNAD` | Monta endereço a partir de quatro dígitos de `ADDR`. |
| `test_mndt_builds_data_byte_from_digits` | `MNDT` | Monta o byte `0xA5` a partir dos dígitos A e 5. |
| `test_cnv_converts_digit_to_7seg` | `CNV` | Converte um dígito hexadecimal em byte de segmentos. |
| `test_delay_provides_short_delay` | `DELAY` | Alcança a finalização do atraso curto. |
| `test_max_steps_prevents_runaway` | `run` do emulador | Limite de ticks interrompe programa sintético sem HALT. |

### `tests/test_keyboard.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_key0_accepts_valid_first_key_sample` | `KEY0`-`KEY6`, `TBKEY` | Amostra mapeada torna-se `KEY` pendente; `FLAG=0x0F`. |
| `test_key0_confirms_repeated_key_and_dispatches_command` | `KEY0`-`KEY8`, `LVL0` | Amostra INS repetida confirma a tecla e define `CMD=INS`, `LVL=1`, `CNT=4`. |
| `test_key0_handles_released_key_sample` | `KEY0`-`KEY6` | Liberação após amostra da primeira coluna ainda decodifica a amostra salva. |
| `test_key0_rejects_different_confirmation_sample` | `KEY7`, `KEY2` | Amostra diferente limpa `KEY` e `FLAG` sem mudar estado do comando. |
| `test_key0_rejects_unmapped_keyboard_row` | `KEY3`-`KEY4`, `KEY2` | Valor de matriz desconhecido limpa estado sem despacho. |
| `test_key0_clears_state_when_both_samples_have_no_key` | `KEY0`-`KEY2` | Duas amostras sem tecla limpam confirmação pendente. |
| `test_lvL0_dispatch_ins`, `test_lvL0_dispatch_dsp`, `test_lvL0_dispatch_sub`, `test_lvL0_dispatch_exec` | `LVL0` | Teclas de comando definem o comando e estado de entrada esperados. |
| `test_lvL0_dispatch_xrg` | `LVL0` | XRG entra no nível 3. |
| `test_lvl0_dispatches_io_commands_to_port_entry` | `LVL0` | IN/OUT entram em `LVL5` e inicializam a entrada de porta com dois dígitos. |
| `test_lvL0_handles_xrgl_and_navigation_keys` | `LVL0` | XRG' entra no nível 4; INC/DEC são ignoradas como comandos de nível 0. |
| `test_lvl1_xrg_first_digit_clears_remaining_address_digits` | `LVL1`, `RT1` | Primeiro dígito XRG/XRG' limpa os dígitos de endereço restantes. |
| `test_lvl1_keeps_partial_address_for_non_register_command` | `LVL1` | Entrada parcial INS preserva dígitos posteriores e decrementa `CNT`. |
| `test_lvL1_ins_transition`, `test_lvL1_dsp_transition`, `test_lvL1_sub_transition`, `test_lvL1_exec_transition`, `test_lvL1_xrg_transition` | `LVL1`, `RT1`, `MNAD` | Último dígito do endereço seleciona etapa correta ou grava dado XRG. |
| `test_lvl2_first_ins_data_digit_refreshes_partial_display` | `LVL2` | Primeiro dígito de dado INS limpa o segundo dígito pendente e mantém modo de entrada de dados. |
| `test_lvL2_ins_write_memory`, `test_lvL2_sub_write_memory` | `LVL2`, `MNDT`, `MNAD` | INS/SUB gravam byte composto no endereço SRAM selecionado. |
| `test_lvl2_writes_data_to_selected_register` | `LVL2`, `XRG`, `XRG'` | Entrada de dados concluída atualiza o byte de registrador primário ou alternado selecionado. |
| `test_lvl37_saves_first_two_breakpoint_addresses` | `LVL37`, `LVL38` | `CNTAD=0` salva execução em `ADDR0`; `CNTAD=1` salva breakpoint 1 em `ADDR1`. |
| `test_lvl37_ignores_third_breakpoint_entry` | `LVL37` | Entrada adicional não-EXEC é ignorada com `CNTAD=2`. |
| `test_lvl39_exec_installs_requested_breakpoints` | `LVL39`-`LVL3C` | EXEC instala zero, um ou dois `RST 30H` e preserva originais em `BYTE1`/`BYTE2`. |
| `test_lvL3_xrg_register_16bit`, `test_lvL3_xrg_selects_16bit_register` | `LVL3`-`LVL36` | Seleciona e exibe estado de registrador XRG. |
| `test_lvl3_dsp_command_restarts_command_dispatch`, `test_lvl3_xrg_rejects_non_register_key`, `test_lvl3_xrg_sp_or_pc_returns_to_command_level` | `LVL3` | Cobre retorno DSP, teclas XRG inválidas e comportamento de retorno para SP/PC. |
| `test_lvL3_dsp_navigation_updates_address` | `LVL3`, `MNAD`, `DSAD`, `RT1` | INC/DEC atualiza endereço exibido. |
| `test_lvL4_xrgl_selects_alternate_register` | `LVL4` | Seleciona byte de registrador alternado e entra em modo de dados. |
| `test_lvl4_xrgl_zero_displays_alternate_hl`, `test_lvl4_xrgl_rejects_invalid_key` | `LVL4` | Cobre exibição de HL alternado e rejeição de teclas XRG' não suportadas. |
| `test_lvl5_collects_first_port_digit`, `test_lvl5_out_transitions_to_data_entry` | `LVL5` | Cobre caminhos do primeiro e do último dígito de porta para IN/OUT. |
| `test_lvL5_in_reads_port`, `test_lvL2_out_writes_port` | `LVL5`, `LVL2` | IN lê byte de I/O; OUT escreve byte composto. |
| `test_inkey_returns_ff_when_no_key` | `INKEY` | Ausência de tecla retorna `0xFF`. |
| `test_inkey_reads_stable_key_from_both_columns`, `test_inkey_rejects_unstable_sample`, `test_inkey_unmapped_value_returns_ff` | `INKEY` | Aceita teclas estáveis das duas colunas e rejeita valores instáveis ou não mapeados. |
| `test_getkey_returns_confirmed_keyboard_value` | `GETKEY`, `INKEY` | Aguarda liberação e retorna valor de teclado estável convertido. |

### `tests/test_display.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_cnvds_converts_addr_and_data_to_7seg` | `CNVDS` | Converte os seis dígitos endereço/dado em `BUFDI`. |
| `test_cnvad_converts_addr_digits_to_7seg` | `CNVAD` | Converte a parte de endereço do display. |
| `test_cnvdt_converts_data_digits_to_7seg` | `CNVDT` | Converte a parte de dados do display. |
| `test_cnv_converts_single_digit_to_7seg` | `CNV` | Converte um dígito fonte no destino fornecido. |
| `test_atdsp_performs_single_display_scan` | `ATDSP` | Executa uma varredura completa dos seis dígitos. |
| `test_dsphl_shows_16bit_address_on_display` | `DSPHL`, `DSAD`, `CNVAD`, `ATDSP` | Exibe valor HL de 16 bits. |
| `test_dspac_shows_data_value_on_display` | `DSPAC`, `DSDT`, `CNVDT`, `ATDSP` | Exibe dado do acumulador. |

### `tests/test_gep32a.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_writ_first_write_cycle` | `WRIT`, `DELAYE` | Primeiro ciclo PPI coloca byte SRAM na Porta A. |
| `test_writ_writes_full_eprom` | `WRIT`, `DELAYE` | Modelo PPI recebe bytes do buffer de transferência SRAM. |
| `test_read_first_read_cycle` | `READ`, `DELAY2` | Primeiro ciclo PPI de leitura dirige endereço EPROM solicitado. |
| `test_read_full_eprom` | `READ`, `DELAY2` | Conteúdo da EPROM modelada é copiado para SRAM. |

### `tests/test_eeprom.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_write_valid_boundary_low` | `WRITEE` | Grava byte no menor endereço válido (0x1000). |
| `test_write_valid_boundary_high` | `WRITEE` | Grava byte no maior endereço válido (0x1FFF). |
| `test_write_valid_interior` | `WRITEE` | Grava byte em endereço interior (0x1500). |
| `test_write_reject_below_range` | `WRITEE` | Rejeita endereço abaixo de 0x1000 (CY=1, sem gravação). |
| `test_write_reject_at_zero` | `WRITEE` | Rejeita endereço 0x0000 (CY=1, sem gravação). |
| `test_write_reject_at_or_above_2000` | `WRITEE` | Rejeita endereço em/acima de 0x2000 (CY=1, sem gravação). |
| `test_registers_preserved_on_success` | `WRITEE` | Todos os registradores preservados na gravação bem-sucedida. |
| `test_registers_preserved_on_reject` | `WRITEE` | Todos os registradores preservados quando endereço é rejeitado. |
| `test_write_success_full_path` | `WRITEE` | Caminho completo de sucesso: atraso inline, `XOR A` (CY=0) então `RET`. |

### `tests/test_usb_load.py`

| Teste | Rotinas relacionadas | Comportamento esperado |
|-------|----------------------|------------------------|
| `test_chk_load_dsr_inactive_returns_to_scan` | `CHKLD`, `DELAY` | /DSR inativo → executa DELAYs e retorna ao chamador. |
| `test_chk_load_dsr_active_jumps_to_load_usb` | `CHKLD`, `LDUSB` | /DSR ativo → salta para LOAD_USB (0x08C3). |
| `test_usart_init_writes_control_bytes` | `SERINI` | Escreve 0x4E e depois 0x05 na porta 0x61. |
| `test_usart_recv_waits_for_rxrdy_then_reads` | `SERRX` | Aguarda RxRDY e lê byte de dados da porta 0x60. |
| `test_load_usb_receives_count_and_data_jumps` | `LDUSB`, `SERRX`, `ATDSP`, `CNVDS` | Recebe tamanho + dados, grava na RAM a partir de 0x2800, salta para 0x2800. |
| `test_load_usb_size_zero_aborts_to_scan1` | `LDUSB` | Tamanho == 0 → aborta e retorna ao SCAN1. |
| `test_load_usb_size_exceeds_ram_aborts_to_scan1` | `LDUSB` | Tamanho > 0x7800 → aborta e retorna ao SCAN1. |

## Como escrever novos casos de teste

1. Adicione um novo arquivo `tests/test_*.py`.
2. Importe `OpenDGP80Emulator` (e `DEFAULT_MAX_STEPS` além das constantes de
   endereço/porta) de `odgp80_emu`.
3. Opcionalmente use uma `pytest.fixture` para construir o emulador.
4. Carregue o binário compilado (`build/odgp80.bin`) ou injete instruções
   brutas com `machine.set_memory_block()`.
5. Para rotinas sob teste, defina `pc` para a entrada da rotina, defina `sp`
   para `ADDR_STACK_INIT`, coloque um sentinela `HALT` em
   `ADDR_TEST_SENTINEL` e um endereço de retorno apontando a ele via
   `_push_address()`, então execute `run()` e afirme sobre `halted`,
   `accumulator`, `pc`, `sp`, memória e I/O capturado.
6. Execute um arquivo com `python -m pytest tests/test_keyboard.py`, a suíte
   completa com `make test` e a validação de estilo com `make lint`.

Limitação conhecida de cobertura: o relatório conta endereços executáveis
alcançados nos cenários headless. Vetores de interrupção/NMI e caminhos que
dependem de eventos externos assíncronos podem permanecer sem cobertura até a
adição de testes dedicados ao modelo de hardware.

### Testes de comando via teclado

Para testar diretamente níveis de comando, defina as variáveis de RAM do
monitor (LVL, CMD, KEY, FLAG, CNT, ADDR, DATA) no estado esperado após a leitura
de uma tecla e salte para `LVL0`-`LVL5`. Para validar debounce, inicie em `KEY0`
(`0x015B`) e forneça um valor por leitura da porta `0x20` via
`set_keyboard_sequence()`.

`EXEC` usa uma sequência de três palavras: `CNTAD=0` salva o endereço de
execução em `ADDR0`; `CNTAD=1` salva breakpoint 1 em `ADDR1`; `CNTAD=2` salva
breakpoint 2 em `ADDR2`. Ao executar EXEC, `LVL39` substitui os bytes ativos de
`ADDR1`/`ADDR2` por `RST 30H` (`0xF7`) e salva os conteúdos anteriores em
`BYTE1`/`BYTE2`.

Exemplo (comando INS via teclado):

    emulator.set_keyboard_sequence([0xFE])
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    emulator.write_memory(RAM_FLAG, 0x0F)
    emulator.write_memory(RAM_KEY, CMD_INS)
    emulator.write_memory(RAM_LVL, 0)
    emulator.machine.pc = 0x015B  # amostra de confirmação em KEY0
    emulator.write_memory(0x0244, HALT_OPCODE)  # depois que LVL0 define CNT
    emulator.run()
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4

### Testes de EPROM (GEP32A)

Para testar WRIT (0x0800) ou READ (0x086D), instale handlers customizados de
porta PPI nas portas 0x70/0x71/0x72 para modelar a EPROM 2732A externa.
Acelere os loops de tempo substituindo `DELAYE` (0x0860) ou `DELAY2` (0x08B0)
por `RET` (0xC9) apenas na memória emulada.  Defina `DE` como o endereço
inicial da EPROM e execute a rotina.

Exemplo (primeiro ciclo de gravação do WRIT):

    emulator.write_memory(ADDR_SRAM_USER_START, 0xA5)
    emulator.set_output_handler(PORT_PPI_PORT_A, capture_output)
    emulator.set_output_handler(PORT_PPI_PORT_B, capture_output)
    emulator.set_output_handler(PORT_PPI_PORT_C, capture_output)
    emulator.write_memory(ADDR_DELAYE, RET_OPCODE)
    emulator.machine.pc = ADDR_WRIT
    emulator.machine.de = 0x0000
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x082A, HALT_OPCODE)
    emulator.run()
    # assert que o dado 0xA5 apareceu na Porta A

Regra de documentação: toda alteração em `tests/*.py` deve ser refletida aqui
e em `doc/python_tester.md`.
