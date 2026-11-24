# Compatibilidade entre o OpenDGP-80 e o DGP-80 Original

## Objetivo

Este documento descreve as diferenças e a compatibilidade entre o [OpenDGP-80](https://github.com/robsonsmartins/OpenDGP-80) e o **DGP-80 original** (Digiplan, 1987).

Princípio fundamental: **o Programa Monitor original roda sem alteração e todos os programas de usuário escritos para o DGP-80 funcionam no OpenDGP-80** (dentro das limitações descritas abaixo).

## Garantia de Compatibilidade

### Programa Monitor

O Programa Monitor do OpenDGP-80 é baseado no **código-fonte original do DGP-80 (1987)**:

- O arquivo `dgp80.bin` (dump da EPROM original) roda no OpenDGP-80.
- O código-fonte `dgp80.asm` de referência foi reconstruído a partir do manual original e **confere byte-a-byte** com o binário.
- Nenhuma modificação foi feita para acomodar o novo hardware, exceto adições de novas funcionalidades.

### Mapa de I/O

**Idêntico.** Todos os endereços de I/O do DGP-80 original estão preservados:

| Endereço | Dispositivo                    | Status      |
| :---     | :---                           | :---        |
| 00H-0FH  | Dado para display              | ✅ Idêntico |
| 10H-1FH  | Varredura de display e teclado | ✅ Idêntico |
| 20H-2FH  | Leitura de teclado             | ✅ Idêntico |
| 30H-5FH  | Livre para expansão            | ✅ Idêntico |
| 60H-6FH  | USART 82C51                    | ✅ Idêntico |
| 70H-7FH  | PPI 82C55                      | ✅ Idêntico |

### Mapa de Memória

| Endereço    | DGP-80 Original                     | OpenDGP-80                          | Status                      |
| :---        | :---                                | :---                                | :---                        |
| 0000H-08B5H | (EPROM) Programa Monitor            | (EEPROM) Programa Monitor           | ✅ Idêntico                 |
| 08B6H-0FFFH | (EPROM) Livre                       | (EEPROM) Livre                      | ✅ Idêntico                 |
| 1000H-1FFFH | (Expansão)                          | (EEPROM) Usuário                    | ⚠️ Novo espaço              |
| 2000H-277FH | (RAM) Usuário                       | (RAM) Usuário                       | ✅ Idêntico                 |
| 2780H-27FFH | (RAM) Variáveis do Programa Monitor | (RAM) Variáveis do Programa Monitor | ✅ Idêntico                 |
| 2800H-2FFFH | Não mapeado                         | (RAM) Usuário                       | ⚠️ Novo espaço              |
| 3000H-7FFFH | (Expansão)                          | (RAM) Usuário                       | ⚠️ Novo espaço              |
| 8000H-9FFFH | Não mapeado                         | (RAM) Usuário                       | ⚠️ Novo espaço              |
| A000H-FFFFH | Não mapeado                         | (Expansão)                          | ⚠️ Disponível para expansão |

O Programa Monitor só acessa `0000H-0FFFH` (ROM) e `2000H-27FFH` (RAM). Os demais endereços foram expandidos, mas o comportamento do Programa Monitor não muda.

<img src="images/comp01.png" alt="Figura 1">

*Fig. 1 - Mapas de Memória: Comparação entre OpenDGP-80 e DGP-80 original*

### Teclado e Displays

- **Mesma matriz 2x8 de teclado**, com os mesmos mapeamentos coluna-bit.
- **Mesma multiplexação display-teclado** (agora com 74HCT374 + 74HCT244).
- **Mesmo buffer de display** em `27D0H-27D5H`.
- **Mesmo significado dos segmentos** (a,b,c,d,e,f,g,dp).

### Placas de Expansão

As placas E50, E51, E55 e GEP32A mantêm compatibilidade **pino-a-pino** com os conectores A, B e C. Uma placa original pode ser conectada no OpenDGP-80 e vice-versa (com a ressalva dos tipos de conectores, ver seção "Diferenças de Hardware").

## Diferenças de Hardware

### Componentes substituídos

| DGP-80 Original (1987)  | OpenDGP-80 (2026)              | Motivo                                         |
| :---                    | :---                           | :---                                           |
| Z80A (NMOS)             | Z84C00 (CMOS)                  | Menor consumo, maior disponibilidade           |
| 2732 (EPROM UV)         | 28C64 (EEPROM)                 | Gravação em 5V, sem necessidade de apagador UV |
| 6116 (RAM 2 KB)         | 62256 (RAM 32 KB)              | Mais espaço, menor custo atual                 |
| 8251 (NMOS)             | 82C51 (CMOS)                   | Menor consumo, pin-compatível                  |
| 8255 (NMOS)             | 82C55 (CMOS)                   | Menor consumo, pin-compatível                  |
| 74LSxxx (TTL)           | 74HCTxxx (CMOS TTL-compatível) | Menor consumo, disponibilidade                 |
| BC307 (PNP)             | BC327 (PNP)                    | Equivalente moderno                            |
| 1N4007 (retificador)    | 1N5817 (Schottky)              | Menor queda de tensão, mais margem             |
| 1N4007 (clamp de reset) | 1N4148                         | Menor encapsulamento, mais rápido              |
| 1N914                   | 1N4148                         | Equivalente moderno                            |

### Circuito de Clock

- **Original:** cristal 3,579545 MHz + 74LS04 + 1 capacitor + 2 resistores.
- **OpenDGP-80:** cristal 3,579545 MHz + **74HCU04** + 1 capacitor + 2 resistores.
- **Motivo:** o 74LS04 bufferizado é instável em osciladores Pierce; o
  74HCU04 é a escolha correta para a função.
- **Frequência mantida:** 3,579545 MHz.
- **Pull-up 330 Ω removido:** Com o 74HCU04 (CMOS push-pull), o pull-up danificaria a saída.

### Circuito de Reset

- **Original:** RC (4,7 µF + 27K) + 74LS04.
- **OpenDGP-80:** RC (4,7 µF + 27K) + **74HCT00**, com pull-up de borda de 47K (ajuda na transição de retorno do reset). O diodo de clamp D3 foi alterado de 1N4007 para 1N4148.
- **Funcionalmente idêntico:** Reset ativo em nível baixo, com mesma constante de tempo.

### Varredura de Displays
- **Original:** 2x 7475 como latch dos segmentos e 74LS174 para seleção de displays.
- **OpenDGP-80:** **74HCT373** como latch dos segmentos e **74HCT374** para seleção de displays.
- **Funcionalmente idêntico:** O mapeamento de bits é idêntico, mas os circuitos são mais modernos e reduzem a quantidade de componentes e o consumo de energia.

### Varredura de Teclado
- **Original:** 2x 74125 como buffers tri-state para leitura da matriz de teclas.
- **OpenDGP-80:** **74HCT244** como buffer tri-state para leitura da matriz de teclas.
- **Funcionalmente idêntico:** O mapeamento de bits é idêntico, mas o circuito é mais moderno e reduz a quantidade de componentes e o consumo de energia.

### Decodificador de Memória

- **Original:** 74LS138 com 8 saídas de **4 KB** cada (A12, A13, A14, A15=0), total 32 KB endereçável.
- **OpenDGP-80:** **74HCT138** com 8 saídas de **8 KB** cada (A13, A14, A15), total 64 KB endereçável.
- **Adição:** **74HCT08** combina /MMS1 a /MMS4 (AND lógico dos 4 sinais ativos em nível baixo) para gerar um único /CE para a 62256, mapeando os 4 blocos consecutivos em 32 KB.
- **Efeito prático:** o Programa Monitor usa apenas os primeiros blocos (`0000-1FFF` para ROM, `2000-27FF` para RAM), mas o espaço de RAM cresceu de 2 KB para 32 KB. Além disso, com essa alteração, os sinais /MMS1, /MMS3 e /MMS4 deixam de estar disponíveis para expansão, e os sinais /MMS5 a /MMS7 agora representam diferentes endereçamentos de memória.

### Decodificação de Escrita da EEPROM (novo)

- **Original:** EPROM UV 2732 - impossível de ser apagada ou gravada em sistema.
- **OpenDGP-80:** EEPROM 28C64 - gravável em 5V. Um **74HCT00** gera o sinal /WE, permitindo escrita **apenas em 1000H-1FFFH** (A12=1), protegendo o Programa Monitor em 0000H-0FFFH.
- **Motivo:** proteção contra escrita acidental, já que a EEPROM é volátil a comandos de escrita.

### Alimentação

- **Original:** 5V DC ±5% @ 800 mA, via plug P2.
- **OpenDGP-80:** 5V DC ±5%, via plug P4. O diodo de proteção
  D4 foi alterado de 1N4007 (0,7V de queda) para **1N5817 Schottky** (0,3V de queda), garantindo 4,7V no barramento.

### Desacoplamento

- **Original:** 2x 4,7 µF (bulk) + capacitores esparsos de 10nF.
- **OpenDGP-80:** capacitores 100 nF cerâmicos (um por CI) + 2x 47 µF (bulk, baixa ESR).
- **Motivo:** melhora na imunidade a ruído, fundamental com CMOS a 3,58 MHz.

### Conectores de Expansão

- **Original:** conectores de borda (edge connector) de PCB.
- **OpenDGP-80:** **headers fêmea 2,54 mm 90º** (2x25 para A, 2x15 para B/C).
- **Motivo:** conectores de borda são caros, difíceis de encontrar e exigem processo especial de fabricação de PCB. Headers de 2,54 mm são baratos e universais.
- **Compatibilidade elétrica:** idêntica. A pinagem é a mesma; apenas o formato físico mudou.

## Compatibilidade das Placas de Expansão

| Placa   | Original (1987)                               | OpenDGP-80 (2026)                            | Status                                                                                |
| :---    | :---                                          | :---                                         | :---                                                                                  |
| E50     | Protoboard 550 pontos                         | Protoboard 830 pts, porém /MMS a menos       | ⚠️ Compatível, porém menos sinais /MMS                                                |
| E51     | Interface serial, com clock manual ou externo | Acrescenta gerador de baud rate e modo RS232 | ✅ Compatível, com mais funcionalidades                                               |
| E51-USB | Não existia                                   | Comunicação via USB com PC                   | ⚠️ Compatível com E51, mas botão de LOAD não é tratado no Programa Monitor do  DGP-80 |
| E55     | 8 chaves + 8 LEDs                             | Acrescenta mais 8 LEDs no port B             | ✅ Compatível, com mais funcionalidades                                               |
| GEP32A  | Gravador de EPROM 2732A                       | Usa boost para 21V, não necessita de 12VAC   | ✅ Compatível, mas obsoleta atualmente                                                |

As placas OpenDGP-80 mantêm **pinagem elétrica idêntica** às originais. O único ajuste é o conector físico (header 2,54 mm no lugar do edge connector).

### Modernizações nas Placas de Expansão para o OpenDGP-80

As placas de expansão do OpenDGP-80 mantêm os sinais e o comportamento esperado pelas placas originais, mas modernizam componentes e, em alguns casos, acrescentam recursos.

#### E50

- Substituição dos drivers transistorizados por **ULN2803**.
- Substituição de protoboard de 550 pontos por uma de **830 pontos**, permitindo mais espaço para prototipagem.
- Mantido acesso a todos os pinos do **conector A** (barramento do Z80A e seletores de IO e memória).
- Os sinais `/MMS1`, `/MMS3` e `/MMS4` não estão mais disponíveis no **conector A**, pois são usados internamente na decodificação da memória RAM de 32 KB. Além disso, os sinais `/MMS5` a `/MMS7` agora implementam a faixa de endereçamento de `A000H` em diante, em blocos de 8 KB (ao invés dos blocos de 4 KB anteriores e dos endereços a partir de `3000H` na DGP-80 original).

Quaisquer programas de usuário escritos para a E50 original do DGP-80 devem rodar também nesta E50 do OpenDGP-80, a menos que: (1) utilizem /MMS1, /MMS3 ou /MMS4; (2) assumam que os endereços de /MMS5 a /MMS7 estejam na faixa de `3000H` em diante.

#### E51

- Substituição do driver 74LS04 por **ULN2803**.
- **Novo:** oscilador a cristal de 4,9152 MHz com **74HC4060** e seleção de baud rate por jumper (300, 600, 1200, 2400, 4800, 9600, 19200).
- **Novo:** transceptor **MAX232** + conector **DB9 fêmea** para comunicação RS-232 direta com PC.
- Mantidos: clock manual (chave `CH1`) e clock externo (borne `J2`), selecionáveis por jumper, ambos funcionando como no original.
- Mantidos: os 5 LEDs de status (`TxD`, `TxRDY`, `TxEMPTY`, `RxD`, `RxRDY`).
- Seletores `JP10`/`JP11` permitem usar a E51 em modo **RS-232** (via MAX232) ou **TTL** (via borne `J1`).

Quaisquer programas de usuário escritos para a E51 original do DGP-80 devem rodar também nesta E51 do OpenDGP-80.

#### E51-USB

Placa nova, sem equivalente no DGP-80 original. Oferece:
- Comunicação USB via módulo **FT232RL**.
- **Carga automática** de programas de usuário via botão `LOAD` (envia binário para RAM em `2800H` e executa). Note que esse botão não tem tratamento no Programa Monitor original do DGP-80.
- Gerador de baud rate a cristal (300 a 19200 baud), como na E51.
- **Não possui** clock manual, clock externo, LEDs de status do 82C51 nem saídas TTL/RS-232 (o FT232RL já faz a conversão USB-Serial).

A princípio, programas de usuário escritos para a E51 original do DGP-80 devem rodar também para esta E51-USB do OpenDGP-80, com pequena ou nenhuma modificação, desde que: (1) possam rodar em um dos baudrates gerados pela E51-USB (USART em 16x); (2) possam rodar sabendo que o outro dispositivo conectado será um PC; (3) não exijam clock manual.

#### E55

- Substituição dos drivers 74LS04 por **ULN2803**.
- **Novo:** 8 LEDs adicionais no **port B** (a E55 original **não tinha nada ligado a essa porta**). A nova placa utiliza a PB, dobrando a capacidade de visualização de saída.
- Mantidos: 8 LEDs no port C e as 8 chaves no port A - comportamento 100% compatível com programas escritos para a E55 original.

Quaisquer programas de usuário escritos para a E55 original do DGP-80 devem rodar também nesta E55 do OpenDGP-80.

#### GEP32A

- Substituição da entrada extra de 12VAC da fonte e do dobrador de tensão na placa por um circuito boost (DC to DC) de dois estágios. Agora a placa usa a tensão de alimentação local (5 V) para gerar os 21 V necessários para o pulso de programação da EPROM 2732A.
- Modernização da topologia dos transistores de chaveamento de VPP para aumentar vida útil de componentes e evitar estados proibidos.

A rotina de gravação GEP32 do Programa Monitor do DGP-80 é 100% compatível com esta GEP32A do OpenDGP-80.

## Compatibilidade de Programas de Usuário

Programas de usuário escritos em Assembly Z80 para o DGP-80 de 1987 **rodam no OpenDGP-80 sem nenhuma alteração**, desde que:

1. Usem apenas a faixa documentada de RAM (`2000H-27FFH`).
2. Acessem os periféricos apenas via endereços de I/O documentados.
3. Usem rotinas de tempo baseadas no clock original em 3,58 MHz.

Programas que usavam endereços **fora** da faixa documentada (por exemplo, `2800H-2FFFH`) tinham comportamento indefinido no original (devido ao aliasing da RAM de 2 KB) e agora têm comportamento **definido** (RAM real). Isso não quebra nenhum programa que seguia a documentação.

Programas que usavam expansão de memória (via placa de expansão, conector A) nas faixas de `1000H` a `1FFFH` e de `3000H` a `7FFFH`, agora caem na memória RAM interna mapeada. As placas de expansão que usavam `/MMS1`, `/MMS3` ou `/MMS4` não vão funcionar no OpenDGP-80 porque os sinais `/MMS1`, `/MMS3`, `/MMS4` não estão mais disponíveis para expansão. As placas que usavam os sinais `/MMS5` a `/MMS7` agora mapeiam memória na faixa de `A000H` a `FFFFH`, então pode ser necessário reajustar os programas para essa nova faixa de endereços, se eles faziam menção explícita da faixa entre `3000H` a `7FFFH` (a menos que eles possam usar a nova área de RAM interna nesses endereços).

## Limitações

### O que mudou de forma visível

1. **O formato dos conectores de expansão** - headers de 2,54 mm, não edge connectors.
2. **A ROM padrão é gravável em sistema** - uso de EEPROM, diferentemente da EPROM UV.

### O que NÃO funciona

1. **Apagadores de EPROM UV não se aplicam** - a 28C64 é EEPROM elétrica.
2. **A placa GEP32A se torna desnecessária** - com a adoção da EEPROM no design, nos dias atuais a gravação de EPROM 2732A se torna obsoleta.
3. **Mapeamento de expansão de memória mudou** - com o novo mapeamento de blocos de 8 KB ao invés de 4 KB, e adoção de EEPROM de 8 KB ao invés da EPROM de 4 KB, e da SRAM de 32 KB ao invés de 2 KB, os sinais /MMS1, /MMS3 e /MMS4 não estão mais disponíveis para expansão, então placas de expansão que utilizem esses sinais não funcionarão. Programas que rodam em placas de expansão que usam /MMS5 a /MMS7 podem necessitar de ajustes, pois o endereçamento mudou de 3000H a 7FFFH para A000H a FFFFH.
4. **Programa de usuário escrito para os novos recursos do OpenDGP-80 não funciona no DGP-80 original** - o Programa Monitor original do DGP-80 é 100% compatível com o OpenDGP-80; o contrário também é verdadeiro. Mas programas de usuário que utilizem os novos recursos (RAM > 2 KB, ROM > 4 KB, port B na E55, botão `LOAD` na E51-USB, endereços de memória a partir de `8000H`) não funcionariam no original.

## Garantia de Retrocompatibilidade

| Item | Compatível? |
| :--- | :--- |
| Programa Monitor original | ✅ 100% |
| Programas de usuário originais | ✅ 100% (dentro da faixa documentada) |
| Placas de expansão originais (E50, E51, E55, GEP32A) | ⚠️ Eletricamente compatíveis (com adaptação física) |
| Comandos do Programa Monitor | ✅ 100% |
| Vetores de interrupção (/NMI, /INT) | ✅ 100% |
| Mapa de I/O | ✅ 100% |
| Mapa de RAM usada pelo Programa Monitor | ✅ 100% |
| Mapa de ROM usada pelo Programa Monitor | ✅ 100% |
| Clock (3,58 MHz) | ✅ Idêntico |
| Período de clock (279,4 ns) | ✅ Idêntico |

## Resumo

O OpenDGP-80 é uma reprodução que:

- **Preserva 100% do software** (Programa Monitor e programas de usuário existentes, dentro dos limites especificados).
- **Preserva 100% do comportamento do Programa Monitor** (comandos, teclado, displays).
- **Preserva 100% dos endereços de I/O**.
- **Preserva 100% dos vetores de interrupção**.
- **Expande** a RAM (2 KB para 32 KB) e a ROM (4 KB para 8 KB) sem quebrar o Programa Monitor original.
- **Moderniza** os componentes (CMOS, EEPROM, Schottky, headers 2,54 mm) mantendo compatibilidade elétrica.
- **Adiciona possibilidade de escrita na EEPROM**, e adiciona proteção contra escrita acidental na área do Programa Monitor (através do 74HCT00 para gerar o /WE da EEPROM).

Para o usuário do DGP-80, o OpenDGP-80 **parece e se comporta exatamente como o original** - apenas com componentes mais modernos, mais memória disponível, alguns novos recursos e maior robustez.