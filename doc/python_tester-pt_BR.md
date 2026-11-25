# OpenDGP-80 Monitor Program - Referência do Tester Python

Este documento descreve os arquivos de teste Python localizados em `tests/`.
Ele deve ser mantido sincronizado com o código de teste: toda alteração no
tester ou fixtures em `tests/*.py` deve ser refletida aqui (e em
`doc/python_tester-pt_BR.md`).

## Arquitetura da emulação headless

A suíte de testes usa o pacote Python `z80` (emulador Z80/i8080) para executar
o binário compilado do Programa Monitor (`build/odgp80.bin`) em uma máquina
Z80 headless, sem exigir hardware real.

Fluxo:
1. `make build` monta `src/odgp80.asm` com `z80asm` em
   `build/odgp80.bin`.
2. `OpenDGP80Emulator.load_binary()` carrega a imagem binária no espaço de
   endereços emulado via `Z80Machine.set_memory_block()` e define `pc` para o
   endereço de entrada (`0x0000`).
3. `OpenDGP80Emulator.run()` limita a execução com `ticks_to_stop`
   (proteção contra loops infinitos) e chama `Z80Machine.run()`.
4. A suíte pytest em `tests/test_monitor.py` afirma que a CPU alcança
   `HALT`, que o ponteiro de pilha foi inicializado e que o byte de
   assinatura foi gravado na SRAM.

## Carregamento do binário

`load_binary(data, base_address=0x0000)` armazena os bytes brutos da imagem
`.bin` em `base_address` na memória emulada de 64 KiB e aponta o contador de
programa para lá, de modo que a execução começa no ponto de entrada do
monitor.

## Referência da API pública

Classe `OpenDGP80Emulator` (em `tests/odgp80_emu.py`):

- `__init__(max_steps=DEFAULT_MAX_STEPS)`: cria um `Z80Machine`, instala os
  callbacks de entrada/saída de I/O e reseta as listas de captura de I/O.
- `load_binary(data, base_address=0x0000)`: carrega uma imagem binária na
  memória e define `pc`.
- `run() -> int`: define `ticks_to_stop` como `max_steps` e executa
  `Z80Machine.run()`, retornando a máscara de eventos.
- `halted (propriedade)`: se a CPU está no estado HALT.
- `pc (propriedade)`: valor atual do contador de programa.
- `sp (propriedade)`: valor atual do ponteiro de pilha.
- `read_memory(address) -> int`: lê um byte da memória emulada.
- `write_memory(address, value)`: grava um byte na memória emulada.
- `io_reads`: lista de portas de entrada lidas (capturadas pelo callback de
  entrada).
- `io_writes`: lista de pares `(porta, valor)` de saída (capturados pelo
  callback de saída).

Hooks de I/O:
- `_on_input(port) -> int`: registra a porta e retorna `0xFF` (barramento
  aberto).
- `_on_output(port, value)`: registra o par `(porta, valor)`.

Limites de ciclo / passo:
- `max_steps` mapeia para `Z80Machine.ticks_to_stop` (um limite de ticks, 0
  = sem limite). Quando o limite é atingido, `run()` retorna com o evento
  `_TICKS_LIMIT_HIT` definido, impedindo execução desenfreada.

## Como escrever novos casos de teste

1. Adicione um novo arquivo `tests/test_*.py`.
2. Importe `OpenDGP80Emulator` (e `DEFAULT_MAX_STEPS`) de `odgp80_emu`.
3. Opcionalmente use uma `pytest.fixture` para construir o emulador.
4. Carregue o binário compilado (`build/odgp80.bin`) ou injete instruções
   brutas com `machine.set_memory_block()`.
5. Chame `emulator.run()` e afirme sobre `halted`, `pc`, `sp`, memória e
   I/O capturado.
6. Execute a suíte com `make test` (ou `python -m pytest`).

Regra de documentação: toda alteração em `tests/*.py` deve ser refletida aqui
e em `doc/python_tester-pt_BR.md`.