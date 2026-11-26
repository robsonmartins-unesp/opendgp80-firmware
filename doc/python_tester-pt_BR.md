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
4. A suíte pytest em `tests/test_monitor.py` afirma que o ponto de entrada
   inicializa o ponteiro de pilha, que o monitor realiza I/O de display e que
   a rotina `INKEY` retorna `0xFF` quando nenhuma tecla está pressionada.

## Mapa de memória (modelado em `tests/odgp80_emu.py`)

| Faixa         | Região          | Uso                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Programa Monitor                    |
| 0x2000-0x277F | SRAM            | RAM do usuário                      |
| 0x2780-0x27FF | SRAM            | Variáveis e pilha do Monitor        |

Constantes-chave: `ADDR_ROM_START/END`, `ADDR_SRAM_USER_START/END`,
`ADDR_MONITOR_VARS_START/END`, `ADDR_STACK_INIT` (0x27B0),
`ADDR_TEST_SENTINEL` (0x2800), `ADDR_START` (0x0000), `ADDR_INKEY` (0x06A2).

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
- `load_binary(data, base_address=0x0000)`: carrega uma imagem binária na
  memória e define `pc`.
- `run() -> int`: define `ticks_to_stop` como `max_steps` e executa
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
  de saída). `porta` é o endereço de porta de 16 bits do Z80.

Hooks de I/O:
- `_on_input(port) -> int`: registra a porta; retorna `keyboard_value` para a
  porta 0x20, caso contrário `0xFF` (barramento aberto).
- `_on_output(port, value)`: registra o par `(porta, valor)`.

Limites de ciclo / passo:
- `max_steps` mapeia para `Z80Machine.ticks_to_stop` (um limite de ticks). Quando
  o limite é atingido, `run()` retorna com o evento `_TICKS_LIMIT_HIT` definido,
  impedindo execução desenfreada do loop de varredura perpétuo do monitor.

## Relatório de cobertura de assembly

A suíte de testes mede quais endereços de instrução da ROM são executados durante
a suíte de testes. O relatório é impresso na saída padrão a cada execução de
`make test`, permitindo que desenvolvedores vejam quais endereços do monitor são
(ou não são) exercidos.

A cobertura funciona definindo breakpoints do Z80 em cada endereço de instrução
executável analisado a partir de `build/odgp80.lst`, executando o emulador,
registrando cada hit de breakpoint (ponto de fetch do PC), limpando aquele
breakpoint e continuando até que nenhum breakpoint restante seja alcançado
(limite de ticks ou HALT).

Funções em `tests/odgp80_emu.py`:

- `parse_lst(lst_path)`: analisa o arquivo `.lst` do `z80asm` em
  `{address: (line_number, snippet)}` para instruções executáveis (linhas apenas
  de dados como `DEFB`, `EQU`, `ORG` são excluídas).
- `collect_executed_addresses(machine, addresses, max_steps)`: executa o
  emulador com breakpoints em cada endereço candidato e retorna o conjunto de
  endereços de PC executados.
- `generate_coverage_report(lst_path, executed, total_addresses)`: constrói uma
  string de relatório legível com o percentual de cobertura e uma lista de
  endereços não cobertos (com número de linha do arquivo de listagem e trecho
  de assembly).

O pytest `test_coverage_report` em `tests/test_monitor.py` conduz esse fluxo
e imprime o relatório via `print()`.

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
6. Execute a suíte com `make test` (ou `python -m pytest`).

Regra de documentação: toda alteração em `tests/*.py` deve ser refletida aqui
e em `doc/python_tester.md`.
