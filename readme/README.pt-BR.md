[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | [Español](README.es.md) | **Português (Brasil)** | [Français](README.fr.md) | [Polski](README.pl.md) | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 para Mac

Counter-Strike 1.6 rodando nativamente nos Macs de hoje, Apple Silicon (M1 ou mais novo) e Intel. O jogo clássico com os menus da Steam antiga, login da Steam para servidores só da Steam e uma lista de servidores limpa de spam e servidores falsos, para você ver só os de verdade.

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">Baixar Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 ou mais novo &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">Todas as versões</a>
</p>

Você precisa da sua própria cópia do Counter-Strike 1.6 da Steam: veja "O que você precisa".

## Recursos

- **Nativo em Apple Silicon e Intel.** Sem Windows, sem emulador, sem Wine. macOS 11 Big Sur ou mais novo.
- **Instalação fácil.** Encontra o jogo na Steam do seu Mac sozinho. Sem Steam no Mac? Baixe os arquivos do jogo da Steam direto no instalador, ou escolha uma pasta ou um .zip (também de um PC com Windows).
- **O visual da Steam antiga.** Menu principal, opções, console e navegador de servidores como o Counter-Strike na Steam naquela época.
- **Uma lista de servidores sem spam.** A lista normal de servidores do Counter-Strike é cheia de spam: cópias de servidores reais, jogadores falsos e servidores que mandam você para outro lugar. Tudo isso é removido todo dia, então você só vê servidores de verdade.
- **Login da Steam** para servidores que só aceitam jogadores da Steam.
- **Jogue offline com bots** ou crie sua própria partida.
- **Chat de voz** com o microfone do Mac.
- **Feito para o Mac:** F1–F12 funcionam como teclas do jogo, texto nítido em telas Retina, e os atalhos do Mac voltam assim que você abre o menu.
- **11 idiomas**, incluindo português do Brasil.
- **Muitas opções:** mira, HUD, radar, vídeo, teclas, som, status no Discord.
- **Suas configurações ficam** quando você instala uma versão nova.

## Capturas de tela

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## O que você precisa

- Um Mac com **macOS 11 Big Sur ou mais novo**.
- **Counter-Strike 1.6 da Steam.** Este download é só o programa que roda o jogo: os mapas, modelos e sons vêm da sua própria cópia.
  1. Compre o **Counter-Strike** na [Steam](https://store.steampowered.com/app/10/CounterStrike/), se ainda não tiver.
  2. Instale a Steam para Mac, entre na sua conta e instale o Counter-Strike pela biblioteca. Não importa que ele não abra pela Steam num Mac novo: só os arquivos são necessários.

## Instalação

1. Baixe o **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** e abra.
2. Arraste o **Counter-Strike** para **Aplicativos**.
3. Abra o **Counter-Strike** em Aplicativos.

### Na primeira vez: "A Apple não pôde verificar..."

O app não foi verificado pela Apple, então o macOS bloqueia a primeira abertura. Para permitir, uma vez:

1. Clique em **OK** na mensagem.
2. Abra **Ajustes do Sistema** > **Privacidade e Segurança**.
3. Role para baixo. Ao lado de *"Counter-Strike" foi bloqueado*, clique em **Abrir Mesmo Assim**.
4. Digite a senha do Mac e clique em **Abrir Mesmo Assim** de novo.

No macOS 14 ou mais antigo, você também pode clicar com o botão direito (Control-clique) no app, escolher **Abrir** e depois **Abrir** de novo. Depois disso ele abre normalmente.

### Instalador

A primeira abertura mostra a janela de instalação. Escolha de onde vêm os arquivos do jogo:

- **Steam neste Mac**: encontrada sozinha quando o Counter-Strike está instalado na Steam. Jogos em outro disco? Clique em **Encontrar Steam…**.
- **Baixar…** (ao lado de "Steam neste Mac"): baixa os arquivos do jogo da Steam com a sua conta. Você entra escaneando um QR code com o app da Steam no celular.
- **Arquivos do jogo (.zip ou pasta)**: uma pasta do Half-Life ou do Counter-Strike 1.6, por exemplo copiada de um PC com Windows, ou um .zip dela.

Clique em **Instalar**, espere mais ou menos um minuto e depois **Jogar**. Da próxima vez é só abrir o Counter-Strike. Uma versão nova mostra o instalador de novo; suas configurações ficam.

### Permissões

O jogo pode pedir uma vez:

- **Microfone**: só para o chat de voz. Pode dizer não.
- **Conexões de rede de entrada**: clique em **Permitir** (necessário para jogos em rede local e para hospedar).

Nada mais: sem acessibilidade, sem gravação de tela, sem permissão de administrador.

## Servidores só da Steam

Alguns servidores só aceitam jogadores logados na Steam. Para eles, deixe a Steam aberta com a conta que tem o jogo e ative **Opções > Extras > Entrar nos servidores com minha conta Steam (a Steam precisa estar aberta)**.

## Remover

Arraste o Counter-Strike de Aplicativos para o Lixo. Os arquivos do jogo e as configurações ficam em `~/Library/Application Support/Xash3D`. Apague essa pasta também para remover tudo.

---

Como funciona, código-fonte e créditos: no [README em inglês](../README.md#why-a-server-list-without-fake-servers).

*Esta é uma tradução. A versão mais nova está sempre no [README em inglês](../README.md).*

## Aviso

Este é um projeto não oficial feito por fãs. Não é feito, apoiado nem ligado à Valve. Counter-Strike, Half-Life e Steam são marcas registradas da Valve Corporation, usadas aqui só para dizer qual jogo ele roda. Este download não inclui arquivos de jogos da Valve: você precisa da sua própria cópia do Counter-Strike 1.6 da [Steam](https://store.steampowered.com/app/10/CounterStrike/).
