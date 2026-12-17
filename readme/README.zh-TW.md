[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | **繁體中文** | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Français](README.fr.md) | [Polski](README.pl.md) | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 for Mac

在現今的 Mac 上原生執行的 Counter-Strike 1.6，支援 Apple Silicon（M1 及更新）和 Intel。經典遊戲，帶有舊版 Steam 風格的選單、可登入 Steam 進入僅限 Steam 的伺服器，伺服器清單已清除垃圾和假伺服器，只顯示真正的伺服器。

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">下載 Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 或更新 &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">所有版本</a>
</p>

你需要自己在 Steam 上擁有 Counter-Strike 1.6：見「你需要什麼」。

## 功能

- **在 Apple Silicon 和 Intel 上原生執行。** 不需要 Windows、模擬器或 Wine。支援 macOS 11 Big Sur 及更新版本。
- **安裝簡單。** 自動找到你 Mac 上 Steam 裡的遊戲。Mac 上沒有 Steam？可以直接在安裝程式裡從 Steam 下載遊戲檔案，或選擇一個資料夾或 .zip（也可以來自 Windows 電腦）。
- **舊版 Steam 外觀。** 主選單、設定、主控台和伺服器瀏覽器都像當年 Steam 上的 Counter-Strike。
- **沒有垃圾的伺服器清單。** 一般的 Counter-Strike 伺服器清單充滿垃圾：真實伺服器的複製品、假玩家，以及把你轉到別處的伺服器。這些每天都會被清除，你只會看到真正的伺服器。
- **Steam 登入**，用於只允許 Steam 玩家進入的伺服器。
- **離線與機器人對戰**，或自己開伺服器。
- **語音聊天**，使用 Mac 麥克風。
- **為 Mac 打造：** 遊戲中 F1–F12 可作為遊戲按鍵，Retina 螢幕上文字清晰，打開選單後 Mac 快速鍵立即恢復。
- **11 種語言**，包括繁體中文和簡體中文。
- **大量選項：** 準星、HUD、雷達、畫面、按鍵、聲音、Discord 狀態。
- **安裝新版本時保留你的設定。**

## 截圖

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## 你需要什麼

- 一台執行 **macOS 11 Big Sur 或更新版本** 的 Mac。
- **來自 Steam 的 Counter-Strike 1.6。** 本下載只是執行遊戲的程式：地圖、模型和聲音來自你自己的遊戲副本。
  1. 如果還沒有，請在 [Steam](https://store.steampowered.com/app/10/CounterStrike/) 購買 **Counter-Strike**。
  2. 安裝 Mac 版 Steam，登入，並從收藏庫安裝 Counter-Strike。它在新 Mac 上無法從 Steam 啟動也沒關係：只需要它的檔案。

## 安裝

1. 下載 **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** 並打開。
2. 把 **Counter-Strike** 拖到 **應用程式**。
3. 從應用程式中打開 **Counter-Strike**。

### 第一次打開：「Apple 無法驗證⋯⋯」

此 App 未經 Apple 檢查，所以 macOS 會阻擋第一次啟動。允許它（只需一次）：

1. 在提示中按 **完成**。
2. 打開 **系統設定** > **隱私權與安全性**。
3. 向下捲動。在 *「Counter-Strike」已被阻擋* 旁按 **強制打開**。
4. 輸入 Mac 密碼，再按一次 **強制打開**。

在 macOS 14 或更早版本上，也可以按右鍵（按住 Control 點按）App，選擇 **打開**，再按 **打開**。之後就能正常打開。

### 安裝程式

第一次啟動會顯示安裝視窗。選擇遊戲檔案的來源：

- **這台 Mac 上的 Steam**：如果 Counter-Strike 已在 Steam 中安裝，會自動找到。遊戲在其他磁碟上？按 **尋找 Steam…**。
- **下載…**（在「這台 Mac 上的 Steam」旁邊）：用你的帳號從 Steam 下載遊戲檔案。用手機上的 Steam App 掃描 QR 碼登入。
- **遊戲檔案（.zip 或資料夾）**：Half-Life 或 Counter-Strike 1.6 資料夾（例如從 Windows 電腦複製的），或它的 .zip。

按 **安裝**，等大約一分鐘，然後按 **開始遊戲**。以後直接打開 Counter-Strike 即可。新版本會再次顯示安裝程式；你的設定會保留。

### 權限

遊戲可能會詢問一次：

- **麥克風**：只用於語音聊天。不想用可以拒絕。
- **傳入的網路連線**：按 **允許**（區域網路遊戲和開伺服器需要）。

不需要其他權限：不需要輔助使用、螢幕錄製或管理員權限。

## 僅限 Steam 的伺服器

有些伺服器只允許登入 Steam 的玩家進入。對於這些伺服器，請保持 Steam 開啟並登入擁有該遊戲的帳號，然後開啟 **設定 > 額外 > 用我的 Steam 帳號登入伺服器（需要執行 Steam）**。

## 移除

把 Counter-Strike 從應用程式拖到垃圾桶。遊戲檔案和設定在 `~/Library/Application Support/Xash3D`。刪除這個資料夾即可全部清除。

---

運作原理、原始碼和致謝：見 [英文 README](../README.md#why-a-server-list-without-fake-servers)。

*這是翻譯。最新版本永遠在 [英文 README](../README.md)。*

## 免責聲明

這是一個非官方的粉絲專案，並非由 Valve 製作、支援或與其有關。Counter-Strike、Half-Life 和 Steam 是 Valve Corporation 的商標，這裡只用來說明它執行的是哪個遊戲。本下載不包含任何 Valve 遊戲檔案：你需要自己在 [Steam](https://store.steampowered.com/app/10/CounterStrike/) 上擁有 Counter-Strike 1.6。
