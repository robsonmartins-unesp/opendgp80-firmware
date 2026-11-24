# OpenDGP-80 - Firmware

[hdw-lic-shield]: https://img.shields.io/badge/Hardware%20License-CERN--OHL--P%20v2.0-blue.svg
[hdw-lic-url]: https://spdx.org/licenses/CERN-OHL-P-2.0.html
[frw-lic-shield]: https://img.shields.io/badge/Firmware%20License-MIT-yellow.svg
[frw-lic-url]: https://opensource.org/licenses/MIT
[doc-lic-shield]: https://img.shields.io/badge/Docs%20License-CC%20BY%204.0-orange.svg
[doc-lic-url]: https://creativecommons.org/licenses/by/4.0/

[contact-site-shield]: https://img.shields.io/badge/Home%20Page-robsonmartins.com-green?style=plastic
[contact-site-url]: https://www.robsonmartins.com
[contact-linkedin-shield]: https://img.shields.io/badge/LinkedIn-robsonmartins-blue?style=plastic
[contact-linkedin-url]: https://www.linkedin.com/in/robsonmartins/
[contact-lattes-shield]: https://img.shields.io/badge/Lattes-4405386317418110-purple?style=plastic
[contact-lattes-url]: https://lattes.cnpq.br/4405386317418110


[![FMW][frw-lic-shield]][frw-lic-url]

---

## <img src="https://cdnjs.cloudflare.com/ajax/libs/twemoji/14.0.2/svg/1f1e7-1f1f7.svg" width="24" style="margin-right:8px"/> Português

Este diretório contém o código-fonte em Assembly Z80 do Programa Monitor do **OpenDGP-80** e os arquivos necessários para gerar o binário da ROM/EEPROM do microcomputador.

### Licença

O código-fonte do firmware do **OpenDGP-80** está sob a licença **MIT**. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.

Note que este firmware é baseado no original da Digiplan obtido por meio de engenharia reversa, que pode ter outra forma de licenciamento.

---

### Requisitos e Ferramentas

Para compilar o firmware, você precisará de:

* **GNU Make**: Utilitário para automação de compilação.
* **z80asm**: Assembler Z80 usado pelo `Makefile`.
* **Python 3** com suporte a `venv`: Necessário para os testes headless e a verificação de estilo.

#### IDE Recomendada

* **Visual Studio Code** com a extensão **Z80 Macro-Assembler** (para destaque de sintaxe e autocomplete).

---

### Compilação, Testes e Verificação

Abra o terminal na raiz deste repositório e crie o ambiente Python uma única vez:

```bash
python3 -m venv .venv
make setup
```

Compile o firmware:

```bash
make build
```

O `Makefile` criará a pasta `build/` e gerará os seguintes arquivos:
* `build/odgp80.bin`: Imagem binária compilada (pronta para gravação na EEPROM).
* `build/odgp80.lst`: Arquivo de listagem com os endereços de memória, opcodes e código assembly original.

Execute a suíte de testes headless do emulador Z80. O comando também recompila o firmware e exibe o relatório de cobertura da ROM ao final:

```bash
make test
```

Verifique estilo, ordenação de imports e formatação dos arquivos Python:

```bash
make lint
```

Para limpar os arquivos gerados pela compilação e os caches de teste/lint:

```bash
make clean
```

---

### Configuração do Ambiente

#### GNU/Linux (Baseado em Debian)

Testado com **Ubuntu Linux 26.04 LTS**. Instale as ferramentas necessárias através do gerenciador de pacotes `apt`:

```bash
sudo apt update
sudo apt install build-essential python3 python3-venv z80asm
```

**Versões dos pacotes testados no Ubuntu 26.04 LTS:**
| Pacote | Versão |
| :--- | :--- |
| `z80asm` | `1.8-2build1` |

#### Microsoft Windows

Testado no **Microsoft Windows 11**. Recomendamos o seguinte ambiente:

1. **Terminal/Shell**: Instale o [Git for Windows 2.56.0](https://git-scm.com/install/windows) e utilize o terminal **Git Bash** ou um ambiente MSYS2.
2. **GNU Make**: Instale-o no ambiente escolhido; Git Bash, isoladamente, não garante a disponibilidade de `make`.
3. **Python 3**: Instale uma versão com suporte a `venv` e crie o ambiente `.venv` na raiz do repositório.
4. **Assembler Z80**: Instale `z80asm` e inclua seu diretório de binários no `PATH`.

**Configuração das variáveis de ambiente (PATH):**
Extraia/instale os programas e adicione os caminhos dos binários à variável `PATH` do sistema. Inclua, por exemplo, o diretório que contém `z80asm.exe`.

Após ajustar o `PATH`, abra o terminal na raiz do repositório e execute:

```bash
python -m venv .venv
make PYTHON=.venv/Scripts/python.exe setup
make PYTHON=.venv/Scripts/python.exe build
make PYTHON=.venv/Scripts/python.exe test
make PYTHON=.venv/Scripts/python.exe lint
```

---

## <img src="https://cdnjs.cloudflare.com/ajax/libs/twemoji/14.0.2/svg/1f1fa-1f1f8.svg" width="24" style="margin-right:8px"/> English

This directory contains the Z80 Assembly source code of the **OpenDGP-80** Monitor Program and the necessary files to build the microcomputer's ROM/EEPROM binary.

### License

The firmware source code of the **OpenDGP-80** is released under the **MIT License**. See the [LICENSE](LICENSE) file for full details.

Note that this firmware is based on the original Digiplan firmware obtained through reverse engineering, which may have a different licensing.

---

### Requirements and Tools

To build the firmware, you will need:

* **GNU Make**: Build automation utility.
* **z80asm**: Z80 assembler used by the `Makefile`.
* **Python 3** with `venv` support: Required for headless tests and style checks.

#### Recommended IDE

* **Visual Studio Code** with the **Z80 Macro-Assembler** extension (for syntax highlighting and code completion).

---

### Build, Test, and Verification Instructions

Open a terminal at the repository root and create the Python environment once:

```bash
python3 -m venv .venv
make setup
```

Build the firmware:

```bash
make build
```

The `Makefile` will create the `build/` directory and output the following files:
* `build/odgp80.bin`: Compiled raw binary image (ready to burn into EEPROM).
* `build/odgp80.lst`: Listing file containing memory addresses, opcodes, and original assembly code.

Run the headless Z80 emulator test suite. This command also rebuilds the firmware and prints the ROM coverage report at the end:

```bash
make test
```

Check Python style, import sorting, and formatting:

```bash
make lint
```

To clean up generated build artifacts and test/lint caches:

```bash
make clean
```

---

### Environment Setup

#### GNU/Linux (Debian based)

Tested on **Ubuntu Linux 26.04 LTS**. Install the required tools using the `apt` package manager:

```bash
sudo apt update
sudo apt install build-essential python3 python3-venv z80asm
```

**Package versions tested on Ubuntu 26.04 LTS:**
| Package | Version |
| :--- | :--- |
| `z80asm` | `1.8-2build1` |

#### Microsoft Windows

Tested on **Microsoft Windows 11**. We recommend the following setup:

1. **Terminal/Shell**: Install [Git for Windows 2.56.0](https://git-scm.com/install/windows) and use **Git Bash** or an MSYS2 environment.
2. **GNU Make**: Install it in the selected environment; Git Bash alone does not guarantee that `make` is available.
3. **Python 3**: Install a version with `venv` support and create `.venv` at the repository root.
4. **Z80 Assembler**: Install `z80asm` and add its binary directory to `PATH`.

**Configuring Environment Variables (PATH):**
Extract/install the tools and add their binary directory paths to your System Environment `PATH`. Include, for example, the directory containing `z80asm.exe`.

After setting up `PATH`, open a terminal at the repository root and run:

```bash
python -m venv .venv
make PYTHON=.venv/Scripts/python.exe setup
make PYTHON=.venv/Scripts/python.exe build
make PYTHON=.venv/Scripts/python.exe test
make PYTHON=.venv/Scripts/python.exe lint
```

---

## OpenDGP-80 Main Project / Projeto Principal OpenDGP-80

Open-Source Reproduction and Preservation of the DGP-80 Educational Microcomputer / Reprodução Open-Source e Preservação do Microcomputador Didático DGP-80.

The main project can be found at / O projeto principal pode ser acessado em: [OpenDGP-80](https://github.com/robsonsmartins/OpenDGP-80).


### Contact / Contato

[![Home Page][contact-site-shield]][contact-site-url] [![LinkedIn][contact-linkedin-shield]][contact-linkedin-url] [![Lattes][contact-lattes-shield]][contact-lattes-url]

This work is licensed under / Este trabalho está licenciado sob:
[Creative Commons Attribution 4.0 International License][doc-lic-url].

<a href="https://spdx.org/licenses/CERN-OHL-P-2.0.html"><img src="https://resources.oshwa.org/files/assets/oshw-logo-filled-color.png" alt="CERB-OHL-P v2.0" height="51"></a>&nbsp;
<a href="https://opensource.org/licenses/MIT"><img src="https://brand.mit.edu/sites/default/files/styles/tile_narrow/public/2023-08/logo-colors-BG-mit-red.png?itok=Dk9W1mWh" alt="MIT" height="31"></a>&nbsp;
<a href="https://creativecommons.org/licenses/by/4.0/"><img src="https://licensebuttons.net/l/by/4.0/88x31.png" alt="CC BY 4.0"></a>&nbsp;