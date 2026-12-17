[English](../README.md) | [Українська](README.uk.md) | **简体中文** | [繁體中文](README.zh-TW.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Français](README.fr.md) | [Polski](README.pl.md) | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 for Mac

在如今的 Mac 上原生运行的 Counter-Strike 1.6，支持 Apple Silicon（M1 及更新）和 Intel。经典游戏，带有旧版 Steam 风格的菜单、可登录 Steam 进入仅限 Steam 的服务器，服务器列表已清除垃圾和虚假服务器，只显示真实的服务器。

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">下载 Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 或更新 &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">所有版本</a>
</p>

你需要自己在 Steam 上拥有 Counter-Strike 1.6：见“你需要什么”。

## 功能

- **在 Apple Silicon 和 Intel 上原生运行。** 不需要 Windows、模拟器或 Wine。支持 macOS 11 Big Sur 及更新版本。
- **安装简单。** 自动找到你 Mac 上 Steam 里的游戏。Mac 上没有 Steam？可以直接在安装程序里从 Steam 下载游戏文件，或选择一个文件夹或 .zip（也可以来自 Windows 电脑）。
- **旧版 Steam 外观。** 主菜单、设置、控制台和服务器浏览器都像当年 Steam 上的 Counter-Strike。
- **没有垃圾的服务器列表。** 普通的 Counter-Strike 服务器列表里满是垃圾：真实服务器的复制品、假玩家，以及把你转到别处的服务器。这些每天都会被清除，你只会看到真实的服务器。
- **Steam 登录**，用于只允许 Steam 玩家进入的服务器。
- **离线与机器人对战**，或自己开服务器。
- **语音聊天**，使用 Mac 麦克风。
- **为 Mac 打造：** 游戏中 F1–F12 可作为游戏按键，Retina 屏幕上文字清晰，打开菜单后 Mac 快捷键立即恢复。
- **11 种语言**，包括简体中文和繁体中文。
- **大量选项：** 准星、HUD、雷达、画面、按键、声音、Discord 状态。
- **安装新版本时保留你的设置。**

## 截图

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## 你需要什么

- 一台运行 **macOS 11 Big Sur 或更新版本** 的 Mac。
- **来自 Steam 的 Counter-Strike 1.6。** 本下载只是运行游戏的程序：地图、模型和声音来自你自己的游戏副本。
  1. 如果还没有，请在 [Steam](https://store.steampowered.com/app/10/CounterStrike/) 购买 **Counter-Strike**。
  2. 安装 Mac 版 Steam，登录，并从库中安装 Counter-Strike。它在新 Mac 上无法从 Steam 启动也没关系：只需要它的文件。

## 安装

1. 下载 **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** 并打开。
2. 把 **Counter-Strike** 拖到 **应用程序**。
3. 从应用程序中打开 **Counter-Strike**。

### 第一次打开：“Apple 无法验证……”

此应用未经 Apple 检查，所以 macOS 会阻止第一次启动。允许它（只需一次）：

1. 在提示中点 **完成**。
2. 打开 **系统设置** > **隐私与安全性**。
3. 向下滚动。在 *“Counter-Strike”已被阻止* 旁点 **仍要打开**。
4. 输入 Mac 密码，再点一次 **仍要打开**。

在 macOS 14 或更早版本上，也可以右键（按住 Control 点按）应用，选择 **打开**，再点 **打开**。之后就能正常打开。

### 安装程序

第一次启动会显示安装窗口。选择游戏文件的来源：

- **这台 Mac 上的 Steam**：如果 Counter-Strike 已在 Steam 中安装，会自动找到。游戏在其他磁盘上？点 **查找 Steam…**。
- **下载…**（在“这台 Mac 上的 Steam”旁边）：用你的账号从 Steam 下载游戏文件。用手机上的 Steam 应用扫描二维码登录。
- **游戏文件（.zip 或文件夹）**：Half-Life 或 Counter-Strike 1.6 文件夹（例如从 Windows 电脑复制的），或它的 .zip。

点 **安装**，等大约一分钟，然后点 **开始游戏**。以后直接打开 Counter-Strike 即可。新版本会再次显示安装程序；你的设置会保留。

### 权限

游戏可能会询问一次：

- **麦克风**：仅用于语音聊天。不想用可以拒绝。
- **传入的网络连接**：点 **允许**（局域网游戏和开服务器需要）。

不需要其他权限：不需要辅助功能、屏幕录制或管理员权限。

## 仅限 Steam 的服务器

有些服务器只允许登录 Steam 的玩家进入。对于这些服务器，请保持 Steam 打开并登录拥有该游戏的账号，然后开启 **设置 > 额外 > 用我的 Steam 账号登录服务器（需要运行 Steam）**。

## 卸载

把 Counter-Strike 从应用程序拖到废纸篓。游戏文件和设置在 `~/Library/Application Support/Xash3D`。删除这个文件夹即可全部清除。

---

工作原理、源代码和致谢：见 [英文 README](../README.md#why-a-server-list-without-fake-servers)。

*这是翻译。最新版本始终在 [英文 README](../README.md)。*

## 免责声明

这是一个非官方的粉丝项目，并非由 Valve 制作、支持或与其有关。Counter-Strike、Half-Life 和 Steam 是 Valve Corporation 的商标，这里只用来说明它运行的是哪个游戏。本下载不包含任何 Valve 游戏文件：你需要自己在 [Steam](https://store.steampowered.com/app/10/CounterStrike/) 上拥有 Counter-Strike 1.6。
