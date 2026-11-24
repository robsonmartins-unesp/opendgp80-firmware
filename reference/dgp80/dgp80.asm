;************************************************
;                                               ;
;       KIT DE DESENVOLVIMENTO  DGP-80          ;
;                                               ;
;           PROGRAMA  MONITOR                   ;
;                                               ;
;       DIGIPLAN INDUSTRIA  E COMERCIO LTDA.    ;
;                                               ;
;       SAO JOSE DOS CAMPOS  -  SAO PAULO       ;
;                                               ;
;       TODOS OS DIREITOS RESERVADOS - 1987     ;
;                                               ;
;************************************************

;EQUATES DO PROGRAMA:

END0:           EQU     $27C8   ;ENDERECO DE EXECUCAO
END1:           EQU     $27CA   ;ENDERECO B.P. 1
END2:           EQU     $27CC   ;ENDERECO B.P. 2
BYTE1:          EQU     $27CE   ;BYTE B.P. 1
BYTE2:          EQU     $27CF   ;BYTE B.P. 2
BUFDI:          EQU     $27D0   ;BUFFER DE DISPLAY
BUFTC:          EQU     $27D6   ;BUFFER DE TECLADO
CONTA:          EQU     $27D8   ;CONTADOR DE DIGITOS
NIVEL:          EQU     $27D9   ;STATUS DE SOFTWARE
CMOD:           EQU     $27DA   ;COMANDO EM EXECUCAO
REG:            EQU     $27DB   ;VALOR DE REGISTRO
FLGT:           EQU     $27DC   ;FLAG DE TECLADO
TECLA:          EQU     $27DD   ;TECLA PRESSIONADA
CNEND:          EQU     $27DE   ;CONTADOR DE ENDERECOS
VSCAN:          EQU     $27DF   ;VALOR DE VARREDURA
ENDER:          EQU     $27E0   ;DIGITOS DE ENDERECO
DADO:           EQU     $27E4   ;DIGITOS DE DADO
PORT:           EQU     $27E6   ;ENDERECO DO PORT

;COMANDOS:

IN:             EQU     6
OUT:            EQU     7
XRGL:           EQU     8
SUB:            EQU     9
XRG:            EQU     $0A
INS:            EQU     $0B
DSP:            EQU     $0C
INC:            EQU     $0D
DEC:            EQU     $0E
EXEC:           EQU     $0F

;ENDERECOS DE TABELAS:

SEGTB:          EQU     $0010
TBREG:          EQU     $0020
TBMEN:          EQU     $0040
TBTEC:          EQU     $004C

        ORG $0000
        JP      INIC                                                              ;0000
        DEFB    0,0,0,0,0,0,0,0                                                   ;0003
        DEFB    0,0,0,0,0                                                         ;000B

;TABELA DE CONVERSAO HEXA-7 SEGMENTOS

        DEFB    $0C0,$0F9,$0A4,$0B0                                               ;0010
        DEFB    $99,$92,$82,$0F8                                                  ;0014
        DEFB    $80,$90,$88,$83                                                   ;0018
        DEFB    $0C6,$0A1,$86,$8E                                                 ;001C

;TABELA DE DESLOCAMENTO REG - 27EEH

        DEFB    0,2,4,$0A,6,8                                                     ;0020
        DEFB    0,0,0,0                                                           ;0026
        DEFB    $0D,$0F,$0E,$11,$10,$0C                                           ;002A

;DESVIO PARA ATENDIMENTO RST 30H

        JP      RST6                                                              ;0030
        DEFB    0,0,0,0,0                                                         ;0033

;DESVIO PARA ATENDIMENTO INT

        JP      $27EA                                                             ;0038
        DEFB    0,0,0,0,0                                                         ;003B

;TABELA DE MENSAGENS - REGISTROS 16 BITS

        DEFB    $89,$0C7,$0F9,$89                                                 ;0040
        DEFB    $0F9,$91,$0F9,$0AF                                                ;0044
        DEFB    $92,$8C,$8C,$0C6                                                  ;0048

;TABELA DE CONVERSAO BUFTEC-TECLA

        DEFB    $0FE,3,$0B                                                        ;004C
        DEFB    $0FD,2,$0A                                                        ;004F
        DEFB    $0FB,1,9                                                          ;0052
        DEFB    $0F7,0,8                                                          ;0055
        DEFB    $0EF,7,$0F                                                        ;0058
        DEFB    $0DF,6,$0E                                                        ;005B
        DEFB    $0BF,5,$0D                                                        ;005E
        DEFB    $7F,4,$0C,0,0                                                     ;0061

;DESVIO PARA ATENDIMENTO NMI

        JP      $27E7                                                             ;0066

;AQUI COMECA O PROGRAMA:

INIC:   LD      SP,$27B0        ;INICIALIZA SP                                    ;0069
        LD      A,$0FF                                                            ;006C
        OUT     ($00),A         ;APAGA DISPLAYS                                   ;006E
        OUT     ($10),A                                                           ;0070
        LD      HL,$27D0                                                          ;0072
        LD      (HL),$0A1       ;D                                                ;0075
        INC     HL                                                                ;0077
        LD      (HL),$82        ;G                                                ;0078
        INC     HL                                                                ;007A
        LD      (HL),$8C        ;P                                                ;007B
        INC     HL                                                                ;007D
        LD      (HL),$0BF       ;-                                                ;007E
        INC     HL                                                                ;0080
        LD      (HL),$80        ;8                                                ;0081
        INC     HL                                                                ;0083
        LD      (HL),$0C0 ;0                                                      ;0084
        INC     HL                                                                ;0086
        XOR     A                                                                 ;0087
        LD      B,9                                                               ;0088
INIC1:  LD      (HL),A          ;INICIALIZA VARIAVEIS                             ;008A
        INC     HL                                                                ;008B
        DEC     B                                                                 ;008C
        JR      NZ,INIC1                                                          ;008D
        INC     HL                                                                ;008F
        LD      B,6                                                               ;0090
        CPL                                                                       ;0092
INIC2:  LD      (HL),A          ;INICIALIZA ENDER E DADO                          ;0093
        INC     HL              ;       COM FF                                    ;0094
        DEC     B                                                                 ;0095
        JR      NZ,INIC2                                                          ;0096

;AQUI COMECA A VARREDURA DE DISPLAY

SCAN1:  LD      A,$0DF                                                            ;0098
        LD      (VSCAN),A       ;INICIALIZA VSCAN                                 ;009A
        LD      HL,BUFDI                                                          ;009D
SCAN2:  LD      A,(HL)                                                            ;00A0
        OUT     ($00),A         ;ENVIA DADO PARA DIGITO                           ;00A1
        LD      A,(VSCAN)                                                         ;00A3
        OUT     ($10),A         ;SELECIONA DIGITO                                 ;00A6
        RRCA                                                                      ;00A8
        LD      (VSCAN),A       ;ATUALIZA VSCAN                                   ;00A9
        CP      $0EF            ;VERIFICA SE E LINHA                              ;00AC
        JP      Z,SCAN3         ;       TECLADO                                   ;00AE

        CP      $0F7                                                              ;00B1
        JP      Z,TEC0                                                            ;00B3
SCAN4:  INC     HL                                                                ;00B6
        CALL    DELAY           ;ATRASO DE VARREDURA                              ;00B7
        CALL    DELAY                                                             ;00BA
        LD      A,$0FF          ;APAGA DISPLAY                                    ;00BD
        OUT     ($10),A                                                           ;00BF
        LD      A,(VSCAN)                                                         ;00C1
        CP      $7F             ;VERIFICA SE JA TERMINOU                          ;00C4
        JR      NZ,SCAN2                                                          ;00C6
        JR      SCAN1                                                             ;00C8

;ROTINA DE RESTART 30H: SALVA REGISTROS NA MEMORIA E
;       MOSTRA ULTIMO PC E FLAGS NOS DISPLAYS

RST6:   DI                                                                        ;00CA
        LD      ($27EE),HL      ;SALVA HL                                         ;00CB
        POP     HL              ;TRAZ PC                                          ;00CE
        DEC     HL                                                                ;00CF
        LD      ($27F6),HL      ;SALVA PC                                         ;00D0
        PUSH    AF                                                                ;00D3
        POP     HL                                                                ;00D4
        LD      ($27FA),HL      ;SALVA AF                                         ;00D5
        LD      ($27FC),BC      ;SALVA BC                                         ;00D8
        LD      ($27FE),DE      ;SALVA DE                                         ;00DC
        LD      ($27F0),IX      ;SALVA IX                                         ;00E0
        LD      ($27F2),IY      ;SALVA IY                                         ;00E4
        LD      ($27F4),SP      ;SALVA SP                                         ;00E8
        LD      A,I                                                               ;00EC
        LD      H,A                                                               ;00EE
        LD      A,R                                                               ;00EF
        LD      L,A                                                               ;00F1
        LD      ($27F8),HL      ;SALVA IR                                         ;00F2
        EXX                     ;TRAZ REG. SECUNDARIOS                            ;00F5
        EX      AF,AF'                                                            ;00F6
        LD      ($27C0),HL      ;SALVA HL'                                        ;00F7
        LD      ($27BA),A       ;SALVA A'                                         ;00FA
        PUSH    AF                                                                ;00FD
        POP     HL                                                                ;00FE
        LD      A,L                                                               ;00FF
        LD      ($27BF),A       ;SALVA F'                                         ;0100
        LD      A,B                                                               ;0103
        LD      ($27BB),A       ;SALVA B'                                         ;0104
        LD      A,C                                                               ;0107
        LD      ($27BC),A       ;SALVA C'                                         ;0108
        LD      A,D                                                               ;010B
        LD      ($27BD),A       ;SALVA D'                                         ;010C
        LD      A,E                                                               ;010F
        LD      ($27BE),A       ;SALVA E'                                         ;0110
        LD      HL,($27F6)      ;TRAZ ULTIMO PC                                   ;0113
        CALL    DSEND           ;CARREGA EM ENDER                                 ;0116
        LD      A,($27FA)       ;TRAZ FLAGS                                       ;0119
        CALL    DSDAD           ;CARREGA EM DADO                                  ;011C
        CALL    CNVDS           ;MOSTRA NOS DISPLAYS                              ;011F
        XOR     A                                                                 ;0122
        LD      (NIVEL),A       ;FAZ NIVEL=0                                      ;0123
        LD      A,(CNEND)       ;VERIFICA SE HOUVE BP                             ;0126
        OR      A                                                                 ;0129
        JP      Z,ESP                                                             ;012A
        LD      A,(BYTE1)       ;RESTAURA BYTE1                                   ;012D
        LD      HL,(END1)                                                         ;0130
        LD      (HL),A                                                            ;0133
        LD      A,(CNEND)                                                         ;0134
        DEC     A               ;OUTRO BP?                                        ;0137
        LD      (CNEND),A                                                         ;0138
        JP      Z,ESP                                                             ;013B
        LD      A,(BYTE2)       ;RESTAURA BYTE2                                   ;013E
        LD      HL,(END2)                                                         ;0141
        LD      (HL),A                                                            ;0144
        XOR     A               ;ZERA CNEND                                       ;0145
        LD      (CNEND),A                                                         ;0146
ESP:    CALL    INTEC           ;TECLADO LIVRE?                                   ;0149
        CP      $0FF            ;NAO: ESPERA                                      ;014C
        JR      NZ,ESP                                                            ;014E
        JP      SCAN1                                                             ;0150

;NESTE PONTO, UMA TECLA PRESSIONADA E LIDA, CONFIRMADA,
;       INTERPRETADA E SALVA EM   TECLA

SCAN3:  IN      A,($20)         ;LE TECLADO E SALVA                               ;0153
        LD      (BUFTC),A                                                         ;0155
        JP      SCAN4                                                             ;0158
TEC0:   PUSH    HL                                                                ;015B
        IN      A,($20)         ;LE TECLADO E SALVA                               ;015C
        LD      (BUFTC+1),A                                                       ;015E
        CP      $0FF            ;NENHUMA TECLA?                                   ;0161
        JR      NZ,TEC1                                                           ;0163
        LD      A,(BUFTC)                                                         ;0165
        CP      $0FF            ;NENHUMA TECLA?                                   ;0168
        JR      NZ,TEC3                                                           ;016A
TEC2:   LD      A,$0FF                                                            ;016C
        LD      (TECLA),A       ;FAZ TECLA=FF                                     ;016E
        XOR     A                                                                 ;0171
        LD      (FLGT),A        ;FAZ FLGT=0                                       ;0172
TEC21:  POP     HL                                                                ;0175
        JP      SCAN4           ;VOLTA PARA A VARREDURA                           ;0176
TEC1:   LD      A,(BUFTC)                                                         ;0179
        CP      $0FF            ;NENHUMA TECLA?                                   ;017C
        JR      NZ,TEC2                                                           ;017E
        LD      A,(BUFTC+1)                                                       ;0180
TEC3:   LD      HL,TBTEC        ;PROCURA VALOR NA TABELA                          ;0183
        LD      B,8                                                               ;0186
TEC4:   CP      (HL)                                                              ;0188
        JR      Z,TEC5                                                            ;0189
        INC     HL                                                                ;018B
        INC     HL                                                                ;018C
        INC     HL                                                                ;018D
        DEC     B                                                                 ;018E
        JR      NZ,TEC4                                                           ;018F
        JR      TEC2            ;SE NAO ACHOU, RETORNA                            ;0191
TEC5:   LD      A,(BUFTC+1)     ;ACERTA HL, CONF. COLUNA                          ;0193
        INC     HL              ;       DO TECLADO                                ;0196
        CP      $0FF                                                              ;0197
        JR      Z,TEC6                                                            ;0199
        INC     HL                                                                ;019B
TEC6:   LD      B,(HL)          ;LE TECLA E SALVA EM B                            ;019C
        LD      A,(FLGT)        ;VERIFICA FLAG                                    ;019D
        OR      A                                                                 ;01A0
        JR      NZ,TEC7                                                           ;01A1
        LD      A,B             ;SE FLAG=0, SALVA TECLA,                          ;01A3
        LD      (TECLA),A       ;       FAZ FLAG=0F E                             ;01A4
        LD      A,$0F           ;       RETORNA                                   ;01A7
        LD      (FLGT),A                                                          ;01A9
        POP     HL                                                                ;01AC
        JP      SCAN4                                                             ;01AD
TEC7:   LD      A,(TECLA)                                                         ;01B0
        CP      B               ;TECLA=CONVERSAO?                                 ;01B3
        JR      NZ,TEC2                                                           ;01B4
        LD      A,(FLGT)        ;SIM: FLAG=FF?                                    ;01B6
        CP      $0FF                                                              ;01B9
        JR      NZ,TEC8                                                           ;01BB
        POP     HL              ;SIM:RETORNA                                      ;01BD
        JP      SCAN4                                                             ;01BE
TEC8:   LD      A,$0FF          ;NAO: FAZ FLAG=FF E                               ;01C1
        LD      (FLGT),A        ;       EXECUTA COMANDO                           ;01C3

        LD      A,(NIVEL)       ;VERIFICA NIVEL                                   ;01C6
        OR      A                                                                 ;01C9
        JR      Z,NIV0                                                            ;01CA
        CP      1                                                                 ;01CC
        JR      Z,NIV1                                                            ;01CE
        CP      2                                                                 ;01D0
        JP      Z,NIV2                                                            ;01D2
        CP      3                                                                 ;01D5
        JP      Z,NIV3                                                            ;01D7
        CP      4                                                                 ;01DA
        JP      Z,NIV4                                                            ;01DC
        JP      NIV5                                                              ;01DF

;NIVEL 0: ACEITA COMANDOS

NIV0:   LD      A,(TECLA)                                                         ;01E2
        CP      6               ;TECLA <6: NAO E COMANDO                          ;01E5
        JP      C,TEC21                                                           ;01E7
        CP      INC             ;INC: NAO E' COMANDO                              ;01EA
        JP      Z,TEC21                                                           ;01EC
        CP      DEC             ;DEC: NAO E' COMANDO                              ;01EF
        JP      Z,TEC21                                                           ;01F1
NIV00:  LD      HL,ENDER        ;SE FOR COMANDO,APAGA                             ;01F4
        LD      B,6             ;       DISPLAY                                   ;01F7
NIV01:  LD      (HL),$0FF                                                         ;01F9
        INC     HL                                                                ;01FB
        DEC     B                                                                 ;01FC
        JR      NZ,NIV01                                                          ;01FD
        CALL    CNVDS                                                             ;01FF
        LD      A,(TECLA)                                                         ;0202
        LD      (CMOD),A        ;SALVA TECLA EM CMOD                              ;0205
        CP      XRG                                                               ;0208
        JR      NZ,NIV02                                                          ;020A

        LD      A,3             ;SE FOR XRG, FAZ NIVEL=3                          ;020C
        LD      (NIVEL),A       ;       E RETORNA                                 ;020E
        JP      TEC21                                                             ;0211
NIV02:  CP      XRGL                                                              ;0214
        JR      NZ,NIV03                                                          ;0216
        LD      A,4             ;SE FOR XRG',FAZ NIVEL=4                          ;0218
        LD      (NIVEL),A       ;       E RETORNA                                 ;021A
        JP      TEC21                                                             ;021D
NIV03:  CP      IN                                                                ;0220
        JR      NZ,NIV05                                                          ;0222
NIV04:  LD      A,5             ;IN OU OUT: FAZ NIVEL=5,                          ;0224
        LD      (NIVEL),A       ;  CONTA=2, COLOCA P NO                           ;0226
        LD      A,2             ;  DISPLAY E RETORNA                              ;0229
        LD      (CONTA),A                                                         ;022B
        LD      A,$8C                                                             ;022E
        LD      (BUFDI),A                                                         ;0230
        JP      TEC21                                                             ;0233
NIV05:  CP      OUT                                                               ;0236
        JR      Z,NIV04                                                           ;0238
        LD      A,1             ;OUTROS CMDOS: NIVEL=1,                           ;023A
        LD      (NIVEL),A       ;  CONTA=4 E RETORNA                              ;023C
        LD      A,4                                                               ;023F
        LD      (CONTA),A                                                         ;0241
        JP      TEC21                                                             ;0244

;NIVEL 1: RECEBE DIGITOS DE ENDERECO

NIV1:   LD      HL,$27E4        ;MONTA END. P/ INSERIR                            ;0247
        LD      A,(CONTA)       ;   DIGITO,CONF. CONTA                            ;024A
        LD      B,A                                                               ;024D
        LD      A,L                                                               ;024E
        SUB     B                                                                 ;024F
        LD      L,A                                                               ;0250
        LD      A,(TECLA)                                                         ;0251
        LD      (HL),A          ;SALVA  TECLA EM ENDER                            ;0254
        CALL    CNVEN           ;ATUALIZA BUFDI (END.)                            ;0255
        LD      A,(CONTA)                                                         ;0258
        DEC     A                                                                 ;025B
        LD      (CONTA),A                                                         ;025C
        JR      Z,N1                                                              ;025F
        CP      3               ;VERIFICA SE E DIGITO 1                           ;0261
        JP      NZ,TEC21                                                          ;0263
        LD      A,(CMOD)                                                          ;0266
        CP      XRGL            ;COMANDO XRG OU XRG'?                             ;0269
        JR      Z,N0                                                              ;026B
        CP      XRG                                                               ;026D
        JP      NZ,TEC21                                                          ;026F
N0:     LD      A,$0FF          ;APAGA DIGITOS 2,3 E 4                            ;0272
        LD      (ENDER+1),A     ;  ANTES DE RETORNAR                              ;0274
        LD      (ENDER+2),A                                                       ;0277
        LD      (ENDER+3),A                                                       ;027A
        CALL    CNVEN                                                             ;027D
        JP      TEC21                                                             ;0280
N1:     LD      A,(CMOD)        ;CONTA=0: VERIFICA CMDO.                          ;0283
        CP      DSP                                                               ;0286
        JR      NZ,NIV11                                                          ;0288
        CALL    ROT1            ;CMDO DSP: LE ENDER, POE                          ;028A
        LD      A,3             ;   EM DADO E BUFDI, FAZ                          ;028D
        LD      (NIVEL),A       ;   NIVEL=3 E RETORNA                             ;028F
        JP      TEC21                                                             ;0292
NIV11:  CP      INS                                                               ;0295
        JR      NZ,NIV13                                                          ;0297
NIV12:  LD      A,2             ;CMDO INS: NIVEL=CONTA=2                          ;0299
        LD      (NIVEL),A                                                         ;029B
        LD      (CONTA),A                                                         ;029E
        JP      TEC21                                                             ;02A1
NIV13:  CP      SUB                                                               ;02A4
        JR      NZ,NIV14                                                          ;02A6
        CALL    ROT1            ;CMDO SUB: LE ENDER, POE                          ;02A8
        JR      NIV12           ;   EM DADO E BUFDI, FAZ                          ;02AB
NIV14:  CP      EXEC            ;   NIVEL=CONTA=2 E RET.                          ;02AD
        JR      NZ,NIV15                                                          ;02AF
        LD      A,3             ;CMDO EXEC: FAZ NIVEL=3                           ;02B1
        LD      (NIVEL),A       ;  RETORNA                                        ;02B3
        JP      TEC21                                                             ;02B6
NIV15:  CP      XRG                                                               ;02B9
        JR      NZ,NIV16                                                          ;02BB
        LD      A,(REG)         ;CMDO XRG: COLOCA ENDER                           ;02BD
        LD      C,A             ;   NO REGISTRO                                   ;02C0
        LD      B,0                                                               ;02C1
        LD      HL,$27EE                                                          ;02C3
        ADD     HL,BC                                                             ;02C6
        EX      DE,HL           ;SALVA END. REG EM DE                             ;02C7
        CALL    MNEND           ;MONTA VALOR ENDER                                ;02C8

        EX      DE,HL                                                             ;02CB
        LD      (HL),E          ;TRANSFERE P/ REGISTRO                            ;02CC
        INC     HL                                                                ;02CD
        LD      (HL),D                                                            ;02CE
NI155:  XOR     A               ;FAZ NIVEL=0 E RETORNA                            ;02CF
        LD      (NIVEL),A                                                         ;02D0
        JP      TEC21                                                             ;02D3
NIV16:  CALL    MNEND           ;CMDO XRG': SALVA ENDER                           ;02D6
        LD      ($27C0),HL      ;   NA POSICAO HL                                 ;02D9
        JR      NI155                                                             ;02DC

;NIVEL 2: RECEBE DIGITOS DE DADOS

NIV2:   LD      HL,$27E6        ;MONTA END. P/INSERCAO                            ;02DE
        LD      A,(CONTA)       ;   DE DIGITO,CONF.CONTA                          ;02E1
        LD      B,A                                                               ;02E4
        LD      A,L                                                               ;02E5
        SUB     B                                                                 ;02E6
        LD      L,A                                                               ;02E7
        LD      A,(TECLA)       ;SALVA TECLA EM DADO                              ;02E8
        LD      (HL),A                                                            ;02EB
        CALL    CNVDA           ;ATUALIZA BUFDI                                   ;02EC
        LD      A,(CONTA)                                                         ;02EF
        DEC     A               ;DECREMENTA CONTA                                 ;02F2
        LD      (CONTA),A                                                         ;02F3
        JR      Z,NIV21                                                           ;02F6
        LD      A,$0FF          ;CONTA<>0:APAGA DIGITO 2                          ;02F8
        LD      ($27E5),A       ;   DE DADO                                       ;02FA
        LD      A,(CMOD)                                                          ;02FD
        CP      INS             ;CMDO INS: ATUALIZA END.                          ;0300
        CALL    Z,CNVEN                                                           ;0302
        CALL    CNVDA           ;ATUALIZA DISPLAY DADO                            ;0305
        JP      TEC21                                                             ;0308
NIV21:  LD      A,(CMOD)        ;CONTA=0: VERIFICA CMDO                           ;030B
        CP      INS                                                               ;030E
        JR      NZ,NIV22                                                          ;0310
        LD      A,2             ;SE FOR INS, FAZ CONTA=2                          ;0312
        LD      (CONTA),A                                                         ;0314
        CALL    MNDAD           ;MONTA DADO NO ACC.                               ;0317
        CALL    MNEND           ;MONTA ENDER EM HL                                ;031A
        LD      (HL),A          ;TRANSFERE DADO P/ ENDER                          ;031D
        INC     HL              ;INCREMENTA ENDERECO                              ;031E
        CALL    DSEND           ;ATUALIZA ENDER; RETORNA                          ;031F
        JP      TEC21                                                             ;0322
NIV22:  CP      SUB                                                               ;0325
        JR      NZ,NIV23                                                          ;0327
        XOR     A               ;SE FOR SUB, FAZ NIVEL=0                          ;0329
        LD      (NIVEL),A                                                         ;032A
        CALL    MNDAD           ;MONTA DADO NO ACC.                               ;032D
        CALL    MNEND           ;MONTA ENDER EM HL                                ;0330
        LD      (HL),A          ;TRANSFERE DADO P/ ENDER                          ;0333
        JP      TEC21                                                             ;0334
NIV23:  CP      XRG                                                               ;0337
        JR      NZ,NIV24                                                          ;0339
        LD      A,(REG)         ;CMDO XRG:TRANSFERE DADO                          ;033B
        LD      C,A             ;   PARA REGISTRO                                 ;033E
        LD      B,0                                                               ;033F
        LD      HL,$27EE                                                          ;0341
        ADD     HL,BC                                                             ;0344
NI235:  CALL    MNDAD           ;MONTA DADO NO ACC.                               ;0345
        LD      (HL),A          ;SALVA DADO NA POS. REG.                          ;0348
NIV25:  XOR     A               ;FAZ NIVEL=0 E RETORNA                            ;0349
        LD      (NIVEL),A                                                         ;034A
        JP      TEC21                                                             ;034D
NIV24:  CP      OUT                                                               ;0350
        JR      NZ,NIV26                                                          ;0352
        LD      A,(PORT)        ;SALVA PORT EM C                                  ;0354
        LD      C,A                                                               ;0357
        CALL    MNDAD           ;MONTA DADO NO ACC.                               ;0358
        OUT     (C),A           ;TRANSFERE PARA PORT                              ;035B
        JR      NIV25                                                             ;035D
NIV26:  LD      A,(REG)         ;REG. A SER ALTERADO                              ;035F
        LD      HL,$27B0                                                          ;0362
        ADD     A,L             ;MONTA ENDERECO EM RAM                            ;0365
        LD      L,A                                                               ;0366
        JR      NI235                                                             ;0367

;NIVEL 3: ACEITA UMA TECLA E TOMA DECISAO

NIV3:   LD      A,(CMOD)        ;VERIFICA COMANDO                                 ;0369
        CP      DSP                                                               ;036C
        JR      NZ,NIV34                                                          ;036E
        LD      A,(TECLA)       ;CMDO DSP:ESPERA INC/DEC                          ;0370
        CP      INC                                                               ;0373

        JR      NZ,NIV32                                                          ;0375
        CALL    MNEND           ;SE FOR INC,INCREM.ENDER                          ;0377
        INC     HL                                                                ;037A
NIV31:  CALL    DSEND           ;ATUALIZA ENDER                                   ;037B
        LD      A,(HL)          ;TRAZ NOVO CONTEUDO                               ;037E
        CALL    DSDAD           ;ATUALIZA DADO                                    ;037F
        CALL    CNVDS           ;ATUALIZA BUFDI; RETORNA                          ;0382
        JP      TEC21                                                             ;0385
NIV32:  CP      DEC                                                               ;0388
        JR      NZ,NIV33                                                          ;038A
        CALL    MNEND           ;SE FOR DEC,DECREM.ENDER                          ;038C
        DEC     HL                                                                ;038F
        JR      NIV31                                                             ;0390
NIV33:  CP      6               ;OUTRO CMDO:FAZ NIVEL=0                           ;0392
        JP      C,TEC21         ;   E VOLTA A NIVEL 0                             ;0394
        XOR     A                                                                 ;0397
        LD      (NIVEL),A                                                         ;0398
        LD      A,(TECLA)                                                         ;039B
        JP      NIV00                                                             ;039E
NIV34:  CP      XRG                                                               ;03A1
        JP      NZ,NIV37                                                          ;03A3
        LD      A,(TECLA)       ;CMDO XRG:QUAL REGISTRO?                          ;03A6
        CP      $0A                                                               ;03A9
        JR      C,NIV35                                                           ;03AB
        LD      HL,$27D0        ;REGISTRO DE 8 BITS:                              ;03AD
        LD      (HL),$0FF                                                         ;03B0
        INC     HL                                                                ;03B2
        LD      (HL),$0FF                                                         ;03B3
        INC     HL                                                                ;03B5
        LD      (HL),$0AF       ;COLOCA "r" NO DISPLAY                            ;03B6
        INC     HL                                                                ;03B8
        LD      DE,SEGTB        ;CONV. TECLA P/ 7 SEGTOS                          ;03B9
        OR      E                                                                 ;03BC
        LD      E,A                                                               ;03BD
        LD      A,(DE)                                                            ;03BE
        LD      (HL),A          ;IDENTIFICA REG EM BUFDI                          ;03BF
        LD      HL,TBREG                                                          ;03C0
        LD      A,(TECLA)                                                         ;03C3
        OR      L                                                                 ;03C6
        LD      L,A                                                               ;03C7
        LD      A,(HL)          ;TRAZ DESLOC. EM RAM                              ;03C8
        LD      (REG),A         ;SALVA EM REG                                     ;03C9
        LD      HL,$27EE                                                          ;03CC
        ADD     A,L                                                               ;03CF
        LD      L,A                                                               ;03D0
        LD      A,(HL)          ;TRAZ CONTEUDO DO REG                             ;03D1
        CALL    DSDAD           ;TRANSFERE PARA DADO                              ;03D2
        CALL    CNVDA           ;ATIVA BUFDI                                      ;03D5
        LD      A,2                                                               ;03D8
        LD      (CONTA),A       ;FAZ CONTA=NIVEL=2; RET.                          ;03DA
        LD      (NIVEL),A                                                         ;03DD
        JP      TEC21                                                             ;03E0
NIV35:  CP      6               ;SE NAO FOR TECLA DE                              ;03E3
        JP      NC,TEC21        ;   REGISTRO,RETORNA                              ;03E5
        LD      HL,TBREG                                                          ;03E8
        LD      A,(TECLA)                                                         ;03EB
        OR      L                                                                 ;03EE
        LD      L,A                                                               ;03EF
        LD      A,(HL)          ;TRAZ DESLOC. EM RAM                              ;03F0
        LD      (REG),A         ;SALVA EM REG                                     ;03F1
        LD      HL,$27EE                                                          ;03F4
        ADD     A,L                                                               ;03F7
        LD      L,A             ;POSICIONA HL P/REGISTRO                          ;03F8
        LD      E,(HL)          ;LE REG.L                                         ;03F9
        INC     HL                                                                ;03FA
        LD      D,(HL)          ;LE REG.H                                         ;03FB
        EX      DE,HL           ;SALVA CONT.DO REG.EM HL                          ;03FC
        CALL    DSEND           ;COLOCA EM ENDER                                  ;03FD
        CALL    CNVEN           ;ATUALIZA BUFDI                                   ;0400
        LD      HL,TBMEN                                                          ;0403
        LD      A,(TECLA)                                                         ;0406
        RLCA                                                                      ;0409
        OR      L                                                                 ;040A
        LD      L,A             ;POSICIONA HL P/MENSAGEM                          ;040B
        LD      A,(HL)          ;                                                 ;040C
        LD      ($27D4),A       ;DIGITO 1 DA MENSAGEM                             ;040D
        INC     HL                                                                ;0410
        LD      A,(HL)                                                            ;0411
        LD      ($27D5),A       ;DIGITO 2 DA MENSAGEM                             ;0412
        LD      A,(TECLA)                                                         ;0415
        CP      4                                                                 ;0418
        JR      C,NIV36                                                           ;041A
        XOR     A               ;SP OU PC: FAZ NIVEL=0                            ;041C
        LD      (NIVEL),A       ;   E RETORNA                                     ;041D
        JP      TEC21                                                             ;0420

NIV36:  LD      A,1                                                               ;0423
        LD      (NIVEL),A       ;P/OUTROS: FAZ NIVEL=1,                           ;0425
        LD      A,4             ;   CONTA=4 E RETORNA                             ;0428
        LD      (CONTA),A                                                         ;042A
        JP      TEC21                                                             ;042D
NIV37:  LD      A,(TECLA)       ;CMDO EXEC: VERIF. TECLA                          ;0430
        CP      EXEC                                                              ;0433
        JR      Z,NIV39                                                           ;0435
        LD      A,(CNEND)       ;TECLA<>EXEC:VERIF. CNEN                          ;0437
        CP      2                                                                 ;043A
        JP      Z,TEC21         ;COM CNEND=2, RETORNA                             ;043C
        CALL    MNEND           ;COM CNEND<2,SALVA ENDER                          ;043F
        EX      DE,HL           ;   EM DE                                         ;0442
        LD      A,(CNEND)                                                         ;0443
        RLCA                                                                      ;0446
        LD      HL,$27C8                                                          ;0447
        ADD     A,L                                                               ;044A
        LD      L,A             ;MONTA END1 EM HL                                 ;044B
        LD      (HL),E          ;SALVA ENDER EM  END1                             ;044C
        INC     HL                                                                ;044D
        LD      (HL),D                                                            ;044E
        LD      HL,ENDER        ;APAGA O DISPLAY                                  ;044F
        LD      B,6                                                               ;0452
NIV38:  LD      (HL),$0FF                                                         ;0454
        INC     HL                                                                ;0456
        DEC     B                                                                 ;0457
        JR      NZ,NIV38                                                          ;0458
        CALL    CNVDS                                                             ;045A
        LD      A,(CNEND)                                                         ;045D
        INC     A               ;INCREMENTA CNEND                                 ;0460
        LD      (CNEND),A                                                         ;0461
        LD      A,1             ;FAZ NIVEL=1, CONTA=4 E                           ;0464
        LD      (NIVEL),A       ;   VAI A NIV1                                    ;0466
        LD      A,4                                                               ;0469
        LD      (CONTA),A                                                         ;046B
        JP      NIV1                                                              ;046E
NIV39:  CALL    MNEND           ;SE FOR EXEC,SALVA ENDER                          ;0471
        EX      DE,HL           ;   EM DE                                         ;0474
        LD      A,(CNEND)                                                         ;0475
        RLCA                                                                      ;0478
        LD      HL,$27C8                                                          ;0479
        ADD     A,L                                                               ;047C
        LD      L,A             ;MONTA END1 EM HL                                 ;047D
        LD      (HL),E          ;SALVA ENDER EM END1                              ;047E
        INC     HL                                                                ;047F
        LD      (HL),D                                                            ;0480
        LD      A,$0FF          ;APAGA DISPLAYS                                   ;0481
        OUT     ($00),A                                                           ;0483
        OUT     ($10),A                                                           ;0485
        LD      HL,ENDER        ;DEFINE EM RAM TODOS OS                           ;0487
        LD      B,6             ;   DISPLAYS APAGADOS                             ;048A
NIV3A:  LD      (HL),A                                                            ;048C
        INC     HL                                                                ;048D
        DEC     B                                                                 ;048E
        JR      NZ,NIV3A                                                          ;048F
        CALL    CNVDS                                                             ;0491
        LD      HL,($27BB)                                                        ;0494
        LD      B,L             ;CARREGA B'                                       ;0497
        LD      C,H             ;CARREGA C'                                       ;0498
        LD      HL,($27BD)                                                        ;0499
        LD      D,L             ;CARREGA D'                                       ;049C
        LD      E,H             ;CARREGA E'                                       ;049D
        LD      HL,($27BF)                                                        ;049E
        LD      A,($27BA)                                                         ;04A1
        LD      H,A                                                               ;04A4
        PUSH    HL                                                                ;04A5
        POP     AF              ;CARREGA AF'                                      ;04A6
        LD      HL,($27C0)      ;CARREGA HL'                                      ;04A7
        EXX                     ;SALVA REG.SECUNDARIOS                            ;04AA
        EX      AF,AF'                                                            ;04AB
        LD      IX,($27F0)      ;CARREGA IX                                       ;04AC
        LD      IY,($27F2)      ;CARREGA IY                                       ;04B0
        LD      HL,$27F8                                                          ;04B4
        LD      A,(HL)          ;TRAZ R                                           ;04B7
        LD      R,A                                                               ;04B8
        INC     HL                                                                ;04BA
        LD      A,(HL)          ;TRAZ I                                           ;04BB
        LD      I,A                                                               ;04BC
        INC     HL                                                                ;04BE
        LD      C,(HL)          ;TRAZ F                                           ;04BF
        INC     HL                                                                ;04C0
        LD      B,(HL)          ;TRAZ A                                           ;04C1
        PUSH    BC                                                                ;04C2

        LD      BC,($27FC)      ;CARREGA BC                                       ;04C3
        LD      DE,($27FE)      ;CARREGA DE                                       ;04C7
        LD      A,(CNEND)                                                         ;04CB
        OR      A               ;VERIFICA SE HA B.P.                              ;04CE
        JR      Z,NIV3C                                                           ;04CF
        CP      1                                                                 ;04D1
        JR      Z,NIV3B                                                           ;04D3
        LD      HL,(END2)                                                         ;04D5
        LD      A,(HL)                                                            ;04D8
        LD      (BYTE2),A       ;SALVA CONTEUDO B.P.2                             ;04D9
        LD      (HL),$0F7       ;COLOCA RST30H                                    ;04DC
NIV3B:  LD      HL,(END1)                                                         ;04DE
        LD      A,(HL)                                                            ;04E1
        LD      (BYTE1),A       ;SALVA CONTEUDO B.P.1                             ;04E2
        LD      (HL),$0F7       ;COLOCA RST30H                                    ;04E5
NIV3C:  POP     AF              ;CARREGA AF                                       ;04E7
        LD      HL,(END0)                                                         ;04E8
        PUSH    HL              ;SALVA END. DE EXECUCAO                           ;04EB
        LD      HL,($27EE)      ;CARREGA HL                                       ;04EC
        RET                     ;SALTA PARA EXECUCAO DO                           ;04EF
                                ;   PROGRAMA DO USUARIO

;NIVEL 4: EXECUTA COMANDO XRG'

NIV4:   LD      A,(TECLA)                                                         ;04F0
        CP      $0A             ;TECLA VALIDA?                                    ;04F3
        JR      C,NIV4H                                                           ;04F5
        LD      (ENDER+2),A     ;SIM: MOSTRA NO DISPLAY                           ;04F7
        LD      (REG),A                                                           ;04FA
        CALL    CNVEN                                                             ;04FD
        LD      A,$0AF                                                            ;0500
        LD      (BUFDI+1),A     ;COLOCA "R"                                       ;0502
        LD      A,$0DF                                                            ;0505
        LD      (BUFDI+3),A     ;COLOCA "'"                                       ;0507
        LD      HL,$27B0        ;POSICIONA PONTEIRO                               ;050A
        LD      A,(TECLA)                                                         ;050D
        OR      L                                                                 ;0510
        LD      L,A                                                               ;0511
        LD      A,(HL)          ;TRAZ CONTEUDO                                    ;0512
        CALL    DSDAD                                                             ;0513
        CALL    CNVDA           ;MOSTRA NO DISPLAY                                ;0516
        LD      A,2                                                               ;0519
        LD      (NIVEL),A       ;NIVEL=CONTA=2                                    ;051B
        LD      (CONTA),A                                                         ;051E
        JP      TEC21           ;RETORNA                                          ;0521
NIV4H:  OR      A                                                                 ;0524
        JP      NZ,TEC21        ;TECLA INVALIDA: RETORNA                          ;0525
        LD      HL,($27C0)                                                        ;0528
        CALL    DSEND                                                             ;052B
        CALL    CNVEN           ;MOSTRA HL'                                       ;052E
        LD      A,$089          ;"H"                                              ;0531
        LD      (BUFDI+4),A                                                       ;0533
        LD      A,$0C5          ;"L'"                                             ;0536
        LD      (BUFDI+5),A                                                       ;0538
        LD      A,1             ;FAZ NIVEL=1, CONTA=4                             ;053B
        LD      (NIVEL),A       ;   E RETORNA                                     ;053D
        LD      A,4                                                               ;0540
        LD      (CONTA),A                                                         ;0542
        JP      TEC21                                                             ;0545

;NIVEL 5: EXECUTA COMANDOS IN E OUT

NIV5:   LD      A,(CONTA)                                                         ;0548
        DEC     A                                                                 ;054B
        LD      (CONTA),A       ;VERIFICA QUAL DIGITO                             ;054C
        JR      Z,SEC                                                             ;054F
        LD      A,(TECLA)       ;RECEBE DIGITO 1                                  ;0551
        LD      (PORT),A                                                          ;0554
        LD      (ENDER+2),A     ;SALVA EM PORT E ENDER                            ;0557
        CALL    CNVEN           ;MOSTRA NO DISPLAY                                ;055A
        LD      A,$08C                                                            ;055D
        LD      (BUFDI),A       ;MOSTRA "P"                                       ;055F
        JP      TEC21                                                             ;0562
SEC:    LD      A,(PORT)        ;RECEBE DIGITO 2                                  ;0565
        RLCA                                                                      ;0568
        RLCA                                                                      ;0569
        RLCA                                                                      ;056A
        RLCA                                                                      ;056B
        LD      B,A                                                               ;056C
        LD      A,(TECLA)                                                         ;056D
        OR      B               ;COMBINA COM DIGITO 1                             ;0570
        LD      (PORT),A        ;SALVA EM PORT                                    ;0571
        LD      A,(TECLA)                                                         ;0574
        LD      (ENDER+3),A     ;MOSTRA NO DISPLAY                                ;0577

        CALL    CNVEN                                                             ;057A
        LD      A,$08C                                                            ;057D
        LD      (BUFDI),A       ;MOSTRA "P"                                       ;057F
        LD      A,(CMOD)        ;VERIFICA QUAL COMANDO                            ;0582
        CP      IN                                                                ;0585
        JR      NZ,COUT                                                           ;0587
        LD      A,(PORT)        ;SE FOR IN, LE PORT                               ;0589
        LD      C,A                                                               ;058C
        IN      A,(C)                                                             ;058D
        CALL    DSDAD                                                             ;058F
        CALL    CNVDA           ;MOSTRA NO DISPLAY                                ;0592
        XOR     A                                                                 ;0595
        LD      (NIVEL),A                                                         ;0596
        JP      TEC21                                                             ;0599
COUT:   LD      A,2             ;SE FOR OUT, FAZ NIVEL=2                          ;059C
        LD      (NIVEL),A       ;   CONTA=2 E RETORNA                             ;059E
        LD      (CONTA),A                                                         ;05A1
        JP      TEC21                                                             ;05A4

;ROTINAS UTILIZADAS:

;ROT1: LE CONTEUDO DA POSICAO DADA POR ENDER, COLOCA EM
;      DADO E BUFDI

ROT1:   PUSH    HL                                                                ;05A7
        PUSH    AF                                                                ;05A8
        CALL    MNEND                                                             ;05A9
        LD      A,(HL)                                                            ;05AC
        CALL    DSDAD                                                             ;05AD
        CALL    CNVDA                                                             ;05B0
        POP     AF                                                                ;05B3
        POP     HL                                                                ;05B4
        RET                                                                       ;05B5

;MNEND: TRANSFORMA O CONTEUDO DE ENDER NUM ENDERECO, O
;       RESULTADO EM HL

MNEND:  PUSH    AF                                                                ;05B6
        PUSH    DE                                                                ;05B7
        LD      DE,ENDER                                                          ;05B8
        LD      A,(DE)                                                            ;05BB
        INC     DE                                                                ;05BC
        RLCA                                                                      ;05BD
        RLCA                                                                      ;05BE
        RLCA                                                                      ;05BF
        RLCA                                                                      ;05C0
        LD      H,A                                                               ;05C1
        LD      A,(DE)                                                            ;05C2
        INC     DE                                                                ;05C3
        OR      H                                                                 ;05C4
        LD      H,A                                                               ;05C5
        LD      A,(DE)                                                            ;05C6
        INC     DE                                                                ;05C7
        RLCA                                                                      ;05C8
        RLCA                                                                      ;05C9
        RLCA                                                                      ;05CA
        RLCA                                                                      ;05CB
        LD      L,A                                                               ;05CC
        LD      A,(DE)                                                            ;05CD
        OR      L                                                                 ;05CE
        LD      L,A                                                               ;05CF
        POP     DE                                                                ;05D0
        POP     AF                                                                ;05D1
        RET                                                                       ;05D2

;MNDAD: TRANSFORMA O CONTEUDO DE DADO NUM BYTE, COM
;       RESULTADO NO ACUMULADOR

MNDAD:  PUSH    HL                                                                ;05D3
        LD      HL,DADO                                                           ;05D4
        LD      A,(HL)                                                            ;05D7
        RLCA                                                                      ;05D8
        RLCA                                                                      ;05D9
        RLCA                                                                      ;05DA
        RLCA                                                                      ;05DB
        INC     HL                                                                ;05DC
        OR      (HL)                                                              ;05DD
        POP     HL                                                                ;05DE
        RET                                                                       ;05DF

;DSEND: DESMONTA O CONTEUDO DE HL, DANDO O RESULTADO
;       EM ENDER

DSEND:  PUSH    DE                                                                ;05E0
        PUSH    AF                                                                ;05E1

        LD      DE,ENDER                                                          ;05E2
        LD      A,H                                                               ;05E5
        RLCA                                                                      ;05E6
        RLCA                                                                      ;05E7
        RLCA                                                                      ;05E8
        RLCA                                                                      ;05E9
        AND     $0F                                                               ;05EA
        LD      (DE),A                                                            ;05EC
        INC     DE                                                                ;05ED
        LD      A,H                                                               ;05EE
        AND     $0F                                                               ;05EF
        LD      (DE),A                                                            ;05F1
        INC     DE                                                                ;05F2
        LD      A,L                                                               ;05F3
        RLCA                                                                      ;05F4
        RLCA                                                                      ;05F5
        RLCA                                                                      ;05F6
        RLCA                                                                      ;05F7
        AND     $0F                                                               ;05F8
        LD      (DE),A                                                            ;05FA
        INC     DE                                                                ;05FB
        LD      A,L                                                               ;05FC
        AND     $0F                                                               ;05FD
        LD      (DE),A                                                            ;05FF
        POP     AF                                                                ;0600
        POP     DE                                                                ;0601
        RET                                                                       ;0602

;DSDAD: DESMONTA O CONTEUDO DO ACUMULADOR,DANDO O
;       RESULTADO EM DADO

DSDAD:  PUSH    AF                                                                ;0603
        AND     $0F                                                               ;0604
        LD      (DADO+1),A                                                        ;0606
        POP     AF                                                                ;0609
        PUSH    AF                                                                ;060A
        AND     $0F0                                                              ;060B
        RLCA                                                                      ;060D
        RLCA                                                                      ;060E
        RLCA                                                                      ;060F
        RLCA                                                                      ;0610
        LD      (DADO),A                                                          ;0611
        POP     AF                                                                ;0614
        RET                                                                       ;0615

;CNVDS: TRANSFORMA ENDER E DADO EM VALORES PARA 7 SEG
;       DANDO O RESULTADO EM BUFDI.
;       PARA VALOR FF, APAGA DISPLAY

CNVDS:  PUSH    AF                                                                ;0616
        PUSH    BC                                                                ;0617
        PUSH    DE                                                                ;0618
        PUSH    HL                                                                ;0619
        LD      BC,BUFDI                                                          ;061A
        LD      DE,ENDER                                                          ;061D
        JR      VDA2                                                              ;0620

;CNVEN: PARTE DE CNVDS QUE TRABALHA APENAS COM ENDER

CNVEN:  PUSH    AF                                                                ;0622
        PUSH    BC                                                                ;0623
        PUSH    DE                                                                ;0624
        PUSH    HL                                                                ;0625
        LD      BC,BUFDI                                                          ;0626
        LD      DE,ENDER                                                          ;0629
VEN2:   CALL    CNV                                                               ;062C
        LD      A,E                                                               ;062F
        CP      $0E4                                                              ;0630
        JR      NZ,VEN2                                                           ;0632
        POP     HL                                                                ;0634
        POP     DE                                                                ;0635
        POP     BC                                                                ;0636
        POP     AF                                                                ;0637
        RET                                                                       ;0638

;CNVDA: PARTE DE CNVDS QUE TRABALHA APENAS COM DADO

CNVDA:  PUSH    AF                                                                ;0639
        PUSH    BC                                                                ;063A
        PUSH    DE                                                                ;063B
        PUSH    HL                                                                ;063C
        LD      BC,BUFDI+4                                                        ;063D
        LD      DE,ENDER+4                                                        ;0640
VDA2:   CALL    CNV                                                               ;0643

        LD      A,E                                                               ;0646
        CP      $0E6                                                              ;0647
        JR      NZ,VDA2                                                           ;0649
        POP     HL                                                                ;064B
        POP     DE                                                                ;064C
        POP     BC                                                                ;064D
        POP     AF                                                                ;064E
        RET                                                                       ;064F

CNV:    LD      HL,SEGTB                                                          ;0650
        LD      A,(DE)                                                            ;0653
        CP      $0FF                                                              ;0654
        JR      Z,CNV1                                                            ;0656
        AND     $0F                                                               ;0658
        OR      L                                                                 ;065A
        LD      L,A                                                               ;065B
        LD      A,(HL)                                                            ;065C
CNV1:   LD      (BC),A                                                            ;065D
        INC     BC                                                                ;065E
        INC     DE                                                                ;065F
        RET                                                                       ;0660

;DELAY: GERA ATRASO PARA VARREDURA

DELAY:  PUSH    AF                                                                ;0661
        LD      A,$0FF                                                            ;0662
DEL:    DEC     A                                                                 ;0664
        NOP                                                                       ;0665
        NOP                                                                       ;0666
        JR      NZ,DEL                                                            ;0667
        POP     AF                                                                ;0669
        RET                                                                       ;066A

;ROTINA ATDSP: CARREGA VALORES DO BUFFER DE
;       DISPLAYS NOS DISPLAYS, FAZENDO VARRE-
;       DURA UNICA

ATDSP:  PUSH    HL                                                                ;066B
        PUSH    BC                                                                ;066C
        PUSH    AF                                                                ;066D
        LD      HL,BUFDI                                                          ;066E
        LD      B,6                                                               ;0671
        LD      C,$0DF                                                            ;0673
AT1:    LD      A,(HL)                                                            ;0675
        OUT     ($00),A                                                           ;0676
        LD      A,C                                                               ;0678
        OUT     ($10),A                                                           ;0679
        CALL    DELAY                                                             ;067B
        INC     HL                                                                ;067E
        RRC     C                                                                 ;067F
        DEC     B                                                                 ;0681
        JR      NZ,AT1                                                            ;0682
        LD      A,$0FF                                                            ;0684
        OUT     ($10),A                                                           ;0686
        OUT     ($00),A                                                           ;0688
        POP     AF                                                                ;068A
        POP     BC                                                                ;068B
        POP     HL                                                                ;068C
        RET                                                                       ;068D

;ROTINA DSPHL: CARREGA VALOR DE HL NOS DISPLAYS
;       DE ENDERECO, SEM ALTERAR DISPLAYS DE DADOS
;       E FAZ VARREDURA UNICA

DSPHL:  CALL    DSEND                                                             ;068E
        CALL    CNVEN                                                             ;0691
        CALL    ATDSP                                                             ;0694
        RET                                                                       ;0697

;ROTINA DSPAC: CARREGA VALOR DO ACUMULADOR NOS
;       DISPLAYS DE DADO, SEM ALTERAR DISPLAYS DE
;       ENDERECO E FAZ VARREDURA UNICA

DSPAC:  CALL    DSDAD                                                             ;0698
        CALL    CNVDA                                                             ;069B
        CALL    ATDSP                                                             ;069E
        RET                                                                       ;06A1

;ROTINA INTEC: VERIFICA SE HA TECLA PRESSIONADA:
;       SIM: DA SEU VALOR NO ACUMULADOR
;       NAO: COLOCA FF NO ACUMULADOR

INTEC:  PUSH    HL                                                                ;06A2
        PUSH    DE                                                                ;06A3
        PUSH    BC                                                                ;06A4

        LD      A,$0FF                                                            ;06A5
        OUT     ($00),A                                                           ;06A7
        LD      A,$0DF                                                            ;06A9
        OUT     ($10),A                                                           ;06AB
        IN      A,($20)                                                           ;06AD
        CP      $0FF                                                              ;06AF
        JR      Z,COL2                                                            ;06B1
        LD      B,A                                                               ;06B3
        CALL    DELAY                                                             ;06B4
        CALL    DELAY                                                             ;06B7
        CALL    DELAY                                                             ;06BA
        IN      A,($20)                                                           ;06BD
        CP      B                                                                 ;06BF
        JR      NZ,COL2                                                           ;06C0
        LD      C,1                                                               ;06C2
        CALL    SETSG                                                             ;06C4
        JR      NAOT                                                              ;06C7
COL2:   LD      A,$0EF                                                            ;06C9
        OUT     ($10),A                                                           ;06CB
        IN      A,($20)                                                           ;06CD
        CP      $0FF                                                              ;06CF
        JR      Z,NAOT                                                            ;06D1
        LD      B,A                                                               ;06D3
        CALL    DELAY                                                             ;06D4
        CALL    DELAY                                                             ;06D7
        CALL    DELAY                                                             ;06DA
        IN      A,($20)                                                           ;06DD
        CP      B                                                                 ;06DF
        JR      NZ,NAOT                                                           ;06E0
        LD      C,2                                                               ;06E2
        CALL    SETSG                                                             ;06E4
NAOT:   PUSH    AF                                                                ;06E7
        LD      A,$0FF                                                            ;06E8
        OUT     ($10),A                                                           ;06EA
        POP     AF                                                                ;06EC
        POP     BC                                                                ;06ED
        POP     DE                                                                ;06EE
        POP     HL                                                                ;06EF
        RET                                                                       ;06F0
SETSG:  LD      HL,TBTEC                                                          ;06F1
        LD      E,8                                                               ;06F4
SETS1:  CP      (HL)                                                              ;06F6
        JR      Z,VALID                                                           ;06F7
        INC     HL                                                                ;06F9
        INC     HL                                                                ;06FA
        INC     HL                                                                ;06FB
        DEC     E                                                                 ;06FC
        JR      Z,ACFF                                                            ;06FD
        JR      SETS1                                                             ;06FF
VALID:  INC     HL                                                                ;0701
        DEC     C                                                                 ;0702
        JR      NZ,VALID                                                          ;0703
        LD      A,(HL)                                                            ;0705
        RET                                                                       ;0706
ACFF:   LD      A,$0FF                                                            ;0707
        RET                                                                       ;0709

;ROTINA LETEC: AGUARDA QUE UMA TECLA SEJA
;       PRESSIONADA; DA SEU VALOR NO ACUMULADOR
;       E MANTEM VARREDURA DOS DISPLAYS

LETEC:  CALL    ATDSP                                                             ;070A
        CALL    INTEC                                                             ;070D
        CP      $0FF                                                              ;0710
        JR      NZ,LETEC                                                          ;0712
LETC1:  CALL    ATDSP                                                             ;0714
        CALL    INTEC                                                             ;0717
        CP      $0FF                                                              ;071A
        JR      Z,LETC1                                                           ;071C
        RET                                                                       ;071E

;ROTINA TEMPO: GERA ATRASO DE APROX. 100 MS,
;       MANTENDO A VARREDURA DE DISPLAYS

TEMPO:  PUSH    BC                                                                ;071F
        LD      B,10                                                              ;0720
TP1:    CALL    ATDSP                                                             ;0722
        DEC     B                                                                 ;0725
        JR      NZ,TP1                                                            ;0726
        POP     BC                                                                ;0728
        RET                                                                       ;0729
        NOP                                                                       ;0730

;*********************************
;* GRAVADOR DE EPROM - GEP 32    *
;*                               *
;*      DIGIPLAN IND.COM.LTDA    *
;*      PROIBIDA REPRODUCAO      *
;*********************************

        DS $D5, $FF
        ORG $0800

GRAV:   LD      HL,$0000                                                          ;0800
        LD      A,$80           ;PREPARA 8255                                     ;0803
        OUT     ($73),A         ;COMANDO                                          ;0805
        LD      A,$00                                                             ;0807
        OUT     ($70),A         ;ZERA PA                                          ;0809
        OUT     ($71),A         ;ZERA PB                                          ;080B
        OUT     ($72),A         ;ZERA PC                                          ;080D
                                ;ENDERECO INICIAL   DA EPROM DEVE ESTAR EM "DE"
        NOP                                                                       ;080F
        NOP                                                                       ;0810
        LD      B,$20                                                             ;0811
        LD      C,$00           ; BC COM END. INICIAL DA RAM                      ;0813
INI:    LD      A,E                                                               ;0815
        OUT     ($71),A         ;ENDERECO LSB EM PB                               ;0816
        LD      A,D                                                               ;0818
        AND     $0F             ;ENDERECO MSB EM PC                               ;0819
        OR      $40             ;LIGA VPP                                         ;081B
        OUT     ($72),A         ;SAAI COM MSB E VPP                               ;081D
        LD      A,(BC)                                                            ;081F
        OUT     ($70),A         ;DADO EM PA                                       ;0820
        CALL    DELAYE          ;ATRASO P/ESTABILIZAR SINAIS                      ;0822
        LD      A,D                                                               ;0825
        AND     $0F                                                               ;0826
        OR      $70             ;LIGA LED DE GRAV.E MANTEM VPP                    ;0828
        OUT     ($72),A         ;ZERA CS                                          ;082A
        CALL    DELAYE          ;ATRASA 50MS,TEMPO DE GRAVACAO                    ;082C
        LD      A,D                                                               ;082F
        AND     $0F                                                               ;0830
        OR      $40             ;DESABILITA CS E MANTEM VPP                       ;0832
        OUT     ($72),A                                                           ;0834
        INC     BC              ;INCREMENTA ENDERECO DA RAM                       ;0836
        INC     DE              ;INCREMENTA ENDERECO DA EPROM                     ;0837
        INC     HL              ;CONTA       1KBYTE                               ;0838
        BIT     2,H             ;TEM 1KBYTE?                                      ;0839
        JP      Z,INI                                                             ;083B
        LD      A,D                                                               ;083E
        AND     $0F                                                               ;083F
        OUT     ($72),A                                                           ;0841
        JP      $0000           ;VAI PARA O MONITOR                               ;0843
        NOP                                                                       ;0846
        NOP                                                                       ;0847
        NOP                                                                       ;0848
        NOP                                                                       ;0849
        NOP                                                                       ;084A
        NOP                                                                       ;084B
        NOP                                                                       ;084C
        NOP                                                                       ;084D
        NOP                                                                       ;084E
        NOP                                                                       ;084F
        NOP                                                                       ;0850
        NOP                                                                       ;0851
        NOP                                                                       ;0852
        NOP                                                                       ;0853
        NOP                                                                       ;0854
        NOP                                                                       ;0855
        NOP                                                                       ;0856
        NOP                                                                       ;0857
        NOP                                                                       ;0858
        NOP                                                                       ;0859
        NOP                                                                       ;085A
        NOP                                                                       ;085B
        NOP                                                                       ;085C
        NOP                                                                       ;085D
        NOP                                                                       ;085E
        NOP                                                                       ;085F

DELAYE: PUSH    BC                                                                ;0860
        LD      B,$2B           ;CONSTANTE DE TEMPO                               ;0861
DEL2:   LD      C,$0FF          ;IDEM                                             ;0863
DEL1:   DEC     C               ;CONTA LOOP MENOR                                 ;0865
        JR      NZ,DEL1                                                           ;0866
        DEC     B               ;CONTA LOOP MAIOR                                 ;0868
        JR      NZ,DEL2                                                           ;0869
        POP     BC                                                                ;086B
        RET                                                                       ;086C
LE:     LD      HL,0000         ;ZERA CONTADOR                                    ;086D
                                ;O ENDERECO INICIAL DA EPROM DEVE ESTAR EM "DE"
        LD      A,$90           ;COMANDO PARA PA LER                              ;0870
        OUT     ($73),A                                                           ;0872
        LD      A,$00                                                             ;0874
        OUT     ($71),A         ;ZERA PB                                          ;0876
        OUT     ($72),A         ;ZERA PC                                          ;0878
        LD      B,$20                                                             ;087A
        LD      C,$00           ; BC COM END. INICIAL DA RAM                      ;087C
INI2:   LD      A,E                                                               ;087E
        OUT     ($71),A         ;ESCREVE END. LSB EM PB                           ;087F
        LD      A,D                                                               ;0881
        AND     $0F                                                               ;0882
        OR      $10             ;ESCREVE END.MSB E LIGA CS                        ;0884
        OUT     ($72),A                                                           ;0886
        CALL    DELAY2          ;ATRASA P/ESTABILIZAR                             ;0888
        LD      A,D                                                               ;088B
        AND     $0F                                                               ;088C
        OR      $90             ;ACIONA OE                                        ;088E
        OUT     ($72),A                                                           ;0890
        CALL    DELAY2                                                            ;0892
        IN      A,($70)         ;LE DADO                                          ;0895
        LD      (BC),A          ;CARREGA RAM COM DADO                             ;0897
        INC     BC              ;INCREMENTA END. DA RAM                           ;0898
        INC     DE              ;INCREMENTA END. DA EPROM                         ;0899
        INC     HL              ;INCREMENTA CONTADOR DE 1KBYTE                    ;089A
        LD      A,D                                                               ;089B
        AND     $0F                                                               ;089C
        OUT     ($72),A                                                           ;089E
        BIT     2,H             ;CHECA SE JA TEM 1KBYTE                           ;08A0
        JP      Z,INI2          ;CONTINUA LENDO                                   ;08A2
        JP      $0000           ;VAI PARA MONITOR                                 ;08A5
        NOP                                                                       ;08A8
        NOP                                                                       ;08A9
        NOP                                                                       ;08AA
        NOP                                                                       ;08AB
        NOP                                                                       ;08AC
        NOP                                                                       ;08AD
        NOP                                                                       ;08AE
        NOP                                                                       ;08AF
DELAY2: LD      A,$0FF          ;CARREGA CONTADOR                                 ;08B0
DEL3:   DEC     A               ;DECREMENTA CONTADOR                              ;08B2
        JR      NZ,DEL3         ;CONTINUA CONTANDO OU                             ;08B3
        RET                     ;TEMPO COMPLETADO                                 ;08B5

        END