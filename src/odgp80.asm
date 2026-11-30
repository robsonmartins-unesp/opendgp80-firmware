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
; odgp80.asm

; OpenDGP-80 Monitor Program
;
; This program is a monitor for the OpenDGP-80 computer, providing basic
; input/output and debugging capabilities.
;
; This file is part of the OpenDGP-80 project and is released under the
; MIT License.
;
; This code is based on the original DGP-80 monitor program, licensed by the
; Digiplan Ind. e Com. Ltda. (1987), restored for the historical preservation
; purposes and adapted to the OpenDGP-80 hardware by reverse engineering.
;
; Tools used for reverse engineering and reengineering: z80dasm, z80asm, 
; KiCad, Google Gemini, Visual Studio Code, Cline, Nemotron,
; Github Copilot and other open-source tools (python, sed, awk, etc.).
;

;PROGRAM EQUATES:

ADDR0:          EQU     $27C8   ;EXECUTION ADDRESS
ADDR1:          EQU     $27CA   ;B.P. ADDRESS 1
ADDR2:          EQU     $27CC   ;B.P. ADDRESS 2
BYTE1:          EQU     $27CE   ;BYTE B.P. 1
BYTE2:          EQU     $27CF   ;BYTE B.P. 2
BUFDI:          EQU     $27D0   ;DISPLAY BUFFER
BUFKEY:         EQU     $27D6   ;KEYBOARD BUFFER
CNT:            EQU     $27D8   ;DIGIT COUNTER
LVL:            EQU     $27D9   ;SOFTWARE STATUS
CMD:            EQU     $27DA   ;COMMAND IN EXECUTION
REG:            EQU     $27DB   ;REGISTER VALUE
FLAG:           EQU     $27DC   ;KEYBOARD FLAG
KEY:            EQU     $27DD   ;KEY PRESSED
CNTAD:          EQU     $27DE   ;ADDRESS COUNTER
VSCAN:          EQU     $27DF   ;SCAN VALUE
ADDR:           EQU     $27E0   ;ADDRESS DIGITS
DATA:           EQU     $27E4   ;DATA DIGITS
PORT:           EQU     $27E6   ;PORT ADDRESS
WREER:          EQU     $9F00   ;EEPROM WRITE STUB CODE

;COMMANDS:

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

;TABLE ADDRESSES:

TBSEG:          EQU     $0010
TBREG:          EQU     $0020
TBMSG:          EQU     $0040
TBKEY:          EQU     $004C

        ORG $0000
        JP      START                                                             ;0000
        DEFB    0,0,0,0,0,0,0,0                                                   ;0003
        DEFB    0,0,0,0,0                                                         ;000B

;HEX TO 7-SEGMENT CONVERSION TABLE

        DEFB    $0C0,$0F9,$0A4,$0B0                                               ;0010
        DEFB    $99,$92,$82,$0F8                                                  ;0014
        DEFB    $80,$90,$88,$83                                                   ;0018
        DEFB    $0C6,$0A1,$86,$8E                                                 ;001C

;REGISTER DISPLACEMENT TABLE - 27EEH

        DEFB    0,2,4,$0A,6,8                                                     ;0020
        DEFB    0,0,0,0                                                           ;0026
        DEFB    $0D,$0F,$0E,$11,$10,$0C                                           ;002A

;VECTOR FOR RST 30H SERVICE

        JP      RST6                                                              ;0030
        DEFB    0,0,0,0,0                                                         ;0033

;VECTOR FOR INT SERVICE

        JP      $27EA                                                             ;0038
        DEFB    0,0,0,0,0                                                         ;003B

;16-BIT REGISTER MESSAGE TABLE

        DEFB    $89,$0C7,$0F9,$89                                                 ;0040
        DEFB    $0F9,$91,$0F9,$0AF                                                ;0044
        DEFB    $92,$8C,$8C,$0C6                                                  ;0048

;BUFTEC-TO-KEY CONVERSION TABLE

        DEFB    $0FE,3,$0B                                                        ;004C
        DEFB    $0FD,2,$0A                                                        ;004F
        DEFB    $0FB,1,9                                                          ;0052
        DEFB    $0F7,0,8                                                          ;0055
        DEFB    $0EF,7,$0F                                                        ;0058
        DEFB    $0DF,6,$0E                                                        ;005B
        DEFB    $0BF,5,$0D                                                        ;005E
        DEFB    $7F,4,$0C,0,0                                                     ;0061

;VECTOR FOR NMI SERVICE

        JP      $27E7                                                             ;0066

;PROGRAM STARTS HERE:

START:  LD      SP,$27B0        ;INITIALIZE SP                                    ;0069
        LD      A,$0FF                                                            ;006C
        OUT     ($00),A         ;CLEAR DISPLAYS                                   ;006E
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
        LD      (HL),$0C0       ;0                                                ;0084
        INC     HL                                                                ;0086
        XOR     A                                                                 ;0087
        LD      B,9                                                               ;0088
START1: LD      (HL),A          ;INITIALIZE VARIABLES                             ;008A
        INC     HL                                                                ;008B
        DEC     B                                                                 ;008C
        JR      NZ,START1                                                         ;008D
        INC     HL                                                                ;008F
        LD      B,6                                                               ;0090
        CPL                                                                       ;0092
START2: LD      (HL),A          ;INITIALIZE ADDR AND DATA                         ;0093
        INC     HL              ;       WITH FF                                   ;0094
        DEC     B                                                                 ;0095
        JR      NZ,START2                                                         ;0096

;DISPLAY SCAN STARTS HERE

SCAN1:  LD      A,$0DF                                                            ;0098
        LD      (VSCAN),A       ;INITIALIZE VSCAN                                 ;009A
        LD      HL,BUFDI                                                          ;009D
SCAN2:  LD      A,(HL)                                                            ;00A0
        OUT     ($00),A         ;SEND DATA TO DIGIT                               ;00A1
        LD      A,(VSCAN)                                                         ;00A3
        OUT     ($10),A         ;SELECT DIGIT                                     ;00A6
        RRCA                                                                      ;00A8
        LD      (VSCAN),A       ;UPDATE VSCAN                                     ;00A9
        CP      $0EF            ;VERIFY IF LINE                                   ;00AC
        JP      Z,SCAN3         ;       KEYBOARD                                  ;00AE

        CP      $0F7                                                              ;00B1
        JP      Z,KEY0                                                            ;00B3
SCAN4:  INC     HL                                                                ;00B6
        CALL    CHKLD           ;CHECK IF LOAD BUTTON                             ;00B7
        NOP                     ;      IS PRESSED (E51-USB)                       ;00BA
        NOP                                                                       ;00BB
        NOP                                                                       ;00BC
        LD      A,$0FF          ;CLEAR DISPLAY                                    ;00BD
        OUT     ($10),A                                                           ;00BF
        LD      A,(VSCAN)                                                         ;00C1
        CP      $7F             ;VERIFY IF FINISHED                               ;00C4
        JR      NZ,SCAN2                                                          ;00C6
        JR      SCAN1                                                             ;00C8

;RESTART 30H ROUTINE: SAVES REGISTERS IN MEMORY AND
;       SHOWS LAST PC AND FLAGS ON DISPLAYS

RST6:   DI                                                                        ;00CA
        LD      ($27EE),HL      ;SAVE HL                                          ;00CB
        POP     HL              ;GET PC                                           ;00CE
        DEC     HL                                                                ;00CF
        LD      ($27F6),HL      ;SAVE PC                                          ;00D0
        PUSH    AF                                                                ;00D3
        POP     HL                                                                ;00D4
        LD      ($27FA),HL      ;SAVE AF                                          ;00D5
        LD      ($27FC),BC      ;SAVE BC                                          ;00D8
        LD      ($27FE),DE      ;SAVE DE                                          ;00DC
        LD      ($27F0),IX      ;SAVE IX                                          ;00E0
        LD      ($27F2),IY      ;SAVE IY                                          ;00E4
        LD      ($27F4),SP      ;SAVE SP                                          ;00E8
        LD      A,I                                                               ;00EC
        LD      H,A                                                               ;00EE
        LD      A,R                                                               ;00EF
        LD      L,A                                                               ;00F1
        LD      ($27F8),HL      ;SAVE IR                                          ;00F2
        EXX                     ;GET SECONDARY REGISTERS                          ;00F5
        EX      AF,AF'                                                            ;00F6
        LD      ($27C0),HL      ;SAVE HL'                                         ;00F7
        LD      ($27BA),A       ;SAVE A'                                          ;00FA
        PUSH    AF                                                                ;00FD
        POP     HL                                                                ;00FE
        LD      A,L                                                               ;00FF
        LD      ($27BF),A       ;SAVE F'                                          ;0100
        LD      A,B                                                               ;0103
        LD      ($27BB),A       ;SAVE B'                                          ;0104
        LD      A,C                                                               ;0107
        LD      ($27BC),A       ;SAVE C'                                          ;0108
        LD      A,D                                                               ;010B
        LD      ($27BD),A       ;SAVE D'                                          ;010C
        LD      A,E                                                               ;010F
        LD      ($27BE),A       ;SAVE E'                                          ;0110
        LD      HL,($27F6)      ;GET LAST PC                                      ;0113
        CALL    DSAD            ;LOAD INTO ADDR                                   ;0116
        LD      A,($27FA)       ;GET FLAGS                                        ;0119
        CALL    DSDT            ;LOAD INTO DATA                                   ;011C
        CALL    CNVDS           ;SHOW ON DISPLAYS                                 ;011F
        XOR     A                                                                 ;0122
        LD      (LVL),A         ;MAKE LVL=0                                       ;0123
        LD      A,(CNTAD)       ;VERIFY IF B.P. OCCURRED                          ;0126
        OR      A                                                                 ;0129
        JP      Z,WAIT                                                            ;012A
        LD      A,(BYTE1)       ;RESTORE BYTE1                                    ;012D
        LD      HL,(ADDR1)                                                        ;0130
        LD      (HL),A                                                            ;0133
        LD      A,(CNTAD)                                                         ;0134
        DEC     A               ;ANOTHER B.P.?                                    ;0137
        LD      (CNTAD),A                                                         ;0138
        JP      Z,WAIT                                                            ;013B
        LD      A,(BYTE2)       ;RESTORE BYTE2                                    ;013E
        LD      HL,(ADDR2)                                                        ;0141
        LD      (HL),A                                                            ;0144
        XOR     A               ;CLEAR CNTAD                                      ;0145
        LD      (CNTAD),A                                                         ;0146
WAIT:   CALL    INKEY           ;KEYBOARD FREE?                                   ;0149
        CP      $0FF            ;NO: WAIT                                         ;014C
        JR      NZ,WAIT                                                           ;014E
        JP      SCAN1                                                             ;0150

;AT THIS POINT, A KEY IS PRESSED, CONFIRMED,
;       INTERPRETED AND SAVED IN KEY

SCAN3:  IN      A,($20)         ;READ KEYBOARD AND SAVE                           ;0153
        LD      (BUFKEY),A                                                        ;0155
        JP      SCAN4                                                             ;0158
KEY0:   PUSH    HL                                                                ;015B
        IN      A,($20)         ;READ KEYBOARD AND SAVE                           ;015C
        LD      (BUFKEY+1),A                                                      ;015E
        CP      $0FF            ;NO KEY?                                          ;0161
        JR      NZ,KEY1                                                           ;0163
        LD      A,(BUFKEY)                                                        ;0165
        CP      $0FF            ;NO KEY?                                          ;0168
        JR      NZ,KEY3                                                           ;016A
KEY2:   LD      A,$0FF                                                            ;016C
        LD      (KEY),A         ;MAKE KEY=FF                                      ;016E
        XOR     A                                                                 ;0171
        LD      (FLAG),A        ;MAKE FLAG=0                                      ;0172
KEY21:  POP     HL                                                                ;0175
        JP      SCAN4           ;RETURN TO SCAN                                   ;0176
KEY1:   LD      A,(BUFKEY)                                                        ;0179
        CP      $0FF            ;NO KEY?                                          ;017C
        JR      NZ,KEY2                                                           ;017E
        LD      A,(BUFKEY+1)                                                      ;0180
KEY3:   LD      HL,TBKEY        ;SEARCH VALUE IN TABLE                            ;0183
        LD      B,8                                                               ;0186
KEY4:   CP      (HL)                                                              ;0188
        JR      Z,KEY5                                                            ;0189
        INC     HL                                                                ;018B
        INC     HL                                                                ;018C
        INC     HL                                                                ;018D
        DEC     B                                                                 ;018E
        JR      NZ,KEY4                                                           ;018F
        JR      KEY2            ;IF NOT FOUND, RETURN                             ;0191
KEY5:   LD      A,(BUFKEY+1)    ;CORRECT HL, CONFIRM COLUMN                       ;0193
        INC     HL              ;       OF KEYBOARD                               ;0196
        CP      $0FF                                                              ;0197
        JR      Z,KEY6                                                            ;0199
        INC     HL                                                                ;019B
KEY6:   LD      B,(HL)          ;READ KEY AND SAVE IN B                           ;019C
        LD      A,(FLAG)        ;VERIFY FLAG                                      ;019D
        OR      A                                                                 ;01A0
        JR      NZ,KEY7                                                           ;01A1
        LD      A,B             ;IF FLAG=0, SAVE KEY,                             ;01A3
        LD      (KEY),A         ;       MAKE FLAG=0F AND                          ;01A4
        LD      A,$0F           ;       RETURN                                    ;01A7
        LD      (FLAG),A                                                          ;01A9
        POP     HL                                                                ;01AC
        JP      SCAN4                                                             ;01AD
KEY7:   LD      A,(KEY)                                                           ;01B0
        CP      B               ;KEY=CONVERSION?                                  ;01B3
        JR      NZ,KEY2                                                           ;01B4
        LD      A,(FLAG)        ;FLAG=FF?                                         ;01B6
        CP      $0FF                                                              ;01B9
        JR      NZ,KEY8                                                           ;01BB
        POP     HL              ;RETURN                                           ;01BD
        JP      SCAN4                                                             ;01BE
KEY8:   LD      A,$0FF          ;NO: MAKE FLAG=FF AND                             ;01C1
        LD      (FLAG),A        ;       EXECUTE COMMAND                           ;01C3

        LD      A,(LVL)         ;VERIFY LVL                                       ;01C6
        OR      A                                                                 ;01C9
        JR      Z,LVL0                                                            ;01CA
        CP      1                                                                 ;01CC
        JR      Z,LVL1                                                            ;01CE
        CP      2                                                                 ;01D0
        JP      Z,LVL2                                                            ;01D2
        CP      3                                                                 ;01D5
        JP      Z,LVL3                                                            ;01D7
        CP      4                                                                 ;01DA
        JP      Z,LVL4                                                            ;01DC
        JP      LVL5                                                              ;01DF

;LVL 0: ACCEPTS COMMANDS

LVL0:   LD      A,(KEY)                                                           ;01E2
        CP      6               ;KEY <6: NOT A COMMAND                            ;01E5
        JP      C,KEY21                                                           ;01E7
        CP      INC             ;INC: NOT A COMMAND                               ;01EA
        JP      Z,KEY21                                                           ;01EC
        CP      DEC             ;DEC: NOT A COMMAND                               ;01EF
        JP      Z,KEY21                                                           ;01F1
LVL00:  LD      HL,ADDR         ;IF COMMAND, CLEAR                                ;01F4
        LD      B,6             ;       DISPLAY                                   ;01F7
LVL01:  LD      (HL),$0FF                                                         ;01F9
        INC     HL                                                                ;01FB
        DEC     B                                                                 ;01FC
        JR      NZ,LVL01                                                          ;01FD
        CALL    CNVDS                                                             ;01FF
        LD      A,(KEY)                                                           ;0202
        LD      (CMD),A         ;SAVE KEY IN CMD                                  ;0205
        CP      XRG                                                               ;0208
        JR      NZ,LVL02                                                          ;020A

        LD      A,3             ;IF XRG, MAKE LVL=3                               ;020C
        LD      (LVL),A         ;       AND RETURN                                ;020E
        JP      KEY21                                                             ;0211
LVL02:  CP      XRGL                                                              ;0214
        JR      NZ,LVL03                                                          ;0216
        LD      A,4             ;IF XRG', MAKE LVL=4                              ;0218
        LD      (LVL),A         ;       AND RETURN                                ;021A
        JP      KEY21                                                             ;021D
LVL03:  CP      IN                                                                ;0220
        JR      NZ,LVL05                                                          ;0222
LVL04:  LD      A,5             ;IN OR OUT: MAKE LVL=5,                           ;0224
        LD      (LVL),A         ;  CNT=2, PLACE P IN                              ;0226
        LD      A,2             ;  DISPLAY AND RETURN                             ;0229
        LD      (CNT),A                                                           ;022B
        LD      A,$8C                                                             ;022E
        LD      (BUFDI),A                                                         ;0230
        JP      KEY21                                                             ;0233
LVL05:  CP      OUT                                                               ;0236
        JR      Z,LVL04                                                           ;0238
        LD      A,1             ;OTHER CMDS: LVL=1,                               ;023A
        LD      (LVL),A         ;  CNT=4 AND RETURN                               ;023C
        LD      A,4                                                               ;023F
        LD      (CNT),A                                                           ;0241
        JP      KEY21                                                             ;0244

;LVL 1: RECEIVES ADDRESS DIGITS

LVL1:   LD      HL,$27E4        ;BUILD ADDR. FOR INSERT                           ;0247
        LD      A,(CNT)         ;   DIGIT, CHECK CNT                              ;024A
        LD      B,A                                                               ;024D
        LD      A,L                                                               ;024E
        SUB     B                                                                 ;024F
        LD      L,A                                                               ;0250
        LD      A,(KEY)                                                           ;0251
        LD      (HL),A          ;SAVE KEY IN ADDR                                 ;0254
        CALL    CNVAD           ;UPDATE BUFDI (ADDR.)                             ;0255
        LD      A,(CNT)                                                           ;0258
        DEC     A                                                                 ;025B
        LD      (CNT),A                                                           ;025C
        JR      Z,N1                                                              ;025F
        CP      3               ;VERIFY IF DIGIT 1                                ;0261
        JP      NZ,KEY21                                                          ;0263
        LD      A,(CMD)                                                           ;0266
        CP      XRGL            ;XRG OR XRG' COMMAND?                             ;0269
        JR      Z,N0                                                              ;026B
        CP      XRG                                                               ;026D
        JP      NZ,KEY21                                                          ;026F
N0:     LD      A,$0FF          ;CLEAR DIGITS 2,3 AND 4                           ;0272
        LD      (ADDR+1),A      ;  BEFORE RETURNING                               ;0274
        LD      (ADDR+2),A                                                        ;0277
        LD      (ADDR+3),A                                                        ;027A
        CALL    CNVAD                                                             ;027D
        JP      KEY21                                                             ;0280
N1:     LD      A,(CMD)         ;CNT=0: VERIFY CMD.                               ;0283
        CP      DSP                                                               ;0286
        JR      NZ,LVL11                                                          ;0288
        CALL    RT1             ;CMD DSP: READ ADDR, PUT                          ;028A
        LD      A,3             ;   IN DATA AND BUFDI, MAKE                       ;028D
        LD      (LVL),A         ;   LVL=3 AND RETURN                              ;028F
        JP      KEY21                                                             ;0292
LVL11:  CP      INS                                                               ;0295
        JR      NZ,LVL13                                                          ;0297
LVL12:  LD      A,2             ;CMD INS: LVL=CNT=2                               ;0299
        LD      (LVL),A                                                           ;029B
        LD      (CNT),A                                                           ;029E
        JP      KEY21                                                             ;02A1
LVL13:  CP      SUB                                                               ;02A4
        JR      NZ,LVL14                                                          ;02A6
        CALL    RT1             ;CMD SUB: READ ADDR, PUT                          ;02A8
        JR      LVL12           ;   IN DATA AND BUFDI, MAKE                       ;02AB
LVL14:  CP      EXEC            ;   LVL=CNT=2 AND RET.                            ;02AD
        JR      NZ,LVL15                                                          ;02AF
        LD      A,3             ;CMD EXEC: MAKE LVL=3                             ;02B1
        LD      (LVL),A         ;  RETURN                                         ;02B3
        JP      KEY21                                                             ;02B6
LVL15:  CP      XRG                                                               ;02B9
        JR      NZ,LVL16                                                          ;02BB
        LD      A,(REG)         ;CMD XRG: PLACE ADDR                              ;02BD
        LD      C,A             ;   IN REGISTER                                   ;02C0
        LD      B,0                                                               ;02C1
        LD      HL,$27EE                                                          ;02C3
        ADD     HL,BC                                                             ;02C6
        EX      DE,HL           ;SAVE REG. ADDR IN DE                             ;02C7
        CALL    MNAD            ;BUILD ADDR VALUE                                 ;02C8

        EX      DE,HL                                                             ;02CB
        LD      (HL),E          ;TRANSFER TO REGISTER                             ;02CC
        INC     HL                                                                ;02CD
        LD      (HL),D                                                            ;02CE
LVL155: XOR     A               ;MAKE LVL=0 AND RETURN                            ;02CF
        LD      (LVL),A                                                           ;02D0
        JP      KEY21                                                             ;02D3
LVL16:  CALL    MNAD            ;CMD XRG': SAVE ADDR                              ;02D6
        LD      ($27C0),HL      ;   AT HL POSITION                                ;02D9
        JR      LVL155                                                            ;02DC

;LVL 2: RECEIVES DATA DIGITS

LVL2:   LD      HL,$27E6        ;BUILD ADDR. FOR INSERTION                        ;02DE
        LD      A,(CNT)         ;   OF DIGIT, CHECK CNT                           ;02E1
        LD      B,A                                                               ;02E4
        LD      A,L                                                               ;02E5
        SUB     B                                                                 ;02E6
        LD      L,A                                                               ;02E7
        LD      A,(KEY)         ;SAVE KEY IN DATA                                 ;02E8
        LD      (HL),A                                                            ;02EB
        CALL    CNVDT           ;UPDATE BUFDI                                     ;02EC
        LD      A,(CNT)                                                           ;02EF
        DEC     A               ;DECREMENT CNT                                    ;02F2
        LD      (CNT),A                                                           ;02F3
        JR      Z,LVL21                                                           ;02F6
        LD      A,$0FF          ;CNT<>0: CLEAR DIGIT 2                            ;02F8
        LD      ($27E5),A       ;   OF DATA                                       ;02FA
        LD      A,(CMD)                                                           ;02FD
        CP      INS             ;CMD INS: UPDATE ADDR.                            ;0300
        CALL    Z,CNVAD                                                           ;0302
        CALL    CNVDT           ;UPDATE DATA DISPLAY                              ;0305
        JP      KEY21                                                             ;0308
LVL21:  LD      A,(CMD)         ;CNT=0: VERIFY CMD                                ;030B
        CP      INS                                                               ;030E
        JR      NZ,LVL22                                                          ;0310
        LD      A,2             ;IF INS, MAKE CNT=2                               ;0312
        LD      (CNT),A                                                           ;0314
        CALL    MNDT            ;BUILD DATA IN ACC.                               ;0317
        CALL    MNAD            ;BUILD ADDR IN HL                                 ;031A
        LD      (HL),A          ;TRANSFER DATA TO ADDR                            ;031D
        INC     HL              ;INCREMENT ADDR                                   ;031E
        CALL    DSAD            ;UPDATE ADDR; RETURN                              ;031F
        JP      KEY21                                                             ;0322
LVL22:  CP      SUB                                                               ;0325
        JR      NZ,LVL23                                                          ;0327
        XOR     A               ;IF SUB, MAKE LVL=0                               ;0329
        LD      (LVL),A                                                           ;032A
        CALL    MNDT            ;BUILD DATA IN ACC.                               ;032D
        CALL    MNAD            ;BUILD ADDR IN HL                                 ;0330
        LD      (HL),A          ;TRANSFER DATA TO ADDR                            ;0333
        JP      KEY21                                                             ;0334
LVL23:  CP      XRG                                                               ;0337
        JR      NZ,LVL24                                                          ;0339
        LD      A,(REG)         ;CMD XRG: TRANSFER DATA                           ;033B
        LD      C,A             ;   TO REGISTER                                   ;033E
        LD      B,0                                                               ;033F
        LD      HL,$27EE                                                          ;0341
        ADD     HL,BC                                                             ;0344
LVL235: CALL    MNDT            ;BUILD DATA IN ACC.                               ;0345
        LD      (HL),A          ;SAVE DATA AT REG. POS.                           ;0348
LVL25:  XOR     A               ;MAKE LVL=0 AND RETURN                            ;0349
        LD      (LVL),A                                                           ;034A
        JP      KEY21                                                             ;034D
LVL24:  CP      OUT                                                               ;0350
        JR      NZ,LVL26                                                          ;0352
        LD      A,(PORT)        ;SAVE PORT IN C                                   ;0354
        LD      C,A                                                               ;0357
        CALL    MNDT            ;BUILD DATA IN ACC.                               ;0358
        OUT     (C),A           ;TRANSFER TO PORT                                 ;035B
        JR      LVL25                                                             ;035D
LVL26:  LD      A,(REG)         ;REGISTER TO BE ALTERED                           ;035F
        LD      HL,$27B0                                                          ;0362
        ADD     A,L             ;BUILD ADDR IN RAM                                ;0365
        LD      L,A                                                               ;0366
        JR      LVL235                                                            ;0367

;LVL 3: ACCEPTS ONE KEY AND MAKES DECISION

LVL3:   LD      A,(CMD)         ;VERIFY COMMAND                                   ;0369
        CP      DSP                                                               ;036C
        JR      NZ,LVL34                                                          ;036E
        LD      A,(KEY)         ;CMD DSP: WAIT INC/DEC                            ;0370
        CP      INC                                                               ;0373

        JR      NZ,LVL32                                                          ;0375
        CALL    MNAD            ;IF INC, INCREMENT ADDR                           ;0377
        INC     HL                                                                ;037A
LVL31:  CALL    DSAD            ;UPDATE ADDR                                      ;037B
        LD      A,(HL)          ;GET NEW CONTENT                                  ;037E
        CALL    DSDT            ;UPDATE DATA                                      ;037F
        CALL    CNVDS           ;UPDATE BUFDI; RETURN                             ;0382
        JP      KEY21                                                             ;0385
LVL32:  CP      DEC                                                               ;0388
        JR      NZ,LVL33                                                          ;038A
        CALL    MNAD            ;IF DEC, DECREMENT ADDR                           ;038C
        DEC     HL                                                                ;038F
        JR      LVL31                                                             ;0390
LVL33:  CP      6               ;OTHER CMD: MAKE LVL=0                            ;0392
        JP      C,KEY21         ;   AND RETURN TO LVL 0                           ;0394
        XOR     A                                                                 ;0397
        LD      (LVL),A                                                           ;0398
        LD      A,(KEY)                                                           ;039B
        JP      LVL00                                                             ;039E
LVL34:  CP      XRG                                                               ;03A1
        JP      NZ,LVL37                                                          ;03A3
        LD      A,(KEY)         ;CMD XRG: WHICH REGISTER?                         ;03A6
        CP      $0A                                                               ;03A9
        JR      C,LVL35                                                           ;03AB
        LD      HL,$27D0        ;8-BIT REGISTER:                                  ;03AD
        LD      (HL),$0FF                                                         ;03B0
        INC     HL                                                                ;03B2
        LD      (HL),$0FF                                                         ;03B3
        INC     HL                                                                ;03B5
        LD      (HL),$0AF       ;PLACE "r" IN DISPLAY                             ;03B6
        INC     HL                                                                ;03B8
        LD      DE,TBSEG        ;CONVERT KEY TO 7-SEG                             ;03B9
        OR      E                                                                 ;03BC
        LD      E,A                                                               ;03BD
        LD      A,(DE)                                                            ;03BE
        LD      (HL),A          ;IDENTIFY REG IN BUFDI                            ;03BF
        LD      HL,TBREG                                                          ;03C0
        LD      A,(KEY)                                                           ;03C3
        OR      L                                                                 ;03C6
        LD      L,A                                                               ;03C7
        LD      A,(HL)          ;GET DISPLACEMENT IN RAM                          ;03C8
        LD      (REG),A         ;SAVE IN REG                                      ;03C9
        LD      HL,$27EE                                                          ;03CC
        ADD     A,L                                                               ;03CF
        LD      L,A                                                               ;03D0
        LD      A,(HL)          ;GET REG CONTENT                                  ;03D1
        CALL    DSDT            ;TRANSFER TO DATA                                 ;03D2
        CALL    CNVDT           ;ACTIVATE BUFDI                                   ;03D5
        LD      A,2                                                               ;03D8
        LD      (CNT),A         ;MAKE CNT=LVL=2; RETURN                           ;03DA
        LD      (LVL),A                                                           ;03DD
        JP      KEY21                                                             ;03E0
LVL35:  CP      6               ;IF NOT REGISTER KEY,                             ;03E3
        JP      NC,KEY21        ;   RETURN                                        ;03E5
        LD      HL,TBREG                                                          ;03E8
        LD      A,(KEY)                                                           ;03EB
        OR      L                                                                 ;03EE
        LD      L,A                                                               ;03EF
        LD      A,(HL)          ;GET DISPLACEMENT IN RAM                          ;03F0
        LD      (REG),A         ;SAVE IN REG                                      ;03F1
        LD      HL,$27EE                                                          ;03F4
        ADD     A,L                                                               ;03F7
        LD      L,A             ;POSITION HL TO REGISTER                          ;03F8
        LD      E,(HL)          ;READ REG.L                                       ;03F9
        INC     HL                                                                ;03FA
        LD      D,(HL)          ;READ REG.H                                       ;03FB
        EX      DE,HL           ;SAVE REG CONTENT IN HL                           ;03FC
        CALL    DSAD            ;PLACE IN ADDR                                    ;03FD
        CALL    CNVAD           ;UPDATE BUFDI                                     ;0400
        LD      HL,TBMSG                                                          ;0403
        LD      A,(KEY)                                                           ;0406
        RLCA                                                                      ;0409
        OR      L                                                                 ;040A
        LD      L,A             ;POSITION HL TO MESSAGE                           ;040B
        LD      A,(HL)          ;                                                 ;040C
        LD      ($27D4),A       ;MESSAGE DIGIT 1                                  ;040D
        INC     HL                                                                ;0410
        LD      A,(HL)                                                            ;0411
        LD      ($27D5),A       ;MESSAGE DIGIT 2                                  ;0412
        LD      A,(KEY)                                                           ;0415
        CP      4                                                                 ;0418
        JR      C,LVL36                                                           ;041A
        XOR     A               ;SP OR PC: MAKE LVL=0                             ;041C
        LD      (LVL),A         ;   AND RETURN                                    ;041D
        JP      KEY21                                                             ;0420

LVL36:  LD      A,1                                                               ;0423
        LD      (LVL),A         ;OTHERS: MAKE LVL=1,                              ;0425
        LD      A,4             ;   CNT=4 AND RETURN                              ;0428
        LD      (CNT),A                                                           ;042A
        JP      KEY21                                                             ;042D
LVL37:  LD      A,(KEY)         ;CMD EXEC: VERIFY KEY                             ;0430
        CP      EXEC                                                              ;0433
        JR      Z,LVL39                                                           ;0435
        LD      A,(CNTAD)       ;KEY<>EXEC: VERIFY CNTAD                          ;0437
        CP      2                                                                 ;043A
        JP      Z,KEY21         ;WITH CNTAD=2, RETURN                             ;043C
        CALL    MNAD            ;WITH CNTAD<2, SAVE ADDR                          ;043F
        EX      DE,HL           ;   IN DE                                         ;0442
        LD      A,(CNTAD)                                                         ;0443
        RLCA                                                                      ;0446
        LD      HL,$27C8                                                          ;0447
        ADD     A,L                                                               ;044A
        LD      L,A             ;BUILD ADDR1 IN HL                                ;044B
        LD      (HL),E          ;SAVE ADDR IN ADDR1                               ;044C
        INC     HL                                                                ;044D
        LD      (HL),D                                                            ;044E
        LD      HL,ADDR         ;CLEAR THE DISPLAY                                ;044F
        LD      B,6                                                               ;0452
LVL38:  LD      (HL),$0FF                                                         ;0454
        INC     HL                                                                ;0456
        DEC     B                                                                 ;0457
        JR      NZ,LVL38                                                          ;0458
        CALL    CNVDS                                                             ;045A
        LD      A,(CNTAD)                                                         ;045D
        INC     A               ;INCREMENT CNTAD                                  ;0460
        LD      (CNTAD),A                                                         ;0461
        LD      A,1             ;MAKE LVL=1, CNT=4 AND                            ;0464
        LD      (LVL),A         ;   GO TO LVL1                                    ;0466
        LD      A,4                                                               ;0469
        LD      (CNT),A                                                           ;046B
        JP      LVL1                                                              ;046E
LVL39:  CALL    MNAD            ;IF EXEC, SAVE ADDR                               ;0471
        EX      DE,HL           ;   IN DE                                         ;0474
        LD      A,(CNTAD)                                                         ;0475
        RLCA                                                                      ;0478
        LD      HL,$27C8                                                          ;0479
        ADD     A,L                                                               ;047C
        LD      L,A             ;BUILD ADDR1 IN HL                                ;047D
        LD      (HL),E          ;SAVE ADDR IN ADDR1                               ;047E
        INC     HL                                                                ;047F
        LD      (HL),D                                                            ;0480
        LD      A,$0FF          ;CLEAR DISPLAYS                                   ;0481
        OUT     ($00),A                                                           ;0483
        OUT     ($10),A                                                           ;0485
        LD      HL,ADDR         ;DEFINE IN RAM ALL THE                            ;0487
        LD      B,6             ;   DISPLAYS CLEARED                              ;048A
LVL3A:  LD      (HL),A                                                            ;048C
        INC     HL                                                                ;048D
        DEC     B                                                                 ;048E
        JR      NZ,LVL3A                                                          ;048F
        CALL    CNVDS                                                             ;0491
        LD      HL,($27BB)                                                        ;0494
        LD      B,L             ;LOAD B'                                          ;0497
        LD      C,H             ;LOAD C'                                          ;0498
        LD      HL,($27BD)                                                        ;0499
        LD      D,L             ;LOAD D'                                          ;049C
        LD      E,H             ;LOAD E'                                          ;049D
        LD      HL,($27BF)                                                        ;049E
        LD      A,($27BA)                                                         ;04A1
        LD      H,A                                                               ;04A4
        PUSH    HL                                                                ;04A5
        POP     AF              ;LOAD AF'                                         ;04A6
        LD      HL,($27C0)      ;LOAD HL'                                         ;04A7
        EXX                     ;SAVE SECONDARY REGISTERS                         ;04AA
        EX      AF,AF'                                                            ;04AB
        LD      IX,($27F0)      ;LOAD IX                                          ;04AC
        LD      IY,($27F2)      ;LOAD IY                                          ;04B0
        LD      HL,$27F8                                                          ;04B4
        LD      A,(HL)          ;GET R                                            ;04B7
        LD      R,A                                                               ;04B8
        INC     HL                                                                ;04BA
        LD      A,(HL)          ;GET I                                            ;04BB
        LD      I,A                                                               ;04BC
        INC     HL                                                                ;04BE
        LD      C,(HL)          ;GET F                                            ;04BF
        INC     HL                                                                ;04C0
        LD      B,(HL)          ;GET A                                            ;04C1
        PUSH    BC                                                                ;04C2

        LD      BC,($27FC)      ;LOAD BC                                          ;04C3
        LD      DE,($27FE)      ;LOAD DE                                          ;04C7
        LD      A,(CNTAD)                                                         ;04CB
        OR      A               ;VERIFY IF THERE IS B.P.                          ;04CE
        JR      Z,LVL3C                                                           ;04CF
        CP      1                                                                 ;04D1
        JR      Z,LVL3B                                                           ;04D3
        LD      HL,(ADDR2)                                                        ;04D5
        LD      A,(HL)                                                            ;04D8
        LD      (BYTE2),A       ;SAVE B.P.2 CONTENT                               ;04D9
        LD      (HL),$0F7       ;PLACE RST30H                                     ;04DC
LVL3B:  LD      HL,(ADDR1)                                                        ;04DE
        LD      A,(HL)                                                            ;04E1
        LD      (BYTE1),A       ;SAVE B.P.1 CONTENT                               ;04E2
        LD      (HL),$0F7       ;PLACE RST30H                                     ;04E5
LVL3C:  POP     AF              ;LOAD AF                                          ;04E7
        LD      HL,(ADDR0)                                                        ;04E8
        PUSH    HL              ;SAVE EXECUTION ADDRESS                           ;04EB
        LD      HL,($27EE)      ;LOAD HL                                          ;04EC
        RET                     ;JUMP TO USER                                     ;04EF
                                ;   PROGRAM EXECUTION

;LVL 4: EXECUTES XRG' COMMAND

LVL4:   LD      A,(KEY)                                                           ;04F0
        CP      $0A             ;VALID KEY?                                       ;04F3
        JR      C,LVL4H                                                           ;04F5
        LD      (ADDR+2),A      ;SHOW IN DISPLAY                                  ;04F7
        LD      (REG),A                                                           ;04FA
        CALL    CNVAD                                                             ;04FD
        LD      A,$0AF                                                            ;0500
        LD      (BUFDI+1),A     ;PLACE "R"                                        ;0502
        LD      A,$0DF                                                            ;0505
        LD      (BUFDI+3),A     ;PLACE "'"                                        ;0507
        LD      HL,$27B0        ;POSITION POINTER                                 ;050A
        LD      A,(KEY)                                                           ;050D
        OR      L                                                                 ;0510
        LD      L,A                                                               ;0511
        LD      A,(HL)          ;GET CONTENT                                      ;0512
        CALL    DSDT                                                              ;0513
        CALL    CNVDT           ;SHOW IN DISPLAY                                  ;0516
        LD      A,2                                                               ;0519
        LD      (LVL),A         ;LVL=CNT=2                                        ;051B
        LD      (CNT),A                                                           ;051E
        JP      KEY21           ;RETURN                                           ;0521
LVL4H:  OR      A                                                                 ;0524
        JP      NZ,KEY21        ;INVALID KEY: RETURN                              ;0525
        LD      HL,($27C0)                                                        ;0528
        CALL    DSAD                                                              ;052B
        CALL    CNVAD           ;SHOW HL'                                         ;052E
        LD      A,$089          ;"H"                                              ;0531
        LD      (BUFDI+4),A                                                       ;0533
        LD      A,$0C5          ;"L'"                                             ;0536
        LD      (BUFDI+5),A                                                       ;0538
        LD      A,1             ;MAKE LVL=1, CNT=4                                ;053B
        LD      (LVL),A         ;   AND RETURN                                    ;053D
        LD      A,4                                                               ;0540
        LD      (CNT),A                                                           ;0542
        JP      KEY21                                                             ;0545

;LVL 5: EXECUTES IN AND OUT COMMANDS

LVL5:   LD      A,(CNT)                                                           ;0548
        DEC     A                                                                 ;054B
        LD      (CNT),A         ;VERIFY WHICH DIGIT                               ;054C
        JR      Z,SEC                                                             ;054F
        LD      A,(KEY)         ;RECEIVE DIGIT 1                                  ;0551
        LD      (PORT),A                                                          ;0554
        LD      (ADDR+2),A      ;SAVE IN PORT AND ADDR                            ;0557
        CALL    CNVAD           ;SHOW IN DISPLAY                                  ;055A
        LD      A,$08C                                                            ;055D
        LD      (BUFDI),A       ;SHOW "P"                                         ;055F
        JP      KEY21                                                             ;0562
SEC:    LD      A,(PORT)        ;RECEIVE DIGIT 2                                  ;0565
        RLCA                                                                      ;0568
        RLCA                                                                      ;0569
        RLCA                                                                      ;056A
        RLCA                                                                      ;056B
        LD      B,A                                                               ;056C
        LD      A,(KEY)                                                           ;056D
        OR      B               ;COMBINE WITH DIGIT 1                             ;0570
        LD      (PORT),A        ;SAVE IN PORT                                     ;0571
        LD      A,(KEY)                                                           ;0574
        LD      (ADDR+3),A      ;SHOW IN DISPLAY                                  ;0577

        CALL    CNVAD                                                             ;057A
        LD      A,$08C                                                            ;057D
        LD      (BUFDI),A       ;SHOW "P"                                         ;057F
        LD      A,(CMD)         ;VERIFY WHICH COMMAND                             ;0582
        CP      IN                                                                ;0585
        JR      NZ,COUT                                                           ;0587
        LD      A,(PORT)        ;IF IN, READ PORT                                 ;0589
        LD      C,A                                                               ;058C
        IN      A,(C)                                                             ;058D
        CALL    DSDT                                                              ;058F
        CALL    CNVDT           ;SHOW IN DISPLAY                                  ;0592
        XOR     A                                                                 ;0595
        LD      (LVL),A                                                           ;0596
        JP      KEY21                                                             ;0599
COUT:   LD      A,2             ;IF OUT, MAKE LVL=2                               ;059C
        LD      (LVL),A         ;   CNT=2 AND RETURN                              ;059E
        LD      (CNT),A                                                           ;05A1
        JP      KEY21                                                             ;05A4

;UTILIZED ROUTINES:

;RT1: READS CONTENT OF POSITION GIVEN BY ADDR, PLACES IN
;      DATA AND BUFDI

RT1:    PUSH    HL                                                                ;05A7
        PUSH    AF                                                                ;05A8
        CALL    MNAD                                                              ;05A9
        LD      A,(HL)                                                            ;05AC
        CALL    DSDT                                                              ;05AD
        CALL    CNVDT                                                             ;05B0
        POP     AF                                                                ;05B3
        POP     HL                                                                ;05B4
        RET                                                                       ;05B5

;MNAD: TRANSFORMS ADDR CONTENT INTO AN ADDRESS, THE
;       RESULT IN HL

MNAD:   PUSH    AF                                                                ;05B6
        PUSH    DE                                                                ;05B7
        LD      DE,ADDR                                                           ;05B8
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

;MNDT: TRANSFORMS DATA CONTENT INTO A BYTE, WITH
;       RESULT IN ACCUMULATOR

MNDT:   PUSH    HL                                                                ;05D3
        LD      HL,DATA                                                           ;05D4
        LD      A,(HL)                                                            ;05D7
        RLCA                                                                      ;05D8
        RLCA                                                                      ;05D9
        RLCA                                                                      ;05DA
        RLCA                                                                      ;05DB
        INC     HL                                                                ;05DC
        OR      (HL)                                                              ;05DD
        POP     HL                                                                ;05DE
        RET                                                                       ;05DF

;DSAD: DISASSEMBLES HL CONTENT, GIVING THE RESULT
;       IN ADDR

DSAD:   PUSH    DE                                                                ;05E0
        PUSH    AF                                                                ;05E1

        LD      DE,ADDR                                                           ;05E2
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

;DSDT: DISASSEMBLES ACCUMULATOR CONTENT, GIVING THE
;       RESULT IN DATA

DSDT:   PUSH    AF                                                                ;0603
        AND     $0F                                                               ;0604
        LD      (DATA+1),A                                                        ;0606
        POP     AF                                                                ;0609
        PUSH    AF                                                                ;060A
        AND     $0F0                                                              ;060B
        RLCA                                                                      ;060D
        RLCA                                                                      ;060E
        RLCA                                                                      ;060F
        RLCA                                                                      ;0610
        LD      (DATA),A                                                          ;0611
        POP     AF                                                                ;0614
        RET                                                                       ;0615

;CNVDS: TRANSFORMS ADDR AND DATA INTO 7-SEG VALUES
;       GIVING THE RESULT IN BUFDI.
;       FOR VALUE FF, CLEAR DISPLAY

CNVDS:  PUSH    AF                                                                ;0616
        PUSH    BC                                                                ;0617
        PUSH    DE                                                                ;0618
        PUSH    HL                                                                ;0619
        LD      BC,BUFDI                                                          ;061A
        LD      DE,ADDR                                                           ;061D
        JR      VDT2                                                              ;0620

;CNVAD: PART OF CNVDS THAT WORKS ONLY WITH ADDR

CNVAD:  PUSH    AF                                                                ;0622
        PUSH    BC                                                                ;0623
        PUSH    DE                                                                ;0624
        PUSH    HL                                                                ;0625
        LD      BC,BUFDI                                                          ;0626
        LD      DE,ADDR                                                           ;0629
VAD2:   CALL    CNV                                                               ;062C
        LD      A,E                                                               ;062F
        CP      $0E4                                                              ;0630
        JR      NZ,VAD2                                                           ;0632
        POP     HL                                                                ;0634
        POP     DE                                                                ;0635
        POP     BC                                                                ;0636
        POP     AF                                                                ;0637
        RET                                                                       ;0638

;CNVDT: PART OF CNVDS THAT WORKS ONLY WITH DATA

CNVDT:  PUSH    AF                                                                ;0639
        PUSH    BC                                                                ;063A
        PUSH    DE                                                                ;063B
        PUSH    HL                                                                ;063C
        LD      BC,BUFDI+4                                                        ;063D
        LD      DE,DATA                                                           ;0640
VDT2:   CALL    CNV                                                               ;0643

        LD      A,E                                                               ;0646
        CP      $0E6                                                              ;0647
        JR      NZ,VDT2                                                           ;0649
        POP     HL                                                                ;064B
        POP     DE                                                                ;064C
        POP     BC                                                                ;064D
        POP     AF                                                                ;064E
        RET                                                                       ;064F

CNV:    LD      HL,TBSEG                                                          ;0650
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

;DELAY: GENERATES SCAN DELAY

DELAY:  PUSH    AF                                                                ;0661
        LD      A,$0FF                                                            ;0662
DEL:    DEC     A                                                                 ;0664
        NOP                                                                       ;0665
        NOP                                                                       ;0666
        JR      NZ,DEL                                                            ;0667
        POP     AF                                                                ;0669
        RET                                                                       ;066A

;ROUTINE ATDSP: LOADS DISPLAY BUFFER VALUES INTO
;       DISPLAYS, MAKING SINGLE SCAN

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

;ROUTINE DSPHL: LOADS HL VALUE INTO ADDRESS
;       DISPLAYS, WITHOUT ALTERING DATA DISPLAYS
;       AND MAKES SINGLE SCAN

DSPHL:  CALL    DSAD                                                              ;068E
        CALL    CNVAD                                                             ;0691
        CALL    ATDSP                                                             ;0694
        RET                                                                       ;0697

;ROUTINE DSPAC: LOADS ACCUMULATOR VALUE INTO
;       DATA DISPLAYS, WITHOUT ALTERING ADDRESS
;       DISPLAYS AND MAKES SINGLE SCAN

DSPAC:  CALL    DSDT                                                              ;0698
        CALL    CNVDT                                                             ;069B
        CALL    ATDSP                                                             ;069E
        RET                                                                       ;06A1

;ROUTINE INKEY: CHECKS IF THERE IS A KEY PRESSED:
;       YES: GIVES ITS VALUE IN ACCUMULATOR
;       NO: PLACES FF IN ACCUMULATOR

INKEY:  PUSH    HL                                                                ;06A2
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
        JR      NOKEY                                                             ;06C7
COL2:   LD      A,$0EF                                                            ;06C9
        OUT     ($10),A                                                           ;06CB
        IN      A,($20)                                                           ;06CD
        CP      $0FF                                                              ;06CF
        JR      Z,NOKEY                                                           ;06D1
        LD      B,A                                                               ;06D3
        CALL    DELAY                                                             ;06D4
        CALL    DELAY                                                             ;06D7
        CALL    DELAY                                                             ;06DA
        IN      A,($20)                                                           ;06DD
        CP      B                                                                 ;06DF
        JR      NZ,NOKEY                                                          ;06E0
        LD      C,2                                                               ;06E2
        CALL    SETSG                                                             ;06E4
NOKEY:  PUSH    AF                                                                ;06E7
        LD      A,$0FF                                                            ;06E8
        OUT     ($10),A                                                           ;06EA
        POP     AF                                                                ;06EC
        POP     BC                                                                ;06ED
        POP     DE                                                                ;06EE
        POP     HL                                                                ;06EF
        RET                                                                       ;06F0
SETSG:  LD      HL,TBKEY                                                          ;06F1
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

;ROUTINE GETKEY: WAITS FOR A KEY TO BE PRESSED;
;       GIVES ITS VALUE IN ACCUMULATOR
;       AND KEEPS DISPLAY SCANNING

GETKEY: CALL    ATDSP                                                             ;070A
        CALL    INKEY                                                             ;070D
        CP      $0FF                                                              ;0710
        JR      NZ,GETKEY                                                         ;0712
GETK1:  CALL    ATDSP                                                             ;0714
        CALL    INKEY                                                             ;0717
        CP      $0FF                                                              ;071A
        JR      Z,GETK1                                                           ;071C
        RET                                                                       ;071E

;ROUTINE TIME: GENERATES APPROX. 100 MS DELAY,
;       KEEPING DISPLAY SCANNING

TIME:   PUSH    BC                                                                ;071F
        LD      B,10                                                              ;0720
TM1:    CALL    ATDSP                                                             ;0722
        DEC     B                                                                 ;0725
        JR      NZ,TM1                                                            ;0726
        POP     BC                                                                ;0728
        RET                                                                       ;0729
        NOP                                                                       ;0730

;*********************************
;* EPROM WRITER - GEP32A         *
;*********************************

        DS $D5, $FF
        ORG $0800

WRIT:   LD      HL,$0000                                                          ;0800
        LD      A,$80           ;PREPARE 8255                                     ;0803
        OUT     ($73),A         ;COMMAND                                          ;0805
        LD      A,$00                                                             ;0807
        OUT     ($70),A         ;CLEAR PA                                         ;0809
        OUT     ($71),A         ;CLEAR PB                                         ;080B
        OUT     ($72),A         ;CLEAR PC                                         ;080D
                                ;INITIAL EPROM ADDRESS MUST BE IN "DE"
        NOP                                                                       ;080F
        NOP                                                                       ;0810
        LD      B,$20                                                             ;0811
        LD      C,$00           ; BC WITH INITIAL RAM ADDRESS                     ;0813
WRTINI: LD      A,E                                                               ;0815
        OUT     ($71),A         ;ADDRESS LSB IN PB                                ;0816
        LD      A,D                                                               ;0818
        AND     $0F             ;ADDRESS MSB IN PC                                ;0819
        OR      $40             ;TURN ON VPP                                      ;081B
        OUT     ($72),A         ;OUTPUT WITH MSB AND VPP                          ;081D
        LD      A,(BC)                                                            ;081F
        OUT     ($70),A         ;DATA IN PA                                       ;0820
        CALL    DELAYE          ;DELAY TO STABILIZE SIGNALS                       ;0822
        LD      A,D                                                               ;0825
        AND     $0F                                                               ;0826
        OR      $70             ;TURN ON WRITE LED AND KEEP VPP                   ;0828
        OUT     ($72),A         ;CLEAR CS                                         ;082A
        CALL    DELAYE          ;DELAYS 50MS, WRITE TIME                          ;082C
        LD      A,D                                                               ;082F
        AND     $0F                                                               ;0830
        OR      $40             ;DISABLE CS AND KEEP VPP                          ;0832
        OUT     ($72),A                                                           ;0834
        INC     BC              ;INCREMENT RAM ADDRESS                            ;0836
        INC     DE              ;INCREMENT EPROM ADDRESS                          ;0837
        INC     HL              ;COUNTS 1KBYTE                                    ;0838
        BIT     2,H             ;IS 1KBYTE?                                       ;0839
        JP      Z,WRTINI                                                          ;083B
        LD      A,D                                                               ;083E
        AND     $0F                                                               ;083F
        OUT     ($72),A                                                           ;0841
        JP      $0000           ;GO TO MONITOR                                    ;0843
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
        LD      B,$2B           ;TIME CONSTANT                                    ;0861
DEL2:   LD      C,$0FF          ;IDEM                                             ;0863
DEL1:   DEC     C               ;SMALL LOOP COUNTER                               ;0865
        JR      NZ,DEL1                                                           ;0866
        DEC     B               ;LARGE LOOP COUNTER                               ;0868
        JR      NZ,DEL2                                                           ;0869
        POP     BC                                                                ;086B
        RET                                                                       ;086C
READ:   LD      HL,0000         ;CLEAR COUNTER                                    ;086D
                                ;EPROM INITIAL ADDRESS MUST BE IN "DE"
        LD      A,$90           ;COMMAND FOR PA READ                              ;0870
        OUT     ($73),A                                                           ;0872
        LD      A,$00                                                             ;0874
        OUT     ($71),A         ;CLEAR PB                                         ;0876
        OUT     ($72),A         ;CLEAR PC                                         ;0878
        LD      B,$20                                                             ;087A
        LD      C,$00           ; BC WITH INITIAL RAM ADDRESS                     ;087C
WRTIN2: LD      A,E                                                               ;087E
        OUT     ($71),A         ;WRITE ADDRESS LSB IN PB                          ;087F
        LD      A,D                                                               ;0881
        AND     $0F                                                               ;0882
        OR      $10             ;WRITE ADDRESS MSB AND TURN ON CS                 ;0884
        OUT     ($72),A                                                           ;0886
        CALL    DELAY2          ;DELAY TO STABILIZE                               ;0888
        LD      A,D                                                               ;088B
        AND     $0F                                                               ;088C
        OR      $90             ;ACTIVATE OE                                      ;088E
        OUT     ($72),A                                                           ;0890
        CALL    DELAY2                                                            ;0892
        IN      A,($70)         ;READ DATA                                        ;0895
        LD      (BC),A          ;LOAD RAM WITH DATA                               ;0897
        INC     BC              ;INCREMENT RAM ADDRESS                            ;0898
        INC     DE              ;INCREMENT EPROM ADDRESS                          ;0899
        INC     HL              ;INCREMENT 1KBYTE COUNTER                         ;089A
        LD      A,D                                                               ;089B
        AND     $0F                                                               ;089C
        OUT     ($72),A                                                           ;089E
        BIT     2,H             ;CHECK IF ALREADY 1KBYTE                          ;08A0
        JP      Z,WRTIN2                                                          ;08A2
        JP      $0000           ;GO TO MONITOR                                    ;08A5
        NOP                                                                       ;08A8
        NOP                                                                       ;08A9
        NOP                                                                       ;08AA
        NOP                                                                       ;08AB
        NOP                                                                       ;08AC
        NOP                                                                       ;08AD
        NOP                                                                       ;08AE
        NOP                                                                       ;08AF
DELAY2: LD      A,$0FF          ;LOAD COUNTER                                     ;08B0
DEL3:   DEC     A               ;DECREMENT COUNTER                                ;08B2
        JR      NZ,DEL3         ;CONTINUE COUNTING OR                             ;08B3
        RET                     ;TIME COMPLETED                                   ;08B5

;**********************************************************************
;* USB LOAD - Automatic load via LOAD button on E51-USB board         *
;**********************************************************************

; CHKLD: Checks /DSR of 82C51 (LOAD button on E51-USB board).
;        If /DSR == 0 (active), jumps to LDUSB.
;        Otherwise, preserves original delay and returns.
CHKLD:  IN      A,($61)         ;READ 82C51 STATUS                                ;08B6
        RLCA                    ;BIT 7 (DSR) TO CARRY                             ;08B8
        JP      C,LDUSB         ;IF /DSR ACTIVE, LOAD PROGRAM                     ;08B9
        CALL    DELAY           ;PRESERVE ORIGINAL DELAY                          ;08BC
        CALL    DELAY                                                             ;08BF
        RET                                                                       ;08C2

; LDUSB: Receives program via 82C51 and writes to RAM starting at 0x2800.
;        Protocol: 2-byte size (big-endian) + data.
LDUSB:  LD      HL,BUFDI        ;WRITE "USb Ld" TO DISPLAY BUFFER                 ;08C3
        LD      (HL),$C1        ;U                                                ;08C6
        INC     HL                                                                ;08C8
        LD      (HL),$92        ;S                                                ;08C9
        INC     HL                                                                ;08CB
        LD      (HL),$83        ;b                                                ;08CC
        INC     HL                                                                ;08CE
        LD      (HL),$FF        ;space                                            ;08CF
        INC     HL                                                                ;08D1
        LD      (HL),$C6        ;L                                                ;08D2
        INC     HL                                                                ;08D4
        LD      (HL),$A1        ;d                                                ;08D5
        CALL    ATDSP           ;SHOW ON DISPLAYS                                 ;08D7
        CALL    SERINI          ;INIT 82C51 (16X, 8N1, TX+RX)                     ;08DA
        CALL    SERRX           ;READ SIZE BYTE 1                                 ;08DD
        LD      H,A                                                               ;08E0
        CALL    SERRX           ;READ SIZE BYTE 2                                 ;08E1
        LD      L,A                                                               ;08E4

        LD      A,H             ;CHECK SIZE == 0                                  ;08E5
        OR      L                                                                 ;08E6
        JR      Z,LDABRT        ;IF ZERO, ABORT                                   ;08E7
        LD      A,H             ;CHECK SIZE <= 0x7800 (32KB RAM from 0x2800)      ;08E9
        CP      $78                                                               ;08EA
        JR      C,LDOK          ;H < 0x78: VALID                                  ;08EC
        JR      NZ,LDABRT       ;H > 0x78: INVALID                                ;08EE
        LD      A,L             ;H == 0x78: CHECK L                               ;08F0
        CP      $01                                                               ;08F1
        JR      NC,LDABRT      ;L >= 1: SIZE > 0x7800, INVALID                    ;08F3
LDOK:   LD      DE,$2800       ;DESTINATION ADDRESS IN RAM                        ;08F5
LDLOOP: LD      A,H            ;CHECK IF SIZE == 0                                ;08F8
        OR      L                                                                 ;08F9
        JR      Z,LDDONE       ;IF ZERO, DONE                                     ;08FA
        CALL    SERRX          ;READ A BYTE                                       ;08FC
        LD      (DE),A         ;WRITE TO RAM                                      ;08FF
        INC     DE             ;NEXT ADDRESS                                      ;0900
        DEC     HL             ;DECREMENT COUNTER                                 ;0901
        JR      LDLOOP         ;REPEAT                                            ;0902
LDDONE: LD      A,$0FF         ;CLEAR DISPLAYS (LIKE EXEC)                        ;0904
        OUT     ($00),A                                                           ;0906
        OUT     ($10),A                                                           ;0908
        LD      HL,BUFDI                                                          ;090A
        LD      B,6                                                               ;090D
LDCLR:  LD      (HL),A                                                            ;090F
        INC     HL                                                                ;0910
        DEC     B                                                                 ;0911
        JR      NZ,LDCLR                                                          ;0912
        CALL    CNVDS                                                             ;0914
        JP      $2800          ;EXECUTE LOADED PROGRAM                            ;0917
LDABRT: JP      SCAN1          ;ABORT LOAD AND RETURN TO MONITOR                  ;091A
                                                                                       
; SERINI: Initializes 82C51 in mode 16x, 8N1, Tx and Rx enabled.                       
SERINI: LD      A,$4E          ;MODE: 8N1, 16X                                    ;091D
        OUT     ($61),A                                                           ;091F
        LD      A,$05          ;COMMAND: ENABLE TX + RX                           ;0921
        OUT     ($61),A                                                           ;0923
        RET                                                                       ;0925
                                                                                       
; SERRX: Waits for RxRDY and reads a byte from 82C51 data port.                        
;        Returns byte in A.                                                            
SERRX:  IN      A,($61)        ;READ STATUS                                       ;0926
        AND     $02            ;CHECK BIT 1 (RXRDY)                               ;0926
        JR      Z,SERRX        ;WAIT FOR DATA READY                               ;092A
        IN      A,($60)        ;READ DATA                                         ;092C
        RET                                                                       ;092E

;**********************************************************************
;* WRITE EEPROM - Write a byte to the EEPROM user area                *
;**********************************************************************

;WRITEE: WRITE A BYTE TO EEPROM USER AREA (1000H-1FFFH)
;        ENTRY: A = DATA BYTE, HL = DESTINATION ADDRESS (1000H-1FFFH)
;        EXIT:  CY=0 SUCCESS, CY=1 ADDRESS OUT OF RANGE (NO WRITE)
;        NOTE: THE WRITE STUB (WRITE + DELAY + RET) IS COPIED TO RAM
;              BEFORE EXECUTION SO THAT NO INSTRUCTION FETCHES OCCUR
;              FROM THE EEPROM WHILE IT IS BUSY WITH THE INTERNAL WRITE
;              CYCLE.  THE DELAY LOOP IS INLINE IN THE STUB TO AVOID A
;              CALL BACK TO EEPROM-RESIDENT CODE WHILE THE EEPROM IS
;              BUSY.
;        Registers are saved in TMP* RAM locations (not on the stack) during
;        the copy phase.
WRITEE: DI                     ;DISABLE INTERRUPTS DURING WRITE CYCLE             ;092F
        ; SAVE REGISTERS                                         
        PUSH    AF                                                                ;0930
        PUSH    HL                                                                ;0931
        PUSH    BC                                                                ;0932
        PUSH    DE                                                                ;0933
        ; CHECK ADDRESS RANGE (1000H-1FFFH)
        LD      A,H                                                               ;0934
        CP      $10            ;HL < 1000H?                                       ;0935
        JP      C,WEREJ                                                           ;0937
        CP      $20            ;HL >= 2000H?                                      ;093A
        JP      NC,WEREJ                                                          ;093C
        ; COPY WRITE STUB (15 BYTES) TO WREER IN RAM                                   
        LD      HL,WEESRC                                                         ;093F
        LD      DE,WREER                                                          ;0942
        LD      B,15                                                              ;0945
CPYSTB: LD      A,(HL)                                                            ;0947
        LD      (DE),A                                                            ;0948
        INC     HL                                                                ;0949
        INC     DE                                                                ;094A
        DEC     B                                                                 ;094B
        JR      NZ,CPYSTB                                                         ;094C
        ; RESTORE REGISTERS
        POP     DE                                                                ;094E
        POP     BC                                                                ;094F
        POP     HL                                                                ;0950
        POP     AF                                                                ;0951
        ; JUMP TO RAM STUB: NO INSTRUCTION FETCHES FROM EEPROM DURING WRITE CYCLE
        JP      WREER                                                             ;0962
                                                                                       
; WRITE STUB THAT EXECUTES FROM RAM (15 BYTES)                                         
WEESRC: LD      (HL),A         ;MEMORY-MAPPED EEPROM WRITE (/WE PULSE)            ;0955
        ; EEPROM WRITE CYCLE DELAY (~10 MS AT 3.58 MHZ)                                
        PUSH    BC             ;PRESERVE BC ACROSS DELAY                          ;0956
        LD      B,$0A          ;OUTER LOOP CONSTANT                               ;0957
EED1:   LD      C,$FF          ;INNER LOOP CONSTANT                               ;0959
EED2:   DEC     C              ;DECREMENT INNER COUNTER                           ;095B
        JR      NZ,EED2        ;CONTINUE COUNTING                                 ;095C
        DEC     B              ;DECREMENT OUTER COUNTER                           ;095E
        JR      NZ,EED1        ;REPEAT IF NOT ZERO                                ;095F
        POP     BC             ;RESTORE BC                                        ;0961
        ; SUCCESS WRITE                                                                
        XOR     A              ;CY=0 SUCCESS                                      ;0962
        RET                                                                       ;0963
                                                                                       
WEREJ:                                                                                 
        ; RESTORE REGISTERS
        POP     DE                                                                ;0964
        POP     BC                                                                ;0965
        POP     HL                                                                ;0966
        POP     AF                                                                ;0967
        SCF                    ;CY=1 ADDRESS OUT OF RANGE                         ;0968
        RET                                                                       ;0969

        END
