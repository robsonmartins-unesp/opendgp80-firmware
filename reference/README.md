# MANUAL DO USUÁRIO MICROCOMPUTADOR OpenDGP-80

Este manual faz parte do projeto OpenDGP-80, uma reprodução open-source e projeto de preservação do microcomputador didático DGP-80 original. Cópias desta documentação, bem como os projetos de hardware e firmware, podem ser obtidas livremente através do repositório oficial do projeto.

**Aviso Legal**: 

O OpenDGP-80 é um projeto independente de preservação histórica e para fins educacionais, não possuindo nenhum vínculo com a Digiplan, SENAI ou CEFET. Os contribuidores do projeto OpenDGP-80 não assumem nenhuma responsabilidade por reclamações, danos ou outras responsabilidades pelo uso inadequado do aparelho, sendo o software e o hardware fornecidos "como estão" (AS IS), sem garantias de qualquer tipo.

Algumas marcas mencionadas aqui são registradas e são propriedade de seus respectivos detentores/fabricantes.

Os mesmos [Termos e Condições](https://www.robsonmartins.com/content/policy/terms.php) e [Política de Privacidade](https://www.robsonmartins.com/content/policy/privacy.php) da [Página Pessoal de Robson Martins](https://www.robsonmartins.com) se aplicam aqui.

A documentação gerada para este projeto foi baseada na documentação original do DGP-80, porém adaptada para a atualidade, com fins de retrocomputação educacional, e pode ser compartilhada e adaptada para qualquer propósito, sob os termos da licença Creative Commons Attribution (CC BY) 4.0 International. O hardware é licenciado sob a CERN-OHL-P v2.0, e o firmware/software sob a Licença [MIT](LICENSE). Os materiais históricos originais de referência (como este manual em sua forma original, impressa ou digitalizada) não são cobertos por estas licenças e permanecem como propriedade intelectual de seus respectivos detentores.

**Aviso Legal original da Digiplan (1987)**:

> A cópia adicional deste manual pode ser obtida no Departamento de Literatura da DIGIPLAN, Av. Linneu de Moura nº 2050, CxP. 224, 12200 - SÃO JOSÉ DOS CAMPOS - SÃO PAULO.
> 
> A DIGIPLAN não assume nenhuma responsabilidade pelo uso inadequado do aparelho. Nenhuma parte deste documento pode ser copiado ou reproduzido de qualquer forma a não ser sob forma escrita de consentimento da DIGIPLAN.
>
> **DIGIPLAN IND & COM LTDA.**
> <br>Av. Linneu de Moura, 2050 - CP. 224 - Fone (012) 323-3290 - CEP 12200 - SÃO JOSÉ DOS CAMPOS - SP

O arquivo [COMPATIBILITY](COMPATIBILITY.md) descreve tecnicamente as compatibilidades, diferenças e avanços tecnológicos do projeto OpenDGP-80 em relação ao kit DGP-80 original.

## CONTEÚDO

- CAPÍTULO 1
  - [Informações Gerais](#capítulo-1---informações-gerais)
- CAPÍTULO 2
  - [Características Técnicas](#capítulo-2---características-técnicas)
- CAPÍTULO 3
  - [Descrição de Comandos](#capítulo-3---descrição-de-comandos)
    - [3.1. Introdução](#31-introdução)
    - [3.2. Comandos do Monitor](#32-comandos-do-monitor)
- CAPÍTULO 4
  - [Hardware do OpenDGP-80](#capítulo-4---hardware-do-opendgp-80)
    - [4.1. Diagrama de Blocos do Sistema](#41-diagrama-de-blocos-do-sistema)
    - [4.2. Disposição dos Componentes Principais na Placa](#42-disposição-dos-componentes-principais-na-placa)
    - [4.3. Esquema Elétrico](#43-esquema-elétrico)
    - [4.4. Instalação da Fonte de Alimentação](#44-instalação-da-fonte-de-alimentação)
    - [4.5. Tabela dos Pinos para Expansão de Vias](#45-tabela-dos-pinos-para-expansão-de-vias)
- CAPÍTULO 5
  - [Software do OpenDGP-80](#capítulo-5---software-do-opendgp-80)
    - [5.1. Endereçamento](#51-endereçamento)
    - [5.2. Mapas de Memória](#52-mapas-de-memória)
    - [5.3. Acesso às Interfaces](#53-acesso-às-interfaces)
    - [5.4. Uso de Interrupção](#54-uso-de-interrupção)
    - [5.5. Uso do Teclado](#55-uso-do-teclado)
    - [5.6. Uso dos Displays](#56-uso-dos-displays)
    - [5.7. Rotina de Tempo](#57-rotina-de-tempo)
- CAPÍTULO 6
  - [Placas Opcionais para Experiências](#capítulo-6---placas-opcionais-para-experiências)
    - [6.1. OpenDGP - E55](#61-opendgp---e55)
    - [6.2. OpenDGP - E51](#62-opendgp---e51)
    - [6.3. OpenDGP - E51-USB](#63-opendgp---e51-usb)
    - [6.4. OpenDGP - GEP32A](#64-opendgp---gep32a)
    - [6.5. OpenDGP - E50](#65-opendgp---e50)

## CAPÍTULO 1 - INFORMAÇÕES GERAIS

O Sistema de Desenvolvimento OpenDGP-80 contém, em um único circuito impresso, um sistema completo baseado no microprocessador Z80A, com recursos que permitem ao usuário introduzir, verificar e executar programas educacionais, bem como programas aplicativos para comunicação serial e paralela.

O OpenDGP-80 possui conectores que permitem a expansão dos recursos de hardware, de acordo com as necessidades do usuário; dessa forma, as aplicações desse equipamento são praticamente ilimitadas.

Este manual fornece as informações necessárias para que o usuário possa operar o OpenDGP-80, bem como conhecer o hardware do mesmo, de maneira que possa interligá-lo ao seu próprio sistema. Fazem parte desse manual:

* Características Técnicas;
* Descrição de Comandos;
* Apresentação do Hardware;
* Esquema Completo;
* Programa Monitor;
* Placas Opcionais para Experiências.

## CAPÍTULO 2 - CARACTERÍSTICAS TÉCNICAS

* **Microprocessador:**
  * Z80A (CMOS: Z84C00)
  * Ciclo de Máquina: 279 ns
  * Cristal de 3,58 MHz

* **Memória:**
  * EEPROM: 8 k bytes
  * RAM: 32 k bytes
  * (Expansão até 64 k bytes)

* **Entrada e Saída:**
  * Paralela: 24 linhas c/ 82C55
  * Serial: USART 82C51

* **Interrupção:**
  * Não Mascarável: pino /NMI do Z80A
  * Mascarável: pino /INT do Z80A

* **Recursos de Software:**
  * Inserção de dados em RAM
  * Verificação de valores de memória
  * Substituição de valores em RAM
  * Verificação de valores de registros
  * Execução de programas do usuário

* **Alimentação:**
  * Fonte regulada de +5V &plusmn;5% - 800mA

## CAPÍTULO 3 - DESCRIÇÃO DE COMANDOS

### 3.1. Introdução

A comunicação entre usuário e o OpenDGP-80 é feita através de comandos inseridos via teclado e mensagens mostradas nos displays. Toda a operação do equipamento está subordinada ao Programa Monitor, contido em EEPROM. Tal programa é inicializado quando o equipamento é ligado, ou quando a tecla `RESET` é pressionada. Nos displays aparece a mensagem "DGP-80" e o equipamento está pronto para receber comandos.

<img src="images/fig01.png" alt="Figura 1">

*Fig. 1 - Teclado do OpenDGP-80*

O teclado do OpenDGP-80 é composto de 17 teclas, sendo uma de `RESET` (reinicialização) e 16 teclas hexadecimais (`0` a `F`). Todas as teclas possuem dupla função, sendo que a função da tecla num determinado instante está subordinada ao estado atual do monitor, e do que o mesmo espera como entrada.

<img src="images/fig02.png" alt="Figura 2">

*Fig. 2 - Displays do OpenDGP-80*

Existem dois grupos de displays no OpenDGP-80: à esquerda estão colocados os displays de endereço (4 dígitos); à direita, os displays de dado (2 dígitos). Além de endereço e dado, em hexadecimal, estes displays apresentam mensagens ao operador.

### 3.2. Comandos do Monitor

A seguir, são descritos os comandos disponíveis. Essa descrição é feita de forma pormenorizada. Ao fim desse capítulo, o usuário terá visto todos os comandos, de maneira exemplificada.

#### 3.2.1. Comando INS (Inserção)

**Formato:** `INS <endereço> <dado>... <dado>`

Este comando permite inserir um ou mais valores hexadecimais na memória RAM. Depois de pressionada a tecla `INS`, os displays são apagados, e o monitor aguarda que seja digitado o endereço inicial de inserção (4 dígitos). Este é mostrado nos displays de endereço e deve-se então digitar os dados seqüencialmente. A cada dois dígitos, mostrados nos displays de dado, o endereço de inserção é automaticamente incrementado. Para terminar esse comando, deve-se pressionar a tecla `RESET`.

Como exemplo, experimente inserir o programa a seguir; este programa zera cinco posições consecutivas da memória, a partir de `2200H`. Na primeira coluna estão os endereços de inserção; na segunda, os dados a inserir; na terceira, o programa em Assembly. Lembre-se: deve-se digitar apenas o endereço inicial e, a seguir, os dados em seqüência. Para finalizar, pressione `RESET`.

| END | DADOS | PROGRAMA |
| :--- | :--- | :--- |
| 2000 | 21 00 22 | LD HL, 2200H |
| 2003 | 06 05 | LD B, 5 |
| 2005 | 36 00 | L1: LD (HL), 0 |
| 2007 | 23 | INC HL |
| 2008 | 05 | DEC B |
| 2009 | C2 05 20 | JP NZ, L1 |
| 200C | F7 | RST 30H |

Mantenha este programa na memória: ele será usado em seguida.

#### 3.2.2. Comando DSP (Display)

**Formato:** `DSP <endereço> INC... INC... DEC.`

O comando `DSP` mostra o conteúdo da posição de memória dada pelo endereço. Depois de pressionar-se a tecla `DSP`, os displays são apagados, e o monitor aguarda a digitação do endereço desejado. Quando o endereço é inserido, é mostrado nos displays de dado o conteúdo da posição de memória relativa ao endereço. Posições anteriores da memória podem ser vistas pressionando-se `DEC` (decremento); de maneira análoga, usa-se `INC` (incremento) para posições posteriores. Se for pressionada outra tecla de comando, o monitor sai do comando `DSP` e inicia a execução de outro comando.

Por exemplo, confira o programa anteriormente inserido:

| COMANDO DIGITADO | DISPLAYS DE ENDEREÇO | DISPLAYS DE DADOS |
| :--- | :--- | :--- |
| DSP 2000 | 2000 | 21 |
| INC | 2001 | 00 |
| INC | 2002 | 22 |
| INC | 2003 | 06 |
| etc | | |

#### 3.2.3. Comando SUB (Substituição)

**Formato:** `SUB <endereço> <dado> dado`

Comando que permite verificar e alterar o conteúdo de uma posição de memória. Ao pressionar-se `SUB`, os displays são apagados, e deve-se digitar o endereço desejado. É mostrado, então, o conteúdo dessa posição; digita-se, então, o novo conteúdo, sendo feita a substituição. Após a substituição, o equipamento fica aguardando novo comando. Se não houver necessidade de substituição, deve-se pressionar `RESET` para sair do comando `SUB`.

Por exemplo, substitua o conteúdo da posição `2200H` por `25H`.

| COMANDO DIGITADO | DISPLAYS DE ENDEREÇO | DISPLAYS DE DADOS |
| :--- | :--- | :--- |
| SUB 2002 | 2002 | 22 |
| 25 | 2002 | 25 |

Use novamente o comando `SUB` para colocar na posição `2002H` o antigo conteúdo:

| COMANDO DIGITADO | DISPLAYS DE ENDEREÇO | DISPLAYS DE DADOS |
| :--- | :--- | :--- |
| SUB 2002 | 2002 | 25 |
| 22 | 2002 | 22 |

#### 3.2.4. Comando EXEC (Execução)

**Formato:** `EXEC <endereço> EXEC`

Este comando faz com que o programa inserido pelo usuário seja executado pelo OpenDGP-80. Em outras palavras, o controle do sistema deixa de ser feito pelo Programa Monitor, sendo então feito pelo programa do usuário. É importante, porém, que ao final da execução desse programa haja um retorno ao Monitor, de forma que os resultados obtidos possam ser analisados. Isto é possível pela colocação, ao final do programa do usuário, da instrução `RST 30H` (Código: `F7H`). A volta ao Monitor faz com que sejam mostrados nos displays o conteúdo do Contador de Programa e dos Flags (displays de endereço e dado, respectivamente). Nessa situação, o equipamento já está pronto a receber novos comandos.

Para executar o programa do usuário, deve-se inicialmente pressionar a tecla `EXEC`; a seguir, digita-se o endereço inicial de execução (4 dígitos) e novamente `EXEC`. Os displays são apagados e inicia-se a execução do programa. Ao final deste, quando for encontrado o `RST 30H` (`F7H`), são salvos os conteúdos dos registros, e nos displays são mostrados o conteúdo de `PC` e dos Flags.

Como exemplo, execute o programa inserido anteriormente:

`EXEC 2000 EXEC`

Observe que nos displays de endereço aparece o último conteúdo de `PC` (`200CH`) e nos displays de dados aparece o conteúdo dos Flags.

#### 3.2.5. Execução de Programas por Partes

Quando um programa apresenta erros na sua elaboração, os resultados obtidos não são os esperados. Dessa forma, deve-se procurar o erro e corrigi-lo. Em programas complexos, essa procura pode ser trabalhosa, tendo-se apenas os resultados obtidos para analisar. Existe, então, o recurso de executar apenas parte do programa, o que permite analisar resultados intermediários e detetar mais facilmente possíveis erros.

Para tanto, o formato do comando `EXEC` fica:

`EXEC <end inicial> <end. de parada> EXEC`

Por exemplo, o programa inserido poderia ser executado apenas até a terceira instrução (end. de parada: `2007H`):

`EXEC 2000 2007 EXEC`

Após a execução do comando acima, o equipamento fica apto a receber novos comandos.

Certos programas apresentam decisões em sua execução, o que implica em dois "caminhos" distintos de execução:

<img src="images/fig03.png" alt="Figura 3">

*Fig. 3 - Decisão no software de usuário*

A execução por partes de um programa desse tipo deve prever dois endereços, um no caminho 1 e outro no caminho 2. O comando `EXEC` fica assim:

`EXEC <end. inicial> <end. parada 1> <end. parada 2> EXEC`

#### 3.2.6. Comando XRG (Examinar Registros)

**Formato:** `XRG <registro> <dado>`

Este comando permite examinar o conteúdo dos registros do Z80A e, se for o caso, modificá-lo. Deve-se pressionar a tecla `XRG` e, em seguida, a tecla correspondente ao registro desejado. Para os registros `A`, `B`, `C`, `D`, `E` e `F` (Flags) é mostrado nos displays de endereço sua identificação e nos displays de dados seu conteúdo. Para alterar seu conteúdo, basta digitar o novo valor. Para os registros `HL`, `IX`, `IY`, `IR` (Interrupção/Refresh), `PC` e `SP`, o procedimento é análogo; porém, como são registros de 16 bits, seu conteúdo é mostrado nos displays de endereço, e sua identificação nos displays de dados.

| REGISTRO | IDENTIFICAÇÃO |
| :--- | :--- |
| HL | <img src="images/hl.png" alt="HL" height="20"> |
| IX | <img src="images/ix.png" alt="IX" height="20"> |
| IY | <img src="images/iy.png" alt="IY" height="20"> |
| IR | <img src="images/ir.png" alt="IR" height="20"> |
| PC | <img src="images/pc.png" alt="PC" height="20"> |
| SP | <img src="images/sp.png" alt="SP" height="20"> |

**Obs.:** Os registros `PC` e `SP` não são alteráveis com o comando `XRG`; assim, após mostrar seu conteúdo, o OpenDGP-80 fica pronto a receber novo comando.

#### 3.2.7. Comando XRG' (Examinar Registros Secundários)

**Formato:** `XRG' <registro>`

Este comando possibilita verificar o conteúdo da rede de registros secundários (`A'`, `B'`, `C'`, `D'`, `E'`, `F'`, `H'`, `L'`). Pressiona-se `XRG'` e, em seguida, a tecla correspondente ao registro desejado (teclas `A` até `F` e tecla correspondente a `HL`). De forma análoga a `XRG`, seu conteúdo é mostrado nos displays, e pode ser alterado.

#### 3.2.8. Comando IN (INPUT PORT)

**Formato:** `IN <port>`

Este comando mostra nos displays o valor presente em um determinado port de entrada. Ao ser pressionada a tecla `IN`, nos displays de endereço é mostrada a letra "P", indicando que o equipamento aguarda o endereço do port desejado (dois dígitos). Após a digitação desse endereço, que aparece nos displays de endereço, o equipamento mostra nos displays de dados o valor presente nesse port, e fica pronto a receber novo comando.

#### 3.2.9. Comando OUT (OUTPUT PORT)

**Formato:** `OUT <port> <dado>`

Este comando permite alterar o conteúdo de um determinado port de saída. De forma análoga ao comando `IN`, deve-se fornecer o endereço do port desejado e, a seguir, digita-se o dado a ser enviado a esse port.

Esse valor é mostrado nos displays de dados, enviado ao port de saída selecionado e o equipamento aguarda novo comando.

## CAPÍTULO 4 - HARDWARE DO OpenDGP-80

### 4.1. Diagrama de Blocos do Sistema

<img src="images/fig04.png" alt="Figura 4">

*Fig. 4 - Diagrama de Blocos do OpenDGP-80*

No diagrama, temos os seguintes blocos:

a) CPU - é a Unidade Central de Processamento, representada pelo Z80A; associado a este temos o Gerador de Clock e Circuito de Reset.

b) ROM - memória de apenas leitura, na qual está armazenado o Programa Monitor. É utilizada uma EEPROM 28C64.

c) RAM - memória de leitura e escrita, utilizada para o armazenamento do programa do usuário e de variáveis do Programa Monitor. No OpenDGP-80, usa-se uma RAM 62256.

d) Varredura de Display - responsável pela apresentação de caracteres nos displays; o integrado 74HCT374 seleciona em que display será apresentado o valor enviado pelo integrado 74HCT373.

e) Leitura de Teclado - os contatos do teclado, dispostos numa matriz 2 x 8, são lidos por meio do integrado 74HCT244, a partir da mesma varredura gerada para os displays.

f) Decodificador de Memória - utilizando-se um integrado 74HCT138, são gerados os sinais de seleção de memória: cinco deles selecionam ROM e RAM, estando os demais disponíveis para o usuário. Além disso, um 74HCT08 serve para unir os sinais de seleção /MMS1 a /MMS4 para acessar 4 blocos de 8 kbyte, ou seja, toda a memória RAM (32 kbyte). Ainda, um 74HCT00 gera o sinal /WE para a EEPROM, de modo a possibilitar a escrita somente para o bloco superior (acima de `0FFFH`), protegendo assim a área do Programa Monitor contra regravação acidental.

g) Decodificador de I/O - gera sinais de seleção para dispositivos de entrada e saída, usando-se outro integrado 74HCT138; cinco desses sinais são conectados a dispositivos do OpenDGP-80, enquanto que os demais estão disponíveis para o usuário.

h) Interface Paralela - dispositivo com 24 linhas para entrada/saída paralela; é representado pelo integrado 82C55.

i) Interface Serial - permite a comunicação serial; usa-se o integrado 82C51, (USART-Universal Synchronous/Asynchronous Receiver/Transmitter).

### 4.2. Disposição dos Componentes Principais na Placa.

[FIGURA]

*Fig. 5 - Disposição dos Componentes na Placa*

1. Cristal
2. Memória RAM
3. Memória EEPROM
4. Displays
5. CPU Z80
6. Alimentação +5 VDC
7. Conector de Expansão (`A`)
8. Conector de Expansão Paralela (`B`)
9. Conector de Expansão Série (`C`)
10. Teclado

### 4.3. Esquema Elétrico

<img src="images/fig06.png" alt="Figura 6">

*Fig. 6 - Diagrama Esquemático*

### 4.4. Instalação da Fonte de Alimentação

O kit de desenvolvimento OpenDGP-80 deve ser alimentado com tensão de 5 VDC &plusmn;5% - 800 mA.

A figura 7 ilustra como deve ser conectada a fonte no kit. Observe atentamente se a polaridade está correta.

<img src="images/fig07.png" alt="Figura 7">

*Fig. 7 - Conexão da Fonte de Alimentação*

### 4.5. Tabela dos Pinos para Expansão de Vias

**Conector A**
| Pino | Função | Pino | Função |
| :--- | :---   | :--- | :---   |
|  1   | A11    | 50   | +5V    |
|  2   | A12    | 49   | Terra  |
|  3   | A13    | 48   | A10    |
|  4   | A14    | 47   | A9     |
|  5   | A15    | 46   | A8     |
|  6   | CLK    | 45   | A7     |
|  7   | -o-    | 44   | A6     |
|  8   | /MMS6  | 43   | A5     |
|  9   | /MMS5  | 42   | A4     |
| 10   | -o-    | 41   | A3     |
| 11   | D7     | 40   | A2     |
| 12   | D6     | 39   | A1     |
| 13   | D5     | 38   | A0     |
| 14   | D4     | 37   | -o-    |
| 15   | D3     | 36   | RESET  |
| 16   | D2     | 35   | /M1    |
| 17   | D1     | 34   | /RESET |             
| 18   | D0     | 33   | /BUSRQ |             
| 19   | /NMI   | 32   | /WAIT  |            
| 20   | /HALT  | 31   | /BUSAK |          
| 21   | /MREQ  | 30   | /INT   |            
| 22   | /IORQ  | 29   | /WR    |             
| 23   | /RD    | 28   | /RFSH  |           
| 24   | /IOS4  | 27   | /MMS7  |           
| 25   | /IOS5  | 26   | /IOS3  |           

**Conector B**
| Pino | Função | Pino | Função |
| :--- | :---   | :--- | :---   |
|  1   | PA7    |  30  | +5V    |
|  2   | PA6    |  29  | Terra  |
|  3   | PA5    |  28  | -o-    |
|  4   | PA4    |  27  | -o-    |
|  5   | PA3    |  26  | PC7    |
|  6   | PA2    |  25  | PC6    |
|  7   | PA1    |  24  | PC5    |
|  8   | PA0    |  23  | PC4    |
|  9   | -o-    |  22  | PC3    |
| 10   | -o-    |  21  | PC2    |
| 11   | PB7    |  20  | PC1    |
| 12   | PB6    |  19  | PC0    |
| 13   | PB5    |  18  | PB0    |
| 14   | PB4    |  17  | PB1    |
| 15   | PB3    |  16  | PB2    |

**Conector C**
| Pino | Função  | Pino | Função |
| :--- | :---    | :--- | :---   |  
|  1   | +5V     |  30  | -o-    |
|  2   | Terra   |  29  | -o-    |
|  3   | RxD     |  28  | -o-    |
|  4   | /DTR    |  27  | -o-    |
|  5   | /RTS    |  26  | -o-    |
|  6   | /DSR    |  25  | -o-    |
|  7   | /RxC    |  24  | -o-    |
|  8   | /TxC    |  23  | -o-    |
|  9   | TxD     |  22  | -o-    |
| 10   | TxEMPTY |  21  | -o-    |
| 11   | /CTS    |  20  | -o-    |
| 12   | SYNDET  |  19  | -o-    |
| 13   | TxRDY   |  18  | -o-    |
| 14   | RxRDY   |  17  | -o-    |
| 15   | -o-     |  16  | -o-    |


<img src="images/fig08.png" alt="Figura 8">

*Fig. 8 - Tabela dos Pinos para Expansão de Vias*

## CAPÍTULO 5 - SOFTWARE DO OpenDGP-80

### 5.1. Endereçamento

Os decodificadores utilizados geram os sinais de seleção para os dispositivos do OpenDGP-80; existem sinais de seleção também para uso externo. A seguir estão tabelados esses sinais com sua respectiva faixa de endereço.

a) Decodificador de Memória

| SINAL | ENDEREÇOS | CONEXÃO |
| :--- | :--- | :--- |
| /MMS0 | 0000H a 1FFFH | EEPROM |
| /MMS1 | 2000H a 3FFFH | RAM |
| /MMS2 | 4000H a 5FFFH | RAM |
| /MMS3 | 6000H a 7FFFH | RAM |
| /MMS4 | 8000H a 9FFFH | RAM |
| /MMS5 | A000H a BFFFH | Livre |
| /MMS6 | C000H a DFFFH | Livre |
| /MMS7 | E000H a FFFFH | Livre |

b) Decodificador de I/O

| SINAL | ENDEREÇOS | CONEXÃO |
| :--- | :--- | :--- |
| /IOS0 | 00H a 0FH | Dado para display |
| /IOS1 | 10H a 1FH | Varredura de display e teclado |
| /IOS2 | 20H a 2FH | Leitura de teclado |
| /IOS3 | 30H a 3FH | Livre |
| /IOS4 | 40H a 4FH | Livre |
| /IOS5 | 50H a 5FH | Livre |
| /IOS6 | 60H a 6FH | 82C51 |
| /IOS7 | 70H a 7FH | 82C55 |

Endereços de I/O entre `80H` e `FFH` necessitam de hardware adicional para serem utilizados.

### 5.2. Mapas de Memória

a) Memória ROM

Dos 8 kbytes disponíveis da 28C64, aproximadamente 2 kbytes são ocupados pelo Programa Monitor. Os 6 k bytes restantes estão livres para o usuário. Desses, os últimos 4 kbytes podem ser regravados programaticamente.

<img src="images/fig09.png" alt="Figura 9">

*Fig. 9 - Mapa de Memória ROM*

b) Memória RAM

As posições entre `2780H` e `27FFH` da memória RAM são ocupadas pelas variáveis do Programa Monitor e pela Pilha (STACK). As demais posições estão livres para o usuário.

<img src="images/fig10.png" alt="Figura 10">

*Fig. 10 - Mapa de Memória RAM*

### 5.3. Acesso às Interfaces

a) Interface Paralela

Os endereços de acesso ao integrado 82C55 estão listados a seguir. Informações detalhadas sobre a operação podem ser obtidas consultando-se o datasheet.

| ENDEREÇO | ACESSO |
| :--- | :--- |
| 70H | PORT A |
| 71H | PORT B |
| 72H | PORT C |
| 73H | PORT DE CONTROLE |

b) Interface Serial

Os endereços utilizados para acesso ao integrado 82C51 estão listados a seguir. Sua operação está detalhada no datasheet.

| ENDEREÇO | ACESSO |
| :--- | :--- |
| 60H | PORT DE DADOS |
| 61H | PORT DE CONTROLE |

### 5.4. Uso de Interrupção

No OpenDGP-80 é possível a utilização das entradas de interrupção `/NMI` e `/INT`. Para uso de `/NMI`, o usuário deve colocar uma instrução de salto incondicional (`JP`) para o endereço inicial da rotina de interrupção nas posições `27E7H` a `27E9H`. Para uso de `/INT` em modo 1, esse salto deve ser colocado nas posições `27EAH` a `27ECH`. Para mais detalhes veja o datasheet.

### 5.5. Uso do Teclado

Durante a execução do programa do usuário, é possível a inserção de valores via teclado. Para tanto, podem ser utilizadas as seguintes rotinas:

**5.5.1. Rotina INKEY:** verifica se há tecla pressionada. Se houver, dá seu valor no acumulador; caso contrário, carrega o acumulador com `FFH`. Tal rotina inicia-se no endereço `06A2H`.

**5.5.2. Rotina GETKEY:** aguarda que uma tecla seja pressionada e dá seu valor no acumulador, mantendo a varredura dos displays. Esta rotina começa no endereço `070AH`.

### 5.6. Uso dos Displays

Pela configuração de hardware do OpenDGP-80, a apresentação de valores nos displays é feita por varredura, a cargo da CPU. Ao se iniciar a execução do programa do usuário, tal varredura é suspensa, e os displays permanecem apagados. Assim, quando for necessário apresentar valores e/ou mensagens nos displays, podem ser utilizadas as rotinas.

**5.6.1. Rotina ATDSP:** carrega valores contidos no buffer de displays para os displays, e faz varredura única. Esta rotina inicia-se no endereço `066BH`.

O buffer de displays é uma região da memória RAM, em cujas posições é possível definir o estado de cada um dos segmentos de cada display (0: acesso; 1: apagado). Este buffer está esquematizado a seguir:

| Endereço da RAM | Display Correspondente | Bits da Memória (7 6 5 4 3 2 1 0) |
| :--- | :---: | :--- |
| 27D0H | 1 | dp g f e d c b a |
| 27D1H | 2 | dp g f e d c b a |
| 27D2H | 3 | dp g f e d c b a |
| 27D3H | 4 | dp g f e d c b a |
| 27D4H | 5 | dp g f e d c b a |
| 27D5H | 6 | dp g f e d c b a |

<img src="images/fig11.png" alt="Figura 11">

*Fig. 11 - Posição dos Displays no OpenDGP-80*

Esta rotina é apropriada para apresentação de mensagens, bastando que, antes de chamá-la, sejam carregadas nas posições do buffer de displays os valores convenientes para apresentação dos símbolos desejados.

**5.6.2. Rotina DSPHL:** carrega o conteúdo de HL nos displays de endereço, sem alterar os displays de dado, e faz varredura única. Tal rotina inicia-se no endereço `068EH`.

**5.6.3. Rotina DSPAC:** carrega valor do acumulador nos displays de dado, sem alterar os displays de endereço, e faz varredura única. Esta rotina começa no endereço `0698H`.

**5.6.4. Importante:** o fato de tais rotinas fazerem varredura única implica na necessidade do usuário utilizá-las dentro de um loop do seu programa, para que consiga visualizar os displays acesos.

### 5.7. Rotina de Tempo

**5.7.1. Rotina TIME:** esta rotina gera um atraso de tempo de aproximadamente 100 milissegundos, mantendo a varredura dos displays. Seu endereço inicial é `071FH`.

## CAPÍTULO 6 - PLACAS OPCIONAIS PARA EXPERIÊNCIAS

### 6.1. OpenDGP - E55

**Utilização:** em conjunto com interface paralela 82C55.

**Instalação:** conectada ao conector `B` do OpenDGP-80.

**Características:**
- 08 chaves em um DIP switch de 8 vias, que fornecem níveis lógicos 0 e 1. Tais chaves são ligadas aos bits do port A;
- 16 LEDs com drivers que indicam níveis lógicos. 8 destes LEDs são ligados aos bits do port B e os outros 8 aos bits do port C.

**ESQUEMA ELÉTRICO:**

<img src="images/fig12.png" alt="Figura 12">

*Fig. 12 - Esquema elétrico da E55*

Experimente estes comandos:

```assembly
OUT 73 90    ; configura para PA=entrada;PB=saída;PC=saída
OUT 71 55    ; acende os LEDs em port B em padrão alternado
OUT 72 AA    ; acende os LEDs em port C em padrão complementar
IN  70       ; lê as chaves no port A e devolve o byte no acumulador
```

### 6.2. OpenDGP - E51

**Utilização:** em conjunto com a Interface Serial 82C51, para comunicação serial via RS232 ou TTL (TxD/RxD).

**Instalação:** Conectada ao conector `C` do OpenDGP-80.

**Características:**
- 05 LEDs indicadores de estado (`TxD`, `TxRDY`, `TxEMPTY`, `RxD`, `RxRDY`)
- Gerador de baud rate a cristal com 7 taxas selecionáveis (300 a 19200 baud)
- Clock manual por chave: gera 1 pulso por acionamento
- Clock externo: aceita sinal TTL 5V, com proteção
- Saídas TTL e RS-232 selecionáveis por jumper

**ESQUEMA ELÉTRICO:**

<img src="images/fig13.png" alt="Figura 13">

*Fig. 13 - Esquema elétrico da E51*

#### 6.2.1. Seleção do Clock (JP1 a JP9)

O clock que alimenta os pinos `/TxC` e `/RxC` do 82C51 é selecionado por um jumper, instalado em apenas uma das posições abaixo. **Não instale mais de um jumper ao mesmo tempo**.

| Jumper | Fonte de Clock     | Baud Rate (16x)  | Uso típico              |
| :---   | :---               | :---:            | :---                    |
| JP1    | Oscilador interno  | 19200            | Comunicação rápida      |
| JP2    | Oscilador interno  | 9600             | Padrão de mercado       |
| JP3    | Oscilador interno  | 4800             | —                       |
| JP4    | Oscilador interno  | 2400             | —                       |
| JP5    | Oscilador interno  | 1200             | —                       |
| JP6    | Oscilador interno  | 600              | —                       |
| JP7    | Oscilador interno  | 300              | —                       |
| JP8    | Clock manual (CH1) | (modo 1x)        | Depuração passo-a-passo |
| JP9    | Clock externo (J2) | (modo 1x ou 16x) | Fonte externa de clock  |
          
**Observação importante:** os valores da tabela acima pressupõem que o 82C51 seja programado em modo 16x (fator de clock), exceto o clock manual (modo 1x) ou externo (que suporta os modos 1x ou 16x).

**Clock manual (CH1 + JP8):** ao instalar o jumper em `JP8`, cada acionamento da chave `CH1` gera um pulso de clock em `/TxC` e `/RxC`, permitindo avançar manualmente a transmissão de um bit (ou caractere) por vez. Útil para depurar protocolos e observar o comportamento do 82C51 passo a passo. **É importante programar o 82C51 em modo 1x**.

**Clock externo (J2 + JP9):** conecte um sinal TTL (0–5V) no borne `J2`. A placa protege a entrada com `R8`, `D1` e `D2` (clamp para +5V/GND), tolerando sobretensões até ±12V sem dano. A frequência deve ser compatível com o modo do 82C51:
- Modo 16x: `clock = 16 x baud rate`
- Modo 1x: `clock = baud rate`

#### 6.2.2. Seleção da Saída: TTL ou RS-232

A placa oferece duas saídas independentes para os sinais seriais, selecionáveis individualmente por jumper:

| Jumper | Função                   | Posição 1–2     | Posição 2–3  |
| :---   | :---                     | :---            | :---         |
| JP10   | Direção RxD (receber)    | RS-232 (via J3) | TTL (via J1) |
| JP11   | Direção TxD (transmitir) | RS-232 (via J3) | TTL (via J1) |

**Modos de operação:**

- **Modo RS-232:** jumpers `JP10` e `JP11` em **1–2**. A comunicação ocorre pelo conector DB9 (`J3`), com níveis RS-232 (±12V), pronta para conexão direta ao PC ou outro dispositivo. O MAX232 está ativo.

- **Modo TTL:** jumpers `JP10` e `JP11` em **2–3**. A comunicação ocorre pelo borne `J1` (TxD/RxD/GND), com níveis TTL (0–5V). Útil para conectar a outro microcontrolador, Arduino, Raspberry Pi, ou módulo Bluetooth/WiFi serial. Neste modo, o MAX232 fica desconectado do barramento (evita conflito de saídas).

#### 6.2.3. Significado dos LEDs

A placa possui 5 LEDs que refletem o estado dos sinais do 82C51.

| LED     | Sinal                | Comportamento                                                              |
| :---    | :---                 | :---                                                                       |
| TxD     | Transmissão de dados | Aceso (fixo) quando a linha está em repouso; pisca durante a transmissão   |
| RxD     | Recepção de dados    | Aceso (fixo) quando a linha está em repouso; pisca durante a recepção      |
| TxRDY   | Transmissor pronto   | Aceso quando o 82C51 está apto a aceitar um novo byte para transmissão     |
| TxEMPTY | Transmissor vazio    | Aceso quando o registrador de transmissão está vazio (último byte já saiu) |
| RxRDY   | Dado recebido        | Aceso quando há um byte disponível para leitura no registrador de recepção |

#### 6.2.4. Pinagem do Cabo Serial (DB9)

O conector `J3` é um DB9 fêmea (DCE). Para conectar a um PC (DTE), use um cabo serial cruzado (*null-modem*) de pelo menos 3 fios, que troque os pinos 2 e 3 entre as extremidades:

| DB9 Macho (conecta na E51) | Direção | DB9 Fêmea (conecta no PC) | Sinal              |
| :---:                      | :---:   | :---:                     | :---               |
| 2                          | entrada | 3                         | RXD (recebe do PC) |
| 3                          | saída   | 2                         | TXD (envia ao PC)  |
| 5                          | GND     | 5                         | GND                |

**Configuração no PC (software de terminal):**
- **Baud rate:** igual ao jumper selecionado (ex.: 9600 para `JP2`)
- **Bits de dados:** 8
- **Paridade:** nenhuma
- **Bits de parada:** 1
- **Controle de fluxo:** nenhum

#### 6.2.5. Exemplo Rápido (comandos diretos)

Após instalar o jumper de clock (ex.: `JP2` para 9600 baud) e os jumpers de modo (`JP10` e `JP11` em **1–2** para RS-232), e com o cabo serial conectado ao PC:

1. Abra um terminal serial no PC em **9600 8N1, sem flow control** (por exemplo).
2. No OpenDGP-80, digite os comandos abaixo (usando o monitor):

```assembly
OUT 61 4E    ; modo: 8N1, 16x
OUT 61 05    ; habilita Tx + Rx
OUT 60 41    ; envia o byte 41H (aparece no PC)
```

No terminal do PC, você deve ver o caractere correspondente ao byte `41H` ("A").

Se preferir fazer esse teste com clock manual (via `CH1`) e monitorar a saída TTL via osciloscópio, coloque o jumper de seleção de baud rate em MANUAL (`JP8`), e os jumpers de modo (`JP10` e `JP11` em **2–3** para TTL):

```assembly
OUT 61 CD    ; modo: 8N2, 1x (clock = baud rate)
OUT 61 05    ; habilita Tx + Rx
OUT 60 AA    ; coloca AAH no shift register
```
Então mova `CH1` aproximadamente 11 vezes para ver os bits saírem um a um. Uma onda quadrada é gerada na saída `TxD`.

#### 6.2.6. Solução de Problemas

Se a comunicação não funcionar:

1. **O LED TxD não pisca ao usar o comando `OUT 60 xx`:**
   - Verifique se um jumper de clock está instalado (`JP1` a `JP7`) e se o 82C51 foi configurado no modo 16x.
   - Se estiver usando clock manual (`JP8`), lembre-se de acionar `CH1` para gerar os pulsos e configurar o 82C51 com o modo 1x.

2. **O LED TxD pisca, mas o PC não recebe nada:**
   - Confirme que os jumpers `JP10` e `JP11` estão em **1–2** (modo RS-232).
   - Confirme que o cabo cruza os pinos 2 e 3 (*null-modem*).
   - Verifique se o baud rate do terminal do PC coincide com o jumper instalado (`JP1` = 19200, `JP2` = 9600, etc.).

3. **Caracteres estranhos ou ilegíveis no PC:**
   - Verifique se o 82C51 foi programado no modo 16x e não em outro fator.
   - Confirme a configuração do terminal: **8N1, sem paridade, sem controle de fluxo**.
   - Verifique se o cristal da placa é realmente 4,9152 MHz.

4. **Comunicação funciona só em um sentido (PC para E51 ou E51 para PC):**
   - Um dos jumpers `JP10`/`JP11` está na posição errada. **Ambos devem estar na mesma posição** (1–2 para RS-232 ou 2–3 para TTL).
   - Verifique se o cabo não tem o pino 2 ou 3 em aberto.

5. **Nada funciona, nem o loopback do terminal:**
   - Faça um teste de loopback no PC: coloque um jumper entre os pinos 2 e 3 do conector macho e digite no terminal. O caractere deve aparecer de volta (eco). Se não aparecer, o problema está no PC/cabo.

### 6.3. OpenDGP - E51-USB

**Utilização:** em conjunto com a Interface Serial 82C51, para comunicação via USB com um PC, e carga automática de programas.

**Instalação:** Conectada ao conector `C` do OpenDGP-80.

**Características:**
- Módulo FT232RL integrado que oferece comunicação via USB com o PC (conector mini ou micro USB)
- Não necessita de cabo serial (usa cabo mini ou micro USB conforme o modelo do módulo FT232RL)
- Gerador de baud rate a cristal com 7 taxas selecionáveis (300 a 19200 baud)
- Possui botão `LOAD` para carga de programa de usuário do PC diretamente via USB (em formato BIN) para a RAM do OpenDGP-80 (`2800H`) e sua execução

**Importante:**
- Esta placa não possui LEDs indicadores para os pinos de status do 82C51. Entretanto, o módulo FT232RL possui LEDs embarcados que indicam a atividade de TxD e RxD.
- Esta placa de expansão não possui recursos de clock manual ou clock externo como a [E51](#62-opendgp---e51).
- Esta placa não possui saídas TTL ou RS232 como a [E51](#62-opendgp---e51).
- Programas de usuário escritos para a [E51](#62-opendgp---e51) podem funcionar com esta placa de expansão, desde que considerem que o baudrate é gerado automaticamente (300 bps a 19200 bps) e a comunicação é feita com um PC (ou com um USB host).

**ESQUEMA ELÉTRICO:**

<img src="images/fig14.png" alt="Figura 14">

*Fig. 14 - Esquema elétrico da E51-USB*

#### 6.3.1. Seleção do Clock (JP1 a JP7)

O clock que alimenta os pinos `/TxC` e `/RxC` do 82C51 é selecionado por um jumper, instalado em apenas uma das posições abaixo. **Não instale mais de um jumper ao mesmo tempo**.

| Jumper | Baud Rate (16x)  |
| :---   | :---:            |
| JP1    | 19200            |
| JP2    | 9600             |
| JP3    | 4800             |
| JP4    | 2400             |
| JP5    | 1200             |
| JP6    | 600              |
| JP7    | 300              |
          
**Observação importante:** os valores da tabela acima pressupõem que o 82C51 seja programado em modo 16x (fator de clock).

**Configuração no PC (software de terminal):**
- **Baud rate:** igual ao jumper selecionado (ex.: 19200 para `JP1`)
- **Bits de dados:** 8
- **Paridade:** nenhuma
- **Bits de parada:** 1
- **Controle de fluxo:** nenhum

#### 6.3.2. Exemplo Rápido (comandos diretos)

Após instalar o jumper de clock (ex.: `JP1` para 19200 baud), e com o cabo USB conectado ao PC:

1. Abra um terminal serial no PC em **19200 8N1, sem flow control** (por exemplo).
2. No OpenDGP-80, digite os comandos abaixo (usando o monitor):

```assembly
OUT 61 4E    ; modo: 8N1, 16x
OUT 61 05    ; habilita Tx + Rx
OUT 60 41    ; envia o byte 41H (aparece no PC)
```

No terminal do PC, você deve ver o caractere correspondente ao byte `41H` ("A").

#### 6.3.3. Carregando um Programa Remotamente (LOAD)

Para carregar um programa de usuário que está no PC (em formato BIN) para o OpenDGP-80, diretamente para sua RAM, e após, executar esse programa, siga os passos:

1. Com a placa de expansão **E51-USB** conectada na expansão (C) do OpenDGP-80, interligue o cabo USB até o PC. Certifique-se de que o Sistema Operacional possui o driver para o FT232RL instalado.
2. Aperte o botão `LOAD` na placa **E51-USB**. Uma rotina no programa monitor será chamada para esperar o envio do binário pelo PC. Os displays do OpenDGP-80 deverão mostrar `USb Ld`. Caso queira abortar esse processo, poderá apertar a tecla `RESET` a qualquer momento.
3. O programa binário deverá ser enviado pelo PC pela porta serial virtual (USB-COM), no mesmo baud rate configurado na **E51-USB**. Os outros parâmetros deverão ser `8N1` e sem controle de fluxo.
4. Ao finalizar o envio do programa, ele estará na memória RAM do OpenDGP-80, a partir do endereço `2800H` e será automaticamente executado.
5. Caso aperte novamente o botão `LOAD` da **E51-USB**, a rotina de carga do monitor será chamada mais uma vez, permitindo que outro programa seja transferido (sobrescrevendo a área de memória RAM a partir de `2800H`) e executado.

#### 6.3.4. Solução de Problemas

Se a comunicação não funcionar:

1. **O LED TxD do FT232RL não pisca ao usar o comando `OUT 60 xx`:**
   - Verifique se um jumper de clock está instalado (`JP1` a `JP7`) e se o 82C51 foi configurado no modo 16x.

2. **O LED TxD do FT232RL pisca, mas o PC não recebe nada:**
   - Verifique se o cabo USB está em boas condições.
   - Verifique se o driver para o FT232RL está instalado no Sistema Operacional.
   - Verifique se o baud rate do terminal do PC coincide com o jumper instalado (`JP1` = 19200, `JP2` = 9600, etc.).

3. **Caracteres estranhos ou ilegíveis no PC:**
   - Verifique se o baud rate do terminal do PC coincide com o jumper instalado (`JP1` = 19200, `JP2` = 9600, etc.).
   - Verifique se o 82C51 foi programado no modo 16x e não em outro fator.
   - Confirme a configuração do terminal: **8N1, sem paridade, sem controle de fluxo**.
   - Verifique se o cristal da placa é realmente 4,9152 MHz.

### 6.4. OpenDGP - GEP32A

**Utilização:** Gravador de EPROM 2732A / Leitor de EPROM 2732/2732A

**Instalação:** Conectado ao conector `B` do Kit OpenDGP-80

**Características:**
- Soquete DIP-24 para leitura de EPROMs 2732/2732A e gravação de 2732A (4 kbytes)
- Conversor boost CC-CC integrado que gera os 21 V para os pulsos de gravação a partir dos 5 V do conector `B`
- LED indicador de atividade durante o ciclo de gravação

**Funcionamento:** Para gravar, insira o GEP32A no conector `B` do OpenDGP-80. Só após insira a **EPROM** a ser gravada (2732A).

Desenvolva então o programa no espaço de **RAM** do **OpenDGP-80** (`2000H` a `27FFH`)

Quando o programa a ser gravado estiver pronto, você deverá colocar o endereço inicial da **EPROM** que será gravada no par `DE` do kit **OpenDGP-80** e então acionar as teclas `RESET, EXEC 0800 EXEC`

Imediatamente o gravador começará a funcionar (LED piscando) e o programa que estava em **RAM** será gravado a partir do endereço inicial dado em `DE` até `(DE) + 1 kbyte` ou seja, a **EPROM** terá 1 kbyte gravado.

A figura 15 ilustra o que foi dito.

<img src="images/fig15.png" alt="Figura 15">

*Fig. 15 - Mapeamento entre RAM e EPROM na GEP32A*

Você pode gravar os 4 kbytes da **EPROM**, sempre preparando seu programa entre `2000H` e `23FFH` e escrevendo no endereço inicial `0000H`, depois `0400H`, depois `0800H` e, finalmente `0C00H`.

Se você quiser escrever programas pequenos, certifique-se que o restante da RAM tenha (`FFH`), para que se possa utilizar outros espaços da **EPROM** sem precisar apagá-los.

Para ler, você coloca em `DE` o endereço a partir do qual a **EPROM** terá 1 kbyte lido e armazenado na **RAM** entre `2000H` e `23FFH` e acionar as teclas `RESET, EXEC 086D EXEC`.

A figura 16 ilustra o que foi dito.

<img src="images/fig16.png" alt="Figura 16">

*Fig. 16 - Mapeamento entre EPROM e RAM na GEP32A*

Com este sistema você pode fazer cópias de EPROMs inteiras (todos os 4 kbytes).

**Cuidados com o Gravador:** Nunca conecte ou desconecte a placa GEP32A com a **EPROM** inserida no gravador, com o risco de danos irreparáveis. Utilize para gravação somente a EPROM 2732A (VPP = 21V), e para leitura qualquer tipo de 2732 (VPP = 25V ou VPP = 21V).

**Fonte de Alimentação:** Ao utilizar a GEP32A, é recomendável usar uma fonte de alimentação de pelo menos **5V x 1A** conectada ao OpenDGP-80 para evitar oscilações bruscas de tensão durante a gravação de EPROMs.

**ESQUEMA ELÉTRICO:**

<img src="images/fig17.png" alt="Figura 17">

*Fig. 17 - Esquema elétrico da GEP32A*

### 6.5. OpenDGP - E50

**Utilização:** Em conjunto com o kit OpenDGP-80 para desenvolvimento de experimentos tais como expansão de Memórias, expansão de I/O, conversores A/D e D/A, etc.

**Instalação:** Conectada ao conector `A` do OpenDGP-80.

**Características:**
- 08 LEDs indicadores de estado
- 08 chaves (dip switch 8 vias)
- um protoboard com 830 pontos
- conectores para ligações de fios do conector `A` à placa de protoboard e ou chaves/LEDs
- bornes banana para conexão à alimentação (+5VDC e GND)

**ESQUEMA ELÉTRICO:**

<img src="images/fig18.png" alt="Figura 18">

*Fig. 18 - Esquema elétrico da E50*

#### 6.5.1 Pinos disponíveis para conexão ao protoboard

O header `J1` apresenta os mesmos pinos presentes no conector `A` da placa principal do OpenDGP-80:

| Pino | Função | Pino | Função |
| :--- | :---   | :--- | :---   |
|  1   | A11    | 50   | +5V    |
|  2   | A12    | 49   | Terra  |
|  3   | A13    | 48   | A10    |
|  4   | A14    | 47   | A9     |
|  5   | A15    | 46   | A8     |
|  6   | CLK    | 45   | A7     |
|  7   | -o-    | 44   | A6     |
|  8   | /MMS6  | 43   | A5     |
|  9   | /MMS5  | 42   | A4     |
| 10   | -o-    | 41   | A3     |
| 11   | D7     | 40   | A2     |
| 12   | D6     | 39   | A1     |
| 13   | D5     | 38   | A0     |
| 14   | D4     | 37   | -o-    |
| 15   | D3     | 36   | RESET  |
| 16   | D2     | 35   | /M1    |
| 17   | D1     | 34   | /RESET |             
| 18   | D0     | 33   | /BUSRQ |             
| 19   | /NMI   | 32   | /WAIT  |            
| 20   | /HALT  | 31   | /BUSAK |          
| 21   | /MREQ  | 30   | /INT   |            
| 22   | /IORQ  | 29   | /WR    |             
| 23   | /RD    | 28   | /RFSH  |           
| 24   | /IOS4  | 27   | /MMS7  |           
| 25   | /IOS5  | 26   | /IOS3  |           

O header `J2` apresenta pinos para conexão aos LEDs:

| Pino | Função |
| :--- | :---   |
|  1   | LED0   |
|  2   | LED1   |
|  3   | LED2   |
|  4   | LED3   |
|  5   | LED4   |
|  6   | LED5   |
|  7   | LED6   |
|  8   | LED7   |

O header `J3` apresenta pinos para conexão às chaves:

| Pino | Função |
| :--- | :---   |
|  1   | SW0    |
|  2   | SW1    |
|  3   | SW2    |
|  4   | SW3    |
|  5   | SW4    |
|  6   | SW5    |
|  7   | SW6    |
|  8   | SW7    |

Os bornes banana apresentam conexão à alimentação (via conector `A`):

| Pino | Função              |
| :--- | :---                |
| +5V  | Positivo (Vermelho) |
| GND  | Negativo (Preto)    |
