# MASM WAV 音訊處理與聲音特徵分析系統

## MASM WAV Audio Processing & Feature Analysis System

---

## 專案介紹 (Project Introduction)

本專案使用 Microsoft Macro Assembler (MASM) 撰寫，實作一套 WAV 音訊分析系統。

系統能夠讀取標準 PCM WAV 音訊檔案，解析其檔案結構，並分析音訊特徵，例如：

* 聲道數 (Channels)
* 取樣率 (Sample Rate)
* 位元深度 (Bits Per Sample)
* 音訊長度 (Duration)
* 最大振幅 (Peak Amplitude)
* 平均振幅 (Average Amplitude)
* 爆音風險分析 (Clipping Detection)

本專題主要展示：

* MASM 組合語言程式設計
* Windows API 檔案操作
* WAV 檔案格式解析
* 數位音訊資料分析

---

# 系統功能 (Features)

目前支援：

✅ WAV 檔案讀取

✅ WAV Header 解析

✅ 音訊格式驗證

✅ 聲音資料分析

✅ 最大振幅計算

✅ 平均振幅計算

✅ 爆音風險偵測

✅ 音訊資訊顯示

---

# 系統需求 (Requirements)

開發環境：

* Visual Studio 2022
* MASM Assembler
* Windows 10 / Windows 11

Visual Studio 安裝時需勾選：

```text
Desktop development with C++
```

---

# 專案結構 (Project Structure)

```text
MASM_WAV_Analyzer/
│
├── WAVAnalyzer.asm       主程式
├── WAVAnalyzer.sln       Visual Studio Solution
├── WAVAnalyzer.vcxproj   Visual Studio Project
├── build.bat            命令列建置腳本
├── clean.bat            清除建置結果
├── test.wav             測試音訊檔
└── README.md            專案說明文件
```

---

# 如何開啟專案 (Open Project)

## 方法一：Visual Studio

1. 解壓縮專案
2. 開啟

```text
WAVAnalyzer.sln
```

3. Visual Studio 載入完成後確認平台：

```text
Win32
```

⚠️ 不要選擇：

```text
x64
```

因為本專案使用 32-bit MASM。

---

# 如何編譯 (Build)

Visual Studio：

```text
Build
→ Build Solution
```

快捷鍵：

```text
Ctrl + Shift + B
```

成功後會產生：

```text
WAVAnalyzer.exe
```

---

# 如何執行 (Run)

Visual Studio：

```text
Ctrl + F5
```

執行後會出現：

```text
請輸入 WAV 檔案名稱
(Enter WAV Filename)
```

輸入：

```text
test.wav
```

即可開始分析。

---

# 範例執行結果 (Example Output)

```text
================================================
WAV檔案資訊 (WAV Information)
================================================

音訊格式 (Audio Format)      : PCM
聲道數 (Channels)           : 1
取樣率 (Sample Rate)        : 44100 Hz
取樣位元數 (Bits Per Sample): 16 bits
資料大小 (Data Size)        : 88200 bytes
音訊長度 (Duration)         : 1000 ms

================================================
聲音特徵分析 (Audio Features)
================================================

最大振幅 (Peak Amplitude)   : 19660
平均振幅 (Average Amplitude): 12515
接近爆音數 (Near Clip)      : 0

分析結果 (Analysis Result)
→ 正常 (Normal)

分析完成 (Analysis Completed)
```

---

# 支援格式 (Supported Format)

目前版本支援：

```text
RIFF WAV
PCM Encoding
16-bit
Mono
Stereo
```

不支援：

```text
MP3
24-bit WAV
32-bit WAV
Float WAV
ADPCM WAV
```

---

# 程式流程 (Program Flow)

```text
輸入 WAV 檔名
        ↓
開啟檔案
        ↓
驗證 RIFF/WAVE
        ↓
讀取 fmt Chunk
        ↓
讀取 data Chunk
        ↓
分析音訊資料
        ↓
計算振幅特徵
        ↓
輸出分析結果
```

---

# 使用技術 (Technologies)

* MASM Assembly Language
* Win32 API
* File I/O
* WAV File Format Parsing
* Digital Audio Analysis

---