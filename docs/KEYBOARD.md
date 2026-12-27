# Keyboard and espanso input

gkapl runs in a terminal and its source is UTF-8, so APL glyphs can be
typed, pasted, or produced by a text expander.  This page documents the
keyboard layout shown by `⎕kb`, the bundled [espanso](https://espanso.org/)
configuration, and how to install it.

## 1. Keyboard chart (`⎕kb`)

Niladic `⎕kb` returns the chart below as a character vector; typing `⎕kb`
at the REPL displays it directly.

- The layout follows GNU APL's `]KEYB` for glyphs it defines, and the
  Dyalog US keyboard layout for keys GNU APL does not define.
- Only glyphs accepted by gkapl are shown; unsupported keys are left blank.
- In each key cell the top line is the shifted (Alt/AltGr + Shift) glyph
  and the bottom line is the unshifted (Alt/AltGr + key) glyph.  The ASCII
  key itself is typed normally for ASCII primitives (`+ - ? ! | ~ * / \ . , ' "`).
- The final line lists gkapl's alternative spellings (`ρ ι ϵ ∣ ◊` and ASCII
  `~ | *` are accepted by the lexer in place of `⍴ ⍳ ∊ ∼ ⋄ ⋆`).

```text
gkapl APL keyboard (Alt/AltGr + key, Shift for upper)
┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬───────────┐
│~ ⌺  │!    │@    │# ⍒  │$ ⍋  │% ⌽  │^ ⍉  │& ⊖  │* ⍟  │( ⍱  │) ⍲  │_ !  │+ ⌹  │Backspace  │
│` ⋄  │1 ¨  │2 ¯  │3 <  │4 ≤  │5 =  │6 ≥  │7 >  │8 ≠  │9 ∨  │0 ∧  │- ×  │= ÷  │           │
├─────┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴──┬──┴───┬─┴────┬──────┤
│Tab     │Q    │W    │E ⍷  │R    │T ⍨  │Y    │U    │I ⍸  │O ⍥  │P ⍣  │{     │} ⍬   │| ⊣   │
│        │q ?  │w ⍵  │e ∊  │r ⍴  │t ∼  │y ↑  │u ↓  │i ⍳  │o ○  │p ⋆  │[ ←   │] →   │\ ⊢   │
├────────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┬┴──────┴──────┤
│Caps    │A    │S    │D    │F    │G    │H    │J ⍤  │K ⌸  │L ⌷  │: ≡  │" ≢  │Enter         │
│Lock    │a ⍺  │s ⌈  │d ⌊  │f _  │g ∇  │h ∆  │j ∘  │k '  │l ⎕  │; ⍎  │' ⍕  │              │
├────────┴─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼──────────────┤
│Shift         │Z    │X    │C    │V    │B    │N    │M    │< ⍪  │>    │? ⍠  │Shift         │
│              │z ⊂  │x ⊃  │c ∩  │v ∪  │b ⊥  │n ⊤  │m |  │, ⍝  │. ⍀  │/ ⌿  │              │
└──────────────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴──────────────┘
aliases: ⍴ ρ  ⍳ ι  ∊ ϵ  ∼ ~  ∣ |  ⋄ ◊  ⋆ *
```

## 2. espanso configuration

The repository ships a single espanso match file in
[`contrib/espanso/`](../contrib/espanso/):

| file | purpose |
|---|---|
| [`contrib/espanso/gkapl.yaml`](../contrib/espanso/gkapl.yaml) | match file: RIDE-style `` ` `` prefix snippets for all non-ASCII gkapl glyphs (64 triggers) |

`contrib/espanso/gkapl.yaml` is derived from the `⎕kb` layout: type `` ` `` followed
by the key on the same key cell, for example `` `i `` → `⍳`, `` `[ `` → `←`, and typing `` ` ``
twice → `⋄`.  ASCII symbols and aliases are omitted because they can be
typed directly.  The full trigger table is:

| trigger | glyph | trigger | glyph | trigger | glyph | trigger | glyph |
|---|---|---|---|---|---|---|---|
| <code>&#96;&#96;</code> | `⋄` | <code>&#96;~</code> | `⌺` | <code>&#96;1</code> | `¨` | <code>&#96;2</code> | `¯` |
| <code>&#96;#</code> | `⍒` | <code>&#96;4</code> | `≤` | <code>&#96;$</code> | `⍋` | <code>&#96;%</code> | `⌽` |
| <code>&#96;6</code> | `≥` | <code>&#96;^</code> | `⍉` | <code>&#96;&</code> | `⊖` | <code>&#96;8</code> | `≠` |
| <code>&#96;*</code> | `⍟` | <code>&#96;9</code> | `∨` | <code>&#96;(</code> | `⍱` | <code>&#96;0</code> | `∧` |
| <code>&#96;)</code> | `⍲` | <code>&#96;-</code> | `×` | <code>&#96;=</code> | `÷` | <code>&#96;+</code> | `⌹` |
| <code>&#96;w</code> | `⍵` | <code>&#96;E</code> | `⍷` | <code>&#96;e</code> | `∊` | <code>&#96;r</code> | `⍴` |
| <code>&#96;t</code> | `∼` | <code>&#96;T</code> | `⍨` | <code>&#96;y</code> | `↑` | <code>&#96;u</code> | `↓` |
| <code>&#96;i</code> | `⍳` | <code>&#96;I</code> | `⍸` | <code>&#96;o</code> | `○` | <code>&#96;O</code> | `⍥` |
| <code>&#96;p</code> | `⋆` | <code>&#96;P</code> | `⍣` | <code>&#96;[</code> | `←` | <code>&#96;]</code> | `→` |
| <code>&#96;\</code> | `⊢` | <code>&#96;|</code> | `⊣` | <code>&#96;}</code> | `⍬` | <code>&#96;a</code> | `⍺` |
| <code>&#96;s</code> | `⌈` | <code>&#96;d</code> | `⌊` | <code>&#96;g</code> | `∇` | <code>&#96;h</code> | `∆` |
| <code>&#96;j</code> | `∘` | <code>&#96;J</code> | `⍤` | <code>&#96;K</code> | `⌸` | <code>&#96;l</code> | `⎕` |
| <code>&#96;L</code> | `⌷` | <code>&#96;:</code> | `≡` | <code>&#96;;</code> | `⍎` | <code>&#96;"</code> | `≢` |
| <code>&#96;'</code> | `⍕` | <code>&#96;z</code> | `⊂` | <code>&#96;x</code> | `⊃` | <code>&#96;c</code> | `∩` |
| <code>&#96;v</code> | `∪` | <code>&#96;b</code> | `⊥` | <code>&#96;n</code> | `⊤` | <code>&#96;<</code> | `⍪` |
| <code>&#96;,</code> | `⍝` | <code>&#96;.</code> | `⍀` | <code>&#96;/</code> | `⌿` | <code>&#96;?</code> | `⍠` |

Notes:

- Existing espanso configurations that also use the `` ` `` prefix (for
  example GNU APL's `]KEYB` snippets or
  [`espanso-apl-keyboard`](https://github.com/secwang/espanso-apl-keyboard))
  define overlapping triggers.  Keep only one set, or espanso will warn
  about duplicate matches.
- To emit gkapl's alternative glyph spellings instead, edit the
  corresponding `replace:` values in `contrib/espanso/gkapl.yaml` (`⍴` → `ρ`,
  `⍳` → `ι`, `∊` → `ϵ`, `∼` → `~`, `⋄` → `◊`, `⋆` → `*`).

## 3. Install espanso and the configuration

### Install espanso

- **macOS**: `brew install espanso`, then grant Accessibility permission
  when prompted (System Settings → Privacy & Security → Accessibility).
- **Linux**: install espanso from your distribution, or download the
  AppImage/installer from <https://espanso.org/install/>.
- **Windows**: run the installer from <https://espanso.org/install/>.

Check the installation and locate the configuration directory:

```sh
espanso --version
espanso path
```

`espanso path` prints `Config:` (the root config directory).  Typical
locations:

| platform | Config directory |
|---|---|
| macOS | `~/Library/Application Support/espanso` |
| Linux | `~/.config/espanso` |
| Windows | `%APPDATA%\espanso` |

### Copy the files

Copy `contrib/espanso/gkapl.yaml` into the espanso `match/` subdirectory.
For macOS:

```sh
CFG="$HOME/Library/Application Support/espanso"
mkdir -p "$CFG/match"
cp contrib/espanso/gkapl.yaml "$CFG/match/gkapl.yaml"
```

On Linux use `CFG="$HOME/.config/espanso"`; on Windows copy the same file
into the `match` folder under `%APPDATA%\espanso`.

If you already have `match/base.yml` with GNU APL/`espanso-apl-keyboard`
triggers using the same `` ` `` prefix, move it aside (for example to
`base.yml.bak`) so only `gkapl.yaml` defines those triggers.

### Restart and verify

```sh
espanso service restart        # older releases: espanso restart
espanso match list -t | grep '`i'   # should show the `i trigger
```

Open any text field and type `` `i `` → `⍳`, `` `[ `` → `←`, or type
`` ` `` twice → `⋄`.  To disable espanso in a specific application such as
Dyalog RIDE, use espanso's app-specific configuration (`filter_exec` with
`enable: false`).  To uninstall, delete `match/gkapl.yaml` and restart
espanso.
