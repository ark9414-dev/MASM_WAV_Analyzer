.386
.model flat, stdcall
option casemap:none

; ============================================================
; MASM WAV Audio Analyzer
; Target: 32-bit Windows (Win32)
; Dependency: Windows kernel32.lib only
; Supported input:
;   - RIFF/WAVE
;   - PCM format (format tag 1)
;   - 16-bit samples
;   - Mono or stereo
; ============================================================

STD_INPUT_HANDLE        EQU -10
STD_OUTPUT_HANDLE       EQU -11

GENERIC_READ            EQU 80000000h
FILE_SHARE_READ         EQU 00000001h
OPEN_EXISTING           EQU 3
FILE_ATTRIBUTE_NORMAL   EQU 00000080h
INVALID_HANDLE_VALUE    EQU -1

AUDIO_BUFFER_SIZE       EQU 8192
DISCARD_BUFFER_SIZE     EQU 512

GetStdHandle PROTO STDCALL :DWORD
ReadFile     PROTO STDCALL :DWORD, :PTR BYTE, :DWORD, :PTR DWORD, :DWORD
WriteFile    PROTO STDCALL :DWORD, :PTR BYTE, :DWORD, :PTR DWORD, :DWORD
CreateFileA  PROTO STDCALL :PTR BYTE, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
CloseHandle  PROTO STDCALL :DWORD
ExitProcess  PROTO STDCALL :DWORD
SetConsoleOutputCP PROTO STDCALL :DWORD
SetConsoleCP       PROTO STDCALL :DWORD

includelib kernel32.lib

UTF8_CODE_PAGE EQU 65001

.data

banner BYTE 13,10
       BYTE "============================================================",13,10
       BYTE " MASM WAV 音訊處理與聲音特徵分析系統",13,10
       BYTE " MASM WAV Audio Processing & Feature Analysis System",13,10
       BYTE "============================================================",13,10,0

promptFile BYTE "請輸入 WAV 檔案名稱 (Enter WAV filename, example: test.wav): ",0

msgOpenError BYTE 13,10,"錯誤：無法開啟檔案 (Error: cannot open the file).",13,10,0
msgReadError BYTE 13,10,"錯誤：讀取 WAV 檔案失敗 (Error: failed while reading the WAV file).",13,10,0
msgInvalidWav BYTE 13,10,"錯誤：這不是有效的 RIFF/WAVE 檔案 (Error: invalid RIFF/WAVE file).",13,10,0
msgMissingChunk BYTE 13,10,"錯誤：找不到 fmt 或 data 區塊 (Error: fmt or data chunk was not found).",13,10,0
msgUnsupported BYTE 13,10
               BYTE "不支援的 WAV 格式 (Unsupported WAV format).",13,10
               BYTE "本版本僅支援 PCM、16-bit、單聲道/雙聲道 WAV 檔案 (PCM, 16-bit, mono/stereo only).",13,10,0
msgEmptyInput BYTE 13,10,"錯誤：檔名不可為空 (Error: filename cannot be empty).",13,10,0
msgNoSamples BYTE 13,10,"錯誤：data 區塊中沒有完整的 16-bit 取樣資料 (Error: no complete 16-bit samples).",13,10,0

reportTitle BYTE 13,10
            BYTE "================ WAV 檔案資訊 (WAV Information) ================",13,10,0
labelFormat BYTE "音訊格式 (Audio Format)          : PCM",13,10,0
labelChannels BYTE "聲道數 (Channels)               : ",0
labelSampleRate BYTE "取樣率 (Sample Rate)            : ",0
unitHz BYTE " Hz",13,10,0
labelBits BYTE "取樣位元數 (Bits Per Sample)    : ",0
unitBits BYTE " bits",13,10,0
labelByteRate BYTE "每秒位元組數 (Byte Rate)        : ",0
unitBytesSec BYTE " bytes/sec",13,10,0
labelDataSize BYTE "音訊資料大小 (Audio Data Size)  : ",0
unitBytes BYTE " bytes",13,10,0
labelDuration BYTE "音訊長度 (Duration)             : ",0
unitMs BYTE " ms",13,10,0
labelSamples BYTE "已分析取樣數 (Samples Analyzed) : ",0

featureTitle BYTE 13,10
             BYTE "================ 聲音特徵分析 (Audio Features) =================",13,10,0
labelMax BYTE "最大振幅 (Peak Amplitude)       : ",0
unitOf32768 BYTE " / 32768",13,10,0
labelPeakPercent BYTE "最大音量比例 (Peak Level)       : ",0
unitPercent BYTE " %",13,10,0
labelAverage BYTE "平均振幅 (Average Amplitude)    : ",0
labelAveragePercent BYTE "平均音量比例 (Average Level)    : ",0
labelNearClip BYTE "接近爆音取樣數 (Near Clip)      : ",0
labelResult BYTE "分析結果 (Analysis Result)      : ",0

resultQuiet BYTE "安靜 (Quiet)",13,10,0
resultNormal BYTE "正常 (Normal)",13,10,0
resultLoud BYTE "偏大聲 (Loud)",13,10,0
resultClipping BYTE "可能爆音 / 接近滿刻度 (Possible clipping / near full scale)",13,10,0

doneText BYTE 13,10,"分析完成 (Analysis Completed).",13,10,0
newline BYTE 13,10,0

stdinHandle DWORD ?
stdoutHandle DWORD ?
fileHandle DWORD ?

consoleBytes DWORD ?
fileName BYTE 260 DUP(0)
numberBuffer BYTE 32 DUP(0)

riffHeader BYTE 12 DUP(0)
chunkHeader BYTE 8 DUP(0)
fmtBuffer BYTE 16 DUP(0)
audioBuffer BYTE AUDIO_BUFFER_SIZE DUP(0)
discardBuffer BYTE DISCARD_BUFFER_SIZE DUP(0)

riffSize DWORD 0
chunkSize DWORD 0

audioFormat WORD 0
numChannels WORD 0
sampleRate DWORD 0
byteRate DWORD 0
blockAlign WORD 0
bitsPerSample WORD 0
dataSize DWORD 0

fmtFound DWORD 0
dataFound DWORD 0

maxAmplitude DWORD 0
sumLow DWORD 0
sumHigh DWORD 0
sampleCount DWORD 0
nearClipCount DWORD 0

averageAmplitude DWORD 0
peakPercent DWORD 0
averagePercent DWORD 0
durationMs DWORD 0

.code

; ------------------------------------------------------------
; PrintString
; Prints a zero-terminated ASCII string.
; ------------------------------------------------------------
PrintString PROC USES eax ecx esi, pText:PTR BYTE
    mov esi, pText
    xor ecx, ecx

PS_Count:
    cmp BYTE PTR [esi + ecx], 0
    je PS_Write
    inc ecx
    jmp PS_Count

PS_Write:
    cmp ecx, 0
    je PS_Done

    invoke WriteFile, stdoutHandle, pText, ecx, ADDR consoleBytes, 0

PS_Done:
    ret
PrintString ENDP

; ------------------------------------------------------------
; PrintUnsigned
; Prints a 32-bit unsigned integer in EAX-compatible decimal.
; Parameter: value
; ------------------------------------------------------------
PrintUnsigned PROC USES eax ebx edx edi, value:DWORD
    mov eax, value
    mov edi, OFFSET numberBuffer
    add edi, SIZEOF numberBuffer - 1
    mov BYTE PTR [edi], 0
    mov ebx, 10

    cmp eax, 0
    jne PU_Convert

    dec edi
    mov BYTE PTR [edi], '0'
    jmp PU_Output

PU_Convert:
    xor edx, edx
    div ebx
    add dl, '0'
    dec edi
    mov BYTE PTR [edi], dl
    test eax, eax
    jnz PU_Convert

PU_Output:
    invoke PrintString, edi
    ret
PrintUnsigned ENDP

; ------------------------------------------------------------
; ReadLine
; Reads a console line into fileName and removes CR/LF.
; Returns EAX=1 on success, EAX=0 on failure/empty line.
; ------------------------------------------------------------
ReadLine PROC USES ebx ecx edx esi
    LOCAL charsRead:DWORD

    invoke ReadFile, stdinHandle, ADDR fileName, 259, ADDR charsRead, 0
    test eax, eax
    jz RL_Fail

    mov ecx, charsRead
    mov esi, OFFSET fileName
    xor edx, edx

RL_Scan:
    cmp edx, ecx
    jae RL_Terminate

    mov bl, BYTE PTR [esi + edx]
    cmp bl, 13
    je RL_Terminate
    cmp bl, 10
    je RL_Terminate
    cmp bl, 0
    je RL_Check
    inc edx
    jmp RL_Scan

RL_Terminate:
    mov BYTE PTR [esi + edx], 0

RL_Check:
    cmp BYTE PTR [esi], 0
    je RL_Fail

    mov eax, 1
    ret

RL_Fail:
    xor eax, eax
    ret
ReadLine ENDP

; ------------------------------------------------------------
; ReadExact
; Reads exactly byteCount bytes unless EOF/error occurs.
; Returns EAX=1 on success, EAX=0 on failure.
; ------------------------------------------------------------
ReadExact PROC USES ebx ecx edi, hFile:DWORD, pBuffer:PTR BYTE, byteCount:DWORD
    LOCAL totalRead:DWORD
    LOCAL currentRead:DWORD

    mov totalRead, 0
    mov edi, pBuffer

RE_Loop:
    mov eax, totalRead
    cmp eax, byteCount
    jae RE_Success

    mov ecx, byteCount
    sub ecx, eax

    invoke ReadFile, hFile, edi, ecx, ADDR currentRead, 0
    test eax, eax
    jz RE_Fail

    cmp currentRead, 0
    je RE_Fail

    mov eax, currentRead
    add totalRead, eax
    add edi, eax
    jmp RE_Loop

RE_Success:
    mov eax, 1
    ret

RE_Fail:
    xor eax, eax
    ret
ReadExact ENDP

; ------------------------------------------------------------
; SkipBytes
; Reads and discards byteCount bytes.
; Returns EAX=1 on success, EAX=0 on failure.
; ------------------------------------------------------------
SkipBytes PROC USES ebx ecx edx, hFile:DWORD, byteCount:DWORD
    LOCAL remaining:DWORD
    LOCAL requestSize:DWORD

    mov eax, byteCount
    mov remaining, eax

SB_Loop:
    cmp remaining, 0
    je SB_Success

    mov eax, remaining
    cmp eax, DISCARD_BUFFER_SIZE
    jbe SB_UseRemaining
    mov eax, DISCARD_BUFFER_SIZE

SB_UseRemaining:
    mov requestSize, eax

    invoke ReadExact, hFile, ADDR discardBuffer, requestSize
    test eax, eax
    jz SB_Fail

    mov eax, requestSize
    sub remaining, eax
    jmp SB_Loop

SB_Success:
    mov eax, 1
    ret

SB_Fail:
    xor eax, eax
    ret
SkipBytes ENDP

; ------------------------------------------------------------
; AnalyzeData
; Processes a PCM 16-bit data chunk in streaming blocks.
; Calculates:
;   - peak absolute amplitude
;   - average absolute amplitude sum (64-bit accumulator)
;   - number of near-full-scale samples
; Returns EAX=1 on success, EAX=0 on read failure.
; ------------------------------------------------------------
AnalyzeData PROC USES ebx ecx edx esi edi, hFile:DWORD, byteCount:DWORD
    LOCAL remaining:DWORD
    LOCAL requestSize:DWORD

    mov eax, byteCount
    mov remaining, eax

AD_ReadLoop:
    cmp remaining, 0
    je AD_Success

    mov eax, remaining
    cmp eax, AUDIO_BUFFER_SIZE
    jbe AD_UseRemaining
    mov eax, AUDIO_BUFFER_SIZE

AD_UseRemaining:
    mov requestSize, eax

    invoke ReadExact, hFile, ADDR audioBuffer, requestSize
    test eax, eax
    jz AD_Fail

    mov ecx, requestSize
    shr ecx, 1
    mov esi, OFFSET audioBuffer

    cmp ecx, 0
    je AD_BlockDone

AD_SampleLoop:
    movsx eax, WORD PTR [esi]

    ; Absolute value without branching:
    ; EDX becomes 0 for positive or -1 for negative.
    cdq
    xor eax, edx
    sub eax, edx

    cmp eax, maxAmplitude
    jbe AD_NoNewPeak
    mov maxAmplitude, eax

AD_NoNewPeak:
    add sumLow, eax
    adc sumHigh, 0
    inc sampleCount

    cmp eax, 32760
    jb AD_NotNearClip
    inc nearClipCount

AD_NotNearClip:
    add esi, 2
    loop AD_SampleLoop

AD_BlockDone:
    mov eax, requestSize
    sub remaining, eax
    jmp AD_ReadLoop

AD_Success:
    mov eax, 1
    ret

AD_Fail:
    xor eax, eax
    ret
AnalyzeData ENDP

; ------------------------------------------------------------
; PrintReport
; Calculates derived values and prints the final report.
; ------------------------------------------------------------
PrintReport PROC USES ebx ecx edx
    ; Average amplitude = 64-bit sum / sample count
    mov edx, sumHigh
    mov eax, sumLow
    div sampleCount
    mov averageAmplitude, eax

    ; Peak percent = peak * 100 / 32768
    mov eax, maxAmplitude
    mov ebx, 100
    mul ebx
    mov ebx, 32768
    div ebx
    mov peakPercent, eax

    ; Average percent = average * 100 / 32768
    mov eax, averageAmplitude
    mov ebx, 100
    mul ebx
    mov ebx, 32768
    div ebx
    mov averagePercent, eax

    ; Duration in milliseconds = dataSize * 1000 / byteRate
    cmp byteRate, 0
    je PR_DurationReady

    mov eax, dataSize
    mov ebx, 1000
    mul ebx
    div byteRate
    mov durationMs, eax

PR_DurationReady:
    invoke PrintString, ADDR reportTitle
    invoke PrintString, ADDR labelFormat

    invoke PrintString, ADDR labelChannels
    movzx eax, numChannels
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR newline

    invoke PrintString, ADDR labelSampleRate
    mov eax, sampleRate
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitHz

    invoke PrintString, ADDR labelBits
    movzx eax, bitsPerSample
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitBits

    invoke PrintString, ADDR labelByteRate
    mov eax, byteRate
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitBytesSec

    invoke PrintString, ADDR labelDataSize
    mov eax, dataSize
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitBytes

    invoke PrintString, ADDR labelDuration
    mov eax, durationMs
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitMs

    invoke PrintString, ADDR labelSamples
    mov eax, sampleCount
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR newline

    invoke PrintString, ADDR featureTitle

    invoke PrintString, ADDR labelMax
    mov eax, maxAmplitude
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitOf32768

    invoke PrintString, ADDR labelPeakPercent
    mov eax, peakPercent
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitPercent

    invoke PrintString, ADDR labelAverage
    mov eax, averageAmplitude
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitOf32768

    invoke PrintString, ADDR labelAveragePercent
    mov eax, averagePercent
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR unitPercent

    invoke PrintString, ADDR labelNearClip
    mov eax, nearClipCount
    invoke PrintUnsigned, eax
    invoke PrintString, ADDR newline

    invoke PrintString, ADDR labelResult

    cmp nearClipCount, 0
    jne PR_Clipping

    mov eax, averagePercent
    cmp eax, 5
    jb PR_Quiet
    cmp eax, 25
    ja PR_Loud

    invoke PrintString, ADDR resultNormal
    jmp PR_End

PR_Quiet:
    invoke PrintString, ADDR resultQuiet
    jmp PR_End

PR_Loud:
    invoke PrintString, ADDR resultLoud
    jmp PR_End

PR_Clipping:
    invoke PrintString, ADDR resultClipping

PR_End:
    invoke PrintString, ADDR doneText
    ret
PrintReport ENDP

; ------------------------------------------------------------
; Program entry point
; ------------------------------------------------------------
PUBLIC start
start:
    ; Use UTF-8 so Chinese messages display correctly in Windows Console.
    invoke SetConsoleOutputCP, UTF8_CODE_PAGE
    invoke SetConsoleCP, UTF8_CODE_PAGE

    invoke GetStdHandle, STD_INPUT_HANDLE
    mov stdinHandle, eax

    invoke GetStdHandle, STD_OUTPUT_HANDLE
    mov stdoutHandle, eax

    invoke PrintString, ADDR banner
    invoke PrintString, ADDR promptFile

    call ReadLine
    test eax, eax
    jz Main_EmptyInput

    invoke CreateFileA, ADDR fileName, GENERIC_READ, FILE_SHARE_READ, 0, \
                        OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    mov fileHandle, eax

    cmp eax, INVALID_HANDLE_VALUE
    je Main_OpenError

    ; RIFF header: "RIFF" + size + "WAVE"
    invoke ReadExact, fileHandle, ADDR riffHeader, 12
    test eax, eax
    jz Main_ReadErrorClose

    cmp DWORD PTR [riffHeader], 46464952h       ; "RIFF"
    jne Main_InvalidClose

    cmp DWORD PTR [riffHeader + 8], 45564157h   ; "WAVE"
    jne Main_InvalidClose

    mov eax, DWORD PTR [riffHeader + 4]
    mov riffSize, eax

Main_ChunkLoop:
    ; Every RIFF chunk begins with 4-byte ID + 4-byte size.
    invoke ReadExact, fileHandle, ADDR chunkHeader, 8
    test eax, eax
    jz Main_MissingChunkClose

    mov eax, DWORD PTR [chunkHeader + 4]
    mov chunkSize, eax

    mov eax, DWORD PTR [chunkHeader]
    cmp eax, 20746D66h                         ; "fmt "
    je Main_FmtChunk
    cmp eax, 61746164h                         ; "data"
    je Main_DataChunk

    ; Unknown chunk: skip its payload and optional pad byte.
    invoke SkipBytes, fileHandle, chunkSize
    test eax, eax
    jz Main_ReadErrorClose

    test chunkSize, 1
    jz Main_ChunkLoop

    invoke SkipBytes, fileHandle, 1
    test eax, eax
    jz Main_ReadErrorClose
    jmp Main_ChunkLoop

Main_FmtChunk:
    cmp chunkSize, 16
    jb Main_UnsupportedClose

    invoke ReadExact, fileHandle, ADDR fmtBuffer, 16
    test eax, eax
    jz Main_ReadErrorClose

    mov ax, WORD PTR [fmtBuffer]
    mov audioFormat, ax

    mov ax, WORD PTR [fmtBuffer + 2]
    mov numChannels, ax

    mov eax, DWORD PTR [fmtBuffer + 4]
    mov sampleRate, eax

    mov eax, DWORD PTR [fmtBuffer + 8]
    mov byteRate, eax

    mov ax, WORD PTR [fmtBuffer + 12]
    mov blockAlign, ax

    mov ax, WORD PTR [fmtBuffer + 14]
    mov bitsPerSample, ax

    mov fmtFound, 1

    ; Skip extension bytes after the standard 16-byte PCM fmt block.
    mov eax, chunkSize
    sub eax, 16
    cmp eax, 0
    je Main_FmtPadCheck

    invoke SkipBytes, fileHandle, eax
    test eax, eax
    jz Main_ReadErrorClose

Main_FmtPadCheck:
    test chunkSize, 1
    jz Main_ChunkLoop

    invoke SkipBytes, fileHandle, 1
    test eax, eax
    jz Main_ReadErrorClose
    jmp Main_ChunkLoop

Main_DataChunk:
    cmp fmtFound, 1
    jne Main_MissingChunkClose

    cmp audioFormat, 1
    jne Main_UnsupportedClose

    cmp bitsPerSample, 16
    jne Main_UnsupportedClose

    cmp numChannels, 1
    je Main_FormatSupported
    cmp numChannels, 2
    jne Main_UnsupportedClose

Main_FormatSupported:
    mov eax, chunkSize
    mov dataSize, eax

    mov maxAmplitude, 0
    mov sumLow, 0
    mov sumHigh, 0
    mov sampleCount, 0
    mov nearClipCount, 0

    invoke AnalyzeData, fileHandle, dataSize
    test eax, eax
    jz Main_ReadErrorClose

    mov dataFound, 1

    cmp sampleCount, 0
    je Main_NoSamplesClose

    invoke CloseHandle, fileHandle
    invoke PrintReport
    invoke ExitProcess, 0

Main_EmptyInput:
    invoke PrintString, ADDR msgEmptyInput
    invoke ExitProcess, 1

Main_OpenError:
    invoke PrintString, ADDR msgOpenError
    invoke ExitProcess, 1

Main_ReadErrorClose:
    invoke CloseHandle, fileHandle
    invoke PrintString, ADDR msgReadError
    invoke ExitProcess, 1

Main_InvalidClose:
    invoke CloseHandle, fileHandle
    invoke PrintString, ADDR msgInvalidWav
    invoke ExitProcess, 1

Main_MissingChunkClose:
    invoke CloseHandle, fileHandle
    invoke PrintString, ADDR msgMissingChunk
    invoke ExitProcess, 1

Main_UnsupportedClose:
    invoke CloseHandle, fileHandle
    invoke PrintString, ADDR msgUnsupported
    invoke ExitProcess, 1

Main_NoSamplesClose:
    invoke CloseHandle, fileHandle
    invoke PrintString, ADDR msgNoSamples
    invoke ExitProcess, 1

END start
