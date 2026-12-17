[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Français](README.fr.md) | [Polski](README.pl.md) | [Türkçe](README.tr.md) | **Română** | [Русский](README.ru.md)

# Counter-Strike 1.6 pentru Mac

Counter-Strike 1.6 rulând nativ pe Mac-urile de azi, Apple Silicon (M1 și mai noi) și Intel. Jocul clasic cu meniurile vechiului Steam, autentificare Steam pentru serverele doar cu Steam și o listă de servere curățată de spam și servere false, ca să le vezi doar pe cele reale.

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">Descarcă Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 sau mai nou &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">Toate versiunile</a>
</p>

Ai nevoie de propria copie de Counter-Strike 1.6 de pe Steam: vezi „De ce ai nevoie”.

## Funcții

- **Nativ pe Apple Silicon și Intel.** Fără Windows, fără emulator, fără Wine. macOS 11 Big Sur și mai nou.
- **Instalare ușoară.** Găsește singur jocul în Steam pe Mac-ul tău. Nu ai Steam pe Mac? Descarcă fișierele jocului de pe Steam direct din instalare, sau alege un folder ori un .zip (și de pe un PC cu Windows).
- **Aspectul vechiului Steam.** Meniul principal, opțiunile, consola și browserul de servere ca în Counter-Strike pe Steam pe vremuri.
- **O listă de servere fără spam.** Lista obișnuită de servere Counter-Strike e plină de spam: copii ale serverelor reale, jucători falși și servere care te trimit în altă parte. Toate acestea sunt scoase zilnic, așa că vezi doar servere reale.
- **Autentificare Steam** pentru serverele care primesc doar jucători Steam.
- **Joacă offline cu boți** sau găzduiește propriul joc.
- **Chat vocal** cu microfonul Mac-ului.
- **Făcut pentru Mac:** F1–F12 merg ca taste de joc, text clar pe ecrane Retina, iar scurtăturile Mac revin imediat ce deschizi meniul.
- **11 limbi**, inclusiv româna.
- **Multe opțiuni:** țintă, HUD, radar, video, taste, sunet, status Discord.
- **Setările tale rămân** când instalezi o versiune nouă.

## Capturi de ecran

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## De ce ai nevoie

- Un Mac cu **macOS 11 Big Sur sau mai nou**.
- **Counter-Strike 1.6 de pe Steam.** Această descărcare e doar programul care rulează jocul: hărțile, modelele și sunetele vin din copia ta.
  1. Cumpără **Counter-Strike** de pe [Steam](https://store.steampowered.com/app/10/CounterStrike/), dacă nu îl ai deja.
  2. Instalează Steam pentru Mac, conectează-te și instalează Counter-Strike din bibliotecă. Nu contează că nu pornește din Steam pe un Mac nou: e nevoie doar de fișierele lui.

## Instalare

1. Descarcă **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** și deschide-l.
2. Trage **Counter-Strike** în **Aplicații**.
3. Deschide **Counter-Strike** din Aplicații.

### Prima dată: „Apple nu a putut verifica…”

Aplicația nu e verificată de Apple, așa că macOS blochează prima pornire. Ca s-o permiți, o singură dată:

1. Apasă **OK** în mesaj.
2. Deschide **Configurări sistem** > **Confidențialitate și securitate**.
3. Derulează în jos. Lângă *„Counter-Strike” a fost blocat*, apasă **Deschide oricum**.
4. Introdu parola Mac-ului, apoi apasă din nou **Deschide oricum**.

Pe macOS 14 sau mai vechi poți face și clic dreapta (Control-clic) pe aplicație, alege **Deschide**, apoi din nou **Deschide**. După aceea se deschide normal.

### Instalarea

Prima pornire arată fereastra de instalare. Alege de unde vin fișierele jocului:

- **Steam pe acest Mac**: găsit singur când Counter-Strike e instalat în Steam. Jocuri pe alt disc? Apasă **Găsește Steam…**.
- **Descarcă…** (lângă „Steam pe acest Mac”): descarcă fișierele jocului de pe Steam cu contul tău. Te conectezi scanând un cod QR cu aplicația Steam de pe telefon.
- **Fișierele jocului (.zip sau folder)**: un folder Half-Life sau Counter-Strike 1.6, de exemplu copiat de pe un PC cu Windows, ori un .zip al lui.

Apasă **Instalează**, așteaptă cam un minut, apoi **Joacă**. Data viitoare doar deschide Counter-Strike. O versiune nouă arată din nou instalarea; setările tale rămân.

### Permisiuni

Jocul poate cere o dată:

- **Microfon**: doar pentru chatul vocal. Poți refuza.
- **Conexiuni de rețea primite**: apasă **Permite** (necesar pentru jocuri în rețea locală și pentru găzduire).

Nimic altceva: fără accesibilitate, fără înregistrarea ecranului, fără drepturi de administrator.

## Servere doar cu Steam

Unele servere primesc doar jucători conectați cu Steam. Pentru ele, ține Steam deschis cu contul care are jocul și activează **Opțiuni > Extra > Intră pe servere cu contul meu Steam (Steam trebuie să ruleze)**.

## Dezinstalare

Trage Counter-Strike din Aplicații în Coș. Fișierele jocului și setările sunt în `~/Library/Application Support/Xash3D`. Șterge și acel folder ca să elimini tot.

---

Cum funcționează, codul sursă și mulțumiri: în [README-ul în engleză](../README.md#why-a-server-list-without-fake-servers).

*Aceasta este o traducere. Cea mai nouă versiune e mereu în [README-ul în engleză](../README.md).*

## Declinarea responsabilității

Acesta este un proiect neoficial făcut de fani. Nu este făcut, susținut sau legat de Valve. Counter-Strike, Half-Life și Steam sunt mărci comerciale ale Valve Corporation, folosite aici doar ca să spunem ce joc rulează. Această descărcare nu conține fișiere de joc Valve: ai nevoie de propria copie de Counter-Strike 1.6 de pe [Steam](https://store.steampowered.com/app/10/CounterStrike/).
