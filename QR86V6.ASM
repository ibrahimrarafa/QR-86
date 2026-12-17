; QR-86 V6 candidate - QR generator V1-L..V5-L, Byte Mode, Level L, masks 0-7 (TASM/8086)
; Build: TASM QR86V6.ASM / TLINK QR86V6.OBJ / Run: QR86V6.EXE
; Optional: QR86V6.EXE "text", /B "text" (headless BMP), /L NAMES.TXT
; Far conditional jumps are explicit inverse-Jcc + near-JMP trampolines
; because TASM 4.1 defaults to NOJUMPS (UASM expands them silently).
.MODEL SMALL
.STACK 200h
.DATA
; ---------- Messages (INT 21h function 09h, end with '$') ----------
MenuTitle       DB 'QR-86 V6',0
MenuSubtitle    DB '8086 Assembly QR Generator  -  V1-L to V5-L',0
MenuLine1       DB '1  Text              2  URL',0
MenuLine2       DB '3  Wi-Fi             4  TXT file / Stream',0
MenuLine3       DB '5  WhatsApp          6  Contact',0
MenuLine4       DB '7  PC Snapshot       8  Batch BMPs',0
MenuLine5       DB '9  Live Morphing     0  RGB 3-in-1',0
MenuLine6       DB 'C  Live Clock        G  GPS Pin',0
MenuLine7       DB 'S  SMS',0
MenuFooter      DB 'Choose a mode, then press Enter',0
MenuPrompt      DB 'Choice: $'
EnterTextPrompt DB 'Text (255 num/154 alnum/106 byte): $'
UrlPrompt       DB 'URL: $'
SsidPrompt      DB 'Wi-Fi name: $'
PassPrompt      DB 13,10,'    Wi-Fi password (empty=open): $'
FilePrompt      DB 'TXT file name: $'
PhonePrompt     DB 'Phone digits (without 20): $'
NamePrompt      DB 'Contact name: $'
ContactPhonePrompt DB 13,10,'    Contact phone: $'
BatchPrompt     DB 'Batch TXT file name: $'
BatchDoneText   DB 13,10,'    Batch saved: $'
BatchSkipText   DB '  skipped: $'
BatchLineText   DB 13,10,'    Batch line saved. Total: $'
TooLongMessage  DB 'Text exceeds V5-L capacity for its mode.',13,10,'$'
SavedMessage    DB 'Saved: $'
SavedName       DB 'QR001.BMP',13,10,'$'
PressAnyKeyMsg  DB '    Press any key to continue...$'
FileErrorMessage DB 'Could not create BMP file.',13,10,'$'
InputFileError  DB 'Could not read TXT file.',13,10,'$'
WifiPrefix      DB 'WIFI:T:WPA;S:'
WifiOpenPrefix  DB 'WIFI:T:nopass;S:'
WifiPassSep     DB ';P:'
WifiEnd         DB ';;'
MecardPrefix    DB 'MECARD:N:'
MecardPhoneSep  DB ';TEL:'
MecardEnd       DB ';;'
SnapshotPrefix  DB 'QR86 SNAPSHOT | DOS '
SnapshotRam     DB ' | RAM:'
SnapshotKb      DB 'KB | '
SnapshotEq      DB ' | EQ:'
SnapshotFpu     DB ' | FPU:'
UrlPrefix       DB 'https://'
WaPrefix        DB 'https://wa.me/20'
PanelVersion    DB 'V',0
PanelLength     DB 'Length: ',0
PanelText       DB 'Text:',0
PanelMask       DB 'Mask',0
PanelDark       DB ' Dark',0
PanelPercent    DB '%',0
HintSave        DB 'S Save  C Col',0
HintMask        DB 'M Mask A Anim',0
HintInspect     DB 'I Info X XRay',0
HintHeal        DB 'D Hurt H Heal',0
HintText        DB 'T Text L Logo',0
HintNeon        DB 'G Neon U Tune',0
HintPart        DB 'P Move K Wipe',0
HintNew         DB 'N New  R Turn',0
HintEtch        DB 'E Etch V SVG',0
StageFinder     DB 'Stage: Finder',0
StageTiming     DB 'Stage: Timing',0
StageAlign      DB 'Stage: Align',0
StageFormat     DB 'Stage: Format',0
StageData       DB 'Stage: Data',0
StatusNone      DB 'Ready',0
StatusFault     DB 'Fault byte ',0
StatusHealed    DB 'HEALED byte ',0
StatusNoFault   DB 'No fault',0
StatusBadFault  DB 'Cannot heal',0
StatusScratch   DB 'Scratch ',0
StatusXray      DB 'X-Ray classes',0
StatusLogo      DB 'Logo cw ',0
StatusLogoSlash DB '/',0
StatusLogoNeed  DB 'Logo: V4/V5',0
LiveStatus      DB 'Live: Enter',0
LiveEmpty       DB 'Type here...',0
StreamFrameText DB 'Frame ',0
StreamBytesText DB 'Bytes ',0
StreamPausedText DB 'PAUSED',0
StreamHeaderPrefix DB 'QR86 '
StreamTooBigMessage DB 'TXT stream limit is 4096 bytes.',13,10,'$'
; ---------- Keyboard input (DOS buffered input, INT 21h AH=0Ah) ----------
InputBuffer     DB 255, 0, 255 DUP(0)
MenuBuffer      DB 3, 0, 3 DUP(0)         ; menu choice line (digit + Enter)
TextLength      DB 0
SsidBuffer      DB 33, 0, 33 DUP(0)
PassBuffer      DB 64, 0, 64 DUP(0)
FileBuffer      DB 64, 0, 65 DUP(0)
NameBuffer      DB 41, 0, 41 DUP(0)
ContactBuffer   DB 32, 0, 32 DUP(0)
FileHandle      DW 0
PspSegment      DW 0
CliSave         DB 0
CliMode         DB 0
BatchSaved      DW 0
BatchSkipped    DW 0
BatchChar       DB 0
BatchOverflow   DB 0
AppendLength    DW 0
AppendOverflow  DB 0
TempWord        DW 0
TempByte        DB 0
; ---------- QR code data ----------
; Maximum codeword buffer covers V5-L (108 data + 26 ECC).
Codewords       DB 134 DUP(0)
NibCount        DW 0
ErrorBytes      DB 26 DUP(0)
RSFactor        DB 0
VersionNo       DB 1
MatrixSize      DB 21
DataCount       DW 19
EccCount        DB 7
TotalCount      DW 26
GenOffset       DW 0
; Logarithms of generator coefficients for ECC degrees 7, 10, 15, 20, 26 (each version
; has its own degree, so V1's table cannot be reused; GenOffset selects the slice).
GeneratorExponents DB 87,229,146,149,238,102,21                 ; degree 7
                DB 251,67,46,61,118,70,64,94,32,45          ; degree 10
                DB 8,183,61,91,202,37,51,58,58,237,140,124,5,99,105 ; degree 15
                DB 17,60,79,50,61,163,26,187,202,180,221,225,83,239,156,164,212,212,188,190 ; degree 20
                DB 173,125,158,2,103,182,118,17,145,201,111,28,165,53,161,21,245,142,13,102,48,227,153,145,218,70 ; degree 26
; GF(256) tables, poly 0x11D, built once by InitGfTables: EXP[i] = 2^i (512 bytes,
; duplicated so LOG[a]+LOG[b] needs no wrap-around subtraction), LOG[x] = i, 2^i = x.
GfExpTable      DB 512 DUP(0)
GfLogTable      DB 256 DUP(0)
; ---------- QR matrix (37 x 37 maximum) ----------
QrMatrix        DB 1369 DUP(0)
FunctionMatrix  DB 1369 DUP(0)
CellClass       DB 1369 DUP(0)      ; 0 data,1 finder,2 timing,3 align,4 format,5 ECC
OriginalMatrix  DB 1369 DUP(0)
PlaceOrder      DW 1369 DUP(0)
PlaceOrderCount DW 0
FormatBitsValue DW 30660
MaskValue       DW 0                ; moving bit mask used by WriteFormatBits
MaskNo          DB 0
FormatTable     DW 77C4h,72F3h,7DAAh,789Dh,662Fh,6318h,6C41h,6976h ; L, masks 0-7
FunctionClass   DB 0
DarkCount       DW 0
DarkPercent     DW 0
XRayMode        DB 0
FaultActive     DB 0
FaultIndex      DW 0
FaultMask       DB 3Fh
StatusCode      DB 0
Syndrome0       DB 0
Syndrome1       DB 0
MousePresent    DB 0
MouseButtons    DB 0
MouseX          DW 0
MouseY          DW 0
ScratchCount    DW 0
ScratchPercent  DW 0
LastScratchCell DW 0FFFFh
AnimStage       DB 0
ModeNo          DB 0                ; 0 Byte, 1 Numeric, 2 Alphanumeric
BitPos          DW 0
CapacityTable   DB 17,32,53,78,106
                DB 41,77,127,187,255
                DB 25,47,77,114,154
ModeByteText    DB ' Byte',0
ModeNumText     DB ' Num',0
ModeAlnumText   DB ' Alnum',0
PanelCapText    DB 'Cap ',0
PanelKeys       DB 'Keys:',0
PanelPlusText   DB ' +',0
InspectModeText DB 13,10,'    Mode: $'
ModeByteDos     DB 'Byte$'
ModeNumDos      DB 'Numeric$'
ModeAlnumDos    DB 'Alphanumeric$' 
LogoMode        DB 0
LogoAffected    DW 0
LogoLimit       DW 0
LogoPattern     DB 77h,54h,77h,55h,77h ; 7x5 digits 86 in bits 6..0
LogoMatrix      DB 1369 DUP(0)
LogoSeen        DB 134 DUP(0)
CellCodeword    DW 1369 DUP(0FFFFh)
StreamBuffer    DB 4096 DUP(0)
StreamLength    DW 0
StreamFrame     DW 0
StreamTotal     DW 0
StreamPaused    DB 0
StreamProbe     DB 0
StreamDrawn     DB 0
BatchError      DB 0
ReaderDest      DW 0
ReaderCount     DW 0
TempWord2       DW 0
InputMax        DW 255
InputMask       DB 0            ; 0 any, 1 phone, 2 GPS
InputStars      DB 0
InputCancelled  DB 0
CounterCursor   DW 0
CounterSep1     DB ' / ',0
CounterSep2     DB ' bytes | Auto: V',0
CounterSep3     DB '-L | ESC: Cancel]',0
InputPrefixLen  DW 0
CounterPrinted  DW 0
InputCounterMode DB 1            ; 0 hides the row-24 counter (menu choice)
InvalidMessage  DB 'Invalid input. Check the format and try again.',13,10,'$'
LatPrompt       DB 'Latitude (-90..90): $'
LngPrompt       DB 13,10,'    Longitude (-180..180): $'
SmsPhonePrompt  DB 'SMS phone: $'
SmsTextPrompt   DB 13,10,'    SMS message: $'
GeoPrefix       DB 'geo:'
SmsPrefix       DB 'SMSTO:'
ExitCode        DB 0
SvgNumber       DW 1
SvgFileName     DB 'QR001.SVG',0
SvgSavedName    DB 'QR001.SVG',13,10,'$'
SvgHandle       DW 0
SvgHeader1      DB '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '
SvgHeader2      DB '" width="'
SvgHeader3      DB '" height="'
SvgHeader4      DB '">',10,'<rect width="100%" height="100%" fill="white"/>',10
SvgRect1        DB '<rect x="'
SvgRect2        DB '" y="'
SvgRect3        DB '" width="'
SvgRect4        DB '" height="1" fill="'
SvgRect5        DB '"/>',10
SvgFooter       DB '</svg>',10
HintSvg         DB 'ESC Exit',0
InputTitle      DB 'QR-86 V6',0
PanelBlank      DB 0
LiveHint1       DB 'Type text',0
LiveHint2       DB 'Enter Lock',0
LiveHint3       DB 'Bksp Delete',0
LiveHint4       DB 'ESC Menu',0
StreamHint1     DB 'Space Pause',0
StreamHint2     DB 'Right Next',0
StreamHint3     DB 'Left Prev',0
StreamHint4     DB 'S Save frame',0
ClockHint1      DB 'Updates 1 sec',0
WipeCancelText  DB 'ESC Cancel',0
RgbChannelsText DB 'Channels: 3',0
RgbSharedText   DB 'Shared mask',0
LiveHintTable   DW LiveHint1,LiveHint2,LiveHint3,LiveHint4,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank
StreamHintTable DW StreamHint1,StreamHint2,StreamHint3,StreamHint4,LiveHint4,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank
ClockHintTable  DW ClockHint1,LiveHint4,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank
WipeHintTable   DW PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank,PanelBlank
Orientation     DB 0
RotMatrix       DB 1369 DUP(0)
StatusOrient    DB 'Orient ',0
StatusEtch      DB 'ETCHING',0
LineX1          DW 0
LineY1          DW 0
LineColor       DB 0
EtchPrevX       DW 0
EtchPrevY       DW 0
EtchHasPrev     DB 0
NeonMode        DB 0
NeonOffset      DB 0
NeonColors      DB 32,0,0, 32,16,0, 32,32,0, 16,32,0
                DB 0,32,0, 0,32,16, 0,32,32, 0,16,32
                DB 0,0,32, 16,0,32, 32,0,32, 32,0,16
                DB 24,8,0, 8,24,0, 0,24,24, 24,0,24
ParticleCount   DW 0
ParticleX       DW 1369 DUP(0)
ParticleY       DW 1369 DUP(0)
ParticleTx      DW 1369 DUP(0)
ParticleTy      DW 1369 DUP(0)
ParticleVy      DB 1369 DUP(0)
ClockSecond     DB 0FFh
ClockPrefix     DB 'QR86 LIVE | '
StatusClock     DB 'Clock: ESC',0
TuneDivisors    DW 4551,4058,3615,3416,3043,2711,2415,2280
                DW 2031,1809,1708,1521,1355,1207,1140,1015
RealPin         DB 4 DUP(0)
DecoyPin        DB 4 DUP(0)
PinEntry        DB 4 DUP(0)
PinLen          DB 0
PinAttempts     DB 0
RgbLocked       DB 0
RgbDuress       DB 0
PinRealPrompt   DB 13,10,'Set real PIN (4 digits): $'
PinDecoyPrompt  DB 13,10,'    Set decoy PIN (4 digits): $'
PinErrorMessage DB 'PINs must be 4 digits and different.',13,10,'$'
StatusLocked    DB 'LOCKED PIN:',0
StatusUnlocked  DB 'RGB unlocked',0
RgbHintPin      DB 'P PIN lock',0
RgbPrompt1      DB 'RGB message 1 (max 106): $'
RgbPrompt2      DB 13,10,'    RGB message 2 (max 106): $'
RgbPrompt3      DB 13,10,'    RGB message 3 (max 106): $'
RgbBuffer1      DB 255, 0, 255 DUP(0)
RgbBuffer2      DB 255, 0, 255 DUP(0)
RgbBuffer3      DB 255, 0, 255 DUP(0)
RgbLen1         DB 0
RgbLen2         DB 0
RgbLen3         DB 0
RgbChannel      DB 0
RgbMatrix1      DB 1369 DUP(0)
RgbMatrix2      DB 1369 DUP(0)
RgbMatrix3      DB 1369 DUP(0)
RgbTitleText    DB 'RGB 3-in-1'
StatusRgbComp   DB 'RGB composite',0
StatusRgbChan   DB 'RGB channel ',0
StatusRgbPick   DB 'Pick channel',0
RgbHint1        DB '0 RGB  1-3 Ch',0
RgbHint4        DB 'V SVG  N New',0
RgbHint5        DB 'Save channel',0
RgbHint6        DB '0 composite',0
RgbHint2        DB 'M Mask S Save',0
RgbHint3        DB 'ESC Exit',0
WipeCountText   DB 'WIPE IN ',0
WipedMessage    DB 'MEMORY WIPED',13,10,'Program buffers cleared. Saved BMPs/screenshots are not erased.',13,10,'$'
FinderRow       DB 0
FinderCol       DB 0
; ---------- Data placement (zigzag) ----------
PlaceRow        DW 0                ; current row (0..36)
PlaceDir        DW 0                ; +1 = downwards, -1 = upwards
PlaceCol        DW 0                ; right column of the current pair
PlaceCurCol     DW 0                ; PlaceCol, adjusted to skip column 6
PlaceByte       DW 0                ; index into Codewords (0..133)
PlaceBit        DB 0                ; bit inside the byte (7..0)
; ---------- Drawing (VGA Mode 13h, 320x200) ----------
RectX           DW 0
RectY           DW 0
RectW           DW 0
RectH           DW 0
RectColor       DB 0
DarkColor       DB 0
; ---------- BMP saving: 8-bit indexed, numbered output ----------
BmpFileName     DB 'QR001.BMP', 0
BmpFileHandle   DW 0
BmpHeader       DB 'BM'
                DD 0, 0, 1078, 40, 0, 0     ; file size?, reserved, data offset 1078, DIB size 40, width?, height? (0 = patched later)
                DW 1, 8                     ; 1 plane, 8 bits per pixel
                DD 0, 0, 2835, 2835, 256, 0  ; compression, image size?, 2835 px/m, 256 colours, important 0
BmpPalette      DB 1024 DUP(0)
BmpRowBuffer    DB 200 DUP(0)
BmpDimension    DW 0
BmpStride       DW 0
BmpCalcSize     DW 0
BmpRow          DW 0
BmpCol          DW 0
BmpModuleRow    DB 0
BmpModuleCol    DB 0
ModulePixels    DB 6
ImageOriginX    DW 0
ImageOriginY    DW 0
FileNumber      DW 1
UiRow           DB 0
UiCol           DB 0
UiHundreds      DB 0
UiTens          DB 0
UiOnes          DB 0
PanelTextShown  DW 0
CliBuffer       DB 128 DUP(0)
InspectTitle    DB 'QR-86 Inspect Mode',13,10,'$'
InspectVersion  DB 13,10,'    Version: V$'
InspectMatrix   DB 13,10,'    Matrix: $'
InspectMask     DB 13,10,'    Mask: $'
InspectLength   DB 13,10,'    Text bytes: $'
InspectDataCnt  DB 13,10,'    Data codewords: $'
InspectEccCnt   DB 13,10,'    ECC codewords: $'
InspectData     DB 13,10,13,10,'    Data codewords:',13,10,'$'
InspectEcc      DB 13,10,13,10,'    Reed-Solomon ECC codewords:',13,10,'$'
InspectLogo     DB 13,10,'    Logo86 cw: $'
InspectPress    DB 13,10,13,10,'    Press any key to return to QR...$'
TextQrStatus    DB 'Text QR - press any key',0
PaletteData     DB 1,0,0,16, 2,0,16,0, 15,63,63,63
                DB 16,63,0,0, 17,0,63,63, 18,63,63,0
                DB 19,63,0,63, 20,0,63,0, 21,63,32,0
                DB 22,63,0,0, 23,63,63,0
; ---------- Round 2: index/history/autodetect/fade/demo input ----------
IndexName       DB 'INDEX.TXT',0
IndexHandle     DW 0
IndexError      DB 0
IndexHeader     DB 'QR-86 Batch Index',13,10,'File | Version | Mode | Length | Original text',13,10,0
IndexSep        DB ' | ',0
IndexVersion    DB 'V',0
IndexVersionSuffix DB '-L',0
IndexBytes      DB ' bytes',0
IndexChars      DB ' chars',0
IndexModeByte   DB 'Byte',0
IndexModeNum    DB 'Numeric',0
IndexModeAlnum  DB 'Alphanumeric',0
IndexSavedText  DB 13,10,'    Index: INDEX.TXT',13,10,'$',0
IndexFailedText DB 13,10,'    Index: FAILED (BMPs kept)',13,10,'$',0
IndexBuffer     DB 320 DUP(0)
HistoryCount    DB 0
HistoryPos      DB 0
HistorySuppress DB 0
HistoryLens     DB 5 DUP(0)
HistoryDetect   DB 5 DUP(0)
HistoryTexts    DB 1275 DUP(0)          ; 5 x 255, covers Numeric 255
AutoDetectCode  DB 0                    ; 0 none,1 WhatsApp,2 URL,3 Email
StatusAutoWa    DB 'Auto WhatsApp',0
StatusAutoUrl   DB 'Auto URL',0
StatusAutoMail  DB 'Auto Email',0
StatusHistory   DB 'Hist ',0
MailtoPrefix    DB 'mailto:'
FadePalette     DB 144 DUP(0)           ; DAC indices 0..47, RGB each
FadeLevel       DB 8
DemoUrl         DB 'https://mans.edu.eg',0
DemoLong        DB 'qr86 live demo text for version five capacity testing in assembly language on a real dos machine now',0
DemoMecard      DB 'MECARD:N:Hima;TEL:01012345678;;',0
DemoPhone1      DB '01012345678',0
DemoPhone2      DB '+20 101 234 5678',0
DemoPhone3      DB '01098765432',0
DemoGps1        DB '30.0444',0
DemoGps2        DB '31.2357',0
DemoGps3        DB '31.3785',0
DemoPass1       DB 'qr86-demo-pass',0
DemoPass2       DB 'Mansoura-86-Demo-Password',0
DemoPass3       DB 'Mansoura86',0
DemoFile1       DB 'INPUT.TXT',0
DemoFile2       DB 'NAMES.TXT',0
DemoFile3       DB 'BATCH.TXT',0
DemoSsid        DB 'QR86-WIFI',0
DemoName        DB 'Hima',0
SvgColorBlack   DB '#000000'
SvgColorBlue    DB '#000040'
SvgColorGreen   DB '#004000'
KnownPrefixes   DB 'wifi:',0,'mecard:',0,'geo:',0,'smsto:',0
                DB 'http://',0,'https://',0,'mailto:',0,0
.CODE
; MAIN - program entry point
MAIN PROC
    MOV BX, ES                      ; ES = PSP at entry; save before changing it
    MOV AX, SEG MenuTitle
    MOV DS, AX
    MOV ES, AX
    MOV PspSegment, BX
    CALL InitGfTables
    CALL MouseInit
    CALL ParseCommandLine           ; AL=1 text, AL=3 batch list
    CMP AL, 1
    JNE FarJumpSkip001          ; far JE trampoline
    JMP InputReady
FarJumpSkip001:
    CMP AL, 3
    JNE FarJumpSkip002          ; far JE trampoline
    JMP CliBatch
FarJumpSkip002:
MainLoop:
    MOV AutoDetectCode, 0
    MOV CliMode, 0
    MOV CliSave, 0
    CALL DrawMenu
    LEA DX, MenuPrompt
    CALL PrintText
    MOV InputCounterMode, 0
    MOV InputMax, 1
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DI, MenuBuffer+2
    CALL ReadLine255
    MOV InputCounterMode, 1
    MOV MenuBuffer[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip003          ; far JNE trampoline
    JMP ExitProgram
FarJumpSkip003:
    CMP MenuBuffer[1], 0
    JE MainLoop
    MOV AL, MenuBuffer+2
    CMP AL, '1'
    JE ModeText
    CMP AL, '2'
    JE ModeUrl
    CMP AL, '3'
    JNE FarJumpSkip004          ; far JE trampoline
    JMP ModeWifi
FarJumpSkip004:
    CMP AL, '4'
    JNE FarJumpSkip005          ; far JE trampoline
    JMP ModeFile
FarJumpSkip005:
    CMP AL, '5'
    JNE FarJumpSkip006          ; far JE trampoline
    JMP ModeWhatsApp
FarJumpSkip006:
    CMP AL, '6'
    JNE FarJumpSkip007          ; far JE trampoline
    JMP ModeContact
FarJumpSkip007:
    CMP AL, '7'
    JNE FarJumpSkip008          ; far JE trampoline
    JMP ModeSnapshot
FarJumpSkip008:
    CMP AL, '8'
    JNE FarJumpSkip009          ; far JE trampoline
    JMP ModeBatch
FarJumpSkip009:
    CMP AL, '9'
    JNE FarJumpSkip010          ; far JE trampoline
    JMP ModeLive
FarJumpSkip010:
    CMP AL, '0'
    JNE FarJumpSkip011          ; far JE trampoline
    JMP ModeRgb
FarJumpSkip011:
    CMP AL, 'C'
    JNE FarJumpSkip012          ; far JE trampoline
    JMP ModeClock
FarJumpSkip012:
    CMP AL, 'c'
    JNE FarJumpSkip013          ; far JE trampoline
    JMP ModeClock
FarJumpSkip013:
    CMP AL, 'G'
    JNE FarJumpSkip014          ; far JE trampoline
    JMP ModeGps
FarJumpSkip014:
    CMP AL, 'g'
    JNE FarJumpSkip015          ; far JE trampoline
    JMP ModeGps
FarJumpSkip015:
    CMP AL, 'S'
    JNE FarJumpSkip016          ; far JE trampoline
    JMP ModeSms
FarJumpSkip016:
    CMP AL, 's'
    JNE FarJumpSkip017          ; far JE trampoline
    JMP ModeSms
FarJumpSkip017:
    JMP MainLoop
ModeText:
    CALL ClearInputScreen
    LEA DX, EnterTextPrompt
    CALL ReadInputLine
    CALL SmartAutoDetect
    JMP InputReady
ModeUrl:
    CALL ClearInputScreen
    MOV InputPrefixLen, 8
    MOV InputMax, 255
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DX, UrlPrompt
    CALL PrintText
    LEA DI, InputBuffer+2
    CALL ReadLine255
    MOV TextLength, AL
    CALL AddUrlPrefix
    JC UrlTooLong
    JMP InputReady
UrlTooLong:
    JMP TooLong
ModeWifi:
    CALL ClearInputScreen
    CALL ReadWifi
    JC WifiModeTooLong
    JMP InputReady
WifiModeTooLong:
    JMP TooLong
ModeFile:
    CALL ClearInputScreen
    CALL ReadOrStreamTextFile
    JNC FarJumpSkip018          ; far JC trampoline
    JMP FileReadError
FarJumpSkip018:
    CMP AL, 2
    JNE FarJumpSkip019          ; far JE trampoline
    JMP MainLoop
FarJumpSkip019:
    JMP InputReady
ModeWhatsApp:
    CALL ClearInputScreen
    LEA DX, PhonePrompt
    CALL ReadPhoneLine
    CALL AddWaPrefix
    JC WhatsAppInvalid
    JMP InputReady
WhatsAppInvalid:
    JMP InvalidInput
ModeContact:
    CALL ClearInputScreen
    CALL ReadContact
    JNC InputReady
    JMP TooLong
ModeSnapshot:
    CALL BuildSnapshot
    JMP InputReady
ModeBatch:
    CALL ClearInputScreen
    CALL RunBatch
    JMP MainLoop
ModeGps:
    CALL ClearInputScreen
    CALL ReadGps
    JNC FarJumpSkip020          ; far JC trampoline
    JMP InvalidInput
FarJumpSkip020:
    JMP InputReady
ModeSms:
    CALL ClearInputScreen
    CALL ReadSms
    JNC FarJumpSkip021          ; far JC trampoline
    JMP InvalidInput
FarJumpSkip021:
    JMP InputReady
ModeClock:
    CALL ClockMode
    JMP MainLoop
CliBatch:
    CALL RunBatchHeadless
    MOV ExitCode, AL
    JMP ExitProgram
ModeRgb:
    CALL ClearInputScreen
    CALL RgbMode
    JMP MainLoop
ModeLive:
    CALL LiveTypeMode
    CMP AL, 1
    JE InputReady
    JMP MainLoop
InputReady:
    CMP InputCancelled, 0
    JE FarJumpSkip022          ; far JNE trampoline
    JMP MainLoop
FarJumpSkip022:
    CMP TextLength, 0
    JNE InputNotEmpty
    CMP CliMode, 0
    JNE FarJumpSkip023          ; far JE trampoline
    JMP MainLoop
FarJumpSkip023:
    MOV ExitCode, 1
    JMP ExitProgram
InputNotEmpty:
    CALL AnalyzeMode
    CALL ModeCapacityV5
    CMP TextLength, AL
    JBE InputFits
    JMP TooLong
InputFits:
    CMP HistorySuppress, 0
    JNE InputHistoryReady
    CALL HistoryAdd
InputHistoryReady:
    MOV MaskNo, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    CMP HistorySuppress, 0
    JE InputStatusReady
    MOV StatusCode, 16
    JMP InputStatusDone
InputStatusReady:
    MOV StatusCode, 0
InputStatusDone:
    MOV HistorySuppress, 0
    MOV LogoMode, 0
    MOV LogoAffected, 0
    MOV NeonMode, 0
    MOV ScratchCount, 0
    MOV ScratchPercent, 0
    MOV LastScratchCell, 0FFFFh
    CALL SelectVersion
    CALL BuildDataCodewords
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix
    CMP CliSave, 0
    JE ShowImage
    CALL SetupQrGeometry
    CALL SaveQrBmp
    JC CliSaveFailed
    CALL BeepSuccess
    LEA DX, SavedMessage
    CALL PrintText
    LEA DX, SavedName
    CALL PrintText
    JMP ExitProgram
CliSaveFailed:
    CALL BeepError
    MOV ExitCode, 2
    JMP ExitProgram
ShowImage:
    CALL DrawQrCode
    CMP NeonMode, 0
    JE ShowImageMouse
    CALL SetNeonPalette
ShowImageMouse:
    CALL MouseShow
WaitImageKey:
    MOV AH, 01h
    INT 16h
    JNZ ImageKeyReady
    CALL MousePollAction            ; AL = action code, 0 = none
    CMP AL, 0
    JNE ImageAction
    CALL DelayOneTick
    CMP NeonMode, 0
    JE WaitImageKey
    INC NeonOffset
    CALL SetNeonPalette
    JMP WaitImageKey
ImageKeyReady:
    MOV AH, 00h
    INT 16h
    CMP AL, 0
    JE ImageExtendedKey
    CMP AL, 224
    JE ImageExtendedKey
    CALL KeyToAction                ; AL = action code
    CMP AL, 0
    JE WaitImageKey
    JMP ImageAction
ImageExtendedKey:
    CMP AH, 4Bh
    JE ImageHistoryOlder
    CMP AH, 4Dh
    JE ImageHistoryNewer
    JMP WaitImageKey
ImageHistoryOlder:
    MOV AL, 21
    JMP ImageAction
ImageHistoryNewer:
    MOV AL, 22
ImageAction:
    CMP AL, 21
    JNE FarJumpSkip024          ; far JE trampoline
    JMP DoHistoryOlder
FarJumpSkip024:
    CMP AL, 22
    JNE FarJumpSkip025          ; far JE trampoline
    JMP DoHistoryNewer
FarJumpSkip025:
    CMP AL, 1
    JNE FarJumpSkip026          ; far JE trampoline
    JMP DoSave
FarJumpSkip026:
    CMP AL, 2
    JNE FarJumpSkip027          ; far JE trampoline
    JMP ChangeColor
FarJumpSkip027:
    CMP AL, 3
    JNE FarJumpSkip028          ; far JE trampoline
    JMP ChangeMask
FarJumpSkip028:
    CMP AL, 4
    JNE FarJumpSkip029          ; far JE trampoline
    JMP DoAnimate
FarJumpSkip029:
    CMP AL, 5
    JNE FarJumpSkip030          ; far JE trampoline
    JMP DoInspect
FarJumpSkip030:
    CMP AL, 6
    JNE FarJumpSkip031          ; far JE trampoline
    JMP ToggleXRay
FarJumpSkip031:
    CMP AL, 7
    JNE FarJumpSkip032          ; far JE trampoline
    JMP DoDamage
FarJumpSkip032:
    CMP AL, 8
    JNE FarJumpSkip033          ; far JE trampoline
    JMP DoHeal
FarJumpSkip033:
    CMP AL, 9
    JNE FarJumpSkip034          ; far JE trampoline
    JMP DoTextQr
FarJumpSkip034:
    CMP AL, 10
    JNE FarJumpSkip035          ; far JE trampoline
    JMP MainLoop
FarJumpSkip035:
    CMP AL, 11
    JNE FarJumpSkip036          ; far JE trampoline
    JMP ExitProgram
FarJumpSkip036:
    CMP AL, 12
    JNE FarJumpSkip037          ; far JE trampoline
    JMP ShowImage
FarJumpSkip037:
    CMP AL, 13
    JNE FarJumpSkip038          ; far JE trampoline
    JMP ToggleLogo
FarJumpSkip038:
    CMP AL, 14
    JNE FarJumpSkip039          ; far JE trampoline
    JMP DoSelfDestruct
FarJumpSkip039:
    CMP AL, 15
    JNE FarJumpSkip040          ; far JE trampoline
    JMP ToggleNeon
FarJumpSkip040:
    CMP AL, 16
    JNE FarJumpSkip041          ; far JE trampoline
    JMP DoChiptune
FarJumpSkip041:
    CMP AL, 17
    JNE FarJumpSkip042          ; far JE trampoline
    JMP DoParticles
FarJumpSkip042:
    CMP AL, 18
    JNE FarJumpSkip043          ; far JE trampoline
    JMP DoRotate
FarJumpSkip043:
    CMP AL, 19
    JNE FarJumpSkip044          ; far JE trampoline
    JMP DoEtch
FarJumpSkip044:
    CMP AL, 20
    JNE FarJumpSkip045          ; far JE trampoline
    JMP DoSvg
FarJumpSkip045:
    JMP WaitImageKey
DoHistoryOlder:
    MOV AL, 1
    CALL HistoryNavigate
    JNC FarJumpSkip046          ; far JC trampoline
    JMP ShowImage
FarJumpSkip046:
    JMP InputFits
DoHistoryNewer:
    MOV AL, 0FFh
    CALL HistoryNavigate
    JNC FarJumpSkip047          ; far JC trampoline
    JMP ShowImage
FarJumpSkip047:
    JMP InputFits
ChangeColor:
    INC DarkColor
    CMP DarkColor, 3
    JAE FarJumpSkip048          ; far JB trampoline
    JMP ShowImage
FarJumpSkip048:
    MOV DarkColor, 0
    JMP ShowImage
ChangeMask:
    INC MaskNo
    CMP MaskNo, 8
    JB MaskRebuild
    MOV MaskNo, 0
MaskRebuild:
    CALL BuildQrMatrix
    JMP ShowImage
DoAnimate:
    CALL AnimateBuild
    JMP ShowImage
DoInspect:
    CALL InspectMode
    JMP ShowImage
ToggleXRay:
    XOR XRayMode, 1
    CMP XRayMode, 0
    JE XRayOff
    MOV StatusCode, 5
    JMP ShowImage
XRayOff:
    MOV StatusCode, 0
    JMP ShowImage
DoDamage:
    CALL InjectFault
    JMP ShowImage
DoHeal:
    CALL HealFault
    JMP ShowImage
DoTextQr:
    CALL TextQrMode
    JMP ShowImage
ToggleNeon:
    XOR NeonMode, 1
    JMP ShowImage
DoChiptune:
    CALL ChiptuneMode
    JMP ShowImage
DoRotate:
    CALL RotateMatrix90
    MOV BX, 1800
    MOV CX, 1
    CALL BeepTone
    JMP ShowImage
DoSvg:
    CALL ClearInputScreen
    CALL SaveQrSvg
    JC SvgSaveFailed
    CALL BeepSuccess
    LEA DX, SavedMessage
    CALL PrintText
    LEA DX, SvgSavedName
    CALL PrintText
    JMP SvgPause
SvgSaveFailed:
    CALL BeepError
    LEA DX, FileErrorMessage
    CALL PrintText
SvgPause:
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    JMP ShowImage
DoEtch:
    CALL LaserEtching
    JMP ShowImage
DoParticles:
    CALL ParticleAssembly
    JMP ShowImage
DoSelfDestruct:
    CALL SelfDestructMode
    CMP AL, 1
    JNE FarJumpSkip049          ; far JE trampoline
    JMP MainLoop
FarJumpSkip049:
    JMP ShowImage
ToggleLogo:
    CMP VersionNo, 4
    JAE LogoToggleOk
    MOV StatusCode, 7
    CALL BeepError
    JMP ShowImage
LogoToggleOk:
    XOR LogoMode, 1
    CMP LogoMode, 0
    JE LogoOff
    MOV StatusCode, 6
    JMP LogoRebuild
LogoOff:
    MOV StatusCode, 0
LogoRebuild:
    CALL BuildQrMatrix
    JMP ShowImage
DoSave:
    CALL ClearInputScreen
    CALL SaveQrBmp
    JC SaveFailed
    CALL BeepSuccess
    LEA DX, SavedMessage
    CALL PrintText
    LEA DX, SavedName
    CALL PrintText
    JMP PauseToMenu
SaveFailed:
    CALL BeepError
PauseToMenu:
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    JMP MainLoop
InvalidInput:
    CALL ClearInputScreen
    CALL BeepError
    LEA DX, InvalidMessage
    CALL PrintText
    JMP PauseToMenu
TooLong:
    CMP CliSave, 0
    JE TooLongInteractive
    MOV ExitCode, 1
    JMP ExitProgram
TooLongInteractive:
    CALL ClearInputScreen
    CALL BeepError
    LEA DX, TooLongMessage
    CALL PrintText
    JMP PauseToMenu
FileReadError:
    CALL ClearInputScreen
    CALL BeepError
    LEA DX, InputFileError
    CALL PrintText
    JMP PauseToMenu
ExitProgram:
    CALL MouseHide
    MOV AX, 0003h
    INT 10h
    MOV AL, ExitCode
    MOV AH, 4Ch
    INT 21h
MAIN ENDP
; PrintText - print the '$'-terminated string at DX (INT 21h AH=09h)
PrintText PROC
    MOV AH, 09h
    INT 21h
    RET
PrintText ENDP
; ReadInputLine - print the prompt at DX, read a line into InputBuffer, set TextLength.
ReadInputLine PROC
    MOV InputPrefixLen, 0
    MOV InputMax, 255
    MOV InputMask, 0
    MOV InputStars, 0
    CALL PrintText
    LEA DI, InputBuffer+2
    CALL ReadLine255
    MOV TextLength, AL
    RET
ReadInputLine ENDP
ReadPhoneLine PROC
    MOV InputPrefixLen, 0
    MOV InputMax, 20
    MOV InputMask, 1
    MOV InputStars, 0
    CALL PrintText
    LEA DI, InputBuffer+2
    CALL ReadLine255
    MOV TextLength, AL
    RET
ReadPhoneLine ENDP
ReadLine255 PROC                ; DI=dest; InputMax/InputMask/InputStars
    MOV ReaderDest, DI
    MOV ReaderCount, 0
    MOV InputCancelled, 0
    CALL PrintInputCounter
ReadLine255Loop:
    MOV AH, 00h
    INT 16h
    CMP AL, 27
    JNE FarJumpSkip050          ; far JE trampoline
    JMP ReadLine255Cancel
FarJumpSkip050:
    CMP AL, 13
    JNE FarJumpSkip051          ; far JE trampoline
    JMP ReadLine255Done
FarJumpSkip051:
    CMP AL, 8
    JNE FarJumpSkip052          ; far JE trampoline
    JMP ReadLine255Backspace
FarJumpSkip052:
    CMP AL, 9
    JE ReadLine255ToggleStars
    CMP AL, 18
    JE ReadLine255ToggleStars
    CMP AL, 0
    JE ReadLine255Extended
    CMP AL, 224
    JE ReadLine255Extended
    CMP AL, 32
    JB ReadLine255Reject
    CMP AL, 127
    JE ReadLine255Loop
    CALL InputMaskCheck
    JC ReadLine255Reject
    MOV BX, ReaderCount
    CMP BX, InputMax
    JAE ReadLine255Full
    MOV SI, ReaderDest
    ADD SI, ReaderCount
    MOV [SI], AL
    INC ReaderCount
    CMP InputStars, 0
    JE ReadLine255Echo
    MOV AL, '*'
ReadLine255Echo:
    MOV DL, AL
    CALL InputEchoChar
    CALL PrintInputCounter
    JMP ReadLine255Loop
ReadLine255Extended:
    CMP InputMax, 1
    JBE ReadLine255Loop
    CMP AH, 3Bh
    JE ReadLine255F1
    CMP AH, 3Ch
    JE ReadLine255F2
    CMP AH, 3Dh
    JE ReadLine255F3
    JMP ReadLine255Loop
ReadLine255F1:
    MOV AL, 1
    CALL FillDemoInput
    JMP ReadLine255Loop
ReadLine255F2:
    MOV AL, 2
    CALL FillDemoInput
    JMP ReadLine255Loop
ReadLine255F3:
    MOV AL, 3
    CALL FillDemoInput
    JMP ReadLine255Loop
ReadLine255ToggleStars:
    XOR InputStars, 1
    CALL RedrawInputEcho
    JMP ReadLine255Loop
ReadLine255Reject:
    CALL BeepError
    JMP ReadLine255Loop
ReadLine255Full:
    CALL BeepError
    JMP ReadLine255Loop
ReadLine255Backspace:
    CMP ReaderCount, 0
    JNE FarJumpSkip053          ; far JE trampoline
    JMP ReadLine255Loop
FarJumpSkip053:
    DEC ReaderCount
    CALL InputBackspaceVisual
    MOV DL, ' '
    CALL PrintCharDOS
    CALL InputBackspaceVisual
    CALL PrintInputCounter
    JMP ReadLine255Loop
ReadLine255Cancel:
    MOV InputCancelled, 1
    MOV ReaderCount, 0
ReadLine255Done:
    MOV DL, 13
    CALL PrintCharDOS
    MOV DL, 10
    CALL PrintCharDOS
    MOV AX, ReaderCount
    RET
ReadLine255 ENDP
InputMaskCheck PROC             ; AL char -> CF reject
    CMP InputMask, 1
    JE MaskPhone
    CMP InputMask, 2
    JE MaskGps
    CLC
    RET
MaskPhone:
    CMP AL, '0'
    JB MaskPhoneSep
    CMP AL, '9'
    JBE MaskOk
MaskPhoneSep:
    CMP AL, '+'
    JE MaskOk
    CMP AL, ' '
    JE MaskOk
    CMP AL, '-'
    JE MaskOk
    CMP AL, '('
    JE MaskOk
    CMP AL, ')'
    JE MaskOk
    STC
    RET
MaskGps:
    CMP AL, '0'
    JB MaskGpsSep
    CMP AL, '9'
    JBE MaskOk
MaskGpsSep:
    CMP AL, '.'
    JE MaskOk
    CMP AL, '-'
    JE MaskOk
    STC
    RET
MaskOk:
    CLC
    RET
InputMaskCheck ENDP
InputEchoChar PROC              ; DL=char, wrap inside cols 4..75
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV AH, 03h
    XOR BH, BH
    INT 10h
    CMP DL, 76
    JB InputEchoReady
    MOV DL, 13
    CALL PrintCharDOS
    MOV DL, 10
    CALL PrintCharDOS
    MOV CX, 4
InputEchoIndent:
    MOV DL, ' '
    CALL PrintCharDOS
    LOOP InputEchoIndent
InputEchoReady:
    POP DX
    CALL PrintCharDOS
    POP CX
    POP BX
    POP AX
    RET
InputEchoChar ENDP
InputBackspaceVisual PROC       ; move cursor one echo cell left, across wrapped lines
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV AH, 03h
    XOR BH, BH
    INT 10h
    CMP DL, 4
    JA InputBackLeft
    CMP DH, 0
    JE InputBackDone
    DEC DH
    MOV DL, 76
    JMP InputBackSet
InputBackLeft:
    DEC DL
InputBackSet:
    MOV AH, 02h
    XOR BH, BH
    INT 10h
InputBackDone:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
InputBackspaceVisual ENDP
RedrawInputEcho PROC
    MOV CX, ReaderCount
    JCXZ RedrawEchoDone
RedrawBackLoop:
    CALL InputBackspaceVisual
    LOOP RedrawBackLoop
    CALL EchoReaderText
RedrawEchoDone:
    RET
RedrawInputEcho ENDP
EchoReaderText PROC
    XOR BX, BX
RedrawEchoLoop:
    CMP BX, ReaderCount
    JAE EchoReaderDone
    CMP InputStars, 0
    JE RedrawEchoChar
    MOV DL, '*'
    JMP RedrawEchoPrint
RedrawEchoChar:
    MOV SI, ReaderDest
    ADD SI, BX
    MOV DL, [SI]
RedrawEchoPrint:
    CALL InputEchoChar
    INC BX
    JMP RedrawEchoLoop
EchoReaderDone:
    RET
EchoReaderText ENDP
PrintInputCounter PROC
    CMP InputCounterMode, 0
    JNE PrintCounterOn
    RET
PrintCounterOn:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    MOV AH, 03h
    XOR BH, BH
    INT 10h
    MOV CounterCursor, DX
    MOV DH, 24
    MOV DL, 2
    MOV AH, 02h
    XOR BH, BH
    INT 10h
    MOV CounterPrinted, 0
    MOV DL, '['
    CALL CounterChar
    MOV AX, ReaderCount
    ADD AX, InputPrefixLen
    MOV TempWord, AX
    CALL CounterDec
    LEA SI, CounterSep1
    CALL CounterText
    LEA AX, InputBuffer+2
    CMP ReaderDest, AX
    JNE CounterByteCap
    CMP InputMask, 0
    JNE CounterByteCap
    CMP InputPrefixLen, 0
    JNE CounterByteCap
    MOV AX, ReaderCount
    MOV TextLength, AL
    CALL RequiredVersion
    MOV TempWord2, AX
    CALL ModeCapacityV5
    XOR AH, AH
    CALL CounterDec
    JMP CounterAuto
CounterByteCap:
    MOV AX, 106
    CALL CounterDec
    MOV AX, TempWord
    MOV BX, 1
    CMP AX, 17
    JBE CounterVerDone
    INC BX
    CMP AX, 32
    JBE CounterVerDone
    INC BX
    CMP AX, 53
    JBE CounterVerDone
    INC BX
    CMP AX, 78
    JBE CounterVerDone
    INC BX
CounterVerDone:
    MOV TempWord2, BX
CounterAuto:
    LEA SI, CounterSep2
    CALL CounterText
    MOV AX, TempWord2
    CALL CounterDec
    LEA SI, CounterSep3
    CALL CounterText
CounterPad:
    CMP CounterPrinted, 76
    JAE CounterRestore
    MOV DL, ' '
    CALL CounterChar
    JMP CounterPad
CounterRestore:
    MOV DX, CounterCursor
    MOV AH, 02h
    XOR BH, BH
    INT 10h
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintInputCounter ENDP
CounterChar PROC
    CALL PrintCharDOS
    INC CounterPrinted
    RET
CounterChar ENDP
CounterText PROC
CounterTextLoop:
    MOV DL, [SI]
    CMP DL, 0
    JE CounterTextDone
    CALL CounterChar
    INC SI
    JMP CounterTextLoop
CounterTextDone:
    RET
CounterText ENDP
CounterDec PROC
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
CounterDecDivide:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE CounterDecDivide
CounterDecLoop:
    POP AX
    ADD AL, '0'
    MOV DL, AL
    PUSH CX
    CALL CounterChar
    POP CX
    LOOP CounterDecLoop
    POP DX
    POP CX
    POP BX
    RET
CounterDec ENDP
PrintZeroTextDOS PROC           ; SI zero-terminated
PrintZeroLoop:
    MOV DL, [SI]
    CMP DL, 0
    JE PrintZeroDone
    CALL PrintCharDOS
    INC SI
    JMP PrintZeroLoop
PrintZeroDone:
    RET
PrintZeroTextDOS ENDP
; InitGfTables - build the GF(256) log/antilog tables: x runs 2^0..2^254, doubling
; each step (XOR 011Dh at 256); EXP[i] = x, LOG[x] = i; EXP written twice (i, i+255).
InitGfTables PROC
    MOV BX, 1                       ; x = 2^0
    XOR SI, SI                      ; i = 0
InitGfLoop:
    MOV GfExpTable[SI], BL
    MOV GfExpTable[SI+255], BL          ; duplicate: LOG sums reach 508, so no wrap-around check is needed
    MOV DI, BX
    MOV AX, SI
    MOV GfLogTable[DI], AL          ; LOG[x] = i
    SHL BX, 1                       ; x = x * 2
    CMP BX, 256
    JB InitGfNext
    XOR BX, 011Dh                   ; reduce by the field polynomial
InitGfNext:
    INC SI
    CMP SI, 255
    JB InitGfLoop
    RET
InitGfTables ENDP
; PutNibble - append the low 4 bits of AL to Codewords, two nibbles per byte:
; the first (even) nibble goes in the high half, the second in the low half.
PutNibble PROC
    PUSH BX
    PUSH CX
    MOV BX, NibCount
    SHR BX, 1                       ; codeword index
    MOV CX, NibCount
    TEST CX, 1
    JNZ PutNibLow                   ; odd nibble: low half
    MOV CL, 4
    SHL AL, CL                      ; even nibble: high half
PutNibLow:
    OR Codewords[BX], AL
    INC NibCount
    POP CX
    POP BX
    RET
PutNibble ENDP
; Add https:// unless input already starts http:// or https:// (case-insensitive).
AddUrlPrefix PROC
    CMP TextLength, 0
    JNE FarJumpSkip054          ; far JE trampoline
    JMP UrlEmpty
FarJumpSkip054:
    CMP TextLength, 7
    JB UrlNeedsPrefix
    MOV AL, InputBuffer[2]
    CALL LowerCaseAl
    CMP AL, 'h'
    JNE UrlNeedsPrefix
    MOV AL, InputBuffer[3]
    CALL LowerCaseAl
    CMP AL, 't'
    JNE UrlNeedsPrefix
    MOV AL, InputBuffer[4]
    CALL LowerCaseAl
    CMP AL, 't'
    JNE UrlNeedsPrefix
    MOV AL, InputBuffer[5]
    CALL LowerCaseAl
    CMP AL, 'p'
    JNE UrlNeedsPrefix
    CMP InputBuffer[6], ':'
    JE UrlCheckSlashes
    CMP TextLength, 8
    JB UrlNeedsPrefix
    MOV AL, InputBuffer[6]
    CALL LowerCaseAl
    CMP AL, 's'
    JNE UrlNeedsPrefix
    CMP InputBuffer[7], ':'
    JNE UrlNeedsPrefix
    CMP InputBuffer[8], '/'
    JNE UrlNeedsPrefix
    CMP InputBuffer[9], '/'
    JE UrlPrefixDone
    JMP UrlNeedsPrefix
UrlCheckSlashes:
    CMP InputBuffer[7], '/'
    JNE UrlNeedsPrefix
    CMP InputBuffer[8], '/'
    JE UrlPrefixDone
UrlNeedsPrefix:
    CMP TextLength, 98
    JA UrlPrefixError
    MOV AX, DS
    MOV ES, AX
    LEA SI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    ADD SI, CX
    DEC SI
    MOV DI, SI
    ADD DI, 8
    STD
    REP MOVSB
    CLD
    LEA SI, UrlPrefix
    LEA DI, InputBuffer+2
    MOV CX, 8
    REP MOVSB
    ADD TextLength, 8
UrlPrefixDone:
UrlEmpty:
    CLC
    RET
UrlPrefixError:
    STC
    RET
AddUrlPrefix ENDP
LowerCaseAl PROC
    CMP AL, 'A'
    JB LowerDone
    CMP AL, 'Z'
    JA LowerDone
    ADD AL, 32
LowerDone:
    RET
LowerCaseAl ENDP
; Assemble WIFI:T:WPA;S:<ssid>;P:<password>;; or nopass form, with escaping.
ReadWifi PROC
    LEA DX, SsidPrompt
    CALL PrintText
    MOV InputPrefixLen, 13
    MOV InputMax, 32
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DI, SsidBuffer+2
    CALL ReadLine255
    MOV SsidBuffer[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip055          ; far JNE trampoline
    JMP WifiEmpty
FarJumpSkip055:
    LEA DX, PassPrompt
    CALL PrintText
    XOR AX, AX
    MOV AL, SsidBuffer[1]
    ADD AX, 16
    MOV InputPrefixLen, AX
    MOV InputMax, 63
    MOV InputStars, 1
    LEA DI, PassBuffer+2
    CALL ReadLine255
    MOV PassBuffer[1], AL
    CMP InputCancelled, 0
    JNE WifiEmpty
    CMP SsidBuffer[1], 0
    JE WifiEmpty
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    CMP PassBuffer[1], 0
    JE WifiOpen
    LEA SI, WifiPrefix
    MOV CX, 13
    CALL AppendBytes
    LEA SI, SsidBuffer+2
    XOR CX, CX
    MOV CL, SsidBuffer[1]
    CALL AppendEscaped
    LEA SI, WifiPassSep
    MOV CX, 3
    CALL AppendBytes
    LEA SI, PassBuffer+2
    XOR CX, CX
    MOV CL, PassBuffer[1]
    CALL AppendEscaped
    JMP WifiFinish
WifiOpen:
    LEA SI, WifiOpenPrefix
    MOV CX, 16
    CALL AppendBytes
    LEA SI, SsidBuffer+2
    XOR CX, CX
    MOV CL, SsidBuffer[1]
    CALL AppendEscaped
WifiFinish:
    LEA SI, WifiEnd
    MOV CX, 2
    CALL AppendBytes
    CMP AppendOverflow, 0
    JNE WifiTooLong
    MOV AX, AppendLength
    MOV TextLength, AL
    CLC
    RET
WifiEmpty:
    MOV TextLength, 0
    CLC
    RET
WifiTooLong:
    STC
    RET
ReadWifi ENDP
; Convert phone digits to https://wa.me/20<digits>; drop one leading zero.
AddWaPrefix PROC
    CMP TextLength, 0
    JE WaEmpty
    CALL CleanPhoneDigits       ; digits in StreamBuffer, BP=count
    JC WaPrefixError
    XOR SI, SI
    CMP BP, 12
    JNE WaCheck11
    CMP StreamBuffer[0], '2'
    JNE WaPrefixError
    CMP StreamBuffer[1], '0'
    JNE WaPrefixError
    MOV SI, 2
    MOV BP, 10
    JMP WaBuild
WaCheck11:
    CMP BP, 11
    JNE WaCheck10
    CMP StreamBuffer[0], '0'
    JNE WaPrefixError
    MOV SI, 1
    MOV BP, 10
    JMP WaBuild
WaCheck10:
    CMP BP, 10
    JNE WaPrefixError
WaBuild:
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    MOV TempWord, SI
    PUSH BP
    LEA SI, WaPrefix
    MOV CX, 16
    CALL AppendBytes
    POP CX
    LEA SI, StreamBuffer
    ADD SI, TempWord
    CALL AppendBytes
    CMP AppendOverflow, 0
    JNE WaPrefixError
    MOV AX, AppendLength
    MOV TextLength, AL
    CLC
    RET
WaEmpty:
    CLC
    RET
WaPrefixError:
    STC
    RET
AddWaPrefix ENDP
SelectVersion PROC              ; pick V1-V5 by mode-aware capacity
    CALL RequiredVersion
    CALL SelectVersionApply
    RET
SelectVersion ENDP
SelectVersionApply PROC         ; AL=version 1..5
    CMP AL, 1
    JE SelectV1
    CMP AL, 2
    JE SelectV2
    CMP AL, 3
    JE SelectV3
    CMP AL, 4
    JE SelectV4
    JMP SelectV5
SelectV1:
    MOV VersionNo, 1
    MOV MatrixSize, 21
    MOV DataCount, 19
    MOV EccCount, 7
    MOV GenOffset, 0
    MOV ModulePixels, 6
    JMP SelectDone
SelectV2:
    MOV VersionNo, 2
    MOV MatrixSize, 25
    MOV DataCount, 34
    MOV EccCount, 10
    MOV GenOffset, 7
    MOV ModulePixels, 6
    JMP SelectDone
SelectV3:
    MOV VersionNo, 3
    MOV MatrixSize, 29
    MOV DataCount, 55
    MOV EccCount, 15
    MOV GenOffset, 17
    MOV ModulePixels, 5
    JMP SelectDone
SelectV4:
    MOV VersionNo, 4
    MOV MatrixSize, 33
    MOV DataCount, 80
    MOV EccCount, 20
    MOV GenOffset, 32
    MOV ModulePixels, 4
    JMP SelectDone
SelectV5:
    MOV VersionNo, 5
    MOV MatrixSize, 37
    MOV DataCount, 108
    MOV EccCount, 26
    MOV GenOffset, 52
    MOV ModulePixels, 4
SelectDone:
    MOV AX, DataCount
    XOR BX, BX
    MOV BL, EccCount
    ADD AX, BX
    MOV TotalCount, AX
    RET
SelectVersionApply ENDP
; BuildDataCodewords - Byte Mode bit stream: mode 0100 | 8-bit count | data bytes
; | terminator 0000 | 0 pad bits to a byte | pad bytes ECh, 11h, ... (to DataCount).
BuildDataCodewords PROC
    MOV AX, DS
    MOV ES, AX
    LEA DI, Codewords
    MOV AL, 0
    MOV CX, TotalCount
    CLD
    REP STOSB
    MOV BitPos, 0
    CALL AnalyzeMode
    CMP ModeNo, 1
    JE BuildNumericHeader
    CMP ModeNo, 2
    JNE FarJumpSkip056          ; far JE trampoline
    JMP BuildAlnumHeader
FarJumpSkip056:
    MOV AX, 4                   ; Byte mode 0100, 8-bit count
    MOV CX, 4
    CALL PutBits
    XOR AX, AX
    MOV AL, TextLength
    MOV CX, 8
    CALL PutBits
    XOR SI, SI
BuildByteLoop:
    XOR AX, AX
    MOV AL, TextLength
    CMP SI, AX
    JB FarJumpSkip057          ; far JAE trampoline
    JMP BuildTerminator
FarJumpSkip057:
    XOR AX, AX
    MOV AL, InputBuffer[SI+2]
    MOV CX, 8
    CALL PutBits
    INC SI
    JMP BuildByteLoop
BuildNumericHeader:
    MOV AX, 1                   ; Numeric mode 0001, 10-bit count
    MOV CX, 4
    CALL PutBits
    XOR AX, AX
    MOV AL, TextLength
    MOV CX, 10
    CALL PutBits
    XOR SI, SI
BuildNumericLoop:
    XOR AX, AX
    MOV AL, TextLength
    SUB AX, SI
    CMP AX, 0
    JNE FarJumpSkip058          ; far JE trampoline
    JMP BuildTerminator
FarJumpSkip058:
    CMP AX, 3
    JAE BuildNumeric3
    CMP AX, 2
    JE BuildNumeric2
    MOV AL, InputBuffer[SI+2]
    SUB AL, '0'
    XOR AH, AH
    MOV CX, 4
    CALL PutBits
    INC SI
    JMP BuildNumericLoop
BuildNumeric2:
    MOV AL, InputBuffer[SI+2]
    SUB AL, '0'
    XOR AH, AH
    MOV BX, 10
    MUL BX
    XOR BX, BX
    MOV BL, InputBuffer[SI+3]
    SUB BL, '0'
    ADD AX, BX
    MOV CX, 7
    CALL PutBits
    ADD SI, 2
    JMP BuildNumericLoop
BuildNumeric3:
    MOV AL, InputBuffer[SI+2]
    SUB AL, '0'
    XOR AH, AH
    MOV BX, 100
    MUL BX
    MOV TempWord, AX
    MOV AL, InputBuffer[SI+3]
    SUB AL, '0'
    XOR AH, AH
    MOV BX, 10
    MUL BX
    ADD AX, TempWord
    XOR BX, BX
    MOV BL, InputBuffer[SI+4]
    SUB BL, '0'
    ADD AX, BX
    MOV CX, 10
    CALL PutBits
    ADD SI, 3
    JMP BuildNumericLoop
BuildAlnumHeader:
    MOV AX, 2                   ; Alphanumeric mode 0010, 9-bit count
    MOV CX, 4
    CALL PutBits
    XOR AX, AX
    MOV AL, TextLength
    MOV CX, 9
    CALL PutBits
    XOR SI, SI
BuildAlnumLoop:
    XOR AX, AX
    MOV AL, TextLength
    SUB AX, SI
    CMP AX, 0
    JE BuildTerminator
    CMP AX, 2
    JAE BuildAlnumPair
    MOV AL, InputBuffer[SI+2]
    CALL AlnumValue
    XOR AH, AH
    MOV CX, 6
    CALL PutBits
    INC SI
    JMP BuildAlnumLoop
BuildAlnumPair:
    MOV AL, InputBuffer[SI+2]
    CALL AlnumValue
    XOR AH, AH
    MOV BX, 45
    MUL BX
    MOV TempWord, AX
    MOV AL, InputBuffer[SI+3]
    CALL AlnumValue
    XOR AH, AH
    ADD AX, TempWord
    MOV CX, 11
    CALL PutBits
    ADD SI, 2
    JMP BuildAlnumLoop
BuildTerminator:
    MOV AX, DataCount
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1                   ; capacity bits
    SUB AX, BitPos
    CMP AX, 4
    JBE BuildTermCount
    MOV AX, 4
BuildTermCount:
    MOV CX, AX
    XOR AX, AX
    CALL PutBits
BuildByteAlign:
    MOV AX, BitPos
    AND AX, 7
    JZ BuildPadBytes
    XOR AX, AX
    MOV CX, 1
    CALL PutBits
    JMP BuildByteAlign
BuildPadBytes:
    MOV SI, BitPos
    SHR SI, 1
    SHR SI, 1
    SHR SI, 1
    MOV BL, 0ECh
BuildPadLoop:
    CMP SI, DataCount
    JAE BuildDataEnd
    MOV Codewords[SI], BL
    XOR BL, 0FDh
    INC SI
    JMP BuildPadLoop
BuildDataEnd:
    RET
BuildDataCodewords ENDP
; ComputeErrorCodewords - Reed-Solomon long division in GF(256) at the selected ECC
; degree: per data byte, Factor = byte XOR ErrorBytes[0]; shift remainder left, then
; ErrorBytes[j] ^= EXP[LOG[Factor] + GenExp[j]]; the remainder is appended after data.
ComputeErrorCodewords PROC
    MOV AX, DS
    MOV ES, AX
    LEA DI, ErrorBytes
    MOV AL, 0
    XOR CX, CX
    MOV CL, EccCount
    CLD
    REP STOSB
    XOR SI, SI                      ; data codeword index
ErrorByteLoop:
    CMP SI, DataCount
    JAE ErrorDone
    MOV AL, Codewords[SI]
    XOR AL, ErrorBytes[0]
    MOV RSFactor, AL
    PUSH SI
    LEA DI, ErrorBytes
    LEA SI, ErrorBytes+1
    XOR CX, CX
    MOV CL, EccCount
    DEC CX
    CLD
    REP MOVSB
    XOR BX, BX
    MOV BL, EccCount
    DEC BX
    MOV ErrorBytes[BX], 0
    POP SI
    MOV BL, RSFactor
    OR BL, BL
    JZ ErrorNextByte                ; factor 0: nothing to add
    XOR BH, BH
    MOV AL, GfLogTable[BX]          ; LOG[factor]
    XOR AH, AH
    MOV DX, AX                      ; DX = LOG[factor]
    XOR DI, DI
ErrorMulLoop:
    MOV BX, GenOffset
    ADD BX, DI                      ; + index = this version's generator table entry
    MOV AL, GeneratorExponents[BX]
    XOR AH, AH
    ADD AX, DX                      ; LOG[factor] + LOG[generator]
    MOV BX, AX
    MOV AL, GfExpTable[BX]          ; = factor * generator
    XOR ErrorBytes[DI], AL
    INC DI
    XOR BX, BX
    MOV BL, EccCount
    CMP DI, BX
    JB ErrorMulLoop
ErrorNextByte:
    INC SI
    JMP ErrorByteLoop
ErrorDone:
    LEA SI, ErrorBytes
    MOV AX, DataCount
    LEA DI, Codewords
    ADD DI, AX
    XOR CX, CX
    MOV CL, EccCount
    CLD
    REP MOVSB
    RET
ComputeErrorCodewords ENDP
; Build the selected QR matrix in QrMatrix: function patterns first, then data bits.
BuildQrMatrix PROC
    MOV Orientation, 0
    MOV AX, DS
    MOV ES, AX
    LEA DI, QrMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    XOR AL, AL
    CLD
    REP STOSB
    LEA DI, FunctionMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    XOR AL, AL
    REP STOSB
    LEA DI, CellClass
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    XOR AL, AL
    REP STOSB
    LEA DI, LogoMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    XOR AL, AL
    REP STOSB
    LEA DI, CellCodeword
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    MOV AX, 0FFFFh
    REP STOSW
    MOV LogoAffected, 0
    MOV PlaceOrderCount, 0
    MOV FunctionClass, 1
    MOV DH, 0
    MOV DL, 0
    CALL DrawFinderPattern
    MOV DH, 0
    MOV DL, MatrixSize
    SUB DL, 7
    CALL DrawFinderPattern
    MOV DH, MatrixSize
    SUB DH, 7
    MOV DL, 0
    CALL DrawFinderPattern
    MOV FunctionClass, 2
    CALL DrawTimingPatterns
    CMP VersionNo, 1
    JE BuildNoAlign
    MOV FunctionClass, 3
    CALL DrawAlignmentPattern
BuildNoAlign:
    MOV FunctionClass, 4
    MOV AL, MatrixSize
    SUB AL, 8
    MOV AH, 8
    MOV DL, 1
    CALL SetFunctionCell
    MOV AX, 0
    CALL WriteFormatBits
    CALL PlaceDataBits
    XOR BX, BX
    MOV BL, MaskNo
    SHL BX, 1
    MOV AX, FormatTable[BX]
    CALL WriteFormatBits
    MOV FunctionClass, 4
    MOV AL, MatrixSize
    SUB AL, 8
    MOV AH, 8
    MOV DL, 1
    CALL SetFunctionCell
    CALL ApplyLogoIfSafe
    CALL CountDarkModules
    MOV AX, DS
    MOV ES, AX
    LEA SI, QrMatrix
    LEA DI, OriginalMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    CLD
    REP MOVSB
    MOV ScratchCount, 0
    MOV ScratchPercent, 0
    MOV LastScratchCell, 0FFFFh
    RET
BuildQrMatrix ENDP
CountDarkModules PROC
    MOV DarkCount, 0
    XOR SI, SI
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
CountDarkLoop:
    CMP QrMatrix[SI], 0
    JE CountDarkNext
    INC DarkCount
CountDarkNext:
    INC SI
    LOOP CountDarkLoop
    MOV AX, DarkCount
    MOV BX, 100
    MUL BX                      ; DX:AX = dark * 100 (can exceed 65535)
    MOV BX, AX
    PUSH DX
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    MOV AX, BX
    POP DX
    DIV CX
    MOV DarkPercent, AX
    RET
CountDarkModules ENDP
; CellIndex - SI = row * MatrixSize + column, AL=row, AH=column.
CellIndex PROC
    PUSH AX
    PUSH BX
    MOV BH, AH
    MOV BL, MatrixSize
    XOR AH, AH
    MUL BL                          ; AX = row * matrix size
    MOV BL, BH
    XOR BH, BH
    ADD AX, BX
    MOV SI, AX
    POP BX
    POP AX
    RET
CellIndex ENDP
; SetFunctionCell - QrMatrix[cell] = DL and mark the cell in FunctionMatrix. AL=row, AH=column.
SetFunctionCell PROC
    CALL CellIndex
    MOV QrMatrix[SI], DL
    MOV FunctionMatrix[SI], 1
    MOV AL, FunctionClass
    MOV CellClass[SI], AL
    RET
SetFunctionCell ENDP
; FinderValue - value of a Finder cell, BX=dy, BP=dx (-1..7): the loop runs one cell
; beyond the 7x7 pattern, so -1/7 = white separator; otherwise black on the border
; or in the 3x3 centre.
FinderValue PROC
    XOR DL, DL
    CMP BX, -1
    JE FinderValueDone
    CMP BX, 7
    JE FinderValueDone
    CMP BP, -1
    JE FinderValueDone
    CMP BP, 7
    JE FinderValueDone              ; separator = white
    MOV DL, 1
    CMP BX, 0
    JE FinderValueDone
    CMP BX, 6
    JE FinderValueDone
    CMP BP, 0
    JE FinderValueDone
    CMP BP, 6
    JE FinderValueDone              ; outer black border
    XOR DL, DL
    CMP BX, 2
    JL FinderValueDone
    CMP BX, 4
    JG FinderValueDone
    CMP BP, 2
    JL FinderValueDone
    CMP BP, 4
    JG FinderValueDone
    MOV DL, 1                       ; 3x3 black centre
FinderValueDone:
    RET
FinderValue ENDP
; DrawFinderPattern - 7x7 finder pattern + white separator at (FinderRow, FinderCol);
; DH = top row, DL = left column; cells outside the matrix are skipped.
DrawFinderPattern PROC
    MOV FinderRow, DH
    MOV FinderCol, DL
    MOV BX, -1                      ; dy
FinderRowLoop:
    MOV BP, -1                      ; dx
FinderColLoop:
    CALL FinderValue                ; DL = value
    MOV AL, FinderRow
    XOR AH, AH
    ADD AX, BX                      ; row = FinderRow + dy
    JS FinderSkip
    XOR CX, CX
    MOV CL, MatrixSize
    CMP AX, CX
    JAE FinderSkip
    MOV PlaceRow, AX                ; save the row
    MOV AL, FinderCol
    XOR AH, AH
    ADD AX, BP                      ; column = FinderCol + dx
    JS FinderSkip
    XOR CX, CX
    MOV CL, MatrixSize
    CMP AX, CX
    JAE FinderSkip
    MOV AH, AL                      ; AH = column
    MOV AL, BYTE PTR PlaceRow       ; AL = row
    CALL SetFunctionCell
FinderSkip:
    INC BP
    CMP BP, 7
    JLE FinderColLoop
    INC BX
    CMP BX, 7
    JLE FinderRowLoop
    RET
DrawFinderPattern ENDP
; One 5x5 alignment pattern at centre (MatrixSize-7, MatrixSize-7): 18, 22, 26, 30 for V2-V5.
DrawAlignmentPattern PROC
    MOV AL, MatrixSize
    SUB AL, 7
    MOV FinderRow, AL
    MOV FinderCol, AL
    MOV BX, -2
AlignRowLoop:
    MOV BP, -2
AlignColLoop:
    MOV DL, 0
    CMP BX, -2
    JE AlignDark
    CMP BX, 2
    JE AlignDark
    CMP BP, -2
    JE AlignDark
    CMP BP, 2
    JE AlignDark
    CMP BX, 0
    JNE AlignValueReady
    CMP BP, 0
    JNE AlignValueReady
AlignDark:
    MOV DL, 1
AlignValueReady:
    MOV AL, FinderRow
    XOR AH, AH
    ADD AX, BX
    MOV PlaceRow, AX
    MOV AL, FinderCol
    XOR AH, AH
    ADD AX, BP
    MOV AH, AL
    MOV AL, BYTE PTR PlaceRow
    CALL SetFunctionCell
    INC BP
    CMP BP, 2
    JLE AlignColLoop
    INC BX
    CMP BX, 2
    JLE AlignRowLoop
    RET
DrawAlignmentPattern ENDP
; Timing: alternating cells on row/column 6, from 8 to size-8; even index = dark.
DrawTimingPatterns PROC
    MOV CX, 8
TimingLoop:
    MOV DL, CL
    AND DL, 1
    XOR DL, 1                       ; even index = dark
    MOV AL, 6
    MOV AH, CL
    CALL SetFunctionCell
    MOV AL, CL
    MOV AH, 6
    CALL SetFunctionCell
    INC CX
    XOR AX, AX
    MOV AL, MatrixSize
    SUB AX, 8
    CMP CX, AX
    JB TimingLoop
    RET
DrawTimingPatterns ENDP
; Write 15 format bits in AX (EC level L, selected mask), in both standard copies.
WriteFormatBits PROC
    MOV FormatBitsValue, AX
    MOV MaskValue, 4000h
    XOR CX, CX                      ; k = 0..14
FormatLoop:
    MOV AX, FormatBitsValue
    TEST AX, MaskValue
    JZ FormatBitZero
    MOV DL, 1
    JMP FormatBitSet
FormatBitZero:
    MOV DL, 0
FormatBitSet:
    ; --- First copy ---
    CMP CX, 5
    JBE FormatA1                    ; k<=5: row 8, column k
    CMP CX, 6
    JE FormatA2                     ; k=6: row 8, column 7
    CMP CX, 7
    JE FormatA3                     ; k=7: row 8, column 8
    CMP CX, 8
    JE FormatA4                     ; k=8: row 7, column 8
    MOV BX, 14                      ; k>=9: row 14-k, column 8
    SUB BX, CX
    MOV AL, BL
    MOV AH, 8
    JMP FormatACall
FormatA1:
    MOV AL, 8
    MOV AH, CL
    JMP FormatACall
FormatA2:
    MOV AL, 8
    MOV AH, 7
    JMP FormatACall
FormatA3:
    MOV AL, 8
    MOV AH, 8
    JMP FormatACall
FormatA4:
    MOV AL, 7
    MOV AH, 8
FormatACall:
    CALL SetFunctionCell
    ; --- Second copy, vertical: row size-1-k, column 8 (k<=6) ---
    CMP CX, 6
    JA FormatSkipV
    XOR BX, BX
    MOV BL, MatrixSize
    DEC BX
    SUB BX, CX
    MOV AL, BL
    MOV AH, 8
    CALL SetFunctionCell
FormatSkipV:
    ; --- Second copy, horizontal: row 8, column size-15+k (k>=7) ---
    CMP CX, 7
    JB FormatSkipH
    XOR BX, BX
    MOV BL, MatrixSize
    SUB BX, 15
    ADD BX, CX
    MOV AH, BL
    MOV AL, 8
    CALL SetFunctionCell
FormatSkipH:
    SHR MaskValue, 1
    INC CX
    CMP CX, 15
    JAE FormatDone
    JMP FormatLoop
FormatDone:
    RET
WriteFormatBits ENDP
; Zigzag placement of codeword + remainder bits; selected QR mask is applied to data cells.
PlaceDataBits PROC
    XOR AX, AX
    MOV AL, MatrixSize
    DEC AX
    MOV PlaceRow, AX
    MOV PlaceDir, -1
    MOV PlaceBit, 7
    MOV PlaceByte, 0
    MOV PlaceCol, AX
PlacePair:
    MOV AX, PlaceCol
    CMP AX, 6
    JA PlaceColSet
    DEC AX                          ; skip the timing column
PlaceColSet:
    MOV PlaceCurCol, AX
PlaceRowLoop:
    XOR CX, CX                      ; 0 = right column, 1 = left column
PlaceCell:
    MOV AX, PlaceCurCol
    SUB AX, CX
    MOV BX, AX
    MOV AX, PlaceRow
    MOV AH, BL
    CALL CellIndex
    CMP FunctionMatrix[SI], 1
    JNE FarJumpSkip059          ; far JE trampoline
    JMP PlaceSkip ;function cell: no data here
FarJumpSkip059:
    ; Data bit = bit PlaceBit of Codewords[PlaceByte]
    XOR DL, DL
    MOV BX, PlaceByte
    CMP BX, TotalCount
    JAE PlaceMask                   ; no more bits: remainder = 0
    MOV DL, Codewords[BX]
    PUSH CX
    MOV CL, PlaceBit
    SHR DL, CL
    POP CX
    AND DL, 1
PlaceMask:
    MOV BX, PlaceCurCol             ; column = PlaceCurCol - CX
    SUB BX, CX
    PUSH CX
    PUSH DX
    PUSH SI
    CALL MaskApplies                ; AL=1 when selected mask flips this cell
    POP SI
    POP DX
    POP CX
    CMP AL, 0
    JE PlaceStore
    XOR DL, 1
PlaceStore:
    MOV QrMatrix[SI], DL
    MOV BX, PlaceByte
    CMP BX, DataCount
    JAE PlaceClassEcc
    MOV CellClass[SI], 0
    JMP PlaceRecord
PlaceClassEcc:
    MOV CellClass[SI], 5
PlaceRecord:
    MOV AX, PlaceOrderCount
    SHR AX, 1
    SHR AX, 1
    SHR AX, 1
    CMP AX, TotalCount
    JAE PlaceRemainderCell
    MOV BX, SI
    SHL BX, 1
    MOV CellCodeword[BX], AX
    JMP PlaceOrderRecord
PlaceRemainderCell:
    MOV BX, SI
    SHL BX, 1
    MOV CellCodeword[BX], 0FFFFh
PlaceOrderRecord:
    MOV BX, PlaceOrderCount
    SHL BX, 1
    MOV PlaceOrder[BX], SI
    INC PlaceOrderCount
    DEC PlaceBit
    JNS PlaceSkip
    MOV PlaceBit, 7
    INC PlaceByte
PlaceSkip:
    INC CX
    CMP CX, 2
    JAE FarJumpSkip060          ; far JB trampoline
    JMP PlaceCell
FarJumpSkip060:
    MOV AX, PlaceRow
    ADD AX, PlaceDir
    CMP AX, 0
    JL PlaceTurn
    XOR BX, BX
    MOV BL, MatrixSize
    CMP AX, BX
    JAE PlaceTurn
    MOV PlaceRow, AX
    JMP PlaceRowLoop
PlaceTurn:
    NEG PlaceDir                    ; reached the edge: turn, next pair
    SUB PlaceCol, 2
    CMP PlaceCol, 0
    JLE PlaceDone
    JMP PlacePair
PlaceDone:
    RET
PlaceDataBits ENDP
; Draw the matrix with a 4-module quiet zone at the per-version cell scale.
DrawQrCode PROC
    MOV AX, 0013h
    INT 10h
    CALL SetVideoPalette
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 320
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CALL DrawQrModules
    CALL DrawStatusPanel
    RET
DrawQrCode ENDP
DrawQrModules PROC
    XOR BX, BX
DrawRowLoop:
    XOR BP, BP
DrawColLoop:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    PUSH BX
    PUSH BP
    CALL DrawModuleCell
    POP BP
    POP BX
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB DrawColLoop
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB DrawRowLoop
    RET
DrawQrModules ENDP
SetupQrGeometry PROC
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    MOV BmpDimension, AX
    MOV BX, 204
    SUB BX, AX
    SHR BX, 1
    MOV ImageOriginX, BX
    MOV BX, 200
    SUB BX, AX
    SHR BX, 1
    MOV ImageOriginY, BX
    RET
SetupQrGeometry ENDP
; DrawModuleCell: AL=row, AH=column. White cells are left on the white field
; in normal mode; X-Ray colours dark cells by CellClass.
DrawModuleCell PROC
    PUSH BX
    PUSH BP
    MOV BL, AL
    XOR BH, BH
    MOV BP, BX                      ; BP=row
    MOV BL, AH
    XOR BH, BH                      ; BX=column
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JE DrawModuleWhite
    CMP NeonMode, 0
    JE DrawModuleNotNeon
    MOV AX, BP
    ADD AX, BX
    AND AX, 0Fh
    ADD AL, 16
    MOV RectColor, AL
    JMP DrawModuleRect
DrawModuleNotNeon:
    CMP XRayMode, 0
    JNE DrawModuleXray
    CMP LogoMode, 0
    JE DrawModuleNormal
    CMP LogoMatrix[SI], 0
    JE DrawModuleNormal
    MOV RectColor, 22
    JMP DrawModuleRect
DrawModuleXray:
    MOV AL, CellClass[SI]
    ADD AL, 16
    MOV RectColor, AL
    JMP DrawModuleRect
DrawModuleNormal:
    MOV AL, DarkColor
    MOV RectColor, AL
    JMP DrawModuleRect
DrawModuleWhite:
    MOV RectColor, 15
DrawModuleRect:
    MOV AX, BX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    MOV RectX, AX
    MOV AX, BP
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV RectY, AX
    XOR AX, AX
    MOV AL, ModulePixels
    MOV RectW, AX
    MOV RectH, AX
    CALL FillRect
    POP BP
    POP BX
    RET
DrawModuleCell ENDP
; FillRect - fill a rectangle in video memory A000h: RectX/RectY = top-left pixel,
; RectW/RectH = size, RectColor = colour; one row is written with REP STOSB.
FillRect PROC
    PUSH ES
    MOV AX, 0A000h
    MOV ES, AX
    MOV AX, RectY
    MOV BX, 320
    MUL BX                          ; DX:AX = Y * 320
    ADD AX, RectX
    MOV DI, AX
    MOV CX, RectH
FillRectLoop:
    PUSH CX
    PUSH DI
    MOV CX, RectW
    MOV AL, RectColor
    CLD
    REP STOSB
    POP DI
    ADD DI, 320
    POP CX
    LOOP FillRectLoop
    POP ES
    RET
FillRect ENDP
SetVideoPalette PROC
    LEA SI, PaletteData
    MOV CX, 11
PaletteSetLoop:
    MOV DX, 03C8h
    LODSB
    OUT DX, AL
    INC DX
    LODSB
    OUT DX, AL
    LODSB
    OUT DX, AL
    LODSB
    OUT DX, AL
    LOOP PaletteSetLoop
    RET
SetVideoPalette ENDP
SetGCursor PROC               ; set the BIOS text cursor to (DH = row, DL = column)
    PUSH AX
    PUSH BX
    MOV AH, 02h
    MOV BH, 0
    INT 10h
    POP BX
    POP AX
    RET
SetGCursor ENDP
PrintGChar PROC               ; teletype-write the character in AL (white on the panel's black strip)
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    MOV AH, 0Eh
    MOV BH, 0
    MOV BL, 0Fh                   ; white text: DOSBox teletype cells have a
                                ; black background, so black text (BL=0) is invisible
    INT 10h
    POP SI
    POP DX
    POP CX
    POP BX
    RET
PrintGChar ENDP
PrintGString PROC             ; teletype-write the 0-terminated string at DS:SI
PrintGLoop:
    LODSB
    OR AL, AL
    JZ PrintGDone
    CALL PrintGChar
    JMP PrintGLoop
PrintGDone:
    RET
PrintGString ENDP
; PanelPrint - move to row DH, column 26, print the 0-terminated string at SI.
PanelPrint PROC
    MOV DL, 26
    CALL SetGCursor
    CALL PrintGString
    RET
PanelPrint ENDP
DrawStatusPanel PROC
    MOV RectX, 204
    MOV RectY, 0
    MOV RectW, 116
    MOV RectH, 200
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 1
    LEA SI, PanelVersion
    CALL PanelPrint
    MOV AL, VersionNo
    ADD AL, '0'
    CALL PrintGChar
    MOV AL, '-'
    CALL PrintGChar
    MOV AL, 'L'
    CALL PrintGChar
    CMP ModeNo, 1
    JE PanelModeNumeric
    CMP ModeNo, 2
    JE PanelModeAlnum
    LEA SI, ModeByteText
    JMP PanelModePrint
PanelModeNumeric:
    LEA SI, ModeNumText
    JMP PanelModePrint
PanelModeAlnum:
    LEA SI, ModeAlnumText
PanelModePrint:
    CALL PrintGString
    MOV DH, 2
    LEA SI, PanelLength
    CALL PanelPrint
    XOR AX, AX
    MOV AL, TextLength
    CALL PrintDecWordG
    MOV DH, 3
    LEA SI, PanelMask
    CALL PanelPrint
    MOV AL, MaskNo
    ADD AL, '0'
    CALL PrintGChar
    LEA SI, PanelDark
    CALL PrintGString
    MOV AX, DarkPercent
    CALL PrintDecWordG
    LEA SI, PanelPercent
    CALL PrintGString
    MOV DH, 4
    LEA SI, PanelText
    CALL PanelPrint
    MOV DH, 5
    MOV DL, 26
    MOV UiRow, DH
    MOV UiCol, DL
    CALL SetGCursor
    LEA SI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    MOV PanelTextShown, CX
    CMP CX, 91
    JBE PanelTextCountReady
    MOV CX, 88                      ; leave room for an ellipsis
PanelTextCountReady:
PanelTextLoop:
    JCXZ PanelTextDone
    LODSB
    CMP AL, 32
    JB PanelTextSpace
    CMP AL, 127
    JNE PanelTextPrint
PanelTextSpace:
    MOV AL, 32
PanelTextPrint:
    CALL PrintGChar
    DEC CX
    INC UiCol
    CMP UiCol, 39
    JB PanelTextLoop
    INC UiRow
    MOV UiCol, 26
    MOV DH, UiRow
    MOV DL, UiCol
    CALL SetGCursor
    JMP PanelTextLoop
PanelTextDone:
    CMP PanelTextShown, 91
    JBE PanelTextEllipsisDone
    MOV AL, '.'
    CALL PrintGChar
    MOV AL, '.'
    CALL PrintGChar
    MOV AL, '.'
    CALL PrintGChar
PanelTextEllipsisDone:
    MOV DH, 12
    MOV DL, 26
    CALL SetGCursor
    CALL PrintStatusG
    MOV DH, 13
    LEA SI, PanelCapText
    CALL PanelPrint
    XOR BX, BX
    MOV BL, VersionNo
    MOV BP, BX
    CALL ModeCapacity
    XOR AH, AH
    PUSH AX
    CALL PrintDecWordG
    LEA SI, PanelPlusText
    CALL PrintGString
    MOV AL, ModeNo
    MOV TempByte, AL
    MOV ModeNo, 0
    CALL ModeCapacity
    XOR AH, AH
    MOV BX, AX
    POP AX
    SUB AX, BX
    CALL PrintDecWordG
    MOV AL, TempByte
    MOV ModeNo, AL
    MOV DH, 14
    LEA SI, PanelKeys
    CALL PanelPrint
    MOV DH, 15
    LEA SI, HintSave
    CALL PanelPrint
    MOV DH, 16
    LEA SI, HintMask
    CALL PanelPrint
    MOV DH, 17
    LEA SI, HintInspect
    CALL PanelPrint
    MOV DH, 18
    LEA SI, HintHeal
    CALL PanelPrint
    MOV DH, 19
    LEA SI, HintText
    CALL PanelPrint
    MOV DH, 20
    LEA SI, HintNeon
    CALL PanelPrint
    MOV DH, 21
    LEA SI, HintPart
    CALL PanelPrint
    MOV DH, 22
    LEA SI, HintNew
    CALL PanelPrint
    MOV DH, 23
    LEA SI, HintEtch
    CALL PanelPrint
    MOV DH, 24
    LEA SI, HintSvg
    CALL PanelPrint
    RET
DrawStatusPanel ENDP
PrintStatusG PROC
    CMP StatusCode, 1
    JNE FarJumpSkip061          ; far JE trampoline
    JMP StatusFaultPrint
FarJumpSkip061:
    CMP StatusCode, 2
    JNE FarJumpSkip062          ; far JE trampoline
    JMP StatusHealedPrint
FarJumpSkip062:
    CMP StatusCode, 3
    JNE FarJumpSkip063          ; far JE trampoline
    JMP StatusNoFaultPrint
FarJumpSkip063:
    CMP StatusCode, 4
    JNE FarJumpSkip064          ; far JE trampoline
    JMP StatusBadPrint
FarJumpSkip064:
    CMP StatusCode, 5
    JNE FarJumpSkip065          ; far JE trampoline
    JMP StatusXrayPrint
FarJumpSkip065:
    CMP StatusCode, 6
    JNE FarJumpSkip066          ; far JE trampoline
    JMP StatusLogoPrint
FarJumpSkip066:
    CMP StatusCode, 7
    JNE FarJumpSkip067          ; far JE trampoline
    JMP StatusLogoNeedPrint
FarJumpSkip067:
    CMP StatusCode, 8
    JNE FarJumpSkip068          ; far JE trampoline
    JMP StatusRgbCompPrint
FarJumpSkip068:
    CMP StatusCode, 9
    JNE FarJumpSkip069          ; far JE trampoline
    JMP StatusRgbChanPrint
FarJumpSkip069:
    CMP StatusCode, 10
    JNE FarJumpSkip070          ; far JE trampoline
    JMP StatusRgbPickPrint
FarJumpSkip070:
    CMP StatusCode, 11
    JNE FarJumpSkip071          ; far JE trampoline
    JMP StatusUnlockedPrint
FarJumpSkip071:
    CMP StatusCode, 12
    JNE FarJumpSkip072          ; far JE trampoline
    JMP StatusLockedPrint
FarJumpSkip072:
    CMP StatusCode, 13
    JNE FarJumpSkip073          ; far JE trampoline
    JMP StatusClockPrint
FarJumpSkip073:
    CMP StatusCode, 14
    JNE FarJumpSkip074          ; far JE trampoline
    JMP StatusOrientPrint
FarJumpSkip074:
    CMP StatusCode, 15
    JNE FarJumpSkip075          ; far JE trampoline
    JMP StatusEtchPrint
FarJumpSkip075:
    CMP StatusCode, 16
    JNE FarJumpSkip076          ; far JE trampoline
    JMP StatusHistoryPrint
FarJumpSkip076:
    CMP AutoDetectCode, 1
    JNE FarJumpSkip077          ; far JE trampoline
    JMP StatusAutoWaPrint
FarJumpSkip077:
    CMP AutoDetectCode, 2
    JNE FarJumpSkip078          ; far JE trampoline
    JMP StatusAutoUrlPrint
FarJumpSkip078:
    CMP AutoDetectCode, 3
    JNE FarJumpSkip079          ; far JE trampoline
    JMP StatusAutoMailPrint
FarJumpSkip079:
    CMP ScratchCount, 0
    JE FarJumpSkip080          ; far JNE trampoline
    JMP StatusScratchPrint
FarJumpSkip080:
    LEA SI, StatusNone
    CALL PrintGString
    RET
StatusFaultPrint:
    LEA SI, StatusFault
    CALL PrintGString
    MOV AX, FaultIndex
    INC AX
    CALL PrintDecWordG
    RET
StatusHealedPrint:
    LEA SI, StatusHealed
    CALL PrintGString
    MOV AX, FaultIndex
    INC AX
    CALL PrintDecWordG
    RET
StatusNoFaultPrint:
    LEA SI, StatusNoFault
    CALL PrintGString
    RET
StatusBadPrint:
    LEA SI, StatusBadFault
    CALL PrintGString
    RET
StatusXrayPrint:
    LEA SI, StatusXray
    CALL PrintGString
    RET
StatusLogoPrint:
    LEA SI, StatusLogo
    CALL PrintGString
    MOV AX, LogoAffected
    CALL PrintDecWordG
    LEA SI, StatusLogoSlash
    CALL PrintGString
    MOV AX, LogoLimit
    CALL PrintDecWordG
    RET
StatusLogoNeedPrint:
    LEA SI, StatusLogoNeed
    CALL PrintGString
    RET
StatusRgbCompPrint:
    LEA SI, StatusRgbComp
    CALL PrintGString
    RET
StatusRgbChanPrint:
    LEA SI, StatusRgbChan
    CALL PrintGString
    MOV AL, RgbChannel
    ADD AL, '0'
    CALL PrintGChar
    RET
StatusRgbPickPrint:
    LEA SI, StatusRgbPick
    CALL PrintGString
    RET
StatusUnlockedPrint:
    LEA SI, StatusUnlocked
    CALL PrintGString
    RET
StatusLockedPrint:
    LEA SI, StatusLocked
    CALL PrintGString
    XOR CX, CX
    MOV CL, PinLen
    JCXZ StatusLockedDone
StatusLockedStars:
    MOV AL, '*'
    CALL PrintGChar
    LOOP StatusLockedStars
StatusLockedDone:
    RET
StatusClockPrint:
    LEA SI, StatusClock
    CALL PrintGString
    RET
StatusOrientPrint:
    LEA SI, StatusOrient
    CALL PrintGString
    XOR AX, AX
    MOV AL, Orientation
    MOV BX, 90
    MUL BX
    CALL PrintDecWordG
    RET
StatusEtchPrint:
    LEA SI, StatusEtch
    CALL PrintGString
    RET
StatusHistoryPrint:
    LEA SI, StatusHistory
    CALL PrintGString
    XOR AX, AX
    MOV AL, HistoryPos
    INC AX
    CALL PrintDecWordG
    MOV AL, '/'
    CALL PrintGChar
    XOR AX, AX
    MOV AL, HistoryCount
    CALL PrintDecWordG
    RET
StatusAutoWaPrint:
    LEA SI, StatusAutoWa
    CALL PrintGString
    RET
StatusAutoUrlPrint:
    LEA SI, StatusAutoUrl
    CALL PrintGString
    RET
StatusAutoMailPrint:
    LEA SI, StatusAutoMail
    CALL PrintGString
    RET
StatusScratchPrint:
    LEA SI, StatusScratch
    CALL PrintGString
    MOV AX, ScratchCount
    CALL PrintDecWordG
    RET
PrintStatusG ENDP
; Update the three decimal digits in QR001.BMP.
BuildBmpName PROC
    MOV AX, FileNumber
    XOR DX, DX
    MOV BX, 100
    DIV BX
    ADD AL, '0'
    MOV BmpFileName+2, AL
    MOV SavedName+2, AL
    MOV AX, DX
    XOR DX, DX
    MOV BX, 10
    DIV BX
    ADD AL, '0'
    ADD DL, '0'
    MOV BmpFileName+3, AL
    MOV SavedName+3, AL
    MOV BmpFileName+4, DL
    MOV SavedName+4, DL
    RET
BuildBmpName ENDP
; Save the QR as a padded 8-bit BMP, without overwriting earlier files.
SaveQrBmp PROC
FindFreeName:
    MOV AX, 4300h                       ; does QR001.BMP (etc.) already exist?
    MOV CX, 0
    LEA DX, BmpFileName
    INT 21h
    JC NameIsFree
    INC FileNumber
    CMP FileNumber, 1000
    JB SaveNumberOkay
    JMP SaveError
SaveNumberOkay:
    CALL BuildBmpName
    JMP FindFreeName
NameIsFree:
    MOV AX, BmpDimension
    ADD AX, 3
    AND AX, 0FFFCh                      ; stride: round the width up to a multiple of 4 (BMP rows are DWORD-aligned)
    MOV BmpStride, AX
    MOV BX, AX
    MUL BmpDimension
    MOV BmpCalcSize, AX
    MOV DX, AX
    ADD DX, 1078                        ; file size = image bytes + 54 header + 1024 palette
    MOV WORD PTR BmpHeader+2, DX
    MOV WORD PTR BmpHeader+4, 0
    MOV AX, BmpDimension
    MOV WORD PTR BmpHeader+18, AX
    MOV WORD PTR BmpHeader+20, 0
    MOV WORD PTR BmpHeader+22, AX
    MOV WORD PTR BmpHeader+24, 0
    MOV AX, BmpCalcSize
    MOV WORD PTR BmpHeader+34, AX
    MOV WORD PTR BmpHeader+36, 0
    MOV AH, 3Ch
    MOV CX, 0
    LEA DX, BmpFileName
    INT 21h
    JNC SaveCreated
    JMP SaveError
SaveCreated:
    MOV BmpFileHandle, AX
    MOV BX, AX
    MOV AH, 40h
    MOV CX, 54                          ; write the explicit 54-byte BMP header
    LEA DX, BmpHeader
    INT 21h
    CALL FillBmpPalette
    MOV BX, BmpFileHandle
    MOV AH, 40h
    MOV CX, 1024
    LEA DX, BmpPalette
    INT 21h
    MOV AX, BmpDimension
    DEC AX                          ; start at the last row: BMP rows are stored bottom-up
    MOV BmpRow, AX
SaveRowLoop:
    CMP BmpRow, 0
    JL SaveRowsDone
    CALL WriteBmpRow
    MOV BX, BmpFileHandle
    MOV AH, 40h
    MOV CX, BmpStride
    LEA DX, BmpRowBuffer
    INT 21h
    DEC BmpRow
    JMP SaveRowLoop
SaveRowsDone:
    MOV BX, BmpFileHandle
    MOV AH, 3Eh
    INT 21h
    CLC
    RET
SaveError:
    LEA DX, FileErrorMessage
    CALL PrintText
    STC
    RET
SaveQrBmp ENDP
; FillBmpPalette - grayscale lookup (black=0, white=255): Blue = i, Green = i, Red = i, Reserved = 0.
FillBmpPalette PROC
    XOR SI, SI                      ; i = 0
PaletteLoop:
    CMP SI, 256
    JAE PaletteDone
    MOV BX, SI
    SHL BX, 1
    SHL BX, 1                       ; BX = i * 4
    MOV AX, SI
    MOV BmpPalette[BX], AL          ; Blue
    MOV BmpPalette[BX+1], AL        ; Green
    MOV BmpPalette[BX+2], AL        ; Red
    MOV BmpPalette[BX+3], 0         ; Reserved
    INC SI
    JMP PaletteLoop
PaletteDone:
    MOV BmpPalette+4, 64
    MOV BmpPalette+5, 0
    MOV BmpPalette+6, 0
    MOV BmpPalette+8, 0
    MOV BmpPalette+9, 64
    MOV BmpPalette+10, 0
    MOV BmpPalette+16, 0            ; index 4 = red logo (B,G,R)
    MOV BmpPalette+17, 0
    MOV BmpPalette+18, 192
    RET
FillBmpPalette ENDP
; Write one bottom-up pixel row, including the four-module quiet zone.
WriteBmpRow PROC
    MOV AX, BmpRow
    XOR CH, CH
    MOV CL, ModulePixels
    DIV CL
    SUB AL, 4
    MOV BmpModuleRow, AL
    MOV BmpCol, 0
BmpColLoop:
    MOV AX, BmpCol
    CMP AX, BmpDimension
    JAE BmpColDone
    MOV AX, BmpCol
    XOR CH, CH
    MOV CL, ModulePixels
    DIV CL                          ; AL = BmpCol / ModulePixels
    SUB AL, 4
    MOV BmpModuleCol, AL
    MOV AL, 255                     ; default pixel: white
    ; Outside the module area (quiet zone) -> keep white
    CMP BmpModuleRow, 0
    JL BmpPixelWrite
    MOV DL, MatrixSize
    DEC DL
    CMP BmpModuleRow, DL
    JG BmpPixelWrite
    CMP BmpModuleCol, 0
    JL BmpPixelWrite
    MOV DL, MatrixSize
    DEC DL
    CMP BmpModuleCol, DL
    JG BmpPixelWrite
    MOV AL, BmpModuleRow
    MOV AH, BmpModuleCol
    CALL CellIndex
    MOV AL, QrMatrix[SI]
    CMP AL, 0
    JE BmpPixelWhite                ; white module -> 255
    MOV AL, DarkColor               ; selected dark palette index
    CMP LogoMode, 0
    JE BmpPixelWrite
    CMP LogoMatrix[SI], 0
    JE BmpPixelWrite
    MOV AL, 4                       ; red logo index in BMP palette
    JMP BmpPixelWrite
BmpPixelWhite:
    MOV AL, 255
BmpPixelWrite:
    MOV BX, BmpCol
    MOV BmpRowBuffer[BX], AL
    INC BmpCol
    JMP BmpColLoop
BmpColDone:
    MOV BX, BmpDimension
BmpPadLoop:
    CMP BX, BmpStride
    JAE BmpPadDone
    MOV BmpRowBuffer[BX], 0
    INC BX
    JMP BmpPadLoop
BmpPadDone:
    RET
WriteBmpRow ENDP
; ---------- Append helpers for templates/snapshot ----------
AppendChar PROC                 ; AL = character
    PUSH BX
    MOV BX, AppendLength
    CMP BX, 106
    JAE AppendCharOver
    MOV InputBuffer[BX+2], AL
    INC AppendLength
    POP BX
    RET
AppendCharOver:
    MOV AppendOverflow, 1
    POP BX
    RET
AppendChar ENDP
AppendBytes PROC                ; SI = source, CX = count
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    MOV AX, AppendLength
    ADD AX, CX
    CMP AX, 106
    JA AppendBytesOver
    MOV AX, DS
    MOV ES, AX
    LEA DI, InputBuffer+2
    ADD DI, AppendLength
    CLD
    REP MOVSB
    MOV AX, AppendLength
    POP DI
    POP SI
    POP CX
    ADD AX, CX
    MOV AppendLength, AX
    POP BX
    POP AX
    RET
AppendBytesOver:
    MOV AppendOverflow, 1
    POP DI
    POP SI
    POP CX
    POP BX
    POP AX
    RET
AppendBytes ENDP
AppendEscaped PROC              ; SI = source, CX = count; escape ; , : backslash
    JCXZ AppendEscapedDone
AppendEscapedLoop:
    MOV AL, [SI]
    CMP AL, ';'
    JE AppendEscapeOne
    CMP AL, ','
    JE AppendEscapeOne
    CMP AL, ':'
    JE AppendEscapeOne
    CMP AL, '\'
    JNE AppendPlainOne
AppendEscapeOne:
    PUSH AX
    MOV AL, '\'
    CALL AppendChar
    POP AX
AppendPlainOne:
    CALL AppendChar
    INC SI
    LOOP AppendEscapedLoop
AppendEscapedDone:
    RET
AppendEscaped ENDP
AppendDecAX PROC                ; AX = unsigned value
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
AppendDecDivide:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE AppendDecDivide
AppendDecPrint:
    POP AX
    ADD AL, '0'
    CALL AppendChar
    LOOP AppendDecPrint
    POP DX
    POP CX
    POP BX
    RET
AppendDecAX ENDP
AppendTwoDigits PROC            ; AL = 0..99
    PUSH AX
    PUSH BX
    XOR AH, AH
    MOV BL, 10
    DIV BL
    PUSH AX
    ADD AL, '0'
    CALL AppendChar
    POP AX
    MOV AL, AH
    ADD AL, '0'
    CALL AppendChar
    POP BX
    POP AX
    RET
AppendTwoDigits ENDP
AppendHexWordAX PROC
    PUSH AX
    PUSH BX
    PUSH CX
    MOV BX, AX
    MOV CX, 4
AppendHexLoop:
    MOV AX, BX
    PUSH CX
    MOV CL, 12
    SHR AX, CL
    POP CX
    AND AL, 0Fh
    CMP AL, 9
    JBE AppendHexDigit
    ADD AL, 7
AppendHexDigit:
    ADD AL, '0'
    CALL AppendChar
    SHL BX, 1
    SHL BX, 1
    SHL BX, 1
    SHL BX, 1
    LOOP AppendHexLoop
    POP CX
    POP BX
    POP AX
    RET
AppendHexWordAX ENDP
; ---------- Mode 6: MECARD contact ----------
ReadContact PROC
    LEA DX, NamePrompt
    CALL PrintText
    MOV InputPrefixLen, 9
    MOV InputMax, 40
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DI, NameBuffer+2
    CALL ReadLine255
    MOV NameBuffer[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip081          ; far JNE trampoline
    JMP ContactEmpty
FarJumpSkip081:
    LEA DX, ContactPhonePrompt
    CALL PrintText
    XOR AX, AX
    MOV AL, NameBuffer[1]
    ADD AX, 14
    MOV InputPrefixLen, AX
    MOV InputMax, 20
    MOV InputMask, 1
    LEA DI, ContactBuffer+2
    CALL ReadLine255
    MOV ContactBuffer[1], AL
    CMP InputCancelled, 0
    JNE ContactEmpty
    CMP NameBuffer[1], 0
    JE ContactEmpty
    CMP ContactBuffer[1], 0
    JE ContactEmpty
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, MecardPrefix
    MOV CX, 9
    CALL AppendBytes
    LEA SI, NameBuffer+2
    XOR CX, CX
    MOV CL, NameBuffer[1]
    CALL AppendEscaped
    LEA SI, MecardPhoneSep
    MOV CX, 5
    CALL AppendBytes
    LEA SI, ContactBuffer+2
    XOR CX, CX
    MOV CL, ContactBuffer[1]
    CALL AppendEscaped
    LEA SI, MecardEnd
    MOV CX, 2
    CALL AppendBytes
    CMP AppendOverflow, 0
    JNE ContactTooLong
    MOV AX, AppendLength
    MOV TextLength, AL
    CLC
    RET
ContactEmpty:
    MOV TextLength, 0
    CLC
    RET
ContactTooLong:
    STC
    RET
ReadContact ENDP
; ---------- Mode 7: bare-metal snapshot ----------
BuildSnapshot PROC
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, SnapshotPrefix
    MOV CX, 20
    CALL AppendBytes
    MOV AH, 30h
    INT 21h
    MOV TempWord, AX
    XOR AH, AH
    CALL AppendDecAX
    MOV AL, '.'
    CALL AppendChar
    MOV AX, TempWord
    MOV AL, AH
    XOR AH, AH
    CALL AppendDecAX
    LEA SI, SnapshotRam
    MOV CX, 7
    CALL AppendBytes
    INT 12h
    CALL AppendDecAX
    LEA SI, SnapshotKb
    MOV CX, 5
    CALL AppendBytes
    MOV AH, 2Ah
    INT 21h
    MOV TempWord, CX
    MOV TempByte, DH
    PUSH DX
    MOV AX, TempWord
    CALL AppendDecAX
    MOV AL, '-'
    CALL AppendChar
    MOV AL, TempByte
    CALL AppendTwoDigits
    MOV AL, '-'
    CALL AppendChar
    POP DX
    MOV AL, DL
    CALL AppendTwoDigits
    MOV AL, ' '
    CALL AppendChar
    MOV AH, 2Ch
    INT 21h
    MOV TempWord, CX
    MOV AL, CH
    CALL AppendTwoDigits
    MOV AL, ':'
    CALL AppendChar
    MOV AX, TempWord
    MOV AL, AL
    CALL AppendTwoDigits
    LEA SI, SnapshotEq
    MOV CX, 6
    CALL AppendBytes
    INT 11h
    MOV TempWord, AX
    CALL AppendHexWordAX
    LEA SI, SnapshotFpu
    MOV CX, 7
    CALL AppendBytes
    MOV AX, TempWord
    TEST AX, 2
    JZ SnapshotNoFpu
    MOV AL, 'Y'
    JMP SnapshotFpuDone
SnapshotNoFpu:
    MOV AL, 'N'
SnapshotFpuDone:
    CALL AppendChar
    MOV AX, AppendLength
    MOV TextLength, AL
    RET
BuildSnapshot ENDP
; ---------- Mode 8: batch BMP generation ----------
RunBatch PROC
    LEA DX, BatchPrompt
    CALL PrintText
    MOV InputMax, 63
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DI, FileBuffer+2
    CALL ReadLine255
    MOV FileBuffer[1], AL
    CMP InputCancelled, 0
    JNE BatchReturn
    CMP FileBuffer[1], 0
    JE BatchReturn
    XOR BX, BX
    MOV BL, FileBuffer[1]
    MOV FileBuffer[BX+2], 0
    MOV InputCounterMode, 0
    CALL ClearStatusRow
    CALL BatchCore
    MOV InputCounterMode, 1
BatchPause:
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
BatchReturn:
    RET
RunBatch ENDP
RunBatchHeadless PROC
    CALL BatchCore
    RET
RunBatchHeadless ENDP
BatchCore PROC
    MOV BatchError, 0
    MOV AX, 3D00h
    LEA DX, FileBuffer+2
    INT 21h
    JNC BatchOpened
    LEA DX, InputFileError
    CALL PrintText
    MOV AL, 2
    RET
BatchOpened:
    MOV FileHandle, AX
    MOV IndexError, 0
    MOV IndexHandle, 0
    MOV AH, 3Ch
    XOR CX, CX
    LEA DX, IndexName
    INT 21h
    JC BatchIndexOpenFailed
    MOV IndexHandle, AX
    LEA SI, IndexHeader
    CALL WriteIndexText
    JMP BatchIndexReady
BatchIndexOpenFailed:
    MOV IndexError, 1
    MOV BatchError, 1
BatchIndexReady:
    MOV BatchSaved, 0
    MOV BatchSkipped, 0
    MOV TextLength, 0
    MOV BatchOverflow, 0
BatchReadLoop:
    MOV AX, BatchSaved
    ADD AX, BatchSkipped
    CMP AX, 100
    JAE BatchClose
    MOV BX, FileHandle
    MOV AH, 3Fh
    MOV CX, 1
    LEA DX, BatchChar
    INT 21h
    JC BatchClose
    CMP AX, 0
    JE BatchEof
    MOV AL, BatchChar
    CMP AL, 13
    JE BatchReadLoop
    CMP AL, 10
    JE BatchLineReady
    CMP TextLength, 255
    JAE BatchLineOverflow
    XOR BX, BX
    MOV BL, TextLength
    MOV InputBuffer[BX+2], AL
    INC TextLength
    JMP BatchReadLoop
BatchLineOverflow:
    MOV BatchOverflow, 1
    JMP BatchReadLoop
BatchLineReady:
    CALL BatchProcessLine
    JMP BatchReadLoop
BatchEof:
    CMP TextLength, 0
    JNE BatchLastLine
    CMP BatchOverflow, 0
    JE BatchClose
BatchLastLine:
    CALL BatchProcessLine
BatchClose:
    MOV BX, FileHandle
    MOV AH, 3Eh
    INT 21h
    CMP IndexHandle, 0
    JE BatchIndexClosed
    MOV BX, IndexHandle
    MOV AH, 3Eh
    INT 21h
    JNC BatchIndexClosed
    MOV IndexError, 1
    MOV BatchError, 1
BatchIndexClosed:
    CALL ClearStatusRow
    LEA DX, BatchDoneText
    CALL PrintText
    MOV AX, BatchSaved
    CALL PrintDecWordDOS
    LEA DX, BatchSkipText
    CALL PrintText
    MOV AX, BatchSkipped
    CALL PrintDecWordDOS
    CMP IndexError, 0
    JNE BatchIndexFailedMsg
    LEA DX, IndexSavedText
    CALL PrintText
    JMP BatchIndexMsgDone
BatchIndexFailedMsg:
    LEA DX, IndexFailedText
    CALL PrintText
BatchIndexMsgDone:
    CMP BatchError, 0
    JNE BatchCode2
    CMP BatchSkipped, 0
    JNE BatchCode1
    XOR AL, AL
    RET
BatchCode1:
    MOV AL, 1
    RET
BatchCode2:
    MOV AL, 2
    RET
BatchCore ENDP
BatchProcessLine PROC
    CMP BatchOverflow, 0
    JNE BatchSkipLine
    CMP TextLength, 0
    JE BatchResetLine
    CALL AnalyzeMode
    CALL ModeCapacityV5
    CMP TextLength, AL
    JA BatchSkipLine
    MOV MaskNo, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV StatusCode, 0
    CALL SelectVersion
    CALL SetupQrGeometry
    CALL BuildDataCodewords
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix
    CALL SaveQrBmp
    JNC BatchSavedOk
    MOV BatchError, 1
    JMP BatchSkipLine
BatchSavedOk:
    CALL WriteBatchIndexLine
    INC BatchSaved
    LEA DX, BatchLineText
    CALL PrintText
    MOV AX, BatchSaved
    CALL PrintDecWordDOS
    JMP BatchResetLine
BatchSkipLine:
    INC BatchSkipped
BatchResetLine:
    MOV TextLength, 0
    MOV BatchOverflow, 0
    RET
BatchProcessLine ENDP
; ---------- Command line from PSP ----------
ParseCommandLine PROC           ; returns AL=1 if text ready, AL=0 for menu
    PUSH DS
    MOV AX, PspSegment
    MOV DS, AX
    MOV AX, SEG CliBuffer
    MOV ES, AX
    XOR CX, CX
    MOV CL, DS:[80h]
    MOV SI, 81h
    LEA DI, CliBuffer
    CLD
    REP MOVSB
    POP DS
    MOV AX, DS
    MOV ES, AX
    XOR CX, CX
    MOV AX, PspSegment
    PUSH DS
    MOV DS, AX
    MOV CL, DS:[80h]
    POP DS
    LEA SI, CliBuffer
    CALL CliSkipSpaces
    CMP CX, 2
    JB CliCheckText
    CMP BYTE PTR [SI], '/'
    JNE CliCheckText
    MOV AL, [SI+1]
    CALL LowerCaseAl
    CMP AL, 's'
    JE CliOptionCheck
    CMP AL, 'b'
    JE CliOptionCheck
    CMP AL, 'l'
    JNE CliCheckText
    MOV CliSave, 2
    JMP CliOptionTail
CliOptionCheck:
    MOV CliSave, 1
CliOptionTail:
    CMP CX, 2
    JE CliSetSave
    CMP BYTE PTR [SI+2], ' '
    JE CliSetSave
    CMP BYTE PTR [SI+2], 9
    JNE CliCheckText
CliSetSave:
    ADD SI, 2
    SUB CX, 2
    CALL CliSkipSpaces
CliCheckText:
    CMP CX, 0
    JE CliNoText
CliTrimEnd:
    MOV BX, CX
    DEC BX
    MOV AL, [SI+BX]
    CMP AL, ' '
    JE CliTrimOne
    CMP AL, 9
    JE CliTrimOne
    CMP AL, 13
    JNE CliCopyText
CliTrimOne:
    DEC CX
    CMP CX, 0
    JNE CliTrimEnd
    JMP CliNoText
CliCopyText:
    CMP CX, 2
    JB CliNoQuotes
    CMP BYTE PTR [SI], '"'
    JNE CliNoQuotes
    MOV BX, CX
    DEC BX
    CMP BYTE PTR [SI+BX], '"'
    JNE CliNoQuotes
    INC SI
    SUB CX, 2
CliNoQuotes:
    CMP CliSave, 2
    JE CliCopyBatchName
    MOV CliMode, 1
    MOV AX, CX
    CMP AX, 255
    JBE CliLengthOk
    MOV AX, 255
CliLengthOk:
    MOV TextLength, AL
    MOV CX, AX
    MOV AX, DS
    MOV ES, AX
    LEA DI, InputBuffer+2
    CLD
    REP MOVSB
    MOV AL, 1
    RET
CliCopyBatchName:
    MOV CliMode, 3
    MOV AX, CX
    CMP AX, 63
    JBE CliBatchNameLen
    MOV AX, 63
CliBatchNameLen:
    MOV FileBuffer[1], AL
    MOV CX, AX
    MOV AX, DS
    MOV ES, AX
    LEA DI, FileBuffer+2
    CLD
    REP MOVSB
    MOV BYTE PTR [DI], 0
    MOV AL, 3
    RET
CliNoText:
    CMP CliSave, 0
    JE CliMenu
    MOV ExitCode, 1
    MOV AL, 1
    MOV TextLength, 0
    MOV CliMode, 1
    RET
CliMenu:
    MOV CliSave, 0
    MOV CliMode, 0
    XOR AL, AL
    RET
ParseCommandLine ENDP
CliSkipSpaces PROC              ; SI/CX updated
    CMP CX, 0
    JE CliSkipDone
    CMP BYTE PTR [SI], ' '
    JE CliSkipOne
    CMP BYTE PTR [SI], 9
    JNE CliSkipDone
CliSkipOne:
    INC SI
    DEC CX
    JMP CliSkipSpaces
CliSkipDone:
    RET
CliSkipSpaces ENDP
; ---------- Colour TUI menu ----------
DrawMenu PROC
    CALL MouseHide
    MOV AX, 0003h
    INT 10h
    PUSH ES
    MOV AX, 0B800h
    MOV ES, AX
    XOR DI, DI
    MOV AX, 1F20h
    MOV CX, 2000
    CLD
    REP STOSW
    ; frame rows 1 and 23, cols 3..76; row 24 stays clear for input status
    MOV DI, (1*80+3)*2
    MOV AX, 1EC9h
    STOSW
    MOV AX, 1ECdh
    MOV CX, 72
    REP STOSW
    MOV AX, 1EBBh
    STOSW
    MOV DI, (23*80+3)*2
    MOV AX, 1EC8h
    STOSW
    MOV AX, 1ECdh
    MOV CX, 72
    REP STOSW
    MOV AX, 1EBCh
    STOSW
    MOV BX, 2
DrawMenuSides:
    MOV AX, BX
    MOV CX, 80
    MUL CX
    ADD AX, 3
    SHL AX, 1
    MOV DI, AX
    MOV AX, 1EBAh
    STOSW
    ADD DI, 144
    STOSW
    INC BX
    CMP BX, 23
    JB DrawMenuSides
    POP ES
    MOV AX, DS
    MOV ES, AX
    MOV DH, 3
    MOV DL, 36
    MOV BL, 1Eh
    LEA SI, MenuTitle
    CALL WriteTextAt
    MOV DH, 4
    MOV DL, 18
    MOV BL, 1Bh
    LEA SI, MenuSubtitle
    CALL WriteTextAt
    MOV DH, 8
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine1
    CALL WriteTextAt
    MOV DH, 9
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine2
    CALL WriteTextAt
    MOV DH, 10
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine3
    CALL WriteTextAt
    MOV DH, 11
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine4
    CALL WriteTextAt
    MOV DH, 12
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine5
    CALL WriteTextAt
    MOV DH, 13
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine6
    CALL WriteTextAt
    MOV DH, 14
    MOV DL, 14
    MOV BL, 1Fh
    LEA SI, MenuLine7
    CALL WriteTextAt
    MOV DH, 18
    MOV DL, 24
    MOV BL, 1Bh
    LEA SI, MenuFooter
    CALL WriteTextAt
    MOV DH, 20
    MOV DL, 14
    CALL SetGCursor
    RET
DrawMenu ENDP
ClearInputScreen PROC           ; clean blue 80x25 screen for prompts/messages
    CALL MouseHide
    MOV AX, 0003h
    INT 10h
    PUSH ES
    MOV AX, 0B800h
    MOV ES, AX
    XOR DI, DI
    MOV AX, 1F20h
    MOV CX, 2000
    CLD
    REP STOSW
    POP ES
    MOV AX, DS
    MOV ES, AX
    MOV DH, 1
    MOV DL, 4
    MOV BL, 1Eh
    LEA SI, InputTitle
    CALL WriteTextAt
    MOV DH, 4
    MOV DL, 4
    CALL SetGCursor
    RET
ClearInputScreen ENDP
ClearStatusRow PROC             ; erase row 24 without moving the cursor
    PUSH ES
    PUSH AX
    PUSH CX
    PUSH DI
    MOV AX, 0B800h
    MOV ES, AX
    MOV DI, (24*80)*2
    MOV AX, 1F20h
    MOV CX, 80
    CLD
    REP STOSW
    POP DI
    POP CX
    POP AX
    POP ES
    RET
ClearStatusRow ENDP
DrawHintTable PROC              ; SI = table of 10 string offsets, rows 15..24
    MOV RectX, 204
    MOV RectY, 120
    MOV RectW, 116
    MOV RectH, 80
    MOV RectColor, 0
    CALL FillRect
    XOR BX, BX
    MOV DH, 15
DrawHintTableLoop:
    PUSH SI
    PUSH BX
    PUSH DX
    ADD BX, BX
    MOV SI, [SI+BX]
    CALL PanelPrint
    POP DX
    POP BX
    POP SI
    INC BX
    INC DH
    CMP BX, 10
    JB DrawHintTableLoop
    RET
DrawHintTable ENDP
WriteTextAt PROC                ; DH=row DL=col BL=attr SI=zero string
    PUSH ES
    PUSH AX
    PUSH CX
    PUSH DI
    MOV TempByte, DL
    MOV AL, DH
    XOR AH, AH
    MOV CX, 80
    MUL CX
    XOR CX, CX
    MOV CL, TempByte
    ADD AX, CX
    SHL AX, 1
    MOV DI, AX
    MOV AX, 0B800h
    MOV ES, AX
    MOV AH, BL
WriteTextLoop:
    LODSB
    OR AL, AL
    JZ WriteTextDone
    STOSW
    JMP WriteTextLoop
WriteTextDone:
    POP DI
    POP CX
    POP AX
    POP ES
    RET
WriteTextAt ENDP
KeyToAction PROC                ; AL=key -> AL=action
    CMP AL, 27
    JNE FarJumpSkip082          ; far JE trampoline
    JMP KeyExit
FarJumpSkip082:
    CMP AL, 13
    JNE FarJumpSkip083          ; far JE trampoline
    JMP KeyNew
FarJumpSkip083:
    CALL LowerCaseAl
    CMP AL, 's'
    JE KeySave
    CMP AL, 'c'
    JE KeyColor
    CMP AL, 'm'
    JE KeyMask
    CMP AL, 'a'
    JE KeyAnimate
    CMP AL, 'i'
    JE KeyInspect
    CMP AL, 'x'
    JE KeyXray
    CMP AL, 'd'
    JE KeyDamage
    CMP AL, 'h'
    JE KeyHeal
    CMP AL, 't'
    JE KeyText
    CMP AL, 'l'
    JE KeyLogo
    CMP AL, 'k'
    JE KeyWipe
    CMP AL, 'g'
    JE KeyNeon
    CMP AL, 'u'
    JE KeyTune
    CMP AL, 'p'
    JE KeyPart
    CMP AL, 'r'
    JE KeyRotate
    CMP AL, 'e'
    JE KeyEtch
    CMP AL, 'v'
    JE KeySvg
    CMP AL, 'n'
    JE KeyNew
    CMP AL, 'q'
    JE KeyExit
    XOR AL, AL
    RET
KeySave: MOV AL, 1
    RET
KeyColor: MOV AL, 2
    RET
KeyMask: MOV AL, 3
    RET
KeyAnimate: MOV AL, 4
    RET
KeyInspect: MOV AL, 5
    RET
KeyXray: MOV AL, 6
    RET
KeyDamage: MOV AL, 7
    RET
KeyHeal: MOV AL, 8
    RET
KeyText: MOV AL, 9
    RET
KeyLogo: MOV AL, 13
    RET
KeyWipe: MOV AL, 14
    RET
KeyNeon: MOV AL, 15
    RET
KeyTune: MOV AL, 16
    RET
KeyPart: MOV AL, 17
    RET
KeyRotate: MOV AL, 18
    RET
KeyEtch: MOV AL, 19
    RET
KeySvg: MOV AL, 20
    RET
KeyNew: MOV AL, 10
    RET
KeyExit: MOV AL, 11
    RET
KeyToAction ENDP
; ---------- Mouse ----------
MouseInit PROC
    PUSH ES
    MOV AX, 3533h
    INT 21h
    MOV AX, ES
    OR AX, AX
    JZ MouseAbsent
    MOV AX, BX
    OR AX, AX
    JZ MouseAbsent
    POP ES
    XOR AX, AX
    INT 33h
    CMP AX, 0FFFFh
    JNE MouseAbsent2
    MOV MousePresent, 1
    RET
MouseAbsent:
    POP ES
MouseAbsent2:
    MOV MousePresent, 0
    RET
MouseInit ENDP
MouseShow PROC
    CMP MousePresent, 0
    JE MouseShowDone
    MOV AX, 1
    INT 33h
MouseShowDone:
    RET
MouseShow ENDP
MouseHide PROC
    CMP MousePresent, 0
    JE MouseHideDone
    MOV AX, 2
    INT 33h
MouseHideDone:
    RET
MouseHide ENDP
MousePollAction PROC            ; returns action code or 0; scratch handled here
    CMP MousePresent, 0
    JE MouseNoAction
    MOV AX, 3
    INT 33h
    SHR CX, 1
    MOV MouseX, CX
    MOV MouseY, DX
    TEST BX, 1
    JNZ MouseDown
    MOV MouseButtons, 0
    MOV LastScratchCell, 0FFFFh
MouseNoAction:
    XOR AL, AL
    RET
MouseDown:
    CMP MouseX, 204
    JAE MousePanelClick
    CALL MouseScratch
    XOR AL, AL
    RET
MousePanelClick:
    CMP MouseButtons, 0
    JNE MouseNoAction
    MOV MouseButtons, 1
    MOV AX, MouseY
    MOV BL, 8
    DIV BL                      ; AL=text row
    CMP AL, 15
    JE MouseRow15
    CMP AL, 16
    JE MouseRow16
    CMP AL, 17
    JE MouseRow17
    CMP AL, 18
    JE MouseRow18
    CMP AL, 19
    JE MouseRow19
    CMP AL, 20
    JE MouseRow20
    CMP AL, 21
    JE MouseRow21
    CMP AL, 22
    JE MouseRow22
    CMP AL, 23
    JE MouseRow23
    CMP AL, 24
    JE MouseRow24
    XOR AL, AL
    RET
MouseRow15:
    CMP MouseX, 262
    JB MouseSaveAction
    MOV AL, 2
    RET
MouseSaveAction: MOV AL, 1
    RET
MouseRow16:
    CMP MouseX, 262
    JB MouseMaskAction
    MOV AL, 4
    RET
MouseMaskAction: MOV AL, 3
    RET
MouseRow17:
    CMP MouseX, 262
    JB MouseInspectAction
    MOV AL, 6
    RET
MouseInspectAction: MOV AL, 5
    RET
MouseRow18:
    CMP MouseX, 262
    JB MouseDamageAction
    MOV AL, 8
    RET
MouseDamageAction: MOV AL, 7
    RET
MouseRow19:
    CMP MouseX, 262
    JB MouseTextAction
    MOV AL, 13
    RET
MouseTextAction: MOV AL, 9
    RET
MouseRow20:
    CMP MouseX, 262
    JB MouseNeonAction
    MOV AL, 16
    RET
MouseNeonAction: MOV AL, 15
    RET
MouseRow21:
    CMP MouseX, 262
    JB MousePartAction
    MOV AL, 14
    RET
MousePartAction: MOV AL, 17
    RET
MouseRow22:
    CMP MouseX, 262
    JB MouseNewAction
    MOV AL, 18
    RET
MouseRow23:
    CMP MouseX, 262
    JB MouseEtchAction
    MOV AL, 20
    RET
MouseRow24:
    MOV AL, 11
    RET
MouseEtchAction: MOV AL, 19
    RET
MouseNewAction: MOV AL, 10
    RET
MousePollAction ENDP
MouseScratch PROC
    MOV AX, MouseX
    SUB AX, ImageOriginX
    JC ScratchDone
    XOR DX, DX
    XOR CX, CX
    MOV CL, ModulePixels
    DIV CX
    SUB AX, 4
    JC ScratchDone
    XOR BX, BX
    MOV BL, MatrixSize
    CMP AX, BX
    JAE ScratchDone
    MOV TempWord, AX            ; column
    MOV AX, MouseY
    SUB AX, ImageOriginY
    JC ScratchDone
    XOR DX, DX
    XOR CX, CX
    MOV CL, ModulePixels
    DIV CX
    SUB AX, 4
    JC ScratchDone
    XOR BX, BX
    MOV BL, MatrixSize
    CMP AX, BX
    JAE ScratchDone
    MOV AH, BYTE PTR TempWord
    CALL CellIndex
    CMP SI, LastScratchCell
    JE ScratchDone
    MOV LastScratchCell, SI
    XOR QrMatrix[SI], 1
    PUSH AX
    CALL MouseHide
    POP AX
    CALL DrawModuleCell
    CALL UpdateScratchCount
    MOV StatusCode, 0
    CALL DrawStatusPanel
    CALL MouseShow
ScratchDone:
    RET
MouseScratch ENDP
UpdateScratchCount PROC
    MOV ScratchCount, 0
    XOR SI, SI
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
ScratchCountLoop:
    MOV AL, QrMatrix[SI]
    CMP AL, OriginalMatrix[SI]
    JE ScratchCountNext
    INC ScratchCount
ScratchCountNext:
    INC SI
    LOOP ScratchCountLoop
    MOV AX, ScratchCount
    MOV BX, 100
    MUL BX
    MOV BX, AX
    PUSH DX
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    MOV AX, BX
    POP DX
    DIV CX
    MOV ScratchPercent, AX
    RET
UpdateScratchCount ENDP
; ---------- Timing and PC speaker ----------
DelayOneTick PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    XOR AH, AH
    INT 1Ah
    MOV BX, DX
DelayTickWait:
    XOR AH, AH
    INT 1Ah
    CMP DX, BX
    JE DelayTickWait
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DelayOneTick ENDP
DelayTicks PROC                ; CX = BIOS ticks
    JCXZ DelayTicksDone
DelayTicksLoop:
    CALL DelayOneTick
    LOOP DelayTicksLoop
DelayTicksDone:
    RET
DelayTicks ENDP
BeepTone PROC                   ; BX=PIT divisor, CX=ticks
    PUSH AX
    PUSH BX
    PUSH CX
    IN AL, 61h
    MOV TempByte, AL
    MOV AL, 0B6h
    OUT 43h, AL
    MOV AX, BX
    OUT 42h, AL
    MOV AL, AH
    OUT 42h, AL
    IN AL, 61h
    OR AL, 3
    OUT 61h, AL
    CALL DelayTicks
    MOV AL, TempByte
    AND AL, 0FCh
    OUT 61h, AL
    POP CX
    POP BX
    POP AX
    RET
BeepTone ENDP
BeepSuccess PROC
    PUSH BX
    PUSH CX
    MOV BX, 1356
    MOV CX, 2
    CALL BeepTone
    POP CX
    POP BX
    RET
BeepSuccess ENDP
BeepError PROC
    PUSH BX
    PUSH CX
    MOV BX, 5423
    MOV CX, 4
    CALL BeepTone
    POP CX
    POP BX
    RET
BeepError ENDP
; ---------- QR masks ----------
MaskApplies PROC                ; BX=col, PlaceRow=row -> AL=1 flip
    MOV TempWord, BX
    CMP MaskNo, 0
    JE Mask0
    CMP MaskNo, 1
    JE Mask1
    CMP MaskNo, 2
    JE Mask2
    CMP MaskNo, 3
    JE Mask3
    CMP MaskNo, 4
    JE Mask4
    CMP MaskNo, 5
    JNE MaskNot5
    JMP Mask5
MaskNot5:
    CMP MaskNo, 6
    JNE FarJumpSkip084          ; far JE trampoline
    JMP Mask6
FarJumpSkip084:
    ; mask 7
    MOV AX, PlaceRow
    ADD AX, TempWord
    AND AX, 1
    MOV BX, AX
    PUSH BX
    CALL MaskProductMod3
    POP BX
    ADD AX, BX
    AND AX, 1
    XOR AX, 1
    RET
Mask0:
    MOV AX, PlaceRow
    ADD AX, TempWord
    AND AX, 1
    XOR AX, 1
    RET
Mask1:
    MOV AX, PlaceRow
    AND AX, 1
    XOR AX, 1
    RET
Mask2:
    MOV AX, TempWord
    XOR DX, DX
    MOV BX, 3
    DIV BX
    CMP DX, 0
    JE MaskTrue
    XOR AX, AX
    RET
Mask3:
    MOV AX, PlaceRow
    ADD AX, TempWord
    XOR DX, DX
    MOV BX, 3
    DIV BX
    CMP DX, 0
    JE MaskTrue
    XOR AX, AX
    RET
Mask4:
    MOV AX, PlaceRow
    SHR AX, 1
    MOV BX, AX
    MOV AX, TempWord
    XOR DX, DX
    PUSH BX
    MOV BX, 3
    DIV BX
    POP BX
    ADD AX, BX
    AND AX, 1
    XOR AX, 1
    RET
Mask5:
    CALL MaskProductMod3
    MOV BX, AX
    MOV AX, PlaceRow
    MUL TempWord
    AND AX, 1
    ADD AX, BX
    CMP AX, 0
    JE MaskTrue
    XOR AX, AX
    RET
Mask6:
    CALL MaskProductMod3
    MOV BX, AX
    MOV AX, PlaceRow
    MUL TempWord
    AND AX, 1
    ADD AX, BX
    AND AX, 1
    XOR AX, 1
    RET
MaskTrue:
    MOV AX, 1
    RET
MaskApplies ENDP
MaskProductMod3 PROC            ; AX=(row*col)%3
    MOV AX, PlaceRow
    MUL TempWord
    XOR DX, DX
    MOV BX, 3
    DIV BX
    MOV AX, DX
    RET
MaskProductMod3 ENDP
; ---------- Number printing ----------
PrintDecWordG PROC              ; AX value, graphics panel
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
PrintDecGDivide:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PrintDecGDivide
PrintDecGPrint:
    POP AX
    ADD AL, '0'
    CALL PrintGChar
    LOOP PrintDecGPrint
    POP DX
    POP CX
    POP BX
    RET
PrintDecWordG ENDP
PrintCharDOS PROC               ; DL=char; DOS may destroy SI/BP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    PUSH BP
    MOV AH, 02h
    INT 21h
    POP BP
    POP DI
    POP SI
    POP CX
    POP BX
    POP AX
    RET
PrintCharDOS ENDP
PrintDecWordDOS PROC            ; AX value
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
PrintDecDosDivide:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PrintDecDosDivide
PrintDecDosPrint:
    POP DX
    ADD DL, '0'
    CALL PrintCharDOS
    LOOP PrintDecDosPrint
    POP DX
    POP CX
    POP BX
    RET
PrintDecWordDOS ENDP
PrintHexByteDOS PROC            ; AL value
    PUSH AX
    PUSH BX
    PUSH CX
    MOV BL, AL
    MOV CL, 4
    SHR AL, CL
    CALL PrintHexNibbleDOS
    MOV AL, BL
    AND AL, 0Fh
    CALL PrintHexNibbleDOS
    POP CX
    POP BX
    POP AX
    RET
PrintHexByteDOS ENDP
PrintHexNibbleDOS PROC
    CMP AL, 9
    JBE PrintHexDigitDOS
    ADD AL, 7
PrintHexDigitDOS:
    ADD AL, '0'
    MOV DL, AL
    CALL PrintCharDOS
    RET
PrintHexNibbleDOS ENDP
; ---------- Animate Build ----------
AnimateBuild PROC
    CALL MouseHide
    CALL DrawQrCode
    MOV AX, ImageOriginX
    MOV RectX, AX
    MOV AX, ImageOriginY
    MOV RectY, AX
    MOV AX, BmpDimension
    MOV RectW, AX
    MOV RectH, AX
    MOV RectColor, 15
    CALL FillRect
    LEA SI, StageFinder
    CALL ShowStage
    MOV AL, 1
    CALL DrawStageCells
    MOV CX, 8
    CALL DelayTicks
    LEA SI, StageTiming
    CALL ShowStage
    MOV AL, 2
    CALL DrawStageCells
    MOV CX, 8
    CALL DelayTicks
    LEA SI, StageAlign
    CALL ShowStage
    MOV AL, 3
    CALL DrawStageCells
    MOV AL, MatrixSize
    SUB AL, 8
    MOV AH, 8
    CALL DrawModuleCell
    MOV CX, 8
    CALL DelayTicks
    LEA SI, StageFormat
    CALL ShowStage
    MOV AL, 4
    CALL DrawStageCells
    MOV CX, 8
    CALL DelayTicks
    LEA SI, StageData
    CALL ShowStage
    XOR BX, BX                  ; PlaceOrder index
AnimateDataLoop:
    CMP BX, PlaceOrderCount
    JAE AnimateDone
    MOV CX, 24
AnimateChunk:
    CMP BX, PlaceOrderCount
    JAE AnimateChunkDone
    PUSH BX
    PUSH CX
    SHL BX, 1
    MOV SI, PlaceOrder[BX]
    MOV AX, SI
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    DIV CX                      ; AX=row, DX=col
    MOV AH, DL
    CALL DrawModuleCell
    POP CX
    POP BX
    INC BX
    LOOP AnimateChunk
AnimateChunkDone:
    PUSH BX
    MOV CX, 1
    CALL DelayTicks
    POP BX
    JMP AnimateDataLoop
AnimateDone:
    MOV CX, 8
    CALL DelayTicks
    CALL DrawQrCode
    RET
AnimateBuild ENDP
ShowStage PROC                  ; SI=stage string; overwrite panel row 12
    PUSH SI
    MOV RectX, 204
    MOV RectY, 96
    MOV RectW, 116
    MOV RectH, 8
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 12
    MOV DL, 26
    CALL SetGCursor
    POP SI
    CALL PrintGString
    RET
ShowStage ENDP
DrawStageCells PROC             ; AL=CellClass to reveal
    MOV TempByte, AL
    XOR BX, BX
DrawStageRow:
    XOR BP, BP
DrawStageCol:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    MOV AL, TempByte
    CMP CellClass[SI], AL
    JNE DrawStageNext
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    PUSH BX
    PUSH BP
    CALL DrawModuleCell
    POP BP
    POP BX
DrawStageNext:
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB DrawStageCol
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB DrawStageRow
    RET
DrawStageCells ENDP
; ---------- Inspect mode ----------
InspectMode PROC
    CALL ClearInputScreen
    LEA DX, InspectTitle
    CALL PrintText
    LEA DX, InspectVersion
    CALL PrintText
    MOV DL, VersionNo
    ADD DL, '0'
    CALL PrintCharDOS
    MOV DL, '-'
    CALL PrintCharDOS
    MOV DL, 'L'
    CALL PrintCharDOS
    LEA DX, InspectMatrix
    CALL PrintText
    XOR AX, AX
    MOV AL, MatrixSize
    CALL PrintDecWordDOS
    MOV DL, 'x'
    CALL PrintCharDOS
    XOR AX, AX
    MOV AL, MatrixSize
    CALL PrintDecWordDOS
    LEA DX, InspectMask
    CALL PrintText
    XOR AX, AX
    MOV AL, MaskNo
    CALL PrintDecWordDOS
    LEA DX, InspectLength
    CALL PrintText
    XOR AX, AX
    MOV AL, TextLength
    CALL PrintDecWordDOS
    LEA DX, InspectModeText
    CALL PrintText
    CMP ModeNo, 1
    JE InspectModeNumeric
    CMP ModeNo, 2
    JE InspectModeAlnum
    LEA DX, ModeByteDos
    JMP InspectModePrint
InspectModeNumeric:
    LEA DX, ModeNumDos
    JMP InspectModePrint
InspectModeAlnum:
    LEA DX, ModeAlnumDos
InspectModePrint:
    CALL PrintText
    LEA DX, InspectDataCnt
    CALL PrintText
    MOV AX, DataCount
    CALL PrintDecWordDOS
    LEA DX, InspectEccCnt
    CALL PrintText
    XOR AX, AX
    MOV AL, EccCount
    CALL PrintDecWordDOS
    CMP LogoMode, 0
    JE InspectNoLogo
    LEA DX, InspectLogo
    CALL PrintText
    MOV AX, LogoAffected
    CALL PrintDecWordDOS
    MOV DL, '/'
    CALL PrintCharDOS
    MOV AX, LogoLimit
    CALL PrintDecWordDOS
InspectNoLogo:
    LEA DX, InspectData
    CALL PrintText
    XOR SI, SI
    MOV CX, DataCount
    CALL PrintHexDump
    LEA DX, InspectEcc
    CALL PrintText
    MOV SI, DataCount
    XOR CX, CX
    MOV CL, EccCount
    CALL PrintHexDump
    LEA DX, InspectPress
    CALL PrintText
    MOV AH, 00h
    INT 16h
    RET
InspectMode ENDP
PrintHexDump PROC               ; SI=start index, CX=count
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    XOR BX, BX
PrintHexDumpLoop:
    JCXZ PrintHexDumpDone
    MOV AL, Codewords[SI]
    CALL PrintHexByteDOS
    MOV DL, ' '
    CALL PrintCharDOS
    INC SI
    INC BX
    DEC CX
    CMP BX, 16
    JB PrintHexDumpLoop
    XOR BX, BX
    MOV DL, 13
    CALL PrintCharDOS
    MOV DL, 10
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    JMP PrintHexDumpLoop
PrintHexDumpDone:
    RET
PrintHexDump ENDP
; ---------- Self-healing Reed-Solomon demo ----------
InjectFault PROC
    CMP FaultActive, 0
    JNE InjectDone
    MOV AX, TotalCount
    SHR AX, 1
    MOV FaultIndex, AX
    MOV BX, AX
    MOV AL, FaultMask
    XOR Codewords[BX], AL
    MOV FaultActive, 1
    MOV StatusCode, 1
    CALL BuildQrMatrix
InjectDone:
    RET
InjectFault ENDP
ComputeSyndromes PROC
    MOV Syndrome0, 0
    MOV Syndrome1, 0
    XOR SI, SI
SyndromeLoop:
    CMP SI, TotalCount
    JAE SyndromeDone
    MOV AL, Codewords[SI]
    XOR Syndrome0, AL
    MOV AL, Syndrome1
    CALL GfMul2Al
    XOR AL, Codewords[SI]
    MOV Syndrome1, AL
    INC SI
    JMP SyndromeLoop
SyndromeDone:
    RET
ComputeSyndromes ENDP
GfMul2Al PROC                   ; AL = AL * alpha in GF(256)
    SHL AL, 1
    JNC GfMul2Done
    XOR AL, 1Dh
GfMul2Done:
    RET
GfMul2Al ENDP
HealFault PROC
    CALL ComputeSyndromes
    CMP Syndrome0, 0
    JNE HealCheckOneZero
    CMP Syndrome1, 0
    JNE HealBad
    MOV FaultActive, 0
    MOV StatusCode, 3
    RET
HealCheckOneZero:
    CMP Syndrome1, 0
    JE HealBad
    XOR BX, BX
    MOV BL, Syndrome1
    MOV AL, GfLogTable[BX]
    XOR AH, AH
    MOV TempWord, AX
    XOR BX, BX
    MOV BL, Syndrome0
    MOV AL, GfLogTable[BX]
    XOR AH, AH
    MOV BX, TempWord
    SUB BX, AX                  ; k = log(S1)-log(S0), modulo 255 below
    JNC HealKReady
    ADD BX, 255
HealKReady:
    CMP BX, TotalCount
    JAE HealBad
    MOV AX, TotalCount
    DEC AX
    SUB AX, BX
    MOV FaultIndex, AX
    MOV BX, AX
    MOV AL, Syndrome0
    XOR Codewords[BX], AL       ; tentative one-byte correction
    CALL VerifyAllSyndromes
    JC HealRevert
    MOV FaultActive, 0
    MOV StatusCode, 2
    CALL BuildQrMatrix
    CALL BeepSuccess
    RET
HealRevert:
    MOV BX, FaultIndex
    MOV AL, Syndrome0
    XOR Codewords[BX], AL
HealBad:
    MOV StatusCode, 4
    CALL BeepError
    RET
HealFault ENDP
VerifyAllSyndromes PROC         ; CF=1 if any root syndrome is nonzero
    XOR BP, BP                  ; root exponent r
VerifyRootLoop:
    XOR BX, BX
    MOV BL, EccCount
    CMP BP, BX
    JAE VerifyOk
    XOR DL, DL                  ; accumulator
    XOR SI, SI
VerifyByteLoop:
    CMP SI, TotalCount
    JAE VerifyRootDone
    CMP DL, 0
    JE VerifyAccZero
    XOR BX, BX
    MOV BL, DL
    MOV AL, GfLogTable[BX]
    XOR AH, AH
    ADD AX, BP
    MOV BX, AX
    MOV DL, GfExpTable[BX]
VerifyAccZero:
    XOR DL, Codewords[SI]
    INC SI
    JMP VerifyByteLoop
VerifyRootDone:
    CMP DL, 0
    JNE VerifyBad
    INC BP
    JMP VerifyRootLoop
VerifyOk:
    CLC
    RET
VerifyBad:
    STC
    RET
VerifyAllSyndromes ENDP
; ---------- Pure text mode QR ----------
TextQrMode PROC
    CALL MouseHide
    MOV AX, 0003h
    INT 10h
    PUSH ES
    MOV AX, 0B800h
    MOV ES, AX
    XOR DI, DI
    MOV AX, 7020h
    MOV CX, 2000
    CLD
    REP STOSW
    POP ES
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    MOV TempWord, AX            ; total modules incl. quiet zone
    XOR BX, BX                  ; text row pair
TextQrRowLoop:
    MOV AX, TempWord
    INC AX
    SHR AX, 1
    CMP BX, AX
    JB FarJumpSkip085          ; far JAE trampoline
    JMP TextQrDone
FarJumpSkip085:
    XOR BP, BP                  ; module column index 0..total-1
TextQrColLoop:
    CMP BP, TempWord
    JB FarJumpSkip086          ; far JAE trampoline
    JMP TextQrNextRow
FarJumpSkip086:
    MOV AX, BX
    SHL AX, 1
    SUB AX, 4                   ; top module row
    MOV CX, BP
    SUB CX, 4                   ; module col in CX
    PUSH BX
    PUSH BP
    MOV BX, CX
    CALL ModuleDarkAt
    MOV TempByte, AL
    POP BP
    POP BX
    MOV AX, BX
    SHL AX, 1
    SUB AX, 3                   ; bottom module row
    MOV CX, BP
    SUB CX, 4
    PUSH BX
    PUSH BP
    MOV BX, CX
    CALL ModuleDarkAt
    POP BP
    POP BX
    ; choose CP437 half-block
    CMP TempByte, 0
    JE TextTopWhite
    CMP AL, 0
    JE TextTopDark
    MOV DL, 0DBh
    JMP TextWriteCell
TextTopDark:
    MOV DL, 0DFh
    JMP TextWriteCell
TextTopWhite:
    CMP AL, 0
    JE TextBothWhite
    MOV DL, 0DCh
    JMP TextWriteCell
TextBothWhite:
    MOV DL, 20h
TextWriteCell:
    PUSH BX
    PUSH BP
    PUSH DX
    MOV AX, TempWord
    INC AX
    SHR AX, 1
    MOV CX, 25
    SUB CX, AX
    SHR CX, 1                   ; start row
    ADD CX, BX
    MOV AX, CX
    MOV CX, 80
    MUL CX
    MOV CX, 80
    SUB CX, TempWord
    SHR CX, 1                   ; start col
    ADD AX, CX
    ADD AX, BP
    SHL AX, 1
    MOV DI, AX
    POP DX
    PUSH ES
    MOV AX, 0B800h
    MOV ES, AX
    MOV AL, DL
    MOV AH, 70h
    MOV ES:[DI], AX
    POP ES
    POP BP
    POP BX
    INC BP
    JMP TextQrColLoop
TextQrNextRow:
    INC BX
    JMP TextQrRowLoop
TextQrDone:
    MOV DH, 24
    MOV DL, 28
    MOV BL, 70h
    LEA SI, TextQrStatus
    CALL WriteTextAt
    MOV AH, 00h
    INT 16h
    RET
TextQrMode ENDP
ModuleDarkAt PROC               ; AX=row, BX=col (signed) -> AL=0/1
    CMP AX, 0
    JL ModuleWhite
    XOR CX, CX
    MOV CL, MatrixSize
    CMP AX, CX
    JAE ModuleWhite
    CMP BX, 0
    JL ModuleWhite
    CMP BX, CX
    JAE ModuleWhite
    MOV AH, BL
    CALL CellIndex
    MOV AL, QrMatrix[SI]
    RET
ModuleWhite:
    XOR AL, AL
    RET
ModuleDarkAt ENDP
; ---------- Smart RS Logo 86 (V4/V5 only) ----------
ApplyLogoIfSafe PROC
    MOV LogoAffected, 0
    CMP LogoMode, 0
    JNE FarJumpSkip087          ; far JE trampoline
    JMP LogoApplyDone
FarJumpSkip087:
    CMP VersionNo, 4
    JAE LogoVersionOk
    MOV LogoMode, 0
    RET
LogoVersionOk:
    XOR AX, AX
    MOV AL, EccCount
    SHR AX, 1
    SUB AX, 2                   ; safety limit: floor(ECC/2)-2
    MOV LogoLimit, AX
    MOV AX, DS
    MOV ES, AX
    LEA DI, LogoSeen
    MOV CX, 134
    XOR AL, AL
    CLD
    REP STOSB
    XOR BX, BX                  ; dy 0..4
LogoCountRow:
    XOR BP, BP                  ; dx 0..6
LogoCountCol:
    CALL LogoCellInfo           ; SI=cell, TempByte=pattern bit, CF=function
    JC LogoCountNext
    MOV AL, QrMatrix[SI]
    CMP AL, TempByte
    JE LogoCountNext
    MOV DI, SI
    SHL DI, 1
    MOV AX, CellCodeword[DI]
    CMP AX, 0FFFFh
    JE LogoCountNext
    MOV DI, AX
    CMP LogoSeen[DI], 0
    JNE LogoCountNext
    MOV LogoSeen[DI], 1
    INC LogoAffected
LogoCountNext:
    INC BP
    CMP BP, 7
    JB LogoCountCol
    INC BX
    CMP BX, 5
    JB LogoCountRow
    MOV AX, LogoAffected
    CMP AX, LogoLimit
    JBE LogoSafe
    MOV LogoMode, 0
    MOV StatusCode, 7
    RET
LogoSafe:
    XOR BX, BX
LogoApplyRow:
    XOR BP, BP
LogoApplyCol:
    CALL LogoCellInfo
    JC LogoApplyNext
    MOV AL, TempByte
    MOV QrMatrix[SI], AL
    MOV LogoMatrix[SI], 1
LogoApplyNext:
    INC BP
    CMP BP, 7
    JB LogoApplyCol
    INC BX
    CMP BX, 5
    JB LogoApplyRow
LogoApplyDone:
    RET
ApplyLogoIfSafe ENDP
LogoCellInfo PROC               ; BX=dy BP=dx -> SI, TempByte, CF=function
    PUSH BX
    PUSH BP
    MOV AL, LogoPattern[BX]
    MOV CX, 6
    SUB CX, BP
    SHR AL, CL
    AND AL, 1
    MOV TempByte, AL
    XOR AX, AX
    MOV AL, MatrixSize
    SUB AX, 5
    SHR AX, 1
    ADD AX, BX                  ; row
    MOV CX, AX
    XOR AX, AX
    MOV AL, MatrixSize
    SUB AX, 7
    SHR AX, 1
    ADD AX, BP                  ; col
    MOV AH, AL
    MOV AL, CL
    CALL CellIndex
    POP BP
    POP BX
    CMP FunctionMatrix[SI], 0
    JNE LogoCellFunction
    CLC
    RET
LogoCellFunction:
    STC
    RET
LogoCellInfo ENDP
; ---------- VGA vertical retrace (bounded wait) ----------
WaitVSync PROC
    PUSH AX
    PUSH CX
    PUSH DX
    MOV DX, 03DAh
    MOV CX, 0FFFFh
WaitVSyncOff:
    IN AL, DX
    TEST AL, 8
    JZ WaitVSyncOnStart
    LOOP WaitVSyncOff
WaitVSyncOnStart:
    MOV CX, 0FFFFh
WaitVSyncOn:
    IN AL, DX
    TEST AL, 8
    JNZ WaitVSyncDone
    LOOP WaitVSyncOn
WaitVSyncDone:
    POP DX
    POP CX
    POP AX
    RET
WaitVSync ENDP
; ---------- Live Morphing QR (menu 9) ----------
LiveTypeMode PROC               ; AL=1 lock text, AL=0 cancel/menu
    CALL MouseHide
    MOV TextLength, 0
    MOV MaskNo, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV StatusCode, 0
    MOV LogoMode, 0
    MOV ScratchCount, 0
    MOV DarkCount, 0
    MOV DarkPercent, 0
    CALL SelectVersion
    MOV AX, 0013h
    INT 10h
    CALL SetVideoPalette
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 320
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CALL LiveDraw
LiveKeyLoop:
    MOV AH, 00h
    INT 16h
    CMP AL, 27
    JE LiveCancel
    CMP AL, 13
    JE LiveEnter
    CMP AL, 8
    JE LiveBackspace
    CMP AL, 32
    JB LiveKeyLoop
    CMP AL, 127
    JE LiveKeyLoop
    CMP TextLength, 255
    JAE LiveFull
    XOR BX, BX
    MOV BL, TextLength
    MOV InputBuffer[BX+2], AL
    INC TextLength
    CALL AnalyzeMode
    CALL ModeCapacityV5
    CMP TextLength, AL
    JBE LiveAppendOk
    DEC TextLength
    CALL BeepError
    JMP LiveKeyLoop
LiveAppendOk:
    JMP LiveRebuild
LiveFull:
    CALL BeepError
    JMP LiveKeyLoop
LiveBackspace:
    CMP TextLength, 0
    JE LiveKeyLoop
    DEC TextLength
    JMP LiveRebuild
LiveEnter:
    CMP TextLength, 0
    JE LiveCancel
    MOV AL, 1
    RET
LiveCancel:
    XOR AL, AL
    RET
LiveRebuild:
    CMP TextLength, 0
    JE LiveEmptyRebuild
    CALL SelectVersion
    CALL BuildDataCodewords
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix
    JMP LiveRedraw
LiveEmptyRebuild:
    CALL SelectVersion
    MOV DarkCount, 0
    MOV DarkPercent, 0
LiveRedraw:
    CALL WaitVSync
    CALL LiveDraw
    JMP LiveKeyLoop
LiveTypeMode ENDP
LiveDraw PROC
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CMP TextLength, 0
    JE LiveDrawEmpty
    CALL DrawQrModules
    JMP LiveDrawPanel
LiveDrawEmpty:
    MOV RectX, 56
    MOV RectY, 94
    MOV RectW, 104
    MOV RectH, 12
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 12
    MOV DL, 8
    CALL SetGCursor
    LEA SI, LiveEmpty
    CALL PrintGString
LiveDrawPanel:
    CALL DrawStatusPanel
    LEA SI, LiveHintTable
    CALL DrawHintTable
    LEA SI, LiveStatus
    CALL ShowStage
    ; input box border around panel text area
    MOV RectX, 206
    MOV RectY, 39
    MOV RectW, 110
    MOV RectH, 1
    MOV RectColor, 15
    CALL FillRect
    MOV RectY, 96
    CALL FillRect
    MOV RectX, 206
    MOV RectY, 39
    MOV RectW, 1
    MOV RectH, 58
    CALL FillRect
    MOV RectX, 315
    CALL FillRect
    RET
LiveDraw ENDP
; ---------- Optical Air-Gap QR Stream (TXT mode, >106 bytes) ----------
ReadOrStreamTextFile PROC       ; AL=1 text ready, AL=2 stream/menu, CF=read error
    LEA DX, FilePrompt
    CALL PrintText
    MOV InputMax, 63
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DI, FileBuffer+2
    CALL ReadLine255
    MOV FileBuffer[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip088          ; far JNE trampoline
    JMP StreamEmptyName
FarJumpSkip088:
    CMP FileBuffer[1], 0
    JNE FarJumpSkip089          ; far JE trampoline
    JMP StreamEmptyName
FarJumpSkip089:
    XOR BX, BX
    MOV BL, FileBuffer[1]
    MOV FileBuffer[BX+2], 0
    MOV AX, 3D00h
    LEA DX, FileBuffer+2
    INT 21h
    JNC FarJumpSkip090          ; far JC trampoline
    JMP StreamReadBad
FarJumpSkip090:
    MOV FileHandle, AX
    MOV BX, AX
    MOV AH, 3Fh
    MOV CX, 4096
    LEA DX, StreamBuffer
    INT 21h
    JNC FarJumpSkip091          ; far JC trampoline
    JMP StreamCloseBad
FarJumpSkip091:
    MOV StreamLength, AX
    CMP AX, 4096
    JB StreamReadDone
    MOV BX, FileHandle
    MOV AH, 3Fh
    MOV CX, 1
    LEA DX, StreamProbe
    INT 21h
    JNC FarJumpSkip092          ; far JC trampoline
    JMP StreamCloseBad
FarJumpSkip092:
    CMP AX, 0
    JE StreamReadDone
    MOV BX, FileHandle
    MOV AH, 3Eh
    INT 21h
    CALL BeepError
    LEA DX, StreamTooBigMessage
    CALL PrintText
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    MOV AL, 2
    CLC
    RET
StreamReadDone:
    MOV BX, FileHandle
    MOV AH, 3Eh
    INT 21h
    CMP StreamLength, 0
    JE StreamEmptyName
    CMP StreamLength, 255
    JA StreamStart
    MOV AX, DS
    MOV ES, AX
    LEA SI, StreamBuffer
    LEA DI, InputBuffer+2
    MOV CX, StreamLength
    CLD
    REP MOVSB
    MOV AX, StreamLength
    MOV TextLength, AL
StreamTrim:
    CMP TextLength, 0
    JE StreamTextReady
    XOR BX, BX
    MOV BL, TextLength
    DEC BX
    MOV AL, InputBuffer[BX+2]
    CMP AL, 13
    JE StreamTrimOne
    CMP AL, 10
    JE StreamTrimOne
    CMP AL, 32
    JE StreamTrimOne
    CMP AL, 9
    JNE StreamTextReady
StreamTrimOne:
    DEC TextLength
    JMP StreamTrim
StreamTextReady:
    CALL AnalyzeMode
    CALL ModeCapacityV5
    CMP TextLength, AL
    JA StreamStart
    MOV AL, 1
    CLC
    RET
StreamEmptyName:
    MOV TextLength, 0
    MOV AL, 1
    CLC
    RET
StreamCloseBad:
    MOV BX, FileHandle
    MOV AH, 3Eh
    INT 21h
StreamReadBad:
    STC
    RET
StreamStart:
    XOR SI, SI
StreamSanitize:
    CMP SI, StreamLength
    JAE StreamSanitized
    MOV AL, StreamBuffer[SI]
    CMP AL, 32
    JB StreamSanitizeSpace
    CMP AL, 127
    JNE StreamSanitizeNext
StreamSanitizeSpace:
    MOV StreamBuffer[SI], 32
StreamSanitizeNext:
    INC SI
    JMP StreamSanitize
StreamSanitized:
    MOV AX, StreamLength
    ADD AX, 79
    XOR DX, DX
    MOV BX, 80
    DIV BX
    MOV StreamTotal, AX
    MOV StreamFrame, 0
    MOV StreamPaused, 0
    CALL StreamDisplay
    MOV AL, 2
    CLC
    RET
ReadOrStreamTextFile ENDP
BuildStreamFrame PROC
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, StreamHeaderPrefix
    MOV CX, 5
    CALL AppendBytes
    MOV AX, StreamFrame
    INC AX
    CALL AppendDecAX
    MOV AL, '/'
    CALL AppendChar
    MOV AX, StreamTotal
    CALL AppendDecAX
    MOV AL, ':'
    CALL AppendChar
    MOV AX, StreamFrame
    MOV BX, 80
    MUL BX
    MOV SI, AX
    MOV CX, StreamLength
    SUB CX, AX
    CMP CX, 80
    JBE StreamPayloadCount
    MOV CX, 80
StreamPayloadCount:
    LEA SI, StreamBuffer
    ADD SI, AX
    CALL AppendBytes
    MOV AX, AppendLength
    MOV TextLength, AL
    RET
BuildStreamFrame ENDP
ShowStreamProgress PROC
    MOV RectX, 204
    MOV RectY, 96
    MOV RectW, 116
    MOV RectH, 24
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 12
    MOV DL, 26
    CALL SetGCursor
    LEA SI, StreamFrameText
    CALL PrintGString
    MOV AX, StreamFrame
    INC AX
    CALL PrintDecWordG
    MOV AL, '/'
    CALL PrintGChar
    MOV AX, StreamTotal
    CALL PrintDecWordG
    MOV DH, 13
    MOV DL, 26
    CALL SetGCursor
    LEA SI, StreamBytesText
    CALL PrintGString
    MOV AX, StreamFrame
    INC AX
    MOV BX, 80
    MUL BX
    CMP AX, StreamLength
    JBE StreamBytesReady
    MOV AX, StreamLength
StreamBytesReady:
    CALL PrintDecWordG
    MOV DH, 14
    MOV DL, 26
    CALL SetGCursor
    CMP StreamPaused, 0
    JE StreamTotalPrint
    LEA SI, StreamPausedText
    CALL PrintGString
    JMP StreamHintsDraw
StreamTotalPrint:
    MOV AL, '/'
    CALL PrintGChar
    MOV AX, StreamLength
    CALL PrintDecWordG
StreamHintsDraw:
    LEA SI, StreamHintTable
    CALL DrawHintTable
    RET
ShowStreamProgress ENDP
StreamDisplay PROC
    CALL MouseHide
    MOV MaskNo, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV StatusCode, 0
    MOV LogoMode, 0
    MOV ScratchCount, 0
    MOV StreamDrawn, 0
StreamFrameLoop:
    CALL BuildStreamFrame
    CALL SelectVersion
    CALL BuildDataCodewords
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix
    CMP StreamDrawn, 0
    JNE StreamRedraw
    CALL DrawQrCode
    MOV StreamDrawn, 1
    JMP StreamProgress
StreamRedraw:
    CALL WaitVSync
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CALL DrawQrModules
    CALL DrawStatusPanel
StreamProgress:
    CALL ShowStreamProgress
    CMP StreamPaused, 0
    JNE StreamWaitKey
    MOV CX, 6                   ; 6 BIOS ticks ~= 0.33s, about 3 fps
StreamDelayLoop:
    PUSH CX
    CALL DelayOneTick
    MOV AH, 01h
    INT 16h
    POP CX
    JNZ StreamKeyReady
    LOOP StreamDelayLoop
    MOV AX, StreamFrame
    INC AX
    CMP AX, StreamTotal
    JAE StreamAtLast
    MOV StreamFrame, AX
    JMP StreamFrameLoop
StreamAtLast:
    MOV StreamPaused, 1
    CALL ShowStreamProgress
StreamWaitKey:
    MOV AH, 00h
    INT 16h
    JMP StreamHandleKey
StreamKeyReady:
    MOV AH, 00h
    INT 16h
StreamHandleKey:
    CMP AL, 27
    JNE StreamNotEsc
    JMP StreamExit
StreamNotEsc:
    CMP AL, ' '
    JE StreamTogglePause
    CMP AL, 's'
    JE StreamSaveFrame
    CMP AL, 'S'
    JE StreamSaveFrame
    CMP AH, 77                  ; Right arrow
    JE StreamNext
    CMP AL, '.'
    JE StreamNext
    CMP AL, 13
    JE StreamNext
    CMP AH, 75                  ; Left arrow
    JE StreamPrev
    CMP AL, ','
    JE StreamPrev
    JMP StreamFrameLoop
StreamSaveFrame:
    CALL SaveQrBmp
    JC StreamSaveFailed
    CALL BeepSuccess
    JMP StreamFrameLoop
StreamSaveFailed:
    CALL BeepError
    JMP StreamFrameLoop
StreamTogglePause:
    CMP StreamPaused, 0
    JE StreamPauseNow
    MOV AX, StreamFrame
    INC AX
    CMP AX, StreamTotal
    JB StreamResume
    MOV StreamFrame, 0          ; Space at last frame restarts stream
StreamResume:
    MOV StreamPaused, 0
    JMP StreamFrameLoop
StreamPauseNow:
    MOV StreamPaused, 1
    JMP StreamFrameLoop
StreamNext:
    MOV AX, StreamFrame
    INC AX
    CMP AX, StreamTotal
    JB FarJumpSkip093          ; far JAE trampoline
    JMP StreamFrameLoop
FarJumpSkip093:
    MOV StreamFrame, AX
    JMP StreamFrameLoop
StreamPrev:
    CMP StreamFrame, 0
    JNE FarJumpSkip094          ; far JE trampoline
    JMP StreamFrameLoop
FarJumpSkip094:
    DEC StreamFrame
    JMP StreamFrameLoop
StreamExit:
    RET
StreamDisplay ENDP
; ---------- 3-in-1 RGB Multiplexed QR (menu 0) ----------
RgbMode PROC
    CALL MouseHide
    MOV InputMax, 255
    MOV InputMask, 0
    MOV InputStars, 0
    LEA DX, RgbPrompt1
    CALL PrintText
    LEA DI, RgbBuffer1+2
    CALL ReadLine255
    MOV RgbBuffer1[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip095          ; far JNE trampoline
    JMP RgbReturn
FarJumpSkip095:
    LEA DX, RgbPrompt2
    CALL PrintText
    LEA DI, RgbBuffer2+2
    CALL ReadLine255
    MOV RgbBuffer2[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip096          ; far JNE trampoline
    JMP RgbReturn
FarJumpSkip096:
    LEA DX, RgbPrompt3
    CALL PrintText
    LEA DI, RgbBuffer3+2
    CALL ReadLine255
    MOV RgbBuffer3[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip097          ; far JNE trampoline
    JMP RgbReturn
FarJumpSkip097:
    MOV AL, RgbBuffer1[1]
    MOV RgbLen1, AL
    MOV AL, RgbBuffer2[1]
    MOV RgbLen2, AL
    MOV AL, RgbBuffer3[1]
    MOV RgbLen3, AL
    CMP RgbLen1, 0
    JNE FarJumpSkip098          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip098:
    CMP RgbLen2, 0
    JNE FarJumpSkip099          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip099:
    CMP RgbLen3, 0
    JNE FarJumpSkip100          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip100:
    CMP RgbLen1, 255
    JA RgbTooLong
    CMP RgbLen2, 255
    JA RgbTooLong
    CMP RgbLen3, 255
    JBE RgbStart
RgbTooLong:
    CALL BeepError
    LEA DX, TooLongMessage
    CALL PrintText
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    RET
RgbStart:
    MOV MaskNo, 0
    MOV LogoMode, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV ScratchCount, 0
    MOV RgbChannel, 0
    MOV RgbLocked, 0
    MOV RgbDuress, 0
    MOV PinAttempts, 0
    MOV PinLen, 0
    MOV StatusCode, 8
    CALL BuildRgbChannels
    CALL DrawRgbCode
RgbKeyLoop:
    MOV AH, 00h
    INT 16h
    CMP RgbLocked, 0
    JNE RgbPinKey
    CMP AL, 27
    JNE FarJumpSkip101          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip101:
    CMP AL, 'n'
    JNE FarJumpSkip102          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip102:
    CMP AL, 'N'
    JNE FarJumpSkip103          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip103:
    CMP AL, '0'
    JE RgbShowComposite
    CMP AL, '1'
    JB RgbCheckOther
    CMP AL, '3'
    JA RgbCheckOther
    SUB AL, '0'
    MOV RgbChannel, AL
    MOV StatusCode, 9
    CALL RgbFadePalette
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbShowComposite:
    MOV RgbChannel, 0
    MOV StatusCode, 8
    CALL RgbFadePalette
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbCheckOther:
    CALL LowerCaseAl
    CMP RgbDuress, 0
    JNE RgbDuressKeys
    CMP AL, 'p'
    JE RgbSetupPin
    CMP AL, 'm'
    JNE FarJumpSkip104          ; far JE trampoline
    JMP RgbNextMask
FarJumpSkip104:
RgbDuressKeys:
    CMP AL, 's'
    JNE FarJumpSkip105          ; far JE trampoline
    JMP RgbSave
FarJumpSkip105:
    CMP AL, 'v'
    JNE FarJumpSkip106          ; far JE trampoline
    JMP RgbSaveSvg
FarJumpSkip106:
    JMP RgbKeyLoop
RgbSetupPin:
    CALL SetupPinLock
    JMP RgbKeyLoop
RgbPinKey:
    CMP AL, 27
    JNE FarJumpSkip107          ; far JE trampoline
    JMP RgbReturn
FarJumpSkip107:
    CMP AL, 8
    JE RgbPinBackspace
    CMP AL, 13
    JE RgbPinSubmit
    CMP AL, '0'
    JAE FarJumpSkip108          ; far JB trampoline
    JMP RgbKeyLoop
FarJumpSkip108:
    CMP AL, '9'
    JBE FarJumpSkip109          ; far JA trampoline
    JMP RgbKeyLoop
FarJumpSkip109:
    CMP PinLen, 4
    JB FarJumpSkip110          ; far JAE trampoline
    JMP RgbKeyLoop
FarJumpSkip110:
    XOR BX, BX
    MOV BL, PinLen
    MOV PinEntry[BX], AL
    INC PinLen
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbPinBackspace:
    CMP PinLen, 0
    JNE FarJumpSkip111          ; far JE trampoline
    JMP RgbKeyLoop
FarJumpSkip111:
    DEC PinLen
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbPinSubmit:
    CMP PinLen, 4
    JE FarJumpSkip112          ; far JNE trampoline
    JMP RgbKeyLoop
FarJumpSkip112:
    LEA SI, PinEntry
    LEA DI, RealPin
    CALL PinEqual
    JC RgbPinReal
    LEA SI, PinEntry
    LEA DI, DecoyPin
    CALL PinEqual
    JC RgbPinDecoy
    INC PinAttempts
    MOV PinLen, 0
    CMP PinAttempts, 3
    JAE RgbPinDestruct
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbPinReal:
    MOV RgbChannel, 1
    JMP RgbPinUnlock
RgbPinDecoy:
    MOV RgbChannel, 2
RgbPinUnlock:
    MOV RgbLocked, 0
    LEA DI, HistoryTexts
    MOV CX, 1275
    CALL ZeroBytes
    LEA DI, HistoryLens
    MOV CX, 10
    CALL ZeroBytes
    LEA DI, IndexBuffer
    MOV CX, 320
    CALL ZeroBytes
    LEA DI, FadePalette
    MOV CX, 144
    CALL ZeroBytes
    MOV HistoryCount, 0
    MOV HistoryPos, 0
    MOV HistorySuppress, 0
    MOV AutoDetectCode, 0
    MOV PinLen, 0
    MOV PinAttempts, 0
    MOV StatusCode, 11
    CALL RgbFadePalette
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbPinDestruct:
    MOV CX, 6
RgbAlarmLoop:
    PUSH CX
    MOV BX, 700
    MOV CX, 2
    CALL BeepTone
    MOV BX, 1400
    MOV CX, 2
    CALL BeepTone
    POP CX
    LOOP RgbAlarmLoop
    CALL FadeOutCurrent
    CALL FadeInCaptured
    CALL GravityDeath
    CALL WipeDissolve
    CALL WipeMemory
    CALL ClearInputScreen
    LEA DX, WipedMessage
    CALL PrintText
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    RET
RgbNextMask:
    INC MaskNo
    CMP MaskNo, 8
    JB RgbMaskReady
    MOV MaskNo, 0
RgbMaskReady:
    CALL BuildRgbChannels
    CALL DrawRgbCode
    JMP RgbKeyLoop
RgbSaveSvg:
    CMP RgbChannel, 0
    JNE RgbSvgChannel
    MOV StatusCode, 10
    CALL BeepError
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbSvgChannel:
    CALL CopyRgbChannelToQr
    MOV AX, 0003h
    INT 10h
    CALL SaveQrSvg
    JC RgbSvgFailed
    CALL BeepSuccess
    LEA DX, SavedMessage
    CALL PrintText
    LEA DX, SvgSavedName
    CALL PrintText
    JMP RgbSvgPause
RgbSvgFailed:
    CALL BeepError
RgbSvgPause:
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    CALL BuildRgbChannels
    CALL DrawRgbCode
    JMP RgbKeyLoop
RgbSave:
    CMP RgbChannel, 0
    JNE RgbSaveChannel
    MOV StatusCode, 10
    CALL BeepError
    CALL DrawRgbPanel
    JMP RgbKeyLoop
RgbSaveChannel:
    CALL CopyRgbChannelToQr
    MOV LogoMode, 0
    CALL SetupQrGeometry
    MOV AX, 0003h
    INT 10h
    CALL SaveQrBmp
    JC RgbSaveFailed
    CALL BeepSuccess
    LEA DX, SavedMessage
    CALL PrintText
    LEA DX, SavedName
    CALL PrintText
    JMP RgbSavePause
RgbSaveFailed:
    CALL BeepError
RgbSavePause:
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    CMP RgbDuress, 0
    JE RgbSaveStatusNormal
    MOV StatusCode, 11
    JMP RgbSaveRedraw
RgbSaveStatusNormal:
    MOV StatusCode, 9
RgbSaveRedraw:
    CALL BuildRgbChannels
    CALL DrawRgbCode
    JMP RgbKeyLoop
RgbReturn:
    CALL WipeRgbSecrets
    MOV StatusCode, 0
    RET
RgbMode ENDP
BuildRgbChannels PROC
    MOV TempByte, 1             ; shared version = max required version
    MOV BP, 1
RgbVersionLoop:
    CMP BP, 1
    JE RgbVerSource1
    CMP BP, 2
    JE RgbVerSource2
    LEA SI, RgbBuffer3+2
    MOV AL, RgbLen3
    JMP RgbVerReady
RgbVerSource1:
    LEA SI, RgbBuffer1+2
    MOV AL, RgbLen1
    JMP RgbVerReady
RgbVerSource2:
    LEA SI, RgbBuffer2+2
    MOV AL, RgbLen2
RgbVerReady:
    MOV TextLength, AL
    MOV AX, DS
    MOV ES, AX
    LEA DI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    CLD
    REP MOVSB
    PUSH BP
    CALL RequiredVersion
    POP BP
    CMP AL, TempByte
    JBE RgbVersionNext
    MOV TempByte, AL
RgbVersionNext:
    INC BP
    CMP BP, 3
    JBE RgbVersionLoop
    XOR AX, AX
    MOV AL, TempByte
    CALL SelectVersionApply     ; one shared version for all channels
    MOV BP, 1
BuildRgbLoop:
    CMP BP, 1
    JE RgbSource1
    CMP BP, 2
    JE RgbSource2
    LEA SI, RgbBuffer3+2
    MOV AL, RgbLen3
    JMP RgbSourceReady
RgbSource1:
    LEA SI, RgbBuffer1+2
    MOV AL, RgbLen1
    JMP RgbSourceReady
RgbSource2:
    LEA SI, RgbBuffer2+2
    MOV AL, RgbLen2
RgbSourceReady:
    MOV TextLength, AL
    MOV AX, DS
    MOV ES, AX
    LEA DI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    CLD
    REP MOVSB
    PUSH BP
    CALL BuildDataCodewords     ; shorter messages pad to shared version
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix          ; shared MaskNo for all channels
    POP BP
    CMP BP, 1
    JE RgbDest1
    CMP BP, 2
    JE RgbDest2
    LEA DI, RgbMatrix3
    JMP RgbDestReady
RgbDest1:
    LEA DI, RgbMatrix1
    JMP RgbDestReady
RgbDest2:
    LEA DI, RgbMatrix2
RgbDestReady:
    LEA SI, QrMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    CLD
    REP MOVSB
    INC BP
    CMP BP, 3
    JBE BuildRgbLoop
    ; Panel title and composite dark count
    LEA SI, RgbTitleText
    LEA DI, InputBuffer+2
    MOV CX, 10
    REP MOVSB
    MOV TextLength, 10
    XOR SI, SI
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
RgbCompositeCount:
    MOV AL, RgbMatrix1[SI]
    OR AL, RgbMatrix2[SI]
    OR AL, RgbMatrix3[SI]
    MOV QrMatrix[SI], AL
    INC SI
    LOOP RgbCompositeCount
    CALL CountDarkModules
    RET
BuildRgbChannels ENDP
CopyRgbChannelToQr PROC
    CMP RgbChannel, 1
    JE CopyRgb1
    CMP RgbChannel, 2
    JE CopyRgb2
    LEA SI, RgbMatrix3
    JMP CopyRgbReady
CopyRgb1:
    LEA SI, RgbMatrix1
    JMP CopyRgbReady
CopyRgb2:
    LEA SI, RgbMatrix2
CopyRgbReady:
    MOV AX, DS
    MOV ES, AX
    LEA DI, QrMatrix
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    CLD
    REP MOVSB
    RET
CopyRgbChannelToQr ENDP
DrawRgbCode PROC
    MOV AX, 0013h
    INT 10h
    CALL SetVideoPalette
    CALL SetRgbPalette
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 320
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CALL DrawRgbModules
    CALL DrawRgbPanel
    RET
DrawRgbCode ENDP
DrawRgbModules PROC
    XOR BX, BX
DrawRgbRow:
    XOR BP, BP
DrawRgbCol:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    XOR AL, AL
    CMP RgbMatrix1[SI], 0
    JE RgbBit2
    OR AL, 1
RgbBit2:
    CMP RgbMatrix2[SI], 0
    JE RgbBit3
    OR AL, 2
RgbBit3:
    CMP RgbMatrix3[SI], 0
    JE RgbValueReady
    OR AL, 4
RgbValueReady:
    ADD AL, 32
    MOV RectColor, AL
    PUSH BX
    PUSH BP
    MOV AX, BP
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    MOV RectX, AX
    MOV AX, BX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV RectY, AX
    XOR AX, AX
    MOV AL, ModulePixels
    MOV RectW, AX
    MOV RectH, AX
    CALL FillRect
    POP BP
    POP BX
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB DrawRgbCol
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB DrawRgbRow
    RET
DrawRgbModules ENDP
DrawRgbPanel PROC
    CALL DrawStatusPanel
    MOV RectX, 204
    MOV RectY, 16
    MOV RectW, 116
    MOV RectH, 8
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 2
    LEA SI, RgbChannelsText
    CALL PanelPrint
    MOV RectX, 204
    MOV RectY, 104
    MOV RectW, 116
    MOV RectH, 8
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 13
    LEA SI, RgbSharedText
    CALL PanelPrint
    MOV RectX, 204
    MOV RectY, 120
    MOV RectW, 116
    MOV RectH, 80
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 15
    LEA SI, RgbHint1
    CALL PanelPrint
    MOV DH, 16
    LEA SI, RgbHint2
    CALL PanelPrint
    MOV DH, 17
    LEA SI, RgbHint4
    CALL PanelPrint
    CMP RgbDuress, 0
    JNE DrawRgbPanelInfo
    MOV DH, 18
    LEA SI, RgbHintPin
    CALL PanelPrint
DrawRgbPanelInfo:
    MOV DH, 20
    LEA SI, RgbHint5
    CALL PanelPrint
    MOV DH, 21
    LEA SI, RgbHint6
    CALL PanelPrint
    MOV DH, 23
    LEA SI, RgbHint3
    CALL PanelPrint
    RET
DrawRgbPanel ENDP
SetRgbPalette PROC              ; DAC indices 32..39 only; panel colours safe
    XOR BP, BP                  ; composite value 0..7
SetRgbPaletteLoop:
    MOV DX, 03C8h
    MOV AX, BP
    ADD AL, 32
    OUT DX, AL
    INC DX
    CMP RgbChannel, 0
    JNE SetRgbChannelPalette
    MOV AX, BP
    AND AL, 1
    CALL RgbDacComponent
    MOV AX, BP
    SHR AX, 1
    AND AL, 1
    CALL RgbDacComponent
    MOV AX, BP
    SHR AX, 1
    SHR AX, 1
    AND AL, 1
    CALL RgbDacComponent
    JMP SetRgbPaletteNext
SetRgbChannelPalette:
    MOV AX, BP
    MOV CL, RgbChannel
    DEC CL
    SHR AX, CL
    AND AL, 1
    XOR AL, 1                   ; channel dark bit -> black, else white
    CALL RgbDacComponent
    CALL RgbDacComponent
    CALL RgbDacComponent
SetRgbPaletteNext:
    INC BP
    CMP BP, 8
    JB SetRgbPaletteLoop
    RET
SetRgbPalette ENDP
RgbDacComponent PROC            ; AL=0/1, DX=DAC data port
    CMP AL, 0
    JE RgbDacZero
    MOV AL, 63
    OUT DX, AL
    RET
RgbDacZero:
    XOR AL, AL
    OUT DX, AL
    RET
RgbDacComponent ENDP
; ---------- Self-Destruct + RAM zeroization (K) ----------
SelfDestructMode PROC           ; AL=1 wiped/menu, AL=0 cancelled/QR
    CALL MouseHide
    MOV BX, 10
WipeCountdown:
    PUSH BX
    CALL DrawQrCode
    MOV RectX, 204
    MOV RectY, 96
    MOV RectW, 116
    MOV RectH, 16
    MOV RectColor, 0
    CALL FillRect
    MOV DH, 12
    MOV DL, 26
    CALL SetGCursor
    LEA SI, WipeCountText
    CALL PrintGString
    POP BX
    PUSH BX
    MOV AX, BX
    CALL PrintDecWordG
    MOV DH, 13
    MOV DL, 26
    CALL SetGCursor
    LEA SI, WipeCancelText
    CALL PrintGString
    LEA SI, WipeHintTable
    CALL DrawHintTable
    MOV BX, 900
    MOV CX, 1
    CALL BeepTone
    MOV CX, 17
WipeTickLoop:
    PUSH CX
    CALL DelayOneTick
    MOV AH, 01h
    INT 16h
    POP CX
    JZ WipeTickNext
    MOV AH, 00h
    INT 16h
    CMP AL, 27
    JE WipeCancel
WipeTickNext:
    LOOP WipeTickLoop
    POP BX
    DEC BX
    JNZ WipeCountdown
    CALL FadeOutCurrent
    CALL FadeInCaptured
    CALL GravityDeath
    CALL WipeDissolve
    CALL WipeMemory
    MOV AX, 0003h
    INT 10h
    LEA DX, WipedMessage
    CALL PrintText
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    MOV AL, 1
    RET
WipeCancel:
    POP BX
    XOR AL, AL
    RET
SelfDestructMode ENDP
WipeDissolve PROC
    MOV TempWord, 0ACE1h        ; deterministic LFSR seed
    MOV CX, 900
WipeDissolveLoop:
    PUSH CX
    MOV AX, TempWord
    SHR AX, 1
    JNC WipeLfsrReady
    XOR AX, 0B400h
WipeLfsrReady:
    MOV TempWord, AX
    XOR DX, DX
    PUSH AX
    MOV AL, MatrixSize
    MUL AL
    MOV BX, AX
    POP AX
    DIV BX                      ; DX = cell index
    MOV AX, DX
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    DIV CX                      ; AX=row, DX=col
    PUSH AX
    PUSH DX
    MOV AX, DX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    MOV RectX, AX
    POP DX
    POP AX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV RectY, AX
    XOR AX, AX
    MOV AL, ModulePixels
    MOV RectW, AX
    MOV RectH, AX
    MOV AX, TempWord
    AND AL, 7
    ADD AL, 16
    MOV RectColor, AL
    CALL FillRect
    POP CX
    MOV AX, CX
    XOR DX, DX
    MOV BX, 100
    DIV BX
    CMP DX, 0
    JNE WipeDissolveNext
    PUSH CX
    MOV CX, 1
    CALL DelayTicks
    POP CX
WipeDissolveNext:
    DEC CX
    JZ WipeDissolveDone
    JMP WipeDissolveLoop
WipeDissolveDone:
    RET
WipeDissolve ENDP
ZeroBytes PROC                  ; DI=buffer, CX=count
    MOV AX, DS
    MOV ES, AX
    XOR AL, AL
    CLD
    REP STOSB
    RET
ZeroBytes ENDP
WipeMemory PROC
    LEA DI, InputBuffer
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, MenuBuffer
    MOV CX, 5
    CALL ZeroBytes
    LEA DI, SsidBuffer
    MOV CX, 35
    CALL ZeroBytes
    LEA DI, PassBuffer
    MOV CX, 66
    CALL ZeroBytes
    LEA DI, FileBuffer
    MOV CX, 66
    CALL ZeroBytes
    LEA DI, NameBuffer
    MOV CX, 43
    CALL ZeroBytes
    LEA DI, ContactBuffer
    MOV CX, 34
    CALL ZeroBytes
    LEA DI, CliBuffer
    MOV CX, 128
    CALL ZeroBytes
    LEA DI, Codewords
    MOV CX, 134
    CALL ZeroBytes
    LEA DI, ErrorBytes
    MOV CX, 26
    CALL ZeroBytes
    LEA DI, QrMatrix
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, FunctionMatrix
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, CellClass
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, OriginalMatrix
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, LogoMatrix
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, CellCodeword
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, PlaceOrder
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, StreamBuffer
    MOV CX, 4096
    CALL ZeroBytes
    LEA DI, RgbBuffer1
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbBuffer2
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbBuffer3
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbMatrix1
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, RgbMatrix2
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, RgbMatrix3
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, BmpPalette
    MOV CX, 1024
    CALL ZeroBytes
    LEA DI, BmpRowBuffer
    MOV CX, 200
    CALL ZeroBytes
    LEA DI, LogoSeen
    MOV CX, 134
    CALL ZeroBytes
    LEA DI, GfExpTable
    MOV CX, 512
    CALL ZeroBytes
    LEA DI, GfLogTable
    MOV CX, 256
    CALL ZeroBytes
    LEA DI, RealPin
    MOV CX, 12
    CALL ZeroBytes
    LEA DI, ParticleX
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, ParticleY
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, ParticleTx
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, ParticleTy
    MOV CX, 2738
    CALL ZeroBytes
    LEA DI, ParticleVy
    MOV CX, 1369
    CALL ZeroBytes
    MOV PinLen, 0
    MOV PinAttempts, 0
    MOV RgbLocked, 0
    MOV RgbDuress, 0
    MOV NeonMode, 0
    MOV ParticleCount, 0
    MOV Orientation, 0
    LEA DI, RotMatrix
    MOV CX, 1369
    CALL ZeroBytes
    MOV TextLength, 0
    MOV MaskNo, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV StatusCode, 0
    MOV LogoMode, 0
    MOV LogoAffected, 0
    MOV ScratchCount, 0
    MOV ScratchPercent, 0
    MOV StreamLength, 0
    MOV StreamFrame, 0
    MOV StreamTotal, 0
    MOV RgbLen1, 0
    MOV RgbLen2, 0
    MOV RgbLen3, 0
    MOV RgbChannel, 0
    MOV AppendLength, 0
    MOV TempWord, 0
    MOV TempByte, 0
    MOV Syndrome0, 0
    MOV Syndrome1, 0
    MOV InputBuffer, 255        ; restore DOS buffered-input capacity bytes
    MOV MenuBuffer, 3
    MOV SsidBuffer, 33
    MOV PassBuffer, 64
    MOV FileBuffer, 64
    MOV NameBuffer, 41
    MOV ContactBuffer, 32
    MOV RgbBuffer1, 255
    MOV RgbBuffer2, 255
    MOV RgbBuffer3, 255
    CALL InitGfTables           ; rebuild non-sensitive GF tables for next QR
    RET
WipeMemory ENDP
AnalyzeMode PROC                ; ModeNo: 0 Byte, 1 Numeric, 2 Alphanumeric
    PUSH AX
    PUSH BX
    PUSH BP
    PUSH SI
    MOV BX, 1                   ; numeric possible
    MOV BP, 1                   ; alphanumeric possible
    XOR SI, SI
AnalyzeLoop:
    XOR AX, AX
    MOV AL, TextLength
    CMP SI, AX
    JAE AnalyzeDone
    MOV AL, InputBuffer[SI+2]
    CMP AL, '0'
    JB AnalyzeNotDigit
    CMP AL, '9'
    JBE AnalyzeNext
AnalyzeNotDigit:
    MOV BX, 0
    MOV AL, InputBuffer[SI+2]
    CALL AlnumValue
    JNC AnalyzeNext
    MOV BP, 0
AnalyzeNext:
    INC SI
    JMP AnalyzeLoop
AnalyzeDone:
    CMP TextLength, 0
    JE AnalyzeByte
    CMP BX, 1
    JE AnalyzeNumeric
    CMP BP, 1
    JE AnalyzeAlnum
AnalyzeByte:
    MOV ModeNo, 0
    JMP AnalyzeReturn
AnalyzeNumeric:
    MOV ModeNo, 1
    JMP AnalyzeReturn
AnalyzeAlnum:
    MOV ModeNo, 2
AnalyzeReturn:
    POP SI
    POP BP
    POP BX
    POP AX
    RET
AnalyzeMode ENDP
AlnumValue PROC                 ; AL=char -> AL=value 0..44, CF=invalid
    CMP AL, '0'
    JB AlnumSymbol
    CMP AL, '9'
    JA AlnumUpper
    SUB AL, '0'
    CLC
    RET
AlnumUpper:
    CMP AL, 'A'
    JB AlnumSymbol
    CMP AL, 'Z'
    JA AlnumSymbol
    SUB AL, 'A'
    ADD AL, 10
    CLC
    RET
AlnumSymbol:
    CMP AL, ' '
    JE Alnum36
    CMP AL, '$'
    JE Alnum37
    CMP AL, '%'
    JE Alnum38
    CMP AL, '*'
    JE Alnum39
    CMP AL, '+'
    JE Alnum40
    CMP AL, '-'
    JE Alnum41
    CMP AL, '.'
    JE Alnum42
    CMP AL, '/'
    JE Alnum43
    CMP AL, ':'
    JE Alnum44
    STC
    RET
Alnum36: MOV AL, 36
    CLC
    RET
Alnum37: MOV AL, 37
    CLC
    RET
Alnum38: MOV AL, 38
    CLC
    RET
Alnum39: MOV AL, 39
    CLC
    RET
Alnum40: MOV AL, 40
    CLC
    RET
Alnum41: MOV AL, 41
    CLC
    RET
Alnum42: MOV AL, 42
    CLC
    RET
Alnum43: MOV AL, 43
    CLC
    RET
Alnum44: MOV AL, 44
    CLC
    RET
AlnumValue ENDP
ModeCapacity PROC               ; BP=version 1..5 -> AL capacity for ModeNo
    PUSH BX
    XOR BX, BX
    MOV BL, ModeNo
    MOV AX, BX
    MOV BX, 5
    MUL BX
    ADD AX, BP
    DEC AX
    MOV BX, AX
    MOV AL, CapacityTable[BX]
    POP BX
    RET
ModeCapacity ENDP
ModeCapacityV5 PROC
    PUSH BP
    MOV BP, 5
    CALL ModeCapacity
    POP BP
    RET
ModeCapacityV5 ENDP
RequiredVersion PROC            ; AL=smallest version for current text/mode
    PUSH BP
    CALL AnalyzeMode
    MOV BP, 1
RequiredVersionLoop:
    CALL ModeCapacity
    CMP TextLength, AL
    JBE RequiredVersionDone
    INC BP
    CMP BP, 5
    JBE RequiredVersionLoop
    MOV BP, 5
RequiredVersionDone:
    MOV AX, BP
    POP BP
    RET
RequiredVersion ENDP
PutBits PROC                    ; AX=value, CX=bit count
    PUSH BX
    PUSH DX
    JCXZ PutBitsDone
PutBitsLoop:
    DEC CX
    PUSH AX
    PUSH CX
    SHR AX, CL
    AND AL, 1
    CMP AL, 0
    JE PutBitsZero
    MOV BX, BitPos
    SHR BX, 1
    SHR BX, 1
    SHR BX, 1
    MOV DX, BitPos
    AND DX, 7
    PUSH CX
    MOV CX, 7
    SUB CX, DX
    MOV DL, 1
    SHL DL, CL
    POP CX
    OR Codewords[BX], DL
PutBitsZero:
    INC BitPos
    POP CX
    POP AX
    CMP CX, 0
    JNE PutBitsLoop
PutBitsDone:
    POP DX
    POP BX
    RET
PutBits ENDP
; ---------- Spy Duress PIN helpers ----------
ReadPinMasked PROC              ; DI=4-byte dest, AL=1 ok, AL=0 cancel/bad length
    MOV PinLen, 0
ReadPinLoop:
    MOV AH, 00h
    INT 16h
    CMP AL, 27
    JE ReadPinBad
    CMP AL, 13
    JE ReadPinEnter
    CMP AL, 8
    JE ReadPinBackspace
    CMP AL, '0'
    JB ReadPinLoop
    CMP AL, '9'
    JA ReadPinLoop
    CMP PinLen, 4
    JAE ReadPinLoop
    XOR BX, BX
    MOV BL, PinLen
    MOV [DI+BX], AL
    INC PinLen
    MOV DL, '*'
    CALL PrintCharDOS
    JMP ReadPinLoop
ReadPinBackspace:
    CMP PinLen, 0
    JE ReadPinLoop
    DEC PinLen
    MOV DL, 8
    CALL PrintCharDOS
    MOV DL, ' '
    CALL PrintCharDOS
    MOV DL, 8
    CALL PrintCharDOS
    JMP ReadPinLoop
ReadPinEnter:
    CMP PinLen, 4
    JNE ReadPinBad
    MOV AL, 1
    RET
ReadPinBad:
    XOR AL, AL
    RET
ReadPinMasked ENDP
PinEqual PROC                   ; SI/DI 4 bytes, CF=1 equal
    MOV CX, 4
PinEqualLoop:
    MOV AL, [SI]
    CMP AL, [DI]
    JNE PinNotEqual
    INC SI
    INC DI
    LOOP PinEqualLoop
    STC
    RET
PinNotEqual:
    CLC
    RET
PinEqual ENDP
SetupPinLock PROC
    CALL ClearInputScreen
    LEA DX, PinRealPrompt
    CALL PrintText
    LEA DI, RealPin
    CALL ReadPinMasked
    CMP AL, 1
    JNE SetupPinBad
    LEA DX, PinDecoyPrompt
    CALL PrintText
    LEA DI, DecoyPin
    CALL ReadPinMasked
    CMP AL, 1
    JNE SetupPinBad
    LEA SI, RealPin
    LEA DI, DecoyPin
    CALL PinEqual
    JC SetupPinBad
    MOV RgbLocked, 1
    MOV RgbDuress, 1
    MOV RgbChannel, 0
    MOV PinAttempts, 0
    MOV PinLen, 0
    MOV StatusCode, 12
    CALL BuildRgbChannels
    CALL DrawRgbCode
    RET
SetupPinBad:
    CALL BeepError
    LEA DX, PinErrorMessage
    CALL PrintText
    LEA DX, PressAnyKeyMsg
    CALL PrintText
    MOV AH, 00h
    INT 16h
    LEA DI, RealPin
    MOV CX, 12
    CALL ZeroBytes
    MOV PinLen, 0
    CALL BuildRgbChannels
    CALL DrawRgbCode
    RET
SetupPinLock ENDP
WipeRgbSecrets PROC
    LEA DI, RgbBuffer1
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbBuffer2
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbBuffer3
    MOV CX, 257
    CALL ZeroBytes
    LEA DI, RgbMatrix1
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, RgbMatrix2
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, RgbMatrix3
    MOV CX, 1369
    CALL ZeroBytes
    LEA DI, RealPin
    MOV CX, 12
    CALL ZeroBytes
    MOV RgbBuffer1, 255
    MOV RgbBuffer2, 255
    MOV RgbBuffer3, 255
    MOV RgbLen1, 0
    MOV RgbLen2, 0
    MOV RgbLen3, 0
    MOV RgbChannel, 0
    MOV RgbLocked, 0
    MOV RgbDuress, 0
    MOV PinLen, 0
    MOV PinAttempts, 0
    RET
WipeRgbSecrets ENDP
; ---------- Liquid Neon palette ----------
SetNeonPalette PROC
    XOR BP, BP
SetNeonLoop:
    MOV DX, 03C8h
    MOV AX, BP
    ADD AL, 16
    OUT DX, AL
    INC DX
    MOV AX, BP
    ADD AL, NeonOffset
    AND AX, 0Fh
    MOV BX, AX
    SHL BX, 1
    ADD BX, AX                  ; colour index * 3
    MOV AL, NeonColors[BX]
    OUT DX, AL
    MOV AL, NeonColors[BX+1]
    OUT DX, AL
    MOV AL, NeonColors[BX+2]
    OUT DX, AL
    INC BP
    CMP BP, 16
    JB SetNeonLoop
    RET
SetNeonPalette ENDP
; ---------- Magnetic Particle Assembly ----------
ParticleAssembly PROC
    CALL MouseHide
    CALL SetupQrGeometry
    MOV ParticleCount, 0
    MOV TempWord, 0ACE1h
    XOR BX, BX
ParticleCollectRow:
    XOR BP, BP
ParticleCollectCol:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JE ParticleCollectNext
    MOV DI, ParticleCount
    SHL DI, 1
    MOV AX, BP
    ADD AX, 4
    MOV ParticleTx[DI], AX
    MOV AX, BX
    ADD AX, 4
    MOV ParticleTy[DI], AX
    CALL ParticleRandom
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    ADD CX, 8
    DIV CX
    MOV ParticleX[DI], DX
    CALL ParticleRandom
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    ADD CX, 8
    DIV CX
    MOV ParticleY[DI], DX
    INC ParticleCount
ParticleCollectNext:
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB ParticleCollectCol
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB ParticleCollectRow
    MOV BP, 1                   ; frame 1..16
ParticleFrameLoop:
    CALL WaitVSync
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    XOR SI, SI
ParticleDrawLoop:
    CMP SI, ParticleCount
    JAE ParticleFrameDone
    MOV DI, SI
    SHL DI, 1
    MOV AX, ParticleTx[DI]
    SUB AX, ParticleX[DI]
    IMUL BP
    MOV CX, 16
    IDIV CX
    ADD AX, ParticleX[DI]
    PUSH AX
    MOV AX, ParticleTy[DI]
    SUB AX, ParticleY[DI]
    IMUL BP
    MOV CX, 16
    IDIV CX
    ADD AX, ParticleY[DI]
    MOV BX, AX
    POP AX
    PUSH SI
    PUSH BP
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    MOV RectX, AX
    MOV AX, BX
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV RectY, AX
    XOR AX, AX
    MOV AL, ModulePixels
    MOV RectW, AX
    MOV RectH, AX
    MOV AL, DarkColor
    CMP NeonMode, 0
    JE ParticleColourReady
    MOV AL, 16
ParticleColourReady:
    MOV RectColor, AL
    CALL FillRect
    POP BP
    POP SI
    INC SI
    JMP ParticleDrawLoop
ParticleFrameDone:
    MOV AH, 01h
    INT 16h
    JNZ ParticleSkip
    INC BP
    CMP BP, 16
    JA FarJumpSkip113          ; far JBE trampoline
    JMP ParticleFrameLoop
FarJumpSkip113:
    RET
ParticleSkip:
    MOV AH, 00h
    INT 16h
    RET
ParticleAssembly ENDP
ParticleRandom PROC             ; AX = next LFSR value
    MOV AX, TempWord
    SHR AX, 1
    JNC ParticleRandomReady
    XOR AX, 0B400h
ParticleRandomReady:
    MOV TempWord, AX
    RET
ParticleRandom ENDP
; ---------- Living Ticking QR Clock (menu C) ----------
ClockMode PROC
    CALL MouseHide
    MOV MaskNo, 0
    MOV LogoMode, 0
    MOV NeonMode, 0
    MOV XRayMode, 0
    MOV FaultActive, 0
    MOV StatusCode, 13
    MOV ClockSecond, 0FFh
    MOV StreamDrawn, 0
ClockLoop:
    MOV AH, 01h
    INT 16h
    JZ ClockCheckTime
    MOV AH, 00h
    INT 16h
    CMP AL, 27
    JNE FarJumpSkip114          ; far JE trampoline
    JMP ClockReturn
FarJumpSkip114:
ClockCheckTime:
    MOV AH, 2Ch
    INT 21h
    CMP DH, ClockSecond
    JNE FarJumpSkip115          ; far JE trampoline
    JMP ClockWait
FarJumpSkip115:
    MOV ClockSecond, DH
    MOV TempWord, CX
    MOV TempByte, DH
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, ClockPrefix
    MOV CX, 12
    CALL AppendBytes
    MOV AX, TempWord
    MOV AL, CH
    CALL AppendTwoDigits
    MOV AL, ':'
    CALL AppendChar
    MOV AX, TempWord
    MOV AL, AL
    CALL AppendTwoDigits
    MOV AL, ':'
    CALL AppendChar
    MOV AL, TempByte
    CALL AppendTwoDigits
    MOV AX, AppendLength
    MOV TextLength, AL
    CALL SelectVersion
    CALL BuildDataCodewords
    CALL ComputeErrorCodewords
    CALL BuildQrMatrix
    CMP StreamDrawn, 0
    JNE ClockRedraw
    CALL DrawQrCode
    LEA SI, ClockHintTable
    CALL DrawHintTable
    MOV StreamDrawn, 1
    JMP ClockWait
ClockRedraw:
    CALL WaitVSync
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    CALL DrawQrModules
    CALL DrawStatusPanel
    LEA SI, ClockHintTable
    CALL DrawHintTable
ClockWait:
    CALL DelayOneTick
    JMP ClockLoop
ClockReturn:
    MOV StatusCode, 0
    RET
ClockMode ENDP
; ---------- Reed-Solomon Chiptune (U) ----------
ChiptuneMode PROC
    CALL MouseHide
    XOR SI, SI                  ; codeword index
ChiptuneLoop:
    CMP SI, TotalCount
    JAE ChiptuneDone
    MOV BP, 0                   ; nibble 0=high,1=low
ChiptuneNibble:
    PUSH SI
    PUSH BP
    CALL ChiptuneScanline
    POP BP
    POP SI
    MOV AL, Codewords[SI]
    CMP BP, 0
    JE ChiptuneHigh
    AND AL, 0Fh
    JMP ChiptuneNote
ChiptuneHigh:
    MOV CL, 4
    SHR AL, CL
ChiptuneNote:
    XOR BX, BX
    MOV BL, AL
    SHL BX, 1
    MOV BX, TuneDivisors[BX]
    PUSH SI
    PUSH BP
    MOV CX, 1
    CALL BeepTone
    POP BP
    POP SI
    MOV AH, 01h
    INT 16h
    JNZ ChiptuneCancel
    INC BP
    CMP BP, 2
    JB ChiptuneNibble
    INC SI
    JMP ChiptuneLoop
ChiptuneCancel:
    MOV AH, 00h
    INT 16h
ChiptuneDone:
    RET
ChiptuneMode ENDP
ChiptuneScanline PROC           ; SI=codeword index
    CALL DrawQrModules
    MOV AX, SI
    XOR CX, CX
    MOV CL, MatrixSize
    MUL CX
    DIV TotalCount              ; AX = scan row
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV RectY, AX
    MOV AX, ImageOriginX
    MOV RectX, AX
    MOV AX, BmpDimension
    MOV RectW, AX
    MOV RectH, 2
    MOV RectColor, 22
    CALL FillRect
    RET
ChiptuneScanline ENDP
GravityDeath PROC
    CALL SetupQrGeometry
    MOV ParticleCount, 0
    XOR BX, BX                  ; row
GravityCollectRow:
    XOR BP, BP                  ; col
GravityCollectCol:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JE GravityCollectNext
    MOV DI, ParticleCount
    SHL DI, 1
    MOV AX, BP
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    MOV ParticleX[DI], AX
    MOV AX, BX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    MOV ParticleY[DI], AX
    PUSH BX
    MOV BX, ParticleCount
    MOV ParticleVy[BX], 0
    POP BX
    INC ParticleCount
GravityCollectNext:
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB GravityCollectCol
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB GravityCollectRow
    MOV BP, 28                  ; gravity frames
GravityFrameLoop:
    CALL WaitVSync
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    XOR SI, SI
GravityDrawLoop:
    CMP SI, ParticleCount
    JAE GravityFrameDone
    MOV DI, SI
    SHL DI, 1
    XOR AX, AX
    MOV AL, ParticleVy[SI]
    ADD ParticleY[DI], AX
    INC ParticleVy[SI]
    CMP ParticleY[DI], 196
    JAE GravityDrawNext
    MOV AX, ParticleX[DI]
    MOV RectX, AX
    MOV AX, ParticleY[DI]
    MOV RectY, AX
    XOR AX, AX
    MOV AL, ModulePixels
    MOV RectW, AX
    MOV RectH, AX
    MOV RectColor, 0
    PUSH SI
    PUSH BP
    CALL FillRect
    POP BP
    POP SI
GravityDrawNext:
    INC SI
    JMP GravityDrawLoop
GravityFrameDone:
    DEC BP
    JNZ GravityFrameLoop
    RET
GravityDeath ENDP
; ---------- Live Matrix Rotation (R) ----------
RotateMatrix90 PROC
    LEA SI, QrMatrix
    CALL RotateByteMatrix
    LEA SI, FunctionMatrix
    CALL RotateByteMatrix
    LEA SI, CellClass
    CALL RotateByteMatrix
    LEA SI, LogoMatrix
    CALL RotateByteMatrix
    LEA SI, OriginalMatrix
    CALL RotateByteMatrix
    XOR SI, SI
RotatePlaceOrder:
    CMP SI, PlaceOrderCount
    JAE RotatePlaceDone
    MOV DI, SI
    SHL DI, 1
    MOV AX, PlaceOrder[DI]
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    DIV CX                      ; AX=row, DX=col
    MOV BX, AX
    MOV AX, DX
    MUL CX                      ; new row = old col
    XOR CX, CX
    MOV CL, MatrixSize
    DEC CX
    SUB CX, BX
    ADD AX, CX
    MOV PlaceOrder[DI], AX
    INC SI
    JMP RotatePlaceOrder
RotatePlaceDone:
    INC Orientation
    AND Orientation, 3
    MOV StatusCode, 14
    RET
RotateMatrix90 ENDP
RotateByteMatrix PROC           ; SI=matrix base; New[col][Size-1-row]=Old[row][col]
    PUSH SI
    XOR BX, BX
RotateByteRow:
    XOR BP, BP
RotateByteCol:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    MOV DI, SI
    POP SI
    PUSH SI
    ADD SI, DI
    MOV AL, [SI]
    PUSH AX
    MOV AX, BP
    MOV CX, AX
    XOR AX, AX
    MOV AL, MatrixSize
    DEC AX
    SUB AX, BX
    MOV AH, AL
    MOV AL, CL
    CALL CellIndex
    POP AX
    MOV RotMatrix[SI], AL
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JB RotateByteCol
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB RotateByteRow
    POP DI
    LEA SI, RotMatrix
    MOV AX, DS
    MOV ES, AX
    MOV AL, MatrixSize
    MUL AL
    MOV CX, AX
    CLD
    REP MOVSB
    RET
RotateByteMatrix ENDP
; ---------- CNC Laser Etching (E) ----------
LaserEtching PROC
    CALL MouseHide
    MOV StatusCode, 15
    CALL DrawQrCode
    CALL SetupQrGeometry
    MOV RectX, 0
    MOV RectY, 0
    MOV RectW, 204
    MOV RectH, 200
    MOV RectColor, 15
    CALL FillRect
    MOV EtchHasPrev, 0
    MOV StreamFrame, 0          ; etched-cell counter
    MOV TempWord, 0ACE1h
    XOR BX, BX                  ; row
EtchRowLoop:
    TEST BX, 1
    JNZ EtchRowReverse
    XOR SI, SI                  ; col left->right
EtchColForward:
    XOR AX, AX
    MOV AL, MatrixSize
    CMP SI, AX
    JAE EtchNextRow
    PUSH BX
    PUSH SI
    CALL EtchCell
    POP SI
    POP BX
    CMP AL, 1
    JE EtchSkip
    INC SI
    JMP EtchColForward
EtchRowReverse:
    XOR SI, SI
    MOV AL, MatrixSize
    DEC AX
    MOV SI, AX
EtchColReverse:
    CMP SI, 0
    JL EtchNextRow
    PUSH BX
    PUSH SI
    CALL EtchCell
    POP SI
    POP BX
    CMP AL, 1
    JE EtchSkip
    DEC SI
    JMP EtchColReverse
EtchNextRow:
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JB EtchRowLoop
EtchSkip:
    MOV StatusCode, 0
    CMP Orientation, 0
    JE EtchDone
    MOV StatusCode, 14
EtchDone:
    RET
LaserEtching ENDP
EtchCell PROC                   ; BX=row SI=col -> AL=1 skip requested
    MOV AL, BL
    MOV AX, SI
    MOV AH, AL
    MOV AL, BL
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JNE FarJumpSkip116          ; far JE trampoline
    JMP EtchCellDone
FarJumpSkip116:
    ; target centre
    MOV AX, SI
    ; recompute row/col from stack-safe registers BX and original col in ParticleTx[2]
    MOV ParticleTx[2], BX
    MOV AX, ParticleTx[2]
    ; col is in SI only before CellIndex; recover from cell index
    MOV AX, SI
    XOR DX, DX
    XOR CX, CX
    MOV CL, MatrixSize
    DIV CX
    MOV ParticleTx[0], AX       ; row
    MOV ParticleTy[0], DX       ; col
    MOV AX, DX
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginX
    XOR CX, CX
    MOV CL, ModulePixels
    SHR CX, 1
    ADD AX, CX
    MOV LineX1, AX
    MOV AX, ParticleTx[0]
    ADD AX, 4
    XOR CX, CX
    MOV CL, ModulePixels
    MUL CX
    ADD AX, ImageOriginY
    XOR CX, CX
    MOV CL, ModulePixels
    SHR CX, 1
    ADD AX, CX
    MOV LineY1, AX
    CMP EtchHasPrev, 0
    JE EtchDrawBeam
    PUSH LineX1
    PUSH LineY1
    MOV AX, EtchPrevX
    MOV LineX1, AX
    MOV AX, EtchPrevY
    MOV LineY1, AX
    MOV LineColor, 15
    CALL DrawLineBresenham
    POP LineY1
    POP LineX1
    MOV AX, ParticleTx[4]
    MOV CX, ParticleTy[4]
    MOV AH, CL
    CALL DrawModuleCell
EtchDrawBeam:
    MOV LineColor, 22
    CALL DrawLineBresenham
    MOV AX, ParticleTx[0]
    MOV CX, ParticleTy[0]
    MOV AH, CL
    CALL DrawModuleCell
    MOV AX, LineX1
    MOV EtchPrevX, AX
    MOV AX, LineY1
    MOV EtchPrevY, AX
    MOV AX, ParticleTx[0]
    MOV ParticleTx[4], AX
    MOV AX, ParticleTy[0]
    MOV ParticleTy[4], AX
    MOV EtchHasPrev, 1
    CALL EtchSparks
    INC StreamFrame
    MOV AX, StreamFrame
    AND AX, 15
    CMP AX, 0
    JNE EtchCellDone
    CALL WaitVSync
    MOV AX, StreamFrame
    AND AX, 31
    CMP AX, 0
    JNE EtchCheckSkip
    PUSH BX
    MOV BX, 2500
    MOV CX, 1
    CALL BeepTone
    POP BX
EtchCheckSkip:
    MOV AH, 01h
    INT 16h
    JZ EtchCellDone
    MOV AH, 00h
    INT 16h
    MOV AL, 1
    RET
EtchCellDone:
    XOR AL, AL
    RET
EtchCell ENDP
EtchSparks PROC
    MOV BP, 5
EtchSparkLoop:
    CALL ParticleRandom
    XOR DX, DX
    MOV BX, 9
    DIV BX
    MOV AX, LineX1
    ADD AX, DX
    SUB AX, 4
    PUSH AX
    CALL ParticleRandom
    XOR DX, DX
    MOV BX, 5
    DIV BX
    MOV AX, LineY1
    SUB AX, DX
    MOV BX, AX
    POP AX
    PUSH BP
    MOV RectColor, 23
    CALL DrawSpark
    ADD BX, 3                   ; gravity trail
    MOV RectColor, 21
    CALL DrawSpark
    POP BP
    DEC BP
    JNZ EtchSparkLoop
    RET
EtchSparks ENDP
DrawSpark PROC                  ; AX=x BX=y, 2x2, clamped to QR area
    CMP AX, 0
    JL DrawSparkDone
    CMP AX, 202
    JA DrawSparkDone
    CMP BX, 0
    JL DrawSparkDone
    CMP BX, 198
    JA DrawSparkDone
    MOV RectX, AX
    MOV RectY, BX
    MOV RectW, 2
    MOV RectH, 2
    CALL FillRect
DrawSparkDone:
    RET
DrawSpark ENDP
DrawLineBresenham PROC          ; (0,0)->(LineX1,LineY1), LineColor
    XOR BP, BP                  ; x
    XOR BX, BX                  ; y
    MOV AX, LineX1
    MOV StreamTotal, AX         ; dx
    MOV AX, LineY1
    NEG AX
    MOV ParticleCount, AX       ; dy = -abs(y1-y0)
    MOV AX, StreamTotal
    ADD AX, ParticleCount
    MOV TempWord, AX            ; err, but TempWord also LFSR seed; save/restore below
    PUSH TempWord
    MOV AX, StreamTotal
    ADD AX, ParticleCount
    MOV TempWord, AX
DrawLineLoop:
    PUSH ES
    MOV AX, 0A000h
    MOV ES, AX
    MOV AX, BX
    PUSH BX
    MOV BX, 320
    MUL BX
    POP BX
    ADD AX, BP
    MOV DI, AX
    MOV AL, LineColor
    MOV ES:[DI], AL
    POP ES
    CMP BP, LineX1
    JNE DrawLineStep
    CMP BX, LineY1
    JE DrawLineDone
DrawLineStep:
    MOV AX, TempWord
    SHL AX, 1                   ; e2
    CMP AX, ParticleCount
    JL DrawLineNoX
    MOV DX, ParticleCount
    ADD TempWord, DX
    INC BP
DrawLineNoX:
    CMP AX, StreamTotal
    JG DrawLineLoop
    MOV DX, StreamTotal
    ADD TempWord, DX
    INC BX
    JMP DrawLineLoop
DrawLineDone:
    POP AX
    MOV TempWord, AX
    RET
DrawLineBresenham ENDP
; ---------- Phone cleaning / GPS / SMS ----------
CleanPhoneDigits PROC           ; InputBuffer -> StreamBuffer digits, BP=count
    XOR SI, SI
    XOR BP, BP
CleanPhoneLoop:
    XOR AX, AX
    MOV AL, TextLength
    CMP SI, AX
    JAE CleanPhoneDone
    MOV AL, InputBuffer[SI+2]
    CMP AL, '0'
    JB CleanPhoneSep
    CMP AL, '9'
    JA CleanPhoneSep
    CMP BP, 20
    JAE CleanPhoneBad
    LEA DI, StreamBuffer
    ADD DI, BP
    MOV [DI], AL
    INC BP
    JMP CleanPhoneNext
CleanPhoneSep:
    CMP AL, ' '
    JE CleanPhoneNext
    CMP AL, '-'
    JE CleanPhoneNext
    CMP AL, '('
    JE CleanPhoneNext
    CMP AL, ')'
    JE CleanPhoneNext
    CMP AL, '+'
    JNE CleanPhoneBad
    CMP BP, 0
    JNE CleanPhoneBad
CleanPhoneNext:
    INC SI
    JMP CleanPhoneLoop
CleanPhoneDone:
    CMP BP, 0
    JE CleanPhoneBad
    CLC
    RET
CleanPhoneBad:
    STC
    RET
CleanPhoneDigits ENDP
ValidateCoordinate PROC         ; SI=text, CX=len, BX=max -> CF invalid
    XOR BP, BP
    CMP CX, 0
    JNE FarJumpSkip117          ; far JE trampoline
    JMP CoordBad
FarJumpSkip117:
    CMP BYTE PTR [SI], '-'
    JNE CoordIntStart
    INC BP
CoordIntStart:
    XOR AX, AX                  ; integer value
    XOR DX, DX                  ; integer digits
CoordIntLoop:
    CMP BP, CX
    JAE CoordIntDone
    PUSH AX
    PUSH BX
    MOV BX, BP
    MOV AL, [SI+BX]
    MOV TempByte, AL
    POP BX
    POP AX
    CMP TempByte, '.'
    JE CoordIntDone
    CMP TempByte, '0'
    JB CoordBad
    CMP TempByte, '9'
    JA CoordBad
    PUSH AX
    PUSH BX
    MOV BX, BP
    MOV AL, [SI+BX]
    POP BX
    SUB AL, '0'
    XOR AH, AH
    MOV TempWord, AX
    POP AX
    PUSH BX
    PUSH DX
    MOV BX, 10
    MUL BX
    POP DX
    POP BX
    ADD AX, TempWord
    CMP AX, BX
    JA CoordBad
    INC DX
    INC BP
    JMP CoordIntLoop
CoordIntDone:
    CMP DX, 0
    JE CoordBad
    CMP BP, CX
    JAE CoordOk
    PUSH BX
    MOV BX, BP
    CMP BYTE PTR [SI+BX], '.'
    POP BX
    JNE CoordBad
    INC BP
    XOR DX, DX
CoordFracLoop:
    CMP BP, CX
    JAE CoordFracDone
    PUSH BX
    MOV BX, BP
    MOV AL, [SI+BX]
    POP BX
    CMP AL, '0'
    JB CoordBad
    CMP AL, '9'
    JA CoordBad
    CMP AX, BX
    JNE CoordFracNext
    CMP AL, '0'
    JNE CoordBad
CoordFracNext:
    INC DX
    INC BP
    JMP CoordFracLoop
CoordFracDone:
    CMP DX, 0
    JE CoordBad
CoordOk:
    CLC
    RET
CoordBad:
    STC
    RET
ValidateCoordinate ENDP
ReadGps PROC
    LEA DX, LatPrompt
    CALL PrintText
    MOV InputPrefixLen, 5
    MOV InputMax, 12
    MOV InputMask, 2
    MOV InputStars, 0
    LEA DI, SsidBuffer+2
    CALL ReadLine255
    MOV SsidBuffer[1], AL
    CMP InputCancelled, 0
    JE FarJumpSkip118          ; far JNE trampoline
    JMP GpsEmpty
FarJumpSkip118:
    LEA DX, LngPrompt
    CALL PrintText
    XOR AX, AX
    MOV AL, SsidBuffer[1]
    ADD AX, 5
    MOV InputPrefixLen, AX
    MOV InputMax, 12
    MOV InputMask, 2
    LEA DI, PassBuffer+2
    CALL ReadLine255
    MOV PassBuffer[1], AL
    CMP InputCancelled, 0
    JNE GpsEmpty
    CMP SsidBuffer[1], 0
    JE GpsEmpty
    CMP PassBuffer[1], 0
    JE GpsEmpty
    LEA SI, SsidBuffer+2
    XOR CX, CX
    MOV CL, SsidBuffer[1]
    MOV BX, 90
    CALL ValidateCoordinate
    JC GpsBad
    LEA SI, PassBuffer+2
    XOR CX, CX
    MOV CL, PassBuffer[1]
    MOV BX, 180
    CALL ValidateCoordinate
    JC GpsBad
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, GeoPrefix
    MOV CX, 4
    CALL AppendBytes
    LEA SI, SsidBuffer+2
    XOR CX, CX
    MOV CL, SsidBuffer[1]
    CALL AppendBytes
    MOV AL, ','
    CALL AppendChar
    LEA SI, PassBuffer+2
    XOR CX, CX
    MOV CL, PassBuffer[1]
    CALL AppendBytes
    CMP AppendOverflow, 0
    JNE GpsBad
    MOV AX, AppendLength
    MOV TextLength, AL
    CLC
    RET
GpsEmpty:
    MOV TextLength, 0
    CLC
    RET
GpsBad:
    STC
    RET
ReadGps ENDP
ReadSms PROC
    LEA DX, SmsPhonePrompt
    CALL ReadPhoneLine
    CMP InputCancelled, 0
    JE FarJumpSkip119          ; far JNE trampoline
    JMP SmsEmpty
FarJumpSkip119:
    CMP TextLength, 0
    JNE FarJumpSkip120          ; far JE trampoline
    JMP SmsEmpty
FarJumpSkip120:
    CALL CleanPhoneDigits
    JNC FarJumpSkip121          ; far JC trampoline
    JMP SmsBad
FarJumpSkip121:
    CMP BP, 7
    JAE FarJumpSkip122          ; far JB trampoline
    JMP SmsBad
FarJumpSkip122:
    CMP BP, 15
    JBE FarJumpSkip123          ; far JA trampoline
    JMP SmsBad
FarJumpSkip123:
    MOV TempWord, BP
    MOV AX, DS
    MOV ES, AX
    LEA SI, StreamBuffer
    LEA DI, NameBuffer+2
    MOV CX, BP
    CLD
    REP MOVSB
    MOV AX, TempWord
    ADD AX, 7
    MOV InputPrefixLen, AX
    MOV InputMax, 255
    MOV InputMask, 0
    MOV InputStars, 0
    PUSH TempWord
    LEA DX, SmsTextPrompt
    CALL PrintText
    LEA DI, InputBuffer+2
    CALL ReadLine255
    POP TempWord
    MOV TextLength, AL
    CMP InputCancelled, 0
    JNE SmsEmpty
    MOV AX, DS
    MOV ES, AX
    LEA SI, InputBuffer+2
    LEA DI, StreamBuffer
    XOR CX, CX
    MOV CL, TextLength
    MOV TempWord2, CX
    CLD
    REP MOVSB
    MOV AppendLength, 0
    MOV AppendOverflow, 0
    LEA SI, SmsPrefix
    MOV CX, 6
    CALL AppendBytes
    LEA SI, NameBuffer+2
    MOV CX, TempWord
    CALL AppendBytes
    MOV AL, ':'
    CALL AppendChar
    LEA SI, StreamBuffer
    MOV CX, TempWord2
    CALL AppendBytes
    CMP AppendOverflow, 0
    JNE SmsBad
    MOV AX, AppendLength
    MOV TextLength, AL
    CLC
    RET
SmsEmpty:
    MOV TextLength, 0
    CLC
    RET
SmsBad:
    STC
    RET
ReadSms ENDP
; ---------- SVG export (V) ----------
SaveQrSvg PROC
SvgFindName:
    CALL BuildSvgName
    MOV AX, 4300h
    XOR CX, CX
    LEA DX, SvgFileName
    INT 21h
    JC SvgNameFree
    INC SvgNumber
    CMP SvgNumber, 1000
    JB SvgFindName
    JMP SvgError
SvgNameFree:
    MOV AH, 3Ch
    XOR CX, CX
    LEA DX, SvgFileName
    INT 21h
    JNC FarJumpSkip124          ; far JC trampoline
    JMP SvgError
FarJumpSkip124:
    MOV SvgHandle, AX
    LEA SI, SvgHeader1
    MOV CX, 53
    CALL WriteSvgBytes
    JNC FarJumpSkip125          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip125:
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    CALL WriteSvgDec
    JNC FarJumpSkip126          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip126:
    MOV AL, ' '
    CALL WriteSvgChar
    JNC FarJumpSkip127          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip127:
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    CALL WriteSvgDec
    JNC FarJumpSkip128          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip128:
    LEA SI, SvgHeader2
    MOV CX, 9
    CALL WriteSvgBytes
    JNC FarJumpSkip129          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip129:
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    MOV BX, 10
    MUL BX
    CALL WriteSvgDec
    JNC FarJumpSkip130          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip130:
    LEA SI, SvgHeader3
    MOV CX, 10
    CALL WriteSvgBytes
    JNC FarJumpSkip131          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip131:
    XOR AX, AX
    MOV AL, MatrixSize
    ADD AX, 8
    MOV BX, 10
    MUL BX
    CALL WriteSvgDec
    JNC FarJumpSkip132          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip132:
    LEA SI, SvgHeader4
    MOV CX, 51
    CALL WriteSvgBytes
    JNC FarJumpSkip133          ; far JC trampoline
    JMP SvgWriteError
FarJumpSkip133:
    XOR BX, BX                  ; row
SvgRowLoop:
    XOR BP, BP                  ; col
SvgColLoop:
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JNE SvgRunStart
    JMP SvgNextCol
SvgRunStart:
    MOV TempWord, BP            ; run start
SvgRunLoop:
    INC BP
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JAE SvgWriteRun
    MOV AL, BL
    MOV CX, BP
    MOV AH, CL
    CALL CellIndex
    CMP QrMatrix[SI], 0
    JNE SvgRunLoop
SvgWriteRun:
    PUSH BX
    PUSH BP
    LEA SI, SvgRect1
    MOV CX, 9
    CALL WriteSvgBytes
    JNC FarJumpSkip134          ; far JC trampoline
    JMP SvgWriteErrorPop
FarJumpSkip134:
    MOV AX, TempWord
    ADD AX, 4
    CALL WriteSvgDec
    JNC FarJumpSkip135          ; far JC trampoline
    JMP SvgWriteErrorPop
FarJumpSkip135:
    LEA SI, SvgRect2
    MOV CX, 5
    CALL WriteSvgBytes
    JNC FarJumpSkip136          ; far JC trampoline
    JMP SvgWriteErrorPop
FarJumpSkip136:
    POP BP
    POP BX
    PUSH BX
    PUSH BP
    MOV AX, BX
    ADD AX, 4
    CALL WriteSvgDec
    JNC FarJumpSkip137          ; far JC trampoline
    JMP SvgWriteErrorPop
FarJumpSkip137:
    LEA SI, SvgRect3
    MOV CX, 9
    CALL WriteSvgBytes
    JNC FarJumpSkip138          ; far JC trampoline
    JMP SvgWriteErrorPop
FarJumpSkip138:
    POP BP
    POP BX
    PUSH BX
    PUSH BP
    MOV AX, BP
    SUB AX, TempWord
    CALL WriteSvgDec
    JC SvgWriteErrorPop
    LEA SI, SvgRect4
    MOV CX, 19
    CALL WriteSvgBytes
    JC SvgWriteErrorPop
    LEA SI, SvgColorBlack
    CMP DarkColor, 1
    JNE SvgColourCheckGreen
    LEA SI, SvgColorBlue
    JMP SvgColourWrite
SvgColourCheckGreen:
    CMP DarkColor, 2
    JNE SvgColourWrite
    LEA SI, SvgColorGreen
SvgColourWrite:
    MOV CX, 7
    CALL WriteSvgBytes
    JC SvgWriteErrorPop
    LEA SI, SvgRect5
    MOV CX, 4
    CALL WriteSvgBytes
    JC SvgWriteErrorPop
    POP BP
    POP BX
    JMP SvgColCheck
SvgNextCol:
    INC BP
SvgColCheck:
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BP, AX
    JAE FarJumpSkip139          ; far JB trampoline
    JMP SvgColLoop
FarJumpSkip139:
    INC BX
    XOR AX, AX
    MOV AL, MatrixSize
    CMP BX, AX
    JAE FarJumpSkip140          ; far JB trampoline
    JMP SvgRowLoop
FarJumpSkip140:
    LEA SI, SvgFooter
    MOV CX, 7
    CALL WriteSvgBytes
    JC SvgWriteError
    MOV BX, SvgHandle
    MOV AH, 3Eh
    INT 21h
    JC SvgError
    CLC
    RET
SvgWriteErrorPop:
    POP BP
    POP BX
SvgWriteError:
    MOV BX, SvgHandle
    MOV AH, 3Eh
    INT 21h
SvgError:
    STC
    RET
SaveQrSvg ENDP
WriteSvgBytes PROC              ; SI/CX
    MOV BX, SvgHandle
    MOV AH, 40h
    MOV DX, SI
    INT 21h
    JC WriteSvgBytesDone
    CMP AX, CX
    JNE WriteSvgBytesShort
    CLC
    RET
WriteSvgBytesShort:
    STC
WriteSvgBytesDone:
    RET
WriteSvgBytes ENDP
WriteSvgChar PROC
    MOV TempByte, AL
    LEA SI, TempByte
    MOV CX, 1
    CALL WriteSvgBytes
    RET
WriteSvgChar ENDP
WriteSvgDec PROC                ; AX value
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
WriteSvgDecDivide:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE WriteSvgDecDivide
WriteSvgDecLoop:
    POP AX
    ADD AL, '0'
    PUSH CX
    CALL WriteSvgChar
    POP CX
    JC WriteSvgDecError
    LOOP WriteSvgDecLoop
    POP DX
    POP CX
    POP BX
    CLC
    RET
WriteSvgDecError:
    POP DX
    POP CX
    POP BX
    STC
    RET
WriteSvgDec ENDP
BuildSvgName PROC
    MOV AX, SvgNumber
    XOR DX, DX
    MOV BX, 100
    DIV BX
    ADD AL, '0'
    MOV SvgFileName+2, AL
    MOV SvgSavedName+2, AL
    MOV AX, DX
    XOR DX, DX
    MOV BX, 10
    DIV BX
    ADD AL, '0'
    ADD DL, '0'
    MOV SvgFileName+3, AL
    MOV SvgSavedName+3, AL
    MOV SvgFileName+4, DL
    MOV SvgSavedName+4, DL
    RET
BuildSvgName ENDP

; ---------- Round 2 helpers ----------
WriteIndexBytes PROC            ; SI/CX -> CF error; no-op if index unavailable
    CMP IndexHandle, 0
    JE WriteIndexBytesOk
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, IndexHandle
    MOV AH, 40h
    MOV DX, SI
    INT 21h
    JC WriteIndexBytesErr
    CMP AX, CX
    JNE WriteIndexBytesErr
    POP DX
    POP CX
    POP BX
WriteIndexBytesOk:
    CLC
    RET
WriteIndexBytesErr:
    POP DX
    POP CX
    POP BX
    MOV IndexError, 1
    MOV BatchError, 1
    STC
    RET
WriteIndexBytes ENDP
WriteIndexText PROC             ; SI zero-terminated
    PUSH CX
    PUSH SI
    XOR CX, CX
WriteIndexTextCount:
    CMP BYTE PTR [SI], 0
    JE WriteIndexTextGo
    INC SI
    INC CX
    JMP WriteIndexTextCount
WriteIndexTextGo:
    POP SI
    CALL WriteIndexBytes
    POP CX
    RET
WriteIndexText ENDP
WriteIndexDec PROC              ; AX unsigned
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
WriteIndexDecDiv:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE WriteIndexDecDiv
WriteIndexDecLoop:
    POP AX
    ADD AL, '0'
    MOV TempByte, AL
    PUSH CX
    LEA SI, TempByte
    MOV CX, 1
    CALL WriteIndexBytes
    POP CX
    LOOP WriteIndexDecLoop
    POP DX
    POP CX
    POP BX
    RET
WriteIndexDec ENDP
WriteBatchIndexLine PROC
    CMP IndexHandle, 0
    JNE FarJumpSkip141          ; far JE trampoline
    JMP WriteBatchIndexDone
FarJumpSkip141:
    LEA SI, SavedName
    MOV CX, 9
    CALL WriteIndexBytes
    LEA SI, IndexSep
    CALL WriteIndexText
    LEA SI, IndexVersion
    CALL WriteIndexText
    XOR AX, AX
    MOV AL, VersionNo
    CALL WriteIndexDec
    LEA SI, IndexVersionSuffix
    CALL WriteIndexText
    LEA SI, IndexSep
    CALL WriteIndexText
    CMP ModeNo, 1
    JE WriteIndexModeNum
    CMP ModeNo, 2
    JE WriteIndexModeAlnum
    LEA SI, IndexModeByte
    JMP WriteIndexModeGo
WriteIndexModeNum:
    LEA SI, IndexModeNum
    JMP WriteIndexModeGo
WriteIndexModeAlnum:
    LEA SI, IndexModeAlnum
WriteIndexModeGo:
    CALL WriteIndexText
    LEA SI, IndexSep
    CALL WriteIndexText
    XOR AX, AX
    MOV AL, TextLength
    CALL WriteIndexDec
    CMP ModeNo, 0
    JE WriteIndexBytesLabel
    LEA SI, IndexChars
    JMP WriteIndexLabelGo
WriteIndexBytesLabel:
    LEA SI, IndexBytes
WriteIndexLabelGo:
    CALL WriteIndexText
    LEA SI, IndexSep
    CALL WriteIndexText
    ; sanitized original text into IndexBuffer
    XOR BX, BX
    XOR CX, CX
    MOV CL, TextLength
    JCXZ WriteIndexTextReady
WriteIndexSanitize:
    MOV AL, InputBuffer[BX+2]
    CMP AL, 32
    JAE WriteIndexSanitizeOk
    MOV AL, 32
WriteIndexSanitizeOk:
    CMP AL, 127
    JNE WriteIndexSanitizeStore
    MOV AL, 32
WriteIndexSanitizeStore:
    MOV IndexBuffer[BX], AL
    INC BX
    LOOP WriteIndexSanitize
WriteIndexTextReady:
    LEA SI, IndexBuffer
    XOR CX, CX
    MOV CL, TextLength
    CALL WriteIndexBytes
    MOV IndexBuffer[0], 13
    MOV IndexBuffer[1], 10
    LEA SI, IndexBuffer
    MOV CX, 2
    CALL WriteIndexBytes
WriteBatchIndexDone:
    RET
WriteBatchIndexLine ENDP
HistoryAdd PROC
    CMP TextLength, 0
    JNE FarJumpSkip142          ; far JE trampoline
    JMP HistoryAddDone
FarJumpSkip142:
    CMP HistoryCount, 0
    JE HistoryShift
    MOV AL, HistoryLens[0]
    CMP AL, TextLength
    JNE HistoryShift
    XOR BX, BX
    XOR CX, CX
    MOV CL, TextLength
HistoryCompare:
    MOV AL, InputBuffer[BX+2]
    CMP AL, HistoryTexts[BX]
    JNE HistoryShift
    INC BX
    LOOP HistoryCompare
    MOV HistoryPos, 0
    RET
HistoryShift:
    ; shift slots 3,2,1,0 down to 4,3,2,1 (newest at slot 0)
    MOV BP, 3
HistoryShiftLoop:
    MOV AX, BP
    MOV BX, 255
    MUL BX
    LEA SI, HistoryTexts
    ADD SI, AX
    MOV DI, SI
    ADD DI, 255
    MOV CX, 255
    MOV AX, DS
    MOV ES, AX
    CLD
    REP MOVSB
    MOV BX, BP
    MOV AL, HistoryLens[BX]
    MOV HistoryLens[BX+1], AL
    MOV AL, HistoryDetect[BX]
    MOV HistoryDetect[BX+1], AL
    DEC BP
    CMP BP, 0
    JGE HistoryShiftLoop
    LEA SI, InputBuffer+2
    LEA DI, HistoryTexts
    XOR CX, CX
    MOV CL, TextLength
    CLD
    REP MOVSB
    MOV AL, TextLength
    MOV HistoryLens[0], AL
    MOV AL, AutoDetectCode
    MOV HistoryDetect[0], AL
    CMP HistoryCount, 5
    JAE HistoryAddPos
    INC HistoryCount
HistoryAddPos:
    MOV HistoryPos, 0
HistoryAddDone:
    RET
HistoryAdd ENDP
HistoryNavigate PROC            ; AL=1 older, FFh newer -> CF no move
    CMP HistoryCount, 1
    JB HistoryNavFail
    XOR BX, BX
    MOV BL, HistoryPos
    CMP AL, 1
    JE HistoryNavOlder
    CMP BX, 0
    JE HistoryNavFail
    DEC BX
    JMP HistoryNavGo
HistoryNavOlder:
    INC BX
    XOR AX, AX
    MOV AL, HistoryCount
    CMP BX, AX
    JAE HistoryNavFail
HistoryNavGo:
    MOV HistoryPos, BL
    MOV AL, HistoryLens[BX]
    MOV TextLength, AL
    MOV AL, HistoryDetect[BX]
    MOV AutoDetectCode, AL
    MOV AX, BX
    PUSH BX
    MOV BX, 255
    MUL BX
    LEA SI, HistoryTexts
    ADD SI, AX
    LEA DI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    MOV AX, DS
    MOV ES, AX
    CLD
    REP MOVSB
    POP BX
    MOV HistorySuppress, 1
    MOV StatusCode, 16
    CLC
    RET
HistoryNavFail:
    CALL BeepError
    STC
    RET
HistoryNavigate ENDP
SmartAutoDetect PROC
    MOV AutoDetectCode, 0
    CMP TextLength, 0
    JNE FarJumpSkip143          ; far JE trampoline
    JMP SmartDone
FarJumpSkip143:
    CALL HasKnownTemplatePrefix
    JNC FarJumpSkip144          ; far JC trampoline
    JMP SmartDone
FarJumpSkip144:
    ; Egyptian mobile: exactly 11 digits, starts 01
    CMP TextLength, 11
    JNE SmartCheckEmail
    CMP InputBuffer[2], '0'
    JNE SmartCheckEmail
    CMP InputBuffer[3], '1'
    JNE SmartCheckEmail
    XOR BX, BX
SmartPhoneLoop:
    CMP BX, 11
    JAE SmartPhoneOk
    MOV AL, InputBuffer[BX+2]
    CMP AL, '0'
    JB SmartCheckEmail
    CMP AL, '9'
    JA SmartCheckEmail
    INC BX
    JMP SmartPhoneLoop
SmartPhoneOk:
    CALL AddWaPrefix
    JC SmartDone
    MOV AutoDetectCode, 1
    RET
SmartCheckEmail:
    CALL LooksLikeEmail
    JNC SmartCheckDomain
    CMP TextLength, 99
    JA SmartDone
    ; shift right by 7 and prepend mailto:
    MOV AX, DS
    MOV ES, AX
    LEA SI, InputBuffer+2
    XOR CX, CX
    MOV CL, TextLength
    ADD SI, CX
    DEC SI
    MOV DI, SI
    ADD DI, 7
    STD
    REP MOVSB
    CLD
    LEA SI, MailtoPrefix
    LEA DI, InputBuffer+2
    MOV CX, 7
    REP MOVSB
    ADD TextLength, 7
    MOV AutoDetectCode, 3
    RET
SmartCheckDomain:
    CALL LooksLikeDomain
    JNC SmartDone
    CALL AddUrlPrefix
    JC SmartDone
    MOV AutoDetectCode, 2
SmartDone:
    RET
SmartAutoDetect ENDP
HasKnownTemplatePrefix PROC    ; CF=1 known template/scheme
    LEA SI, KnownPrefixes
KnownPrefixLoop:
    CMP BYTE PTR [SI], 0
    JE KnownPrefixNo
    XOR BX, BX
KnownPrefixChar:
    MOV AL, [SI+BX]
    CMP AL, 0
    JE KnownPrefixYes
    XOR CX, CX
    MOV CL, TextLength
    CMP BX, CX
    JAE KnownPrefixNext
    MOV AH, InputBuffer[BX+2]
    PUSH BX
    PUSH SI
    MOV AL, AH
    CALL LowerCaseAl
    MOV AH, AL
    POP SI
    POP BX
    CMP AH, [SI+BX]
    JNE KnownPrefixNext
    INC BX
    JMP KnownPrefixChar
KnownPrefixNext:
    CMP BYTE PTR [SI], 0
    JE KnownPrefixAdvance
    INC SI
    JMP KnownPrefixNext
KnownPrefixAdvance:
    INC SI
    JMP KnownPrefixLoop
KnownPrefixYes:
    STC
    RET
KnownPrefixNo:
    CLC
    RET
HasKnownTemplatePrefix ENDP
LooksLikeEmail PROC             ; CF=1 email-like, no spaces, @ then dot
    XOR BX, BX
    XOR BP, BP                  ; @ index+1, 0 none
    XOR DX, DX                  ; dot after @ flag
LooksEmailLoop:
    XOR CX, CX
    MOV CL, TextLength
    CMP BX, CX
    JAE LooksEmailDone
    MOV AL, InputBuffer[BX+2]
    CMP AL, 32
    JE LooksEmailNo
    CMP AL, '@'
    JNE LooksEmailDot
    CMP BX, 0
    JE LooksEmailNo
    CMP BP, 0
    JNE LooksEmailNo
    MOV BP, BX
    INC BP
    JMP LooksEmailNext
LooksEmailDot:
    CMP AL, '.'
    JNE LooksEmailNext
    CMP BP, 0
    JE LooksEmailNext
    MOV AX, BX
    SUB AX, BP
    CMP AX, 1
    JB LooksEmailNext
    MOV DX, 1
LooksEmailNext:
    INC BX
    JMP LooksEmailLoop
LooksEmailDone:
    CMP BP, 0
    JE LooksEmailNo
    CMP DX, 0
    JE LooksEmailNo
    ; last char cannot be dot or @
    XOR BX, BX
    MOV BL, TextLength
    MOV AL, InputBuffer[BX+1]
    CMP AL, '.'
    JE LooksEmailNo
    CMP AL, '@'
    JE LooksEmailNo
    STC
    RET
LooksEmailNo:
    CLC
    RET
LooksLikeEmail ENDP
LooksLikeDomain PROC            ; CF=1 www. or .com/.edu/.eg, no spaces
    XOR BX, BX
LooksDomainSpace:
    XOR CX, CX
    MOV CL, TextLength
    CMP BX, CX
    JAE LooksDomainCheck
    CMP InputBuffer[BX+2], 32
    JNE FarJumpSkip145          ; far JE trampoline
    JMP LooksDomainNo
FarJumpSkip145:
    INC BX
    JMP LooksDomainSpace
LooksDomainCheck:
    CMP TextLength, 5
    JAE FarJumpSkip146          ; far JB trampoline
    JMP LooksDomainNo
FarJumpSkip146:
    ; www.
    MOV AL, InputBuffer[2]
    CALL LowerCaseAl
    CMP AL, 'w'
    JNE LooksDomainSuffix
    MOV AL, InputBuffer[3]
    CALL LowerCaseAl
    CMP AL, 'w'
    JNE LooksDomainSuffix
    MOV AL, InputBuffer[4]
    CALL LowerCaseAl
    CMP AL, 'w'
    JNE LooksDomainSuffix
    CMP InputBuffer[5], '.'
    JNE FarJumpSkip147          ; far JE trampoline
    JMP LooksDomainYes
FarJumpSkip147:
LooksDomainSuffix:
    XOR BX, BX
LooksSuffixLoop:
    XOR CX, CX
    MOV CL, TextLength
    MOV AX, CX
    SUB AX, 4
    CMP BX, AX
    JA LooksDomainEg
    CMP InputBuffer[BX+2], '.'
    JNE LooksSuffixNext
    CMP BX, 0
    JE LooksSuffixNext
    MOV AL, InputBuffer[BX+3]
    CALL LowerCaseAl
    MOV AH, AL
    MOV AL, InputBuffer[BX+4]
    CALL LowerCaseAl
    MOV DL, AL
    MOV AL, InputBuffer[BX+5]
    CALL LowerCaseAl
    CMP AH, 'c'
    JNE LooksSuffixEdu
    CMP DL, 'o'
    JNE LooksSuffixNext
    CMP AL, 'm'
    JE LooksDomainYes
    JMP LooksSuffixNext
LooksSuffixEdu:
    CMP AH, 'e'
    JNE LooksSuffixNext
    CMP DL, 'd'
    JNE LooksSuffixNext
    CMP AL, 'u'
    JE LooksDomainYes
LooksSuffixNext:
    INC BX
    JMP LooksSuffixLoop
LooksDomainEg:
    XOR BX, BX
LooksEgLoop:
    XOR CX, CX
    MOV CL, TextLength
    MOV AX, CX
    SUB AX, 3
    CMP BX, AX
    JA LooksDomainNo
    CMP InputBuffer[BX+2], '.'
    JNE LooksEgNext
    CMP BX, 0
    JE LooksEgNext
    MOV AL, InputBuffer[BX+3]
    CALL LowerCaseAl
    CMP AL, 'e'
    JNE LooksEgNext
    MOV AL, InputBuffer[BX+4]
    CALL LowerCaseAl
    CMP AL, 'g'
    JE LooksDomainYes
LooksEgNext:
    INC BX
    JMP LooksEgLoop
LooksDomainYes:
    STC
    RET
LooksDomainNo:
    CLC
    RET
LooksLikeDomain ENDP
WaitVSyncBounded PROC
    PUSH AX
    PUSH CX
    PUSH DX
    MOV CX, 0FFFFh
WaitVSyncLoop:
    MOV DX, 03DAh
    IN AL, DX
    TEST AL, 8
    JNZ WaitVSyncFadeDone
    LOOP WaitVSyncLoop
WaitVSyncFadeDone:
    POP DX
    POP CX
    POP AX
    RET
WaitVSyncBounded ENDP
CaptureDacPalette PROC          ; indices 0..47 -> FadePalette
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    MOV DX, 03C7h
    XOR AL, AL
    OUT DX, AL
    MOV DX, 03C9h
    LEA SI, FadePalette
    MOV CX, 144
CaptureDacLoop:
    IN AL, DX
    MOV [SI], AL
    INC SI
    LOOP CaptureDacLoop
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CaptureDacPalette ENDP
WriteScaledPalette PROC         ; AL=level 0..8, FadePalette is full colour
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    MOV FadeLevel, AL
    MOV DX, 03C8h
    XOR AL, AL
    OUT DX, AL
    INC DX
    LEA SI, FadePalette
    MOV CX, 144
WriteScaledLoop:
    MOV AL, [SI]
    XOR AH, AH
    MOV BL, FadeLevel
    XOR BH, BH
    MUL BX
    MOV BX, 8
    DIV BX
    OUT DX, AL
    INC SI
    LOOP WriteScaledLoop
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
WriteScaledPalette ENDP
FadeOutCurrent PROC
    CALL CaptureDacPalette
    MOV BL, 7
FadeOutLoop:
    CALL WaitVSyncBounded
    MOV AL, BL
    PUSH BX
    CALL WriteScaledPalette
    POP BX
    MOV AH, 01h
    INT 16h
    JNZ FadeOutSkip
    DEC BL
    CMP BL, 0FFh
    JNE FadeOutLoop
    RET
FadeOutSkip:
    XOR AL, AL
    CALL WriteScaledPalette
    RET
FadeOutCurrent ENDP
FadeInCaptured PROC
    MOV BL, 1
FadeInLoop:
    CALL WaitVSyncBounded
    MOV AL, BL
    PUSH BX
    CALL WriteScaledPalette
    POP BX
    MOV AH, 01h
    INT 16h
    JNZ FadeInSkip
    INC BL
    CMP BL, 9
    JB FadeInLoop
    RET
FadeInSkip:
    MOV AL, 8
    CALL WriteScaledPalette
    RET
FadeInCaptured ENDP
RgbFadePalette PROC
    CALL FadeOutCurrent
    CALL SetRgbPalette
    CALL CaptureDacPalette
    XOR AL, AL
    CALL WriteScaledPalette
    CALL FadeInCaptured
    RET
RgbFadePalette ENDP
FillDemoInput PROC              ; AL=1/2/3, replaces current field
    PUSH AX
    CALL SelectDemoText         ; SI = zero-terminated demo
    POP AX
    ; erase current echo
    MOV CX, ReaderCount
    JCXZ FillDemoCopy
FillDemoBack:
    CALL InputBackspaceVisual
    LOOP FillDemoBack
    MOV CX, ReaderCount
FillDemoSpaces:
    MOV DL, 32
    CALL InputEchoChar
    LOOP FillDemoSpaces
    MOV CX, ReaderCount
FillDemoBack2:
    CALL InputBackspaceVisual
    LOOP FillDemoBack2
FillDemoCopy:
    MOV ReaderCount, 0
FillDemoLoop:
    MOV AL, [SI]
    CMP AL, 0
    JE FillDemoDone
    MOV BX, ReaderCount
    CMP BX, InputMax
    JAE FillDemoDone
    CALL InputMaskCheck
    JC FillDemoSkip
    MOV DI, ReaderDest
    ADD DI, ReaderCount
    MOV [DI], AL
    INC ReaderCount
FillDemoSkip:
    INC SI
    JMP FillDemoLoop
FillDemoDone:
    CALL EchoReaderText
    CALL PrintInputCounter
    RET
FillDemoInput ENDP
SelectDemoText PROC             ; AL=1/2/3 -> SI
    CMP InputMask, 1
    JE SelectDemoPhone
    CMP InputMask, 2
    JE SelectDemoGps
    CMP InputStars, 0
    JNE SelectDemoPass
    LEA BX, FileBuffer+2
    CMP ReaderDest, BX
    JE SelectDemoFile
    LEA BX, SsidBuffer+2
    CMP ReaderDest, BX
    JE SelectDemoSsid
    LEA BX, NameBuffer+2
    CMP ReaderDest, BX
    JE SelectDemoName
    CMP AL, 1
    JE SelectDemoF1
    CMP AL, 2
    JE SelectDemoF2
    LEA SI, DemoMecard
    RET
SelectDemoF1:
    LEA SI, DemoUrl
    RET
SelectDemoF2:
    LEA SI, DemoLong
    RET
SelectDemoPhone:
    CMP AL, 1
    JE SelectDemoPhone1
    CMP AL, 2
    JE SelectDemoPhone2
    LEA SI, DemoPhone3
    RET
SelectDemoPhone1:
    LEA SI, DemoPhone1
    RET
SelectDemoPhone2:
    LEA SI, DemoPhone2
    RET
SelectDemoGps:
    CMP AL, 1
    JE SelectDemoGps1
    CMP AL, 2
    JE SelectDemoGps2
    LEA SI, DemoGps3
    RET
SelectDemoGps1:
    LEA SI, DemoGps1
    RET
SelectDemoGps2:
    LEA SI, DemoGps2
    RET
SelectDemoPass:
    CMP AL, 1
    JE SelectDemoPass1
    CMP AL, 2
    JE SelectDemoPass2
    LEA SI, DemoPass3
    RET
SelectDemoPass1:
    LEA SI, DemoPass1
    RET
SelectDemoPass2:
    LEA SI, DemoPass2
    RET
SelectDemoFile:
    CMP AL, 1
    JE SelectDemoFile1
    CMP AL, 2
    JE SelectDemoFile2
    LEA SI, DemoFile3
    RET
SelectDemoFile1:
    LEA SI, DemoFile1
    RET
SelectDemoFile2:
    LEA SI, DemoFile2
    RET
SelectDemoSsid:
    LEA SI, DemoSsid
    RET
SelectDemoName:
    LEA SI, DemoName
    RET
SelectDemoText ENDP
END MAIN
