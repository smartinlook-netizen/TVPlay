# Asset credits

TVPlay uses no third-party art, audio, music or samples.

## Audio
All sound effects (`assets/audio/sfx/*.wav`) and music loops (`assets/audio/music/*.ogg`) are
synthesised from mathematical waveforms and seeded noise by `tools/gen_audio.py`. The melodies,
harmonies and arrangements (menu, boss, svadba) are original compositions written
for this game and stored as note data in that script. No recordings or sample libraries are used.

Rebuild (needs Python 3, numpy and ffmpeg with libvorbis):

    python3 tools/gen_audio.py            # regenerate and verify
    python3 tools/gen_audio.py --verify   # verify only

## 3D art
All 3D art (characters, scenery, effects) is generated in code; see `scripts/art`.

## Engine and font
- **Godot Engine** — https://godotengine.org — MIT licence. Text uses Godot's bundled default font.

Godot's licence requires this notice to accompany distributed builds:

> Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
> Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software
> and associated documentation files (the "Software"), to deal in the Software without
> restriction, including without limitation the rights to use, copy, modify, merge, publish,
> distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
> Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or
> substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
> BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
> NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
> DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

The engine also includes third-party components under their own licences (see Godot's
`COPYRIGHT.txt`, also available at runtime through `Engine.get_copyright_info()`).

## TVPlay brand
- Logo, icon and launcher banner (`assets/brand/*.svg`): original vector artwork made for this project.
- Textures (`assets/textures`): computed by `tools/gen_textures.py`, nothing downloaded.
- Dashboard artwork (`assets/brand/art`): rendered from the games themselves (`tools/art_buchty.gd`, `tools/art_nepozvani.gd`, `tools/art_pol_kona_tile.gd`).
- Fonts: **Unbounded** (© 2022 The Unbounded Project Authors) and **Onest** (© 2021 The Onest Project
  Authors), both SIL Open Font License 1.1. The licence texts are in `assets/brand/fonts` and ship in the APK.
