# Tarefa: Bootstrap do Harness de Engenharia - OpenDGP-80

Atue como um engenheiro de software embarcado sênior. O repositório atual está vazio (apenas inicializado com Git). Seu objetivo é construir o **harness mínimo verificável** para o desenvolvimento do firmware/monitor em Assembly Z80 do microcomputador **OpenDGP-80** antes de qualquer implementação funcional.

## 1. Contexto do Sistema Alvo
- **Plataforma:** OpenDGP-80 (modernização e recuperação histórica do kit didático DGP-80).
- **Hardware:** CPU Z80, EEPROM (ROM), SRAM, I/O mapeado em portas, PPI 82C55 (teclado matricial hexadecimal e 6 displays de 7 segmentos), USART 82C51 e três conectores de expansão (main, paralelo e serial).
- **Documentação do Hardware:** a documentação do hardware se encontra em `reference/README.md` e o comparativo entre este projeto OpenDGP (2026) e o original DGP-80 (1987) está no arquivo `reference/COMPATIBILITY.md`.
- **Licença do Programa Montitor (Firmware):** A licença do firmware está no arquivo `LICENSE`.
- **Toolchain de Build:** `z80asm` orquestrado via `Makefile` gerando binários `.bin`.
- **Ambiente de Verificação (Headless):** Python 3, pacote emulador `z80`, executor de testes `pytest` e linter/formatador `ruff`. Sempre use o `.venv`.

## 2. Descoberta e Validação do Ambiente (Passo Obrigatório)
Antes de gerar os arquivos, execute comandos de leitura no terminal para verificar:
1. Se `z80asm` está instalado e quais são suas flags de entrada/saída (`z80asm --help` ou `-h`). Se não tiver instalado, instale com `sudo apt install z80asm`.
2. Qual versão do Python 3 está ativa e reporte.
3. Inicialize um ambiente com `.venv`.
4. Verifique se os pacotes `z80`, `pytest` e `ruff` estão instalados no ambiente atual (`.venv`). Se não, os instale.
5. A assinatura real da API do pacote Python `z80` instalado (inspecionando os métodos da classe da CPU/máquina, leitura/escrita de memória e callbacks de I/O via `python3 -c "import z80; help(z80)"`), para que o código gerado não contenha chamadas inventadas.

## 3. Artefatos a Serem Criados
Após validar o ambiente, gere a seguinte estrutura mínima:

1. **`AGENTS.md`** (na raiz):
   - Contexto arquitetural do OpenDGP-80.
   - Comandos canônicos de verificação (`make build`, `make test`, `make lint`).
   - Convenções de diretórios (`src/`, `tests/`, `build/`, `doc/`, `prompts/`, `reference/`):
      - `src/`: Código-fonte do Programa Monitor (assembly Z80);
      - `tests/`: Scripts Python para teste do Programa Monitor (tester e fixtures);
      - `build/`: Binário gerado a partir do Código-fonte do Programa Monitor;
      - `doc/`: Documentações de código (tanto do Programa Monitor como dos scripts de teste);
      - `prompts/`: Prompts, specs e tasks do projeto para agentes de IA;
      - `reference/`: Documentação de referência preexistente do projeto.
   - Convenções de código: 
      - Todos arquivos com extensões que coincidam com as indicadas em "3.2. Cabeçalhos dos arquivos" devem ter os cabeçalhos indicados mantidos entre as alterações.   
      - Idiomas: código, rótulos, variáveis, stringdocs e comentários de código em Inglês (chats no agente em Português/Brasil).
   - **Regra de Documentação:** Toda nova rotina/módulo em `src/*.asm` deve ser documentada em `doc/asm_reference.md`, e toda alteração no tester ou fixtures em `tests/*.py` deve ser refletida em `doc/python_tester.md`, todas em Inglês. Devem existir as traduções para Português/Brasil dos arquivos `doc/asm_reference.md` e `doc/python_tester.md`, respectivamente chamados de `doc/asm_reference-pt_BR.md` e `doc/python_tester-pt_BR.md`. Veja item "3.1. Documentação Técnica no diretório `doc/`" para mais informações sobre estes arquivos.
   - **Regra de Fechamento:** Nunca concluir uma tarefa sem `make test` e `make lint` retornando saída limpa (exit code `0`).

2. **`.clinerules`** (na raiz):
   - Arquivo enxuto instruindo o Cline a seguir `@AGENTS.md`.

3. **`.gitignore`**:
   - Ignorar `build/`, artefatos intermediários do assembler (`*.bin`, `*.lis`, `*.sym`), `.venv/`, `__pycache__/`, `.pytest_cache/` e `.ruff_cache/`.

4. **`pyproject.toml` e `requirements.txt`:**
   - **`pyproject.toml`**: Declarar os metadados do projeto, configurações do `pytest` (`testpaths = ["tests"]`) e do `ruff`, especificando as **versões mínimas** compatíveis das dependências (`z80`, `pytest` e `ruff` com operador `>=`).
   - **`requirements.txt`**: Gerar ou fixar as **versões exatas** (`==`) instaladas no ambiente atual (obtidas via `pip freeze` ou inspeção do ambiente para `z80`, `pytest`, `ruff` e suas subdependências) para garantir reprodutibilidade determinística.

5. **`Makefile`**:
   - **`setup`**: Instala as dependências exatas do ambiente (`$(PYTHON) -m pip install -r requirements.txt`) e valida o pacote em modo editável se aplicável.
   - **`build`**: Compila `src/odgp80.asm` para `build/odgp80.bin` usando `z80asm`.
   - **`test`**: Depende de `build` e executa `$(PYTHON) -m pytest`.
   - **`lint`**: Executa `$(PYTHON) -m ruff check` e `$(PYTHON) -m ruff format --check`.
   - **`clean`**: Remove `build/` e os diretórios de cache (`.pytest_cache`, `.ruff_cache`).

6. **Pipeline Mínimo de Ponta a Ponta (Smoke Test):**
   - `src/odgp80.asm`: Código Z80 mínimo que inicializa o Stack Pointer, escreve um byte de assinatura na SRAM e executa `HALT`.
   - `tests/odgp80_emu.py`: Wrapper do emulador headless `z80` adaptado exatamente à API descoberta no Passo 2, com proteção contra loop infinito (`max_steps`) e captura de portas de I/O.
   - `tests/test_monitor.py`: Teste `pytest` que valida a execução do binário compilado.

### 3.1. Documentação Técnica no diretório `doc/`
   - **`doc/asm_reference.md`**: Documentação dos arquivos `.asm` em `src/`. Deve conter:
     - Visão geral da arquitetura do firmware e organização dos arquivos fonte.
     - Tabela de mapa de memória (EEPROM, SRAM, área de pilha) e portas de I/O (82C55, 82C51, teclado, displays, expansões) - iniciada com os valores do bootstrap e placeholders marcados como `[TBD]` para preenchimento posterior.
     - Catálogo de sub-rotinas (nome, endereço/rótulo, parâmetros de entrada, valores de retorno, registradores modificados e flags afetadas).
   - **`doc/python_tester.md`**: Documentação dos arquivos `.py` em `tests/`. Deve conter:
     - Arquitetura do ambiente de emulação headless e como o binário `.bin` é carregado.
     - Referência das classes, métodos públicos, hooks de I/O e tratamento de limites de ciclos (`max_steps`).
     - Guia de como escrever novos casos de teste em `tests/test_*.py` e executar a suíte via `pytest` / `make test`.
   - **Traduções**: devem existir as traduções para Português/Brasil dos arquivos `doc/asm_reference.md` e `doc/python_tester.md`, respectivamente `doc/asm_reference-pt_BR.md` e `doc/python_tester-pt_BR.md`.


### 3.2. Cabeçalhos dos arquivos
- Quaisquer arquivos gerados devem ter um cabeçalho que deve ser mantido em cada modificação, de acordo com os snippets abaixo:

Arquivos assembler (`.asm`,`.inc`):
```assembler
; ---------------------------------------------------------------------------
; OpenDGP-80
;
; Author: Robson Martins (2026)
;
; This project uses multiple open-source licenses:
; Hardware under CERN-OHL-P v2.0.
; Firmware under MIT.
; Documentation under CC BY 4.0.
; ---------------------------------------------------------------------------
; <filename>
```

Arquivos Python (`.py`), `Makefile`, (`.toml`), `.gitignore`, shell (`.sh`) e outros com comentário de linha iniciado com # (exceto Markdown `.md`, `.clinerules`):
```python
# ---------------------------------------------------------------------------
# OpenDGP-80
#
# Author: Robson Martins (2026)
#
# This project uses multiple open-source licenses:
# Hardware under CERN-OHL-P v2.0.
# Firmware under MIT.
# Documentation under CC BY 4.0.
# ---------------------------------------------------------------------------
# <filename>
```

## 4. Critério de Aceite
Rode `make test` e `make lint`. Verifique se `doc/asm_reference.md` e `doc/python_tester.md` descrevem fielmente os arquivos criados em `src/` e `tests/`. Verifique se as traduções desses arquivos foram criadas corretamente. Só considere o bootstrap concluído quando `make test` e `make lint` retornarem código de saída `0` sem avisos ou erros.