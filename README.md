<h1 align="center">HAIN ROM for Galaxy Note20 5G (c1q)</h1>

<p align="center">
  <a href="LICENSE"><img loading="lazy" src="https://img.shields.io/badge/license-GPL--3.0-blue?style=for-the-badge"/></a>
</p>
<p align="center">One UI 9.5 For Galaxy 20 5G Korean (SM-N981N, c1q). <b>GoRanHee UN1CA</b> Build System based.</p>

<p align="center">
  <a href="CHANGELOG_c1q.md">📝 changelog</a>
  •
  <a href="target/c1q/PORTING_NOTES.md">🛠 log</a>
</p>

# HAIN ROM?
This is a ROM that allows you to use One UI 9.5 on the Korean version of the Galaxy Note 20

[GoRanHee UN1CA](https://github.com/GoRhanHee-World/UN1CA) (`seventeen` branch) brought it over and targeted the Note 20.
# function
### default
- Galaxy S26 (Android 17)
- EROFS used (system·vendor·product·odm·prism·optics)
 [port work log](target/c1q/PORTING_NOTES.md)

# Build
GO-
```bash
source buildenv.sh c1q
run_cmd make_rom
```

# Sorce code
- build script
- Kernel: [HN0217/not_samsung.sm8250-4.19](https://github.com/HN0217/not_samsung.sm8250-4.19/tree/c1q)
- KernelSU-Next: [HN0217/KernelSU-Next](https://github.com/HN0217/KernelSU-Next/tree/c1q)

# Thanks
- [GoRhanHee-World/UN1CA](https://github.com/GoRhanHee-World/UN1CA) (GoRanHee UN1CA)
- [salvogiangri/UN1CA](https://github.com/salvogiangri/UN1CA)  UN1CA
- [ArtisanROM](https://github.com/Andy2660/ArtisanROM) — Repository
- [ssch71/not_samsung.sm8250-4.19](https://github.com/ssch71/not_samsung.sm8250-4.19) — kernel based
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) — root
# LICENSE
this project is lincensed under the  [GNU General Public License v3.0](LICENSE)
- [android-tools](https://github.com/nmeum/android-tools) — [Apache License 2.0](https://github.com/nmeum/android-tools/blob/master/LICENSE)
- [apktool](https://github.com/iBotPeaches/Apktool) — [Apache License 2.0](https://github.com/iBotPeaches/Apktool/blob/master/LICENSE.md)
- [erofs-utils](https://github.com/sekaiacg/erofs-utils/) — GPL-2.0 / Apache-2.0 dual license
- [img2sdat](https://github.com/xpirt/img2sdat) — [MIT License](https://github.com/xpirt/img2sdat/blob/master/LICENSE)
- [platform_build](https://android.googlesource.com/platform/build/) (ext4_utils, f2fs_utils, signapk) — [Apache License 2.0](https://source.android.com/docs/setup/about/licenses)



# CAUTION!!!
```
Samsung's warranty is expiring. Please check what you are doing.
```
