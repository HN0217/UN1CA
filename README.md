<h1 align="center">DAEWOO ROM for Galaxy Note20 5G (c1q)</h1>

<p align="center">
  <a href="LICENSE"><img loading="lazy" src="https://img.shields.io/badge/license-GPL--3.0-blue?style=for-the-badge"/></a>
</p>
<p align="center">갤럭시 노트20 5G (SM-N981N, c1q) 용 커스텀 펌웨어. <b>고라니 UN1CA</b> 빌드 시스템 기반.</p>

<p align="center">
  <a href="CHANGELOG_c1q.md">📝 변경 기록</a>
  •
  <a href="target/c1q/PORTING_NOTES.md">🛠 포팅 작업 기록</a>
</p>

# DAEWOO ROM 은?
노트20 5G 에 최신 One UI(갤럭시 S26 펌웨어, 안드로이드 17)를 올리는 포팅 롬이에요.

[고라니 UN1CA](https://github.com/GoRhanHee-World/UN1CA) (`seventeen` 브랜치) 를 그대로 가져와 노트20 5G 용 타깃(`target/c1q`)과 패치를 더했어요.
UN1CA 빌드 시스템이 펌웨어를 받아 풀고, 패치를 적용하고, TWRP 로 설치할 zip 을 만들어 줘요.

# 기능
### 기본
- 갤럭시 S26 펌웨어 기반 (안드로이드 17)
- EROFS 사용 (system·vendor·product·odm·prism·optics 전부)
- 고라니 UN1CA 의 기능 전부 포함

### 노트20 5G 전용 수정
- **얼굴 인식:** S26 프레임워크와 노트20 얼굴 HAL(HIDL) 연결 — 등록·잠금해제·미리보기
- **S펜:** 에어커맨드 연결 유지, 에어액션 연결
- **카메라:** 듀얼 레코딩, 음식 모드, 슈퍼 스테디, 야간 촬영 꺼짐 수정
- **갤러리·동영상 편집:** S26 순정 라이브러리로 맞춤
- **녹스가드:** 노트20 에 없는 KG 3.0 서비스 때문에 생기던 기기 잠금(8135) 방지
- **화면:** 60Hz 전용 기기에 맞게 "부드러운 모션" 메뉴 숨김
- **통신:** 국내 3사 VoLTE 기본 설정
- **기타:** 부팅 경고창·베타 공지·서비스 공급자 업데이트 반복 제거, 효과음 크기 조정 등

자세한 내용과 원인 분석은 [포팅 작업 기록](target/c1q/PORTING_NOTES.md)에 있어요.

# 빌드
고라니 UN1CA 와 같아요.
```bash
source buildenv.sh c1q
run_cmd make_rom
```

# 소스 코드
- 롬 빌드 스크립트·패치: 이 저장소 (`c1q` 브랜치)
- 커널: [HN0217/not_samsung.sm8250-4.19](https://github.com/HN0217/not_samsung.sm8250-4.19/tree/c1q) (`c1q` 브랜치, 빌드: `./build_c1q.sh`)
- KernelSU-Next: [HN0217/KernelSU-Next](https://github.com/HN0217/KernelSU-Next/tree/c1q) (`c1q` 브랜치, 커널의 하위 모듈)

# 감사
- [GoRhanHee-World/UN1CA](https://github.com/GoRhanHee-World/UN1CA) (고라니 UN1CA) — 이 롬의 기반
- [salvogiangri/UN1CA](https://github.com/salvogiangri/UN1CA) — 원본 UN1CA
- [ArtisanROM](https://github.com/Andy2660/ArtisanROM) — 저장소 구성 참고
- [ssch71/not_samsung.sm8250-4.19](https://github.com/ssch71/not_samsung.sm8250-4.19) — 커널 기반
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) — 루팅

# 라이선스
이 프로젝트는 [GNU General Public License v3.0](LICENSE) 을 따라요. 외부 도구는 각자의 라이선스를 따라요.
- [android-tools](https://github.com/nmeum/android-tools) — [Apache License 2.0](https://github.com/nmeum/android-tools/blob/master/LICENSE)
- [apktool](https://github.com/iBotPeaches/Apktool) — [Apache License 2.0](https://github.com/iBotPeaches/Apktool/blob/master/LICENSE.md)
- [erofs-utils](https://github.com/sekaiacg/erofs-utils/) — GPL-2.0 / Apache-2.0 이중 라이선스
- [img2sdat](https://github.com/xpirt/img2sdat) — [MIT License](https://github.com/xpirt/img2sdat/blob/master/LICENSE)
- [platform_build](https://android.googlesource.com/platform/build/) (ext4_utils, f2fs_utils, signapk) — [Apache License 2.0](https://source.android.com/docs/setup/about/licenses)

삼성 펌웨어 파일은 이 저장소에 들어 있지 않아요. 빌드할 때 삼성 서버에서 직접 받아요.

# 주의
```
보증이 사라져요. 기기가 벽돌이 되거나 데이터가 날아가도 책임지지 않아요.
설치 전에 꼭 백업하고, 무엇을 하는지 알고 하세요.
```
