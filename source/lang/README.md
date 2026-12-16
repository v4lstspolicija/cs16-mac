# Translations

The game's own texts (menus, server browser, fake-server tips, connecting messages, settings),
country names and the setup window, in 10 languages: French, Spanish, Polish, Brazilian
Portuguese, Romanian, Turkish, Russian, Ukrainian, Simplified and Traditional Chinese.
Valve's original menu and game texts are not included.

| Files | What |
|---|---|
| `extras_base.lst` | every English text, one a line (its line number is its id) |
| `extras_<code>.num` | a language's texts by line number: `<line>\t<text>` |
| `extras_<code>.tsv`, `extras_ru.tsv` | the same as `English\ttext` (Russian is kept this way) |
| `extras_en.lst` | what `extract.py` found in the menu source |
| `countries*.tsv`, `stats_*.tsv` | country names for the server list and the stats screens |
| `tw_words.tsv` | Simplified -> Traditional Chinese word fixes |
| `setup/` | the setup window's texts (`base.lst` + `<code>.num`) |

Build:

    python3 extract.py ru                       # lists English texts in the menu source with no translation
    python3 make_extras.py ru russian           # -> out/extras_russian.txt (also fr french, es spanish,
                                                #    pl polish, pt-BR brazilian, ro romanian, tr turkish,
                                                #    uk ukrainian, zh-Hans schinese, zh-Hant tchinese)
    python3 make_setup.py                       # -> out/setup/<language>.txt

The game reads `cstrike/resource/extras_<language>.txt`.
