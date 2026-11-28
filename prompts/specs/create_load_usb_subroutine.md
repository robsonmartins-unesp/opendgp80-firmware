# OpenDGP-80 - Tarefa para criar subrotina de interceptação do botão LOAD da E51-USB e carga automática de programa

- Considere as regras descritas em @AGENTS.md e os skills descritos em @prompts/skills.md
- Considere os materiais de referência adicionais:
    - `reference/hardware/opendgp-80.pdf`: imagem do diagrama esquemático da placa principal do OpenDGP-80.
    - `reference/hardware/opendgp-80.net.txt`: netlist KiCad do mesmo esquemático da placa principal do OpenDGP-80.
    - `reference/hardware/opendgp-e51-usb.pdf`: imagem do diagrama esquemático da placa de expansão E51-USB do OpenDGP-80.
    - `reference/hardware/opendgp-e51-usb.net.txt`: netlist KiCad do mesmo esquemático da placa de expansão E51-USB do OpenDGP-80.
- Crie uma nova rotina no Programa Monitor (`src/odgp80.asm`) que:
    R1. Intercepte o pressionamento do botão LOAD na placa E51-USB (o botão LOAD coloca o pino /DSR do 82C51 em LOW). Para isso, provavelmente terá de testar a porta de status do 82C51 no loop SCAN1 (não sei se esse é o melhor lugar), e fazer uma chamada para uma subrotina própria quando /DSR == 0. Nota: verifique se não é preciso inicializar o 82C51 antes.
    R2. Quando o botão é pressionado, a subrotina que trata isso deve inicializar 82C51 (se não foi feito em outro lugar), em modo 16x, 8N1. Depois, iniciar um loop para ficar lendo bytes recebidos via 82C51 (eles de fato são enviados pelo computador via USB), e colocando cada byte recebido na memória RAM (eu sugiro que seja a partir de 0x2800).
    R3. Não se preocupe em sair desse loop caso o computador não mande mais nada (timeout). O usuário pode apertar RESET a qualquer momento e reiniciar o Programa Monitor, saindo do loop, em caso de emergência.
    R4. De algum modo essa rotina deve detectar o fim do programa como um último byte enviado pelo computador. Não sei se um byte de EOF, ou mandar antes a quantidade total de bytes, ou se deveria adotar algum protocolo como xmodem para transferência de arquivos. Analise a melhor alternativa.
    R5. Após o envio completo do programa pelo computador (todos os bytes correspondentes a um arquivo `.bin`), a rotina deve saltar para o endereço 0x2800, para executar automaticamente o programa.
- Premissas:
    P1. Não crie nada com endereços que conflite com rotinas já existentes no Programa Monitor (e no Programa Monitor original do DGP-80);
    P2. Não desloque endereços de nenhuma subrotina já existente.
    P3. Ao criar a parte de inicializar 82C51 e receber um byte via serial, coloque em subrotinas que possam ser chamadas à parte pelo usuário (reaproveitadas), independente desta funcionalidade de botão LOAD, caso um programa de usuário queira simplesmente fazer comunicação serial com o 82C51.
    P4. Deverão ser criados testes em `tests/` para cobrir esse novo código gerado.
    P5. Atualize a documentação pertinente.
    P6. Se houver algum impedimento, reporte, e ofereça alternativas.
