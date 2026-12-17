[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Français](README.fr.md) | **Polski** | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 na Maca

Counter-Strike 1.6 działający natywnie na dzisiejszych Macach, Apple Silicon (M1 i nowsze) oraz Intel. Klasyczna gra z menu w stylu starego Steama, logowaniem przez Steam na serwery tylko dla Steama i listą serwerów oczyszczoną ze spamu i fałszywych serwerów: widzisz tylko prawdziwe.

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">Pobierz Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 lub nowszy &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">Wszystkie wersje</a>
</p>

Potrzebujesz własnej kopii Counter-Strike 1.6 ze Steama: zobacz „Co jest potrzebne”.

## Funkcje

- **Natywnie na Apple Silicon i Intel.** Bez Windowsa, emulatora i Wine. macOS 11 Big Sur i nowsze.
- **Łatwa instalacja.** Sama znajduje grę w Steamie na Twoim Macu. Nie masz Steama na Macu? Pobierz pliki gry ze Steama prosto w instalatorze albo wskaż folder lub .zip (także z komputera z Windowsem).
- **Wygląd starego Steama.** Menu główne, opcje, konsola i przeglądarka serwerów jak w Counter-Strike na Steamie w dawnych czasach.
- **Lista serwerów bez spamu.** Zwykła lista serwerów Counter-Strike jest pełna spamu: kopii prawdziwych serwerów, fałszywych graczy i serwerów, które przerzucają Cię gdzie indziej. Wszystko to jest usuwane codziennie, więc widzisz tylko prawdziwe serwery.
- **Logowanie przez Steam** na serwery, które wpuszczają tylko graczy Steama.
- **Gra offline z botami** albo własny serwer.
- **Czat głosowy** przez mikrofon Maca.
- **Zrobione dla Maca:** F1–F12 działają jako klawisze gry, ostry tekst na ekranach Retina, a skróty Maca wracają, gdy tylko otworzysz menu.
- **11 języków**, w tym polski.
- **Dużo opcji:** celownik, HUD, radar, obraz, klawisze, dźwięk, status w Discordzie.
- **Twoje ustawienia zostają** po instalacji nowej wersji.

## Zrzuty ekranu

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## Co jest potrzebne

- Mac z **macOS 11 Big Sur lub nowszym**.
- **Counter-Strike 1.6 ze Steama.** To pobranie to tylko program, który uruchamia grę: mapy, modele i dźwięki pochodzą z Twojej kopii.
  1. Kup **Counter-Strike** na [Steamie](https://store.steampowered.com/app/10/CounterStrike/), jeśli jeszcze go nie masz.
  2. Zainstaluj Steama na Maca, zaloguj się i zainstaluj Counter-Strike z biblioteki. Nie szkodzi, że na nowym Macu nie uruchamia się ze Steama: potrzebne są tylko jego pliki.

## Instalacja

1. Pobierz **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** i otwórz go.
2. Przeciągnij **Counter-Strike** do **Aplikacji**.
3. Otwórz **Counter-Strike** z Aplikacji.

### Za pierwszym razem: „Apple nie może sprawdzić…”

Aplikacja nie jest sprawdzona przez Apple, więc macOS blokuje pierwsze uruchomienie. Aby na nie pozwolić, jednorazowo:

1. Kliknij **OK** w komunikacie.
2. Otwórz **Ustawienia systemowe** > **Prywatność i ochrona**.
3. Przewiń w dół. Obok *„Counter-Strike” zostało zablokowane* kliknij **Otwórz mimo to**.
4. Wpisz hasło Maca i ponownie kliknij **Otwórz mimo to**.

Na macOS 14 lub starszym możesz zamiast tego kliknąć aplikację prawym przyciskiem (Control-klik), wybrać **Otwórz**, a potem znowu **Otwórz**. Potem otwiera się normalnie.

### Instalator

Pierwsze uruchomienie pokazuje okno instalacji. Wybierz, skąd wziąć pliki gry:

- **Steam na tym Macu**: znajdowany sam, gdy Counter-Strike jest zainstalowany w Steamie. Gry na innym dysku? Kliknij **Znajdź Steam…**.
- **Pobierz…** (obok „Steam na tym Macu”): pobiera pliki gry ze Steama z Twoim kontem. Logujesz się, skanując kod QR aplikacją Steam w telefonie.
- **Pliki gry (.zip lub folder)**: folder Half-Life lub Counter-Strike 1.6, na przykład skopiowany z komputera z Windowsem, albo jego .zip.

Kliknij **Instaluj**, poczekaj około minuty, potem **Graj**. Następnym razem po prostu otwórz Counter-Strike. Nowa wersja znowu pokaże instalator; Twoje ustawienia zostają.

### Uprawnienia

Gra może raz zapytać o:

- **Mikrofon**: tylko do czatu głosowego. Możesz odmówić.
- **Przychodzące połączenia sieciowe**: kliknij **Pozwalaj** (potrzebne do gry w sieci lokalnej i własnego serwera).

Nic więcej: bez dostępności, nagrywania ekranu ani uprawnień administratora.

## Serwery tylko dla Steama

Niektóre serwery wpuszczają tylko graczy zalogowanych przez Steam. Na nie trzymaj Steama otwartego na koncie, które ma grę, i włącz **Opcje > Dodatki > Loguj na serwery moim kontem Steam (Steam musi działać)**.

## Usuwanie

Przeciągnij Counter-Strike z Aplikacji do Kosza. Pliki gry i ustawienia są w `~/Library/Application Support/Xash3D`. Usuń też ten folder, aby usunąć wszystko.

---

Jak to działa, kod źródłowy i podziękowania: w [angielskim README](../README.md#why-a-server-list-without-fake-servers).

*To jest tłumaczenie. Najnowsza wersja jest zawsze w [angielskim README](../README.md).*

## Zastrzeżenie

To nieoficjalny projekt fanów. Nie jest tworzony, wspierany ani powiązany z Valve. Counter-Strike, Half-Life i Steam są znakami towarowymi Valve Corporation, użytymi tu tylko po to, by powiedzieć, jaką grę to uruchamia. To pobranie nie zawiera plików gier Valve: potrzebujesz własnej kopii Counter-Strike 1.6 ze [Steama](https://store.steampowered.com/app/10/CounterStrike/).
