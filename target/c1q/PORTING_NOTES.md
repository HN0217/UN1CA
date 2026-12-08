# Note20 5G (SM-N981N, c1q) UN1CA(S26 기반, 안드로이드 17) 포팅 작업기록

빌드 트리: WSL `~/UN1CA9` (타깃 `target/c1q`, 작업 폴더 `out/target/c1q/work_dir`)
휴대폰 직접 수정: TWRP에서 `blockdev --setrw /dev/block/dm-0; mount -t ext4 -o rw /dev/block/dm-0 /mnt/s`
(dm-0=system, dm-1=vendor, dm-2=product, dm-3=odm)
※ Downloads의 `UN1CA_3.2.1-2cefdbc-dirty_20261203_c1q-sign.zip`에는 아래 수정이 **없음** → 다시 빌드 필요.

## 휴대폰에 직접 적용한 수정 (원본 백업 위치 = 되돌리는 법)

| 날짜 | 파일 | 내용 | 원본 백업 | 빌드 트리 모듈 |
|---|---|---|---|---|
| 12-03 | /system/bin/surfaceflinger | QTI 확장 api 레벨 검사 4곳 NOP (화면 처리 충돌) | /sdcard/surfaceflinger.orig | patches/sf_qti_ext |
| 12-03 | /system/etc/selinux/plat_mac_permissions.xml | 중복 서명자 제거 (라벨 mac_perms_file 유지) | /sdcard/plat_mac_permissions.xml.orig | patches/mac_dedup |
| 12-03 | vendor 이미지(dm-1) 전체 | vendor_mac_permissions의 com.att.iqi 제거 후 재빌드 (sha 9b3b6027…) | /data/local/tmp/vendor_backup.img | patches/mac_dedup |
| 12-03 | /system/etc/preloaded-classes | CrossDevicePolicies 추가 (DPMS 충돌) | /sdcard/preloaded-classes.orig | patches/preload_policies |
| 12-03 | /system/lib64/libandroid_runtime.so, libseccomp_policy.so | seccomp에서 execve 허용 (sha 0164456a…) | /sdcard/*.so.orig | patches/seccomp_execve |
| 12-04 | /system/framework/services.jar | AOD 패치가 없는 함수 `-$$Nest$mcheckSystemUidOrSystemUiUid` 호출 → 화면 끌 때 시스템 서버 사망. 실제 함수 `checkSystemUidOrSystemUiUid()` 호출로 수정 (전 8238599c… → 후 91b40850…) | /sdcard/services.jar.orig | platform/sm8250/patches/aod_live_clock 패치 파일 수정 |
| 12-04 | (취소됨) KnoxGuard 삭제 | 삭제하자 "기기 제공 회사에 의해 잠김 / 보안 문제 감지됨 8135" 잠금 발생 → 아래처럼 복원 | /sdcard/kg_backup/ | - |
| 12-04 | /system/framework/services.jar (최종 sha 50a9aa6e…) | **8135 원인**: S26의 KnoxGuard30Service가 Note20 벤더에 없는 KG 3.0 보안칩 서비스를 찾다가 실패 → knox.kg.state=Error, 여기에 kgclient까지 없으니 잠금. 생성자에서 예외를 던지게 해 서비스 비활성화(UN1CA deknox가 예전 서비스에 하는 방식과 동일). AOD 수정도 포함 | /sdcard/services.jar.orig | (빌드 트리 손대지 않기로 함) |
| 12-04 | /system/priv-app/KnoxGuard + kgclient xml 3개 | 원래대로 복원 | - | - |
| 12-04 | /system/system_ext/etc/selinux/system_ext_seapp_contexts | 녹스가드(uid 5959=oem_5959), Knox ER(5554=oem_5554) 보안 매핑 5줄 추가 → kgclient 반복 사망 해결 (Note20 벤더 passwd에 vendor_kg/vendor_ker 이름이 없음) | /sdcard/system_ext_seapp_contexts.orig | - |

| 12-04 | /system/etc/floating_feature.xml (sha 0dea7428…) | S펜 에어커맨드 반복 충돌: 앱이 BLE_SPEN_SPEC 첫 단어로 펜 종류를 판별하는데 Note20 값(canvas,…)으론 "BLE 없음"으로 판단 → 초기화 중 NullPointer. `SEC_FLOATING_FEATURE_COMMON_CONFIG_BLE_SPEN_SPEC`를 `builtin,canvas,button,airmotion`으로 변경 (GARAGE_SPEC은 원래 type=insert 유지) → modelName=BUILTIN, 충돌 0건 | /sdcard/floating_feature.xml.orig | - |

| 12-04 | floating_feature.xml BLE_SPEN_SPEC → `sticky,canvas,button,airmotion` (sha e1ee1ac1…) | 에어액션 연결 실패 원인: S26 에어커맨드 앱의 BUILTIN 드라이버는 펜 펌웨어 48 이하를 "구형"으로 보고 거부(Note20 펜 = 48). 앱 수정 없이 STICKY 방식으로 → 연결 성공(CONNECTED) | /sdcard/floating_feature.xml.orig | - |
| 12-04 | /data/system/locksettings.db `3locked` 1→0 | 비밀번호 없는데 USB 설정에서 "사용자를 인증하세요" 요구: KnoxGuard30이 잠글 때 남긴 원격잠금(유형3) 기록이 해제 안 된 채 남아 "보안 잠금 있음"으로 판단됨. ※/data라서 초기화하면 같이 지워짐(재발 원인인 KG30은 이미 꺼져 있음) | /sdcard/locksettings.db.orig | - |
| 12-04 | /system/framework/services.jar (sha fcb2a5b3…) | 얼굴 등록 시 시스템 서버 사망(소프트 리부트): S26 삼성 얼굴 클라이언트가 세션을 삼성 전용 `ISessionWrapper`로 형변환하는데, Note20 얼굴 HAL은 HIDL이라 세션이 `HidlToAidlSessionAdapter` → ClassCastException. 형변환 7곳을 "삼성 래퍼가 아니면 표준 방식"으로 수정: getISessionWrapper(등록/인증) null 반환, doEnroll의 mISehSession=null·mIsTestHal=false 처리, 세션 종료는 표준 ISession.close() 호출, TA 로드/언로드는 건너뛰고 성공 처리. AOD·KG30 수정 포함. 수정 전 smali는 WSL `~/fw/face_smali_bak/` | /sdcard/services.jar.orig | - |
| 12-04 | /system/lib64/libgui.so (전 8ab1ab98… → 후 5eaddbdb…) | 얼굴 등록 시 카메라 안 켜짐: 얼굴 HAL(구형 HIDL)이 카메라 영상을 받는 경로에서 카메라 서버가 `H2BGraphicBufferProducer::queueBuffer - Invalid input`(-22) 반복. S26 libgui는 QueueBufferInput 직렬화 때 getFrameTimestamps 뒤에 1바이트를 더 쓰는데, HIDL bufferqueue 1.0 변환(unflatten)은 1바이트만 건너뛰어 펜스 개수를 잘못 읽음. 0x1a51d0 `add x8,x8,#1`→`#2`, 0x1a51dc `sub x8,x8,#1`→`#2` (명령 2개) | /sdcard/libgui.so.orig | - |
| 12-04 | /system/lib64/libgui.so (→ ebb551e8…) 패치2 | 반대 방향(카메라→HAL) 직렬화도 -22: HIDL flatten 쪽도 2바이트로 맞춤. 0x1e7740(.plt 뒤 빈 공간)에 2바이트 쓰기 함수 추가, 0x14dcbc `bl`을 그쪽으로, 크기 계산 3곳 0x14db7c·0x14dbd8·0x14df24 `#0x3d`→`#0x3e` → 얼굴 등록 성공 | /sdcard/libgui.so.orig | - |
| 12-04 | /system/framework/services.jar (sha ab238784…) | 얼굴 등록 후 부팅 반복: 부팅 때 FaceResetLockoutClient가 인증토큰 null로 HidlToAidlSessionAdapter.resetLockout 호출 → toByteArray NPE로 system_server 사망. resetLockout 시작에 "토큰 null이면 그냥 return" 추가 | /sdcard/services.jar.orig | - |
| 12-04 | /system/framework/services.jar (sha 4fcc368e…) | 얼굴로 잠금해제 시도조차 안 됨: SemFaceAuthenticationClient.doAuthenticate$1이 삼성 래퍼 세션이 없으면 "session is null" 예외로 끝냄. 그 분기를 부모(표준 AOSP) FaceAuthenticationClient.doAuthenticate$1 호출(ISession.authenticate)로 변경. 부팅·크래시 0건 확인 | /sdcard/services.jar.orig | - |
| 12-04 | settings secure `face_screen_lock` 0→1 | 잠금화면이 얼굴 인증을 아예 시작 안 함(KeyguardFace "Face is not default condition"). 얼굴로 잠금해제 스위치 값이 0이었음. ※/data 값 — 초기화 후엔 등록 과정에서 설정 앱이 켜는지 확인 필요 | - | - |
| 12-04 | /system/framework/services.jar (sha cdd7f8bb…) | 얼굴 엔진은 "일치(Matched faceId 1)" 판정했는데 잠금 안 풀림: HAL이 인증토큰 0바이트로 onAuthenticated 전송 → HidlToAidlCallbackConverter.onTransact의 HardwareAuthTokenUtils.toHardwareAuthToken에서 ArrayIndexOutOfBounds → 결과 버려지고 4초 뒤 "no face". 토큰 길이 0이면 0으로 채운 69바이트(0x45) 토큰으로 대체. 수정 전 smali `~/fw/face_smali_bak/HidlToAidlCallbackConverter.smali` | /sdcard/services.jar.orig | - |
| 12-04 | /system/framework/services.jar (sha 0d624a02…) | "얼굴 불일치"로 안 풀림(실제 불일치 아님): Note20 HAL은 5프레임마다 중간 "불일치"(faceId 0)를 보내고 계속 인식하는데, S26 SemFaceAuthenticationClient는 첫 불일치에 바로 daemonCancel → 다음 프레임의 "일치(Matched faceId 1)"가 취소 뒤에 처리돼 무시됨. HidlToAidlCallbackConverter.onTransact에서 faceId 0 결과(onAuthenticationFailed)를 전달하지 않도록 변경 → 진짜 불일치는 4초 타임아웃으로 끝남 → 얼굴 잠금해제 성공 확인 | /sdcard/services.jar.orig | - |
| 12-04 | /system/framework/services.jar (sha 0a7f1a79…) | "인식률 향상 추가등록" 즉시 실패: EnrollClient "Reached enrollment limit". HIDL 경로는 한도를 framework-res `config_faceMaxTemplatesPerUser`(=1)에서 가져옴(S26 AIDL은 HAL이 2 이상 보고). SemFaceEnrollClient.hasReachedEnrollmentLimit에서 한도가 2 미만이면 2로 계산. 수정 전 smali `~/fw/face_smali_bak/SemFaceEnrollClient.smali.limfix` | /sdcard/services.jar.orig | - |
| 12-04 | /system/framework/services.jar (sha 7cdafe6f…) | 얼굴 미리보기 검정 해결: 순정 Note20 services(`~/fw/n20services`)의 `vendor/samsung/hardware/biometrics/face/V2_0` 18개 클래스를 smali_classes3에 이식(S26의 잘린 V2_0 콜백 2개는 제거). 새 클래스 `FaceSehBridge`(smali_classes3, 원본 `scratchpad/FaceSehBridge.smali`): HidlToAidlSensorAdapter$$ExternalSyntheticLambda0의 setCallback 대신 `ISehBiometricsFace.sehSetCallback` 등록(실패 시 V1_0 폴백), 표준 콜백 1~7번은 기존 HidlToAidlCallbackConverter.onTransact로 그대로 전달, sehOnAuthenticated는 성공만 전달, `sehOnPreviewFrame`(640x480 YUV420 형식35, 회전 270)을 NV21→JPEG→Bitmap 변환 후 270도 회전+좌우반전해 앱의 미리보기 Surface에 그림. Surface는 SemFaceEnrollClient.startHalOperation / SemFaceAuthenticationClient.doAuthenticate$1 시작 때 static으로 넘김. 수정 전 smali `~/fw/face_smali_bak/preview/`, 직전 정상 jar `scratchpad/services_prev_0a7f.jar` → 미리보기 컬러·방향 정상 확인(사용자) | /sdcard/services.jar.orig | - |
| 메모 | TWRP에서 `adb reboot`가 가끔 TWRP로 다시 들어감 | 부팅 실패가 아님(그 사이 시스템 로그 없음). TWRP 화면에서 재부팅→시스템 선택하면 됨 | - | - |
| 12-04 | 앱 미리 컴파일(`cmd package bg-dexopt-job`) | 화면 끄기→AOD·얼굴 화면이 느림: 앱 381개가 verify(미컴파일, JIT로만 실행) 상태. AOD서비스·런처·생체인식 설정 포함. 안드로이드 표준 백그라운드 컴파일을 즉시 실행. ※/data(dalvik-cache)라 초기화하면 지워지지만 초기화 후엔 충전 중 유휴 때 안드로이드가 자동으로 다시 함. 얼굴 인증 1.08초 = 카메라 첫 프레임 0.45초 + 보안영역 판정 0.6초(하드웨어 시간, TA 로드는 카메라와 병렬이라 영향 없음) | - | - |
| 12-04 | /system/framework/secinputdev-service.jar ① 기기별 스레드 (sha f60ae746…) | 화면 끄기→AOD 4초: S펜·터치·AOD 명령이 한 줄 대기열(HAL 1.x면 공용 스레드)이라 1.7초짜리 S펜 충전 명령 뒤에 AOD 터치영역 요청이 3.4초 대기. SemInputDevice 생성자의 `if-ltz p1, :cond_0` 제거 → 기기마다 자기 스레드. 사용자 확인: 얼추 빨라짐 | 빌드트리 원본 d5067902… (~/fw/secinput/orig.jar) | - |
| 12-04 | secinputdev-service.jar ② HAL 잠금 제거 (sha 37f40acc…) | 지문 확인 2회째 인식 안 됨: fod_enable 터치 명령이 S펜 명령의 잠금(SysinputHAL_V1_3.setProperty monitor-enter)에 1.5~2초 막힘. 잠금 nop 처리. ※ 효과 제한적: 벤더 sysinput HAL 자체가 명령을 하나씩 처리해 여전히 S펜 명령 끝날 때까지 대기 | ①번 jar (~/fw/secinput/new.jar) | - |
| 12-04 | S펜 원인 분석(수정 없음) | 근본 원인: 에어커맨드가 펜 BLE 연결 실패 → 재시도 무한 반복, 시도마다 충전 명령(BLE_CHARGING 5/3/4, 각 1.7초)을 연달아 보냄 → 터치/지문/AOD 명령까지 지연. 실패 형태: ⓐ 연결 후 배터리 알림 쓰기 GATT 133 + 끊김(reason 22) 후 페어링 풀림 ⓑ 백그라운드 연결 15초 TIMEOUT 3회 후 포기 | - | - |
| 12-04 | secinputdev-service.jar ③ S펜 충전 명령 4·5 건너뛰기 (sha 9e523b57…) | S펜 연결 후 12초마다 끊김→페어링 풀림→무한 재연결: 연결 직후 에어커맨드(S26 sticky 방식)가 충전 '멈춤(5)'→'시작(3)'→'유지(4)'를 보내는데, '5'가 적용되면 Note20 펜이 스스로 재부팅(링크 타임아웃 0x08, 이후 저장된 키로 재연결 시 reason 22). 순정 Note20은 연결 후 5 없이 3→4만 보냄. Spen.setProperty 앞에 SPEN_BLE_CHARGING 값 "4"/"5"면 실행 안 하고 성공 반환(로그 spen_skip_ble4). 결과: 연결 후 2분 30초 이상 유지 확인. ※ 4만 막은 실험(d171a272…)은 효과 없었음. ※ 충전 멈춤을 안 보내므로 펜 충전은 '시작(3)' 명령의 기본 동작에 맡김 | ②번 jar (37f40acc…) | - |
| 12-04 | S펜 재끊김 원인 분석: 블루투스 UART 손상 | ③ 적용 후에도 몇 분 뒤 끊김. 로그: 블루투스 HAL `Unimplemented packet type`/`Invalid Packet Length`, 스택 `Unknown EventCode(0x7e/0x7f)`, `Dropping invalid packet` 약 1분마다 반복 → 연결/끊김 이벤트 유실 → 스택은 연결됐다고 믿는 유령 링크(`Device already connected`, HCI Disconnect에 칩이 0x12 응답) → 재연결 시 GATT 10초 TIMEOUT 반복. TWRP의 last_kmsg로 확인: 손상 시각 7건이 모두 bluesleep의 `hostwake line change → hsuart_power on`(UART 절전 해제) 순간과 일치. 순정 커널은 `msm_geni_serial.c`(수동 RFR 흐름제어·power_on/off 포함), 현재 커스텀 커널(4.19.331 nothing)은 `msm_sec_geni_serial.c` 사용 → UART 꺼진 동안 칩 송신을 막지 못하는 것으로 추정. 근본 수정은 커널(boot) 쪽 | - | - |
| 12-04 | /system/etc/init/c1q_bt_nolpm.rc 시도 → 즉시 원복 | lpm 노드를 읽기 전용으로 만들어 UART 절전을 막으려 했으나, 칩이 잠든 채 깨어나지 못해 블루투스 RESET 타임아웃으로 스택이 15초마다 재시작. 파일 삭제로 원복(현재 없음) | 파일 삭제 | - |
| 12-04 | secinputdev-service.jar ④ "5"만 건너뛰기(4 허용) (sha 6f99dfbf…) 시도 → ③으로 원복 | 커널 wacom 기준 3=충전 START, 4=KEEP_ON, 5=KEEP_OFF, 2=RESET. 순정처럼 3→4가 나가게 했으나 '4' 후 8.5초 만에 펜 응답 중단(Reason=8) → 재연결 시 Reason=22 반복. ③ 때는 14:14~14:20 펜 뽑기/꽂기 포함 6분 이상 유지됐고 그때 끊김은 에어액션 스위치 OFF 때문이었음 → ③(9e523b57…)이 더 나아 재설치. 참고: 커널 wacom 충전 코드 문자열은 순정/커스텀 동일. adb 끊김은 잠금 해제 시 USB 모드 변경(none→mtp,adb)으로 adbd 재시작. 블루투스 스택도 14:51 LE_ADV_FILTER 응답 유실(HCI 타임아웃)로 자체 재시작 — UART 손상 영향 | ③ jar 재설치 | - |
| 12-04 | 커널(boot) 백업 | TWRP에서 boot·dtbo 덤프 → 바탕화면 `c1q_kernel_backup_20261204\boot_bak.img`(sha 459c8435…), `dtbo_bak.img`(e31cfc3d…) | - | - |
| 12-04 | 커널 원인 확정 | 현재 커널 = GitHub ssch71/not_samsung.sm8250-4.19 OneUI9 브랜치 ea4b69e1 릴리스(boot-c1q-20261129-020434). 순정 커널 내장 설정과 비교: 순정은 `CONFIG_MSM_BT_POWER` 꺼짐(Broadcom BT), 커스텀은 kona-perf_defconfig에서 켜짐 → SEC UART 드라이버가 Qualcomm BT 방식으로 RFR 흐름제어 처리. 소스 수정: `arch/arm64/configs/vendor/samsung/c1q.config`에 `# CONFIG_MSM_BT_POWER is not set`, `# CONFIG_BTFM_SLIM is not set`, `# CONFIG_BT_SLIM_QCA6390 is not set` 추가(순정과 동일, BTFM은 BT_POWER 함수에 의존해 같이 꺼야 링크됨). 빌드 위치 `~/kernel/sm8250` (UN1CA9 트리 아님) | - | - |
| 12-04 | 1차 커널 플래시 → 부팅 실패 → 원복 | clang 21(Ubuntu 26.04 기본)로 빌드한 커널을 백업 boot에 커널만 교체(sha 07ace57c…)해 기록 → 부팅 0.2초 이전에 멈춰 부트로더가 boot를 10회 이상 재로드, 커널 로그 없음. 원인 추정: 릴리스는 clang 18.1.3으로 빌드됨(컴파일러 차이). TWRP에서 boot_bak.img 다시 기록(해시 일치) → 정상 부팅 확인. clang 18(18.1.8)로 재빌드 진행 | boot_bak.img | - |
| 12-04 | bg-dexopt 완료 결과 | 작업 정상 종료. AOD서비스·런처·생체인식 설정 → speed-profile 컴파일됨, SystemUI는 speed. 전체: speed-profile 104 / speed 1 / verify 288(사용 기록 없는 앱이라 정상) / unknown 2 | - | - |
| 12-04 | /system/lib64/libstagefright.so (5f84846b… → 51ca5fd3…) | 슈퍼 스테디 녹화 시 카메라 멈춤: mediaserver가 ACodec::reconfigEncoder4OtherApps에서 `__fread_chk`(버퍼 255바이트에 512 읽기) FORTIFY abort. 0xf2234 `mov w2,#0x200`→`mov w2,#0xfe` (`02408052`→`c21f8052`). 32비트 /system/lib는 미수정 | 바탕화면 백업 `libstagefright_orig.so` | - |
| 12-04 | /system/lib64/libsecimaging_pdk.camera.samsung.so (9cb7fd38… → 399ca922…) | 듀얼 레코딩·음식 모드 튕김(SIGSEGV pc 0, libcamera_effect_processor_jni): 폰의 파일이 a73xqxx 프리빌트(구형)라 안드로이드 17 libandroid_runtime에 없는 `SurfaceTexture_getProducer`를 찾다 로드 실패. S26 순정 파일로 교체(의존 라이브러리 모두 존재 확인) → 듀얼 레코딩 정상(사용자 확인) | 바탕화면 백업 `libsecimaging_pdk_a73_orig.so` | - |
| 12-04 | /system/lib64/libFoodDetector.camera.samsung.so 추가 (sha 17f115b0…) + /system/etc/public.libraries-camera.samsung.txt 끝에 한 줄 추가 | 음식 모드 튕김: `libFoodDetector.camera.samsung.so` not found → InvalidOperationException. S26엔 없는 파일이라 노트20 순정(N981N)에서 가져옴. 필요한 심볼(libOpenCv 등) 폰에 모두 있음 확인 → 음식 모드 사진 촬영 정상(사용자 확인) | 바탕화면 백업 `public.libraries-camera.samsung_orig.txt` (FoodDetector는 새 파일이라 지우면 원복) | - |
| 12-04 | /system/priv-app/SamsungGallery2018/SamsungGallery2018.apk (a1e1baba… 15.9.01.10 → 06b8a66a… 16.0.00.40) | 갤러리 실행 시 튕김: `no such column: A.cloud_thumb_path`. 빌드의 miracle 모드가 m3qksx 프리빌트 갤러리(15.9)를 넣었는데, S26(S942U1) SecMediaProvider 17.1.19는 클라우드 열을 별도 cloud 테이블로 옮김 → 구버전 쿼리 실패. S942U1 순정 갤러리로 교체(privapp 권한 xml 두 버전 동일 확인). system 여유 15.6MB라 빠듯하게 들어감(+9.9MB). ※교체 후 패키지 캐시 때문에 구버전으로 인식 → TWRP에서 폴더 `touch`로 갱신 → 16.0 인식. speed-profile 컴파일, 실행 후 크래시 0건 | 바탕화면 백업 `SamsungGallery2018_m3q_orig.apk` | - |
| 12-04 | /system/lib64/libmediasndk.so (b9bf1c64… → 4f8d7eba…), libmediasndk.mediacore.samsung.so (b90082fd… → 44d8b0cd…) | 갤러리 사용 중 튕김(빈도 감소 후 잔존): SemMediaPlayer 초기화 시 UnsatisfiedLinkError — m3qksx 프리빌트 libmediasndk가 S26 libgui에 없는 구형 `Surface(sp<IGBP>, bool, sp<IBinder>)` 생성자 요구. S942U1 순정으로 교체(모든 심볼 폰에서 해결 확인). ※ miracle 묶음 검사 결과 libveframework.videoeditor.samsung.so(m3q)도 폰에 없는 libimagecodec.media.quram.so·libagifcodec.media.quram.so 필요로 로드 불가 — S942U1 순정도 같은 파일 필요해 미수정(영상 편집 문제 시 확인) | 바탕화면 백업 `libmediasndk_m3q_orig.so`, `libmediasndk.mediacore.samsung_m3q_orig.so` | - |
| 12-05 | /system/lib64/libveframework.videoeditor.samsung.so (902f55fb… → ac0d4ca2…) + 새 파일 /system/lib64/libvesf.so (e45ca93b…, 2.6KB) | 갤러리 여전히 튕김: VEMediaPlayer가 m3q libveframework 로드 시 구형 Surface 생성자 없음(UnsatisfiedLinkError). ※quram 코덱은 apex(com.samsung.android.media.imagecodec.system)에 있어 문제 아님(앞 기록 정정). S942U1 순정(12.8MB+libsbs 등 ≈8MB 추가)은 system 여유 5.8MB라 불가 → 대안: ① 직접 만든 shim `libvesf.so`(어셈블리, 원본 `~/fw/msndk/shim/shim.S`): 구형 `Surface(sp<IGBP>,bool,sp<IBinder>)`를 새 생성자에 std::nullopt SurfaceConfig(0으로 채운 0x50바이트, x4 간접 전달 — 순정 libmediasndk 호출부와 동일 방식)로 넘김 ② m3q libveframework의 DT_NEEDED `libsync.so`→`libvesf.so`(같은 길이, shim이 libsync·libgui를 NEEDED로 가짐) ③ Surface 할당 크기 0x3a8a6c·0x3a8bdc `mov w0,#0x4a0`→`#0x528`(새 Surface 크기, `00948052`→`00a58052`) | 바탕화면 백업 `libveframework_m3q_orig.so` (libvesf.so는 새 파일이라 삭제하면 원복) | - |
| 12-05 | 위 shim 방식 폐기 → S942U1 순정 libveframework.videoeditor.samsung.so (90a1128d…, 12.8MB), libsbs.so (2722544B m3q → 1398384B 순정 73919f27…), libmultisourceseparator.so (순정 7910833…) 설치, /system/lib64/libvesf.so 삭제 | shim으로 로드는 성공했으나 갤러리 16.0의 vekit가 `SMediaExtractor.native_init` JNI를 요구 — m3q(구버전) libveframework엔 SMediaExtractor 자체가 없음 → 순정 필수. 순정 libsbs가 1.3MB 작아 공간 확보(작은 것부터 쓰고 큰 것 마지막). 세 파일의 모든 심볼 폰에서 해결 확인. **system 여유 공간 이제 640KB** — 앞으로 크기 늘어나는 교체 불가 | 바탕화면 백업 `libveframework_m3q_orig.so`, `libsbs_m3q_orig.so`, `libmultisourceseparator_m3q_orig.so` | - |

## 임시 디버그 항목 (안정화 후 삭제할 것)
- /system/etc/init/zz_bootdebug.rc (부팅 로그 → /data/local/tmp/bootlog.txt*)
- /data/misc/adb/adb_keys
- /data/local/tmp/vendor_backup.img (vendor 안정 확인 후)
- WSL 임시 sudoers: /etc/sudoers.d/99-un1ca-build-temp (삭제 전 사용자에게 알림)

※ 주의: TWRP에서 /sdcard 파일을 읽으면 내용이 깨져 나옴(해시 불일치). 폰에 넣을 파일은 반드시 TWRP 상태에서 `adb push … /tmp/`로 넣고 거기서 복사할 것.

## 12-04 원인 분석 요약
- 로그: power_off_reset_reason에 07:13~08:23 `rescueparty_by_bootchecker` 재부팅 반복.
- 충돌 기록(tombstone): system_server 1회(AOD NoSuchMethodError), kgclient 31회(SELinux setcontext 실패).
- 남은 확인: 다른 패치 전체를 연결 검사 → 시스템 전체를 죽일 누락은 없음.
  SecSettings의 UN1CA 설정 메뉴 2곳(Utils.buildSummaryString, SecDeviceInfoUtils.getDefaultDeviceName)은 해당 메뉴를 열 때만 설정 앱이 꺼질 수 있음 → 추후 확인.

### 12-04 clang 18 커널 성공 + S펜 끊김 원인(충전 시작 명령) 수정
- 커널: c1q.config에 MSM_BT_POWER/BTFM_SLIM/BT_SLIM_QCA6390 끔, clang 18.1.8로 빌드(~/kernel/sm8250 out/c1q18) → `Desktop\c1q_kernel_backup_20261204\boot_new_clang18.img`(sha 2e3d5c87…) TWRP로 boot에 dd → 정상 부팅. 블루투스 데이터 깨짐 로그 0건.
  - 되돌리기: TWRP에서 `boot_bak.img`(sha 459c8435…)를 boot에 dd.
- 남은 끊김 원인: 연결될 때마다 에어커맨드가 충전 "시작(3)"을 보냄 → 시작 신호가 연결된 펜을 리셋 → 연결 시간초과(reason 8) → 펜이 키를 잃음(KEY_MISSING) → 재페어링 → 또 "시작(3)" → 반복.
- 수정: /system/framework/secinputdev-service.jar = new6.jar (sha 33bc1850…). 4/5는 계속 건너뛰고, 3(시작)은 30분에 한 번만 통과(2=리셋도 시각 기록). 에어커맨드 앱은 건드리지 않음.
  - 되돌리기: 이전 ③ = ~/fw/secinput/new4.jar (sha 9e523b57…), 원본 = ~/fw/secinput/orig.jar. TWRP에서 inst_si.sh로 설치.

### 12-04 루빈(맞춤 서비스) 반복 충돌 수정
- 증상: com.samsung.android.rubin.app이 부팅 후 6분에 20번 SIGSEGV (Runestone[ODM] 스레드, libtensorflowlite_jni.so createInterpreter에서 null).
- 원인: UN1CA Miracle 모드가 m3qksx의 RubinVersion38을 넣었는데, 38 APK에는 TFLite JNI 부품이 없어 시스템 /system/lib64/libtensorflowlite_jni.so(TFLite 2.19.0, S942U1)를 빌려 씀. 루빈 쪽 자바 TFLite는 2.15 → 버전 불일치로 충돌. (S26 원래 RubinVersion39는 2.15.1 JNI를 APK에 자체 포함, 하지만 같은 패키지라 "중복"으로 무시됨)
- 수정: APK는 그대로 두고 /system/priv-app/RubinVersion38/lib/arm64/libtensorflowlite_jni.so 추가 = RubinVersion39.apk 안의 2.15.1 부품 (sha 1d83d54a…), root:root 644, system_file. 앱 전용 폴더라 다른 앱이 쓰는 시스템 2.19 부품은 그대로.
- 되돌리기: TWRP에서 /system/priv-app/RubinVersion38/lib 폴더 삭제.
- 경고창 "기기 내부에 문제가 발생했습니다": 원인은 VINTF 불일치(VNDK 30 미지원 + 커널 4.19 < 5.10 요구). 포팅 구조상 원래 있던 것, 기능 영향 없음. 수정 안 함.

### 12-04 "기기 내부에 문제가 발생했습니다" 부팅 경고창 제거
- 원인: 부팅 시 Build.isBuildConsistent() → VINTF 검사 실패(VNDK 30 미지원 + 커널 4.19 < 5.10 요구) → "Vendor interface is incompatible, error=1" → ActivityTaskManager가 경고창 표시. 포팅 구조상 항상 불일치, 기능 영향 없음.
- 수정: /system/framework/services.jar (sha d46bccfb…) — `ActivityManagerService$$ExternalSyntheticLambda12` 안의 `invoke-static Build;->isBuildConsistent()Z` + `move-result v2`를 `const/4 v2, 0x1`로 교체 (이 검사 호출은 services.jar에 이 한 곳뿐). classes.dex만 교체. 사용자 확인: 경고창 안 뜸.
- 원본 백업: `Desktop\c1q_kernel_backup_20261204\services_orig.jar` (sha 7cdafe6f…), WSL ~/fw/services/orig.jar.
- 되돌리기: TWRP에서 원본을 /system/framework/services.jar에 덮어쓰기 (root:root 644, system_file). 컴파일 캐시는 /data/misc/apexdata/com.android.art(odrefresh)가 다시 만듦.
- 참고: 설치 후 adb reboot 때 TWRP로 다시 들어감(알려진 현상) → `twrp reboot system`으로 정상 부팅.

### 12-04 "서비스 공급자 업데이트" 매 부팅 반복 수정
- 증상: 부팅마다 "서비스 공급자 업데이트" 창(CIDManager ActivationDialogActivity), "다시 시작" 눌러도 아무 변화 없음.
- 원인: CIDManager가 통신사 활성화 ID(KTC)를 삼성 VaultKeeper에 저장/읽기 → S26 시스템과 Note20 벤더(HIDL vaultkeeper 2.0, ro.security.vaultkeeper.feature=0) 불일치로 `vk read failed null`, `VaultKeeper not support(0)` → 매번 "미활성(501)"으로 판단. UN1CA의 수정 패치(platform/sm8250/patches/cid_activation, VaultKeeper 대신 앱 SharedPreferences 사용)는 S26판 CIDManager와 줄 위치가 달라 빌드 때 "patch does not apply, skipped"로 빠졌음.
- 수정: 같은 패치를 폰의 CIDManager 6.1.08 코드에 맞게 옮김 (a0/a.smali read, a5/d.smali write·ro.boot.activatedid, ActivationReportService, ActivationJobService finishRetry, io/mesalabs/unica/CidActivationUtils 추가) → aosp_platform 키로 서명(원본과 같은 키) → /system/priv-app/CIDManager/CIDManager.apk (sha 9962130b…).
- 결과: "다시 시작" 누르면 실제 재부팅 → 이후 `Device activated to KTC`, persist.sys.singlesku_activate=finished, activation_result=200, 창 0회, 충돌 0건. 사용자 확인: 안 뜸.
- 원본 백업: `Desktop\c1q_kernel_backup_20261204\CIDManager_orig.apk` (sha 02a8191d…). 되돌리기: TWRP에서 원본 덮어쓰기.
- 초기화 후: 활성화 기록이 /data에 있어서 초기화하면 처음에 창이 한 번 다시 뜸 → "다시 시작" 한 번 누르면 끝 (패치는 /system이라 유지).

### 12-04 "공지사항 - 이 버전은 베타 소프트웨어입니다" 창 제거
- 원인: S26 베타 펌웨어에 들어 있던 삼성 베타 프로그램 앱 com.samsung.galaxybetaservice(/system/priv-app/GalaxyBetaService, 29KB)가 설정 화면 위에 시스템 알림창(SYSTEM_ALERT_WINDOW)으로 표시.
- 수정: TWRP에서 /system/priv-app/GalaxyBetaService 폴더 삭제.
- 결과: 재부팅 후 패키지 없음, 충돌 0건. 사용자 확인: 공지 안 뜸.
- 원본 백업: `Desktop\c1q_kernel_backup_20261204\GalaxyBetaService.apk`. 되돌리기: TWRP에서 폴더 다시 만들고 apk 넣기 (root:root, 폴더 755, apk 644, system_file).

### 12-04 "등록된 지문 확인하기"가 한 번만 인식되던 버그 수정
- 증상: 설정 → 지문 → 등록된 지문 확인하기에서 한 번 인식되면 끝. 다시 하려면 창을 나갔다 들어와야 함. 원래는 계속 인식하며 몇 번 지문인지 알려줌.
- 원인: 설정 앱은 "계속 확인" 플래그(1)로 확인창을 띄우고, 삼성 생체인식 UI(BSS, BiometricSetting)는 손가락을 뗀 신호(10004)를 받아야 다시 인식을 시작함. 그런데 S26 기증 services.jar에는 `SemBiometricFeature.FEATURE_JDM_HAL`이 항상 참(1)으로 박혀 있음 → 지문 서비스가 "손 뗄 때까지 기다리기(mShouldWaitFingerLeave)"를 켜지 않고 성공 즉시 종료함. 반면 BSS는 이 폰에서 JDM을 거짓으로 계산해 손 떼는 신호만 기다림 → 서로 엇갈려 멈춤. (지문 클라이언트 생성 시 확인창 정보 조회도 이 포팅에서 null로 옴.)
- 수정: /system/framework/services.jar (sha 4e835f55…) — `SemFingerprintAuthenticationClient.handleLifecycleAfterAuth`에서, 인증 성공 + BiometricPrompt + 소유자 com.android.settings면 손 뗄 때까지 기다리게 함 (로그 "c1q: settings prompt, wait finger leave"). JDM 값 자체는 건드리지 않음. 앞서 넣은 부팅 경고 패치(isBuildConsistent)도 그대로 포함.
- 결과: 재부팅 후 충돌 0건. 사용자 확인: 계속 인식됨, 잠금화면 지문·얼굴 인식 정상.
- 되돌리기: 직전 services.jar = ~/fw/services/new.jar (sha d46bccfb…, 부팅 경고 패치만), 원본 = `Desktop\c1q_kernel_backup_20261204\services_orig.jar`. TWRP에서 inst_svc.sh로 설치.

### 12-04 작업용 임시 파일 정리 (사용자 요청 "옮기고 지워")
- vendor 백업 이미지 /data/local/tmp/vendor_backup.img (1.13GB, sha 259eb314…) → PC `Desktop\c1q_kernel_backup_20261204\vendor_backup.img`로 옮김, sha 일치 확인 후 폰에서 삭제.
- /data/local/tmp 전부 삭제 (부팅 로그 bootlog.txt*, 분석 로그·스크립트) → 약 1.1GB 확보.
- TWRP에서 /system/etc/init/zz_bootdebug.rc 삭제 (부팅마다 logcat을 /data/local/tmp/bootlog.txt로 기록하던 임시 디버그 서비스).
- 결과: 재부팅 정상, bootlog 다시 안 생김, 충돌 0건.
- 그대로 둔 것: /data/misc/adb/adb_keys (작업 계속 위해, 초기화하면 지워짐), PC WSL /etc/sudoers.d/99-un1ca-build-temp.
- 되돌리기(디버그 로그가 다시 필요할 때): 위 rc 내용을 /system/etc/init/zz_bootdebug.rc로 다시 넣기 (root:root 644, system_file).

### 12-04 전체 기능 점검 결과
- 정상: 와이파이(연결), 블루투스·S펜, NFC, GPS, 카메라 장치 인식, 센서 40개, 오디오 출력 장치, 지문·얼굴, 진동, 배터리·충전, USB, SELinux Enforcing, 부팅 검증 green. 점검 시점 부팅 이후 충돌·서비스 재시작·avc 거부 0건.
- 남은 항목: SIM 없음(미삽입 상태라 통화·문자·데이터 미확인), sscrpcd(센서 DSP 데몬)가 몇 초마다 재시작(센서는 동작), /data 암호화 꺼짐(ro.crypto.state=unsupported), 화면 60Hz(노트20 일반 모델 원래 사양), 초기설정 앱 "Invalid resource ID" 로그 반복(화면 영향 없음).
- 직접 사용 확인 필요: 카메라 촬영, 스피커·마이크, 통화(SIM), 삼성페이, DeX.

### 12-04 삼성 멤버스 "도움 받기" 누르면 꺼지는 문제 수정
- 원인: 멤버스가 Settings.Global `multisound_state`(여러 기기 소리 출력)를 getInt로 읽음 → 이 포팅에는 값이 없어 SettingNotFoundException으로 앱 종료.
- 수정(초기화해도 유지): /system/etc/c1q_settings_fix.sh + /system/etc/init/c1q_settings_fix.rc 추가 (root:root 644, system_file). 부팅 완료(sys.boot_completed=1) 시 shell 권한으로 실행, 값이 없을 때만 `settings put global multisound_state 0` (있으면 그대로 둠). 멤버스 앱은 수정 안 함.
- 검증: 값을 지우고 재부팅 → 자동으로 0 생성, 서비스 정상 종료(oneshot), 충돌 0건. 사용자 확인: 도움 받기 안 꺼짐.
- 되돌리기: TWRP에서 위 두 파일 삭제.

### 12-05 동영상 편집 "오디오 분석 중 오류"(오디오 지우개) 수정 시도
- 증상: 갤러리는 안 꺼짐. 동영상 편집 > 오디오 지우개 분석이 0.2초 만에 결과 없이 끝나 "이 동영상에서는 오디오를 지울 수 없어요" 표시.
- 원인 추정: 소리 분리 AI 모델 /system/etc/mss_v0.23.0_VMWO_2_fp32.sorione가 m3q 것(20962100 B, 296a64f9…)이라 지금 넣어 둔 S26 원본 libmultisourceseparator/libsbs와 안 맞음. fastScanner.tflite, audio_ae_intervals.conf는 이미 S26 원본과 같음.
- 수정: S942U1 원본(19109592 B, d2a6d1ec…)으로 교체 (root:root 644, system_file). system 여유 공간 약 2.4MB로 늘어남.
- 백업: c1q_kernel_backup_20261204\mss_v0.23.0_VMWO_2_fp32_m3q_orig.sorione
- 되돌리기: TWRP에서 백업 파일을 같은 경로에 다시 덮어쓰기.
- /data/local/tmp 임시 파일(live.txt, bat1·cam1·sr1·sr2·wc*.txt) 삭제.

### 12-05 Studio(동영상 편집) 앱 S26 원본으로 교체
- 원인: Studio 앱은 m3q 7.5.01.25(엔진 ve_kit 4.0.14 기준)인데 영상 엔진 libveframework는 S26 4.1.x로 바뀐 상태 → 버전 불일치 경고 반복, 화면 끊김 18.5%(갤러리 6.8%). 폰 전체 CPU 사용은 1.6%로 정상(부하 지수 5~9는 대기 상태 커널 작업 4개 때문, 영향 없음).
- 공간 확보: /system/lib64/libtensorflowlite_gpu_delegate.so m3q(11286776 B, b87632d7…) → S942U1 원본(5531696 B, e76ff4d0…). 사용하는 libsbs·libmultisourceseparator(.audio.samsung) 모두 이미 S26 원본이라 심볼 전부 맞음 확인.
- 교체: /system/app/VideoEditorLite_Dream_N/VideoEditorLite_Dream_N.apk m3q(52051841 B, cb3de835…) → S942U1 원본 7.6.00.44(56172172 B, e6b604e2…). 폴더 touch, 권한 파일은 원본과 동일 확인. 부팅 후 speed-profile 컴파일.
- system 여유 공간: 약 3.5MB.
- 백업: c1q_kernel_backup_20261204\VideoEditorLite_Dream_N_m3q_orig.apk, libtensorflowlite_gpu_delegate_m3q_orig.so
- 되돌리기: TWRP에서 Studio apk 먼저 백업본으로 되돌린 뒤(공간 확보 순서 주의) 라이브러리 되돌리기. 단 m3q 라이브러리가 더 커서 공간 부족할 수 있음.

### 12-05 전체 앱 최고 수준 컴파일 + 초기화 후에도 유지 설정
- `cmd package compile -m speed -f -a` 실행: 515개 전부 Success (실패 0). 결과는 /data에 저장되므로 초기화하면 지워짐.
- 유지 설정(TWRP): /system/build.prop 에서 pm.dexopt.install, install-bulk, bg-dexopt, ab-ota 를 speed-profile → speed 로 변경 (root:root 600, system_file). 부팅 후 getprop으로 4개 모두 speed 확인, 충돌 0건.
- 효과: 초기화 뒤에도 앱 설치·쉬는 시간(충전+화면 꺼짐) 컴파일이 최고 수준으로 다시 이뤄짐. 초기화 직후에는 다시 컴파일될 때까지 잠시 느릴 수 있음. first-boot/post-boot 은 verify 그대로 둠(첫 부팅이 너무 길어지는 것 방지).
- 백업: c1q_kernel_backup_20261204\build.prop_before_dexopt
- 되돌리기: TWRP에서 백업 build.prop 을 /system/build.prop 에 덮어쓰기(권한 600 유지).

### 12-05 설정 > NFC 화면 꺼짐 수정
- 원인: SecSettings(S26)에 NFC 안테나 위치 27이 박혀 있고, 폰의 ro.vendor.nfc.info.antpos=1과 달라 IllegalArgumentException으로 설정 앱 종료. (UN1CA nfc 패치는 const-string만 찾아서 const/16 0x1b 형태를 놓침)
- 수정: /system/priv-app/SecSettings/SecSettings.apk 의 classes4.dex만 교체 — NfcAntennaGuideDialog.onCreate `const/16 v2, 0x1b`→`0x1`, NfcSettings.populateViewForOrientation `const/16 v8, 0x1b`→`0x1`. dex는 무압축(Stored) 유지, zipalign 후 UN1CA aosp_platform 키로 서명(원래도 같은 AOSP 테스트 인증서). 74405974 B → 74210721 B (603ed9a1…). 폴더 touch, 부팅 후 speed 컴파일.
- 검증: 부팅 후 NFC 설정 화면 열어도 충돌 0건.
- 백업: c1q_kernel_backup_20261204\SecSettings_before_nfcfix.apk / 되돌리기: TWRP에서 백업본 덮어쓰기.
- 남은 것: 통신사(KT) 메뉴 일부(KT 투폰 = KT 앱 없음, 링투유 = 웹 링크인데 브라우저 없음), AI 이용약관(브라우저 없음 추정)은 아직 미수정.

### 12-05 KernelSU Next 관리 앱 (루팅) 진행 중
- 확인: 현재 커널(boot_new_clang18, 4.19.331 12-04 15:37 빌드)에 KernelSU Next 내장(/sys/module/kernelsu 존재). 커널 값: KSU_VERSION 33317(태그 v3.4.0로 찍히나 실제 코드는 공식 v3.4.2+44 커밋 + 4.19/SUSFS 수정, 33317은 포크의 오래된 dev 분기 기준 계산값), 허용 서명 0x3e6:79e59011…(공식) / 0x338:f26471a2…(pershoot), 패키지명 고정 없음, SuSFS v2.4.0.
- 공식 v3.4.2 관리 앱(KernelSU_Next_v3.4.2_33355-release.apk, sha256 774a5511… GitHub digest 일치, 서명 0x3e6:79e59011… 일치) adb install → 커널이 관리 앱으로 인식("작동 중", Hook Hybrid). 단 "Manager 버전 5가 너무 낮음, 6 이상 필요" 경고 — 커널 UAPI 6은 공식 dev v3.4.2-36(10-17, 16be0f72 module preinit)부터, 정식 릴리스 없음.
- 관리 앱은 /data 설치라 초기화하면 지워짐(커널 쪽 루팅은 유지). 원본 APK: WSL ~/fw/ksuapk/.
- 해결(12-05 11:4x): 커널의 KernelSU Next가 알리는 규격(UAPI)만 6→5로 변경. ~/kernel/sm8250/KernelSU-Next/uapi/supercall.h `KERNEL_SU_UAPI_VERSION = 5` (커밋 안 한 작업 트리 수정). 6은 5에 KSU_IOCTL_LOOKUP_SYMBOLS + KSU_GET_INFO_FLAG_PREINIT만 추가한 것이라 v3.4.2 앱이 쓰는 명령·구조는 동일.
- clang 18로 out/c1q18 증분 빌드(#2 Sat Dec 5 11:40:39 KST) → boot_bak.img의 커널만 교체(재포장 동일성 확인) → `Desktop\c1q_kernel_backup_20261204\boot_ksu_uapi5.img` (sha256 75c9a993…) TWRP에서 /dev/block/by-name/boot(sda23)에 dd, 기록 후 해시 일치.
- 결과: 부팅 정상, 충돌 0건. 관리 앱 v3.4.2 화면 "작동 중", 커널 v3.4.0 (33317-5), Manager v3.4.2 (33355-5) — 규격 경고 사라짐, 슈퍼유저/모듈 메뉴 활성. SuSFS v2.4.0 지원. adb shell 에는 su 권한 안 줌(기본값 유지).
- 되돌리기: TWRP에서 boot_new_clang18.img(이전 커널)를 boot에 dd.
- 버전 표시 수정(12-05 11:45): 빌드 시 `KSU_GIT_VERSION=3399 KSU_GIT_TAG=v3.4.2`(공식 저장소 기준 merge-base v3.4.2-44 의 값)을 make 인자로 넘겨 재빌드(#3 Sat Dec 5 11:45:13 KST) → `boot_ksu_v342.img` (sha256 5c29b4fe…) TWRP dd, 해시 일치. 관리 앱 표시: 커널 v3.4.2 (33399-5) / Manager v3.4.2 (33355-5), 작동 중, 충돌 0건. ※ 다음에 커널 빌드할 때도 이 두 인자를 꼭 넘길 것(안 넘기면 다시 v3.4.0/33317로 표시).
- 되돌리기: TWRP에서 boot_ksu_uapi5.img(표시만 v3.4.0) 또는 boot_new_clang18.img(규격 6, 경고 뜸)를 boot에 dd.

## KT 투폰 메뉴 고치기 (2026-12-05)
- 원인: 설정 > 통신사 메뉴의 "KT 투폰" 칸을 누르면 `com.kt.menu.action.KT_TWOPHONE_SETTINGS` 화면을 여는데, 그 화면을 가진 앱(KT 서비스 메뉴)이 폰에 없어서 튕김.
- 수정 1: /system/priv-app/SecSettings/SecSettings.apk, classes3.dex `DomesticSettings`(onCreate 끝)를 고침. 이제 투폰 화면을 열 앱이 없거나 SupportTwoPhone=false 일 때만 칸을 숨김. 앱이 있으면 칸이 정상으로 보임. 결과 apk signed2.apk (sha256 f51bc949…). NFC 수정분(classes4)도 들어 있음. 원본 백업: `SecSettings_before_nfcfix.apk`.
- 수정 2: N981N_KOO 순정에서 KT 서비스 메뉴 앱(`com.kt.olleh.servicemenu`)을 TWRP로 넣음. 이 앱이 TwoPhoneRegActivity/TwoPhoneSetActivity를 가지고 있음.
  - /system/priv-app/KTServiceMenu/KTServiceMenu.apk (3156578 B, sha1 33861e8a…), 폴더 755
  - /system/etc/permissions/privapp-permissions-com.kt.olleh.servicemenu.xml (WRITE_SECURE_SETTINGS, MANAGE_USERS, INTERACT_ACROSS_USERS, READ_PRIVILEGED_PHONE_STATE, REBOOT, START_ACTIVITIES_FROM_BACKGROUND, LOCAL_MAC_ADDRESS)
  - /system/etc/sysconfig/ktservicemenu.xml (절전 예외)
  - /system/etc/sysconfig/ktservicemenu-hiddenapi-package-whitelist.xml
  - 모든 파일 root:root 644, system_file
- 결과: 사용자가 KT 투폰 메뉴가 정상 작동한다고 확인함. /system에 남은 공간은 약 692KB로, 거의 꽉 찼음.
- 되돌리기: TWRP에서 위 폴더와 xml 3개를 지우면 됨. 다시 앱이 없는 상태가 되므로 칸은 자동으로 숨겨짐(튕기지 않음).

## 루트(/system) "자리 없음" 원인과 임시 해제 (2026-12-05)
- 원인: 실제 빈 공간은 389블록(약 1.5MB)인데, ext4 커널이 비상용으로 4096블록(16MB, /sys/fs/ext4/dm-0/reserved_clusters)을 잡아 둠. 빈 공간이 비상용보다 작아서 루트 권한으로도 새 파일 쓰기가 거부됨. 켜진 상태에서는 / 가 ro로 붙어 있기도 함. TWRP에서는 이 제한 없이 써짐.
- 임시 해제(재부팅하면 원래대로 돌아감, 시스템 파일은 바꾸지 않음): su로 `echo 0 > /sys/fs/ext4/dm-0/reserved_clusters`, `blockdev --setrw /dev/block/dm-0`, `mount -o remount,rw /` 실행. 600KB 쓰기 테스트 성공 후 테스트 파일 삭제함. 남은 공간 1556KB 그대로.
- 주의: 1.5MB를 꽉 채우면 파일 정보(메타데이터)를 쓸 자리까지 모자라 파일이 깨질 수 있음. 1MB 이하만 넣을 것.

## UN1CA 설정 "기기 이름" 튕김 수정 (2026-12-05)
- 원인: UN1CA 설정 화면의 기기 이름 항목(io.mesalabs.unica.settings.DeviceNamePreferenceController.getSummary)이 설정 앱에 없는 함수 `SecDeviceInfoUtils.getDefaultDeviceName(Context)`를 불러서 NoSuchMethodError가 나고 설정 앱이 꺼짐.
- 수정: SecSettings.apk의 classes4.dex에서 getSummary를 바꿈. 이제 `Settings.Global device_name`을 읽고, 값이 없으면 Build.MODEL을 보여 줌. 결과 apk signed3.apk (sha256 8b7673f6…).
- 결과: UN1CA 설정 화면이 정상으로 열리고 "기기 이름: 짱아의 Note20 5G"가 표시됨. 충돌 없음.

## UN1CA 설정 > 추가 설정에 "CSC 변경" 메뉴 추가 (2026-12-05)
- 동작:
  - /optics/configs/carriers 와 /optics/configs/carriers/single 아래의 3글자 폴더를 실제로 읽어서 목록을 만듦. 지금 폰에서는 KOO, KTC, LUC, SKC, WWD.
  - 목록에서 하나를 고르면 확인 창이 뜨고, "변경"을 누르면 /efs/imei/mps_code.dat 에 그 코드를 쓴 뒤 재부팅함.
  - 메뉴 요약에는 현재 CSC(ro.csc.sales_code)를 보여 줌.
- 방식은 Samsung CIDManager(Preconfig)와 같은 파일(mps_code.dat)을 씀. 권한도 확인함: 설정 앱은 system_app이고, SELinux상 imei_efs_file 쓰기가 허용되며, 파일 소유가 radio:system 775라서 system 그룹이 쓸 수 있음. 데이터 초기화는 하지 않음.
- 수정 파일: SecSettings.apk의 classes4.dex
  - io/mesalabs/unica/settings/extra/ExtraSettingsFragment 에 onCreatePreferences 추가
  - 새 클래스 io/mesalabs/unica/settings/extra/CscChanger
  - 결과 apk signed4.apk (sha256 ffa91299…, 74214817 B). TWRP로 설치하고 해시 일치 확인, 설정 앱 speed 컴파일까지 함. /system 남은 공간 1828KB.
- 백업: c1q_kernel_backup_20261204\SecSettings_before_csc.apk (= signed3, 기기 이름 수정까지 들어간 것)
- 되돌리기: TWRP에서 백업 apk를 /system/priv-app/SecSettings/SecSettings.apk 에 덮어쓰기 (root:root 644, system_file).
- 참고: 현재 ro.boot.sales_code=KTC 인데 efs mps_code=SKC 라서 지금 CSC는 SKC로 동작 중.
- 따로 발견한 문제(안 고침): UN1CA PIF 사용자 설정에서 파일을 고른 뒤 NoSuchFieldError(ActivityResult.mResultCode)로 설정 앱이 꺼짐.
- 수정(12-05 13:2x, 사용자 요청):
  - "CSC 변경"을 위 FPS 항목과 붙지 않게 별도 PreferenceCategory(c1q_csc_category)에 넣어 칸을 나누고 사이에 여백을 둠.
  - 메뉴 요약 "현재 CSC: …"와 선택 창 제목의 "(현재: …)"는 없애서 제목은 "CSC 선택"만 표시.
  - 결과 apk signed5.apk (sha256 de7ca76c…), TWRP 설치 후 해시 일치, 컴파일까지 함. /system 남은 공간 1832KB. 백업과 되돌리기 방법은 위와 같음(SecSettings_before_csc.apk).

## UN1CA 추가 설정에 "S26 Ultra 위장"(앱별) 추가 (2026-12-05)
- 동작: UN1CA 설정 > 추가 설정에서 별도 칸 "S26 Ultra 위장"을 누르면, 실행 아이콘이 있는 앱 목록이 이름순 체크 목록으로 뜸. 고른 앱만 S26 Ultra 국내판으로 보이게 함. 이 칸은 CSC 변경 칸보다 위에 있음.
- 위장 값: Build.MODEL=SM-S948N, DEVICE=m3q, PRODUCT=m3qksx, BRAND/MANUFACTURER=samsung. 그 앱 안에서 SystemProperties/SemSystemProperties로 ro.product.*.model/.device/.name 을 읽어도 같은 값이 나옴. 지문(FINGERPRINT)은 실제 m3q 값이 없어서 바꾸지 않음. 이 값들은 빌드 트리 prebuilts/samsung/m3qksx(S948NKSS6BZK1)를 근거로 함.
- 저장 방식: 앱마다 `persist.sys.unica.s26.<패키지>=1/0` (system_prop). 설정 앱(system_app)은 쓸 수 있고 일반 앱도 읽을 수 있음(정책 확인함). 저장하면 바뀐 앱은 강제 종료되고, 다시 켜면 적용됨. 기능(코드)은 /system에 있어서 초기화해도 남지만, 고른 앱 목록은 /data에 있어서 초기화하면 지워짐.
- 수정 파일:
  - /system/framework/framework.jar
    - classes6: 새 클래스 io/mesalabs/unica/C1qS26Spoof (setProps / hook / hookSem / prop)
    - classes6: SemSystemProperties.get 이 SamsungPropsHooks 대신 C1qS26Spoof.hookSem 을 거치게 함(위장 대상이 아니면 원래 훅 그대로 호출)
    - classes3: SystemProperties.get 2곳이 KnoxPatchHooks 대신 C1qS26Spoof.hook 을 거치게 함(위장 대상이 아니면 원래 훅 그대로 호출)
    - classes7: Instrumentation 의 newApplication 2곳에서 GamesPropsUtils.setProps 다음에 C1qS26Spoof.setProps 호출
    - zipalign -p 4 함. sha256 ea1d1452…, 56816340 B
  - /system/priv-app/SecSettings/SecSettings.apk (classes4: 새 클래스 S26Picker, ExtraSettingsFragment 에 카테고리 2개 = S26 위장, CSC 변경). signed6.apk (sha256 cfa16f99…)
- 결과: TWRP 설치 후 해시 일치. 부팅 35초, odrefresh가 부트 이미지를 다시 컴파일함. 충돌 0건, VerifyError 없음. /system 남은 공간 1828KB. 폰이 잠겨 있어서 실제 앱에서 위장되는지는 아직 확인 못 함.
- 백업: c1q_kernel_backup_20261204\framework_before_s26spoof.jar, SecSettings_before_s26spoof.apk (= signed5)
- 되돌리기: TWRP에서 두 백업 파일을 각각 /system/framework/framework.jar, /system/priv-app/SecSettings/SecSettings.apk 에 덮어쓰기 (root:root 644, system_file). 고른 앱 설정은 `setprop persist.sys.unica.s26.<패키지> 0` 으로 끔.
- 사용자 확인(12-05): S26 Ultra 위장 메뉴와 CSC 변경 메뉴(칸 분리·순서 포함)가 정상 작동함.
- 12-05 오후: 재부팅 후 다시 임시 해제함(reserved_clusters 0, / rw). 600KB 쓰기 테스트 성공 후 테스트 파일 삭제, 남은 공간 1828KB. 재부팅하면 원래대로 돌아감.

## FotaAgent(com.wssyncmldm, 소프트웨어 업데이트) 강제 설치 (2026-12-05)
- 받은 파일: Quick Share의 FotaAgent.zip 안에 든 FotaAgent.apk (24145889 B, sha256 03d41c52…). 순정 N981N(9.9MB)·S942U1(18.1MB) 어느 쪽과도 다른 수정본이고, 앱 내용 뒤에 다른 데이터가 붙어 있어 APK v3 서명 검사(SHA-256 digest)가 실패함.
- adb install 결과: 처음에는 서명 오류(INSTALL_PARSE_FAILED_NO_CERTIFICATES). ROM 플랫폼 키(aosp_platform)로 다시 서명한 뒤에는 INSTALL_FAILED_REJECTED_BY_BUILDTYPE (sharedUserId=android.uid.system 앱은 /data에 설치 불가).
- 사용자 승인을 받고 "부팅 때 덮어씌우기" 방식으로 설치:
  - /system/priv-app/FotaAgent : 빈 폴더 (root:root 755, system_file)
  - /system/etc/permissions/privapp-permissions-com.wssyncmldm.xml : S942U1 순정 목록 + 앱이 요청하는 모든 권한, 48개 (root:root 644, system_file). ro.control_privapp_permissions=enforce 라서 목록이 빠지면 부팅이 막히는 것을 막기 위함.
  - /data/adb/c1q_fota/FotaAgent.apk : 플랫폼 키로 다시 서명한 파일 (sha256 8d697273…, 16133797 B, system_file 라벨)
  - /data/adb/post-fs-data.d/c1q_fota.sh : KernelSU가 부팅할 때 `mount -o bind /data/adb/c1q_fota /system/priv-app/FotaAgent` 실행
- 결과: 부팅 35초, 충돌 0건. com.wssyncmldm 4.6.20이 /system/priv-app/FotaAgent 에서 SYSTEM·PRIVILEGED 앱으로 잡힘. `cmd package compile -m speed` 는 Failure(dexopt FAILED, 원인 미확인).
- 주의: /data를 쓰기 때문에 초기화하면 앱과 부팅 스크립트가 사라짐(빈 폴더와 권한 파일은 /system에 남는데, 둘 다 무해함). 이 수정본에 시스템 권한을 준 것임(사용자 승인함).
- 되돌리기: `su -c 'rm -rf /data/adb/c1q_fota /data/adb/post-fs-data.d/c1q_fota.sh'` 실행 후 재부팅. 필요하면 TWRP에서 /system/priv-app/FotaAgent 와 위 권한 xml도 지움.
- 12-05 오후: 다시 시스템 쓰기 임시 해제(reserved_clusters 0, / rw), 600KB 쓰기 테스트 성공 후 테스트 파일 삭제, 남은 공간 1820KB.

## 배경화면 앱(wallpaper-res) 삭제와 공간 확보 (2026-12-05)
- 사용자가 /system/priv-app/wallpaper-res/wallpaper-res.apk(208200100 B)를 직접 지움. 처음에는 실행 중인 프로세스들(system_server, systemui, 런처 등)이 파일을 열고 있어서 공간이 바로 돌아오지 않았고, 재부팅한 뒤에 돌아옴. 폴더는 빈 채로 남아 있음.
- 그 뒤 시스템 쓰기를 다시 임시 해제함(reserved_clusters 0, / rw). 남은 공간 205144KB(약 200MB). 재부팅하면 원래대로 돌아감.
- 주의: 기본 배경화면과 배경화면 고르기가 안 될 수 있음. 원본은 빌드 트리 m3qksx 프리빌트나 펌웨어에서 다시 넣을 수 있음.
- 12-05 TWRP: 사용자가 준 바탕화면 wallpaper-res.apk(176392915 B, sha256 650607b3…)를 /system/priv-app/wallpaper-res/wallpaper-res.apk 에 넣음. 기존 apk는 지우고 넣음(기존 것도 같은 크기라 이미 들어가 있던 것으로 보임). root:root 644 system_file, 폴더 755. 해시 일치. /system 남은 공간 32884KB.
- 12-05 저녁: 사용자가 wallpaper-res.apk(176MB)를 다시 지웠지만 system_server·런처·Solid Explorer가 파일을 열고 있어서 공간이 32MB로만 보였음. 그 사이 잠금화면이 검은 화면으로 멈춤. 재부팅해서 공간을 되찾음(남은 공간 205144KB). 시스템 쓰기도 다시 임시 해제함(reserved_clusters 0, / rw). /system/priv-app/wallpaper-res 는 지금 비어 있음.

## 서비스 공급자 SW 버전 마지막 칸(출시 통신사) 표시 (2026-12-05)
- 원인: 설정 앱 OmcVersionPreferenceController.getSummary 는 "판매코드/SIM별 코드/ro.boot.carrierid[/ro.boot.activatedid]" 형식으로 표시함. 노트20 부트로더는 androidboot.activatedid 를 넘겨주지 않아서 마지막 칸이 빠져 있었음. SIM별 코드가 하나만 나오는 것은 단일 SIM(persist.radio.multisim.config=ss)이라서 그런 것이고 정상이라 손대지 않음.
- 출시 통신사 값은 param 파티션(sda10)에 기기마다 따로 저장돼 있음. 오프셋 9437644 = carrierid(KOO), 9437648 = sales_code(KTC). 부트로더가 이 값을 androidboot.carrierid / androidboot.sales_code 로 넘겨줌. param 파티션은 읽기만 함.
- 수정: /system/etc/init/c1q_activatedid.rc 추가 (root:root 644, system_file). `on early-init` 에서 `setprop ro.boot.activatedid ${ro.boot.sales_code}` 실행. 고정값이 아니라 기기마다 자기 출시 통신사가 들어감. CSC를 바꾸거나 초기화해도 유지됨.
- 결과: 재부팅 후 ro.boot.activatedid=KTC, 충돌 0건. 예상 표시는 KTC/KTC/KOO/KTC.
- 되돌리기: 위 rc 파일을 지우고 재부팅.
- 사용자 확인(12-05): 설정 > 소프트웨어 정보 > 서비스 공급자 SW 버전 마지막 칸이 정상 표시됨. 이 롬을 다른 통신사(예: SK) 출시 기기에 올리면 그 기기 param 파티션의 출시 통신사 값(SKC 등)이 고정으로 나옴. 롬 안에는 통신사 값을 적어 두지 않았음.

- 12-05 S10 대우 소프트웨어 정보 이식 (노트20):
  - /system/app/DaewooAbout/DaewooAbout.apk : S10의 대우가족 앱 그대로 (com.daewoo.s10about, sha256 4645f2a3…). daewoo://about 으로 열림.
  - /system/system_ext/overlay/DaewooSignature.apk : 새로 빌드한 설정 오버레이 (com.daewoo.c1q.settings.signature, isStatic, priority 10, 플랫폼키 서명, sha256 a78be296…). 노트20 설정의 sec_software_info_settings.xml 을 기준으로 맨 위에 대우 마크 카드 + "Daewoo Group" 항목만 추가. 설정앱 문자열/속성은 공유라이브러리 스텁으로 참조(0x02 -> com.android.settings)해서 원래 글씨 그대로 나옴. 빌드 폴더 WSL ~/fw/dwov.
  - /system/etc/sysconfig/daewoo-allowed-preload.xml : 삼성 PMS 허용목록(allowed-system-preload)에 두 패키지 추가. 이거 없으면 "Package is not in allowed list" 로 시스템 앱이 무시됨.
  - 모두 root:root 644, system_file. 새 파일만 추가(기존 파일 수정 없음). /system 남은 공간 236KB.
  - 재부팅 후 확인: 소프트웨어 정보 맨 위 대우 마크 + Daewoo Group 표시, 누르면 대우가족 창 열림.
- 12-05 대우 오버레이 수정: 마크가 흰 카드 안에 따로 나오던 문제 → S10 원본처럼 마크 영역 배경을 설정앱 ?attr/roundedCornerColor(화면 바탕색)로 지정. 스텁에 roundedCornerColor(0x7f0405e9) 추가, public 처리. DaewooSignature.apk 교체(sha256 e94e5db4…). 재부팅 후 S10과 같은 모양(바탕 위 마크 + 아래 목록 카드) 확인. /system 남은 공간 236KB.
- 12-05 vendor 파티션(dm-1, EROFS, 1131429888 B) 통째 백업 → 바탕화면 c1q_kernel_backup_20261204\vendor_20261205.img (sha256 9b3b6027…, 폰 원본과 일치). 폰은 변경 없음.
- 12-05 vendor 교체 (사용자 zip: 바탕화면 새 폴더 (2)\img0\default.zip):
  - zip 내용 = 기존 vendor + app/FotaAgent/FotaAgent.apk(24MB, 4.6.20) + app/SamsungMessages/SamsungMessages.apk(88MB, 16.3.27.7) + build.prop 벨소리 2줄(Daewoo Family.ogg / Daewoo.ogg). 윈도우 zip이라 심볼릭 링크 243개·권한·소유자·SELinux 라벨이 없었음.
  - zip 파일은 하나도 빼거나 바꾸지 않음. 기존 vendor의 링크 243개 복원, fs_config/file_contexts는 기존 vendor 것 그대로 + 새 앱 2개(0 0 755/644, vendor_app_file). mkfs.erofs -zlz4hc(기존과 같은 압축), 같은 UUID·시간. 결과 1197072384 B, sha256 083b0ff1…. 다시 풀어 비교: 권한 다른 항목 0, 빠진 항목 0.
  - 기존 vendor보다 63MB 커서 TWRP lptools로 vendor 논리 파티션을 1131429888 → 1197072384 B로 늘림 (super 끝 빈 공간에 두 번째 조각 20789792..20918000 섹터). super 빈 공간 169590784 → 103948288 B. 다른 파티션·GPT는 안 건드림.
  - 백업: 바탕화면 c1q_kernel_backup_20261204\super_meta_before_vendor_resize.bin (super 앞 1MB, sha256 520fac76…), lpdump_before_vendor_resize.txt, vendor_20261205.img(기존 vendor).
  - TWRP에서 dd로 쓰고 캐시 비운 뒤 해시 일치 확인. 부팅 정상, 충돌 0건, 두 앱 /vendor/app 에서 설치됨, ro.config.ringtone=Daewoo Family.ogg.
  - 주의: /system/media/audio 에 Daewoo 벨소리 파일이 없음 → 기본 벨소리가 지정 파일을 못 찾음.
  - 되돌리기: TWRP에서 lptools resize vendor 1131429888 후 vendor_20261205.img 를 dd (또는 super_meta 백업 복원 후 dd).
- 12-05 설정 첫 화면 "소프트웨어 업데이트" 칸 표시:
  - 원인: UN1CA 빌드(unica/mods/settings, choidujour customize.sh)가 SecSettings smali_classes3 homepage/TopLevelSoftwareUpdatePreferenceController.getAvailabilityStatus() 를 항상 3(UNSUPPORTED)으로 패치해 둠.
  - 수정(폰만): 같은 함수 반환값 3 → 0(AVAILABLE). decr 에서 apktool b 후 classes3.dex 만 signed6.apk 에 zip -0 로 교체, zipalign, 플랫폼키 서명 → signed7.apk (74214817 B, sha256 3d145c0e…). /system/priv-app/SecSettings/SecSettings.apk 교체, root:root 644 system_file. 재부팅 후 cmd package compile -m speed -f com.android.settings 성공.
  - 백업: 바탕화면 c1q_kernel_backup_20261204\SecSettings_before_swupdate.apk (= signed6, sha256 cfa16f99…).
  - 결과: 폰 정보 위에 소프트웨어 업데이트 칸 표시, 누르면 FotaAgent 업데이트 확인 화면 열림. 충돌 0건. /system 남은 공간 232KB.
  - 주의: 업데이트 확인/설치는 누르지 말 것(커스텀 롬이라 순정 OTA 설치 시 문제 가능).
- 12-05 설정 첫 화면 "원격 지원" 칸 추가:
  - 원인: S26 미국판 설정 앱에는 원격 지원 칸 자체가 없음(키·문자열·코드 없음). S10 설정 앱에도 없음.
  - 앱: 갤럭시 스토어 "갤럭시 원격 서비스"(com.rsupport.rs.activity.rsupport.aas2 1.5 build 458, 16.5MB) — 스토어 페이지를 열자 스토어가 자동 설치. /data/app 에 설치됨(초기화하면 지워짐).
  - 칸: 대우 오버레이(DaewooSignature.apk)에 res/xml/sec_top_level_settings.xml 추가. 노트20 원본 첫 화면 xml 35개 항목 그대로(설정앱 참조는 스텁 공유라이브러리로 연결, ~/fw/tl.py 변환, ~/fw/ov6.sh 빌드) + "소프트웨어 업데이트"(order 320000) 아래에 "원격 지원"(order 330000, 아이콘 sec_ic_settings_help, 한국어/영어 문자열) 1개 추가. 누르면 IntroActivity 실행.
  - DaewooSignature.apk 교체: 45743 B, sha256 3e1a0d97…. 이전 빌드 폴더 /tmp/p_before_rs (WSL). 재부팅 후 칸 표시·눌러서 앱 열림·충돌 0건 확인. /system 남은 공간 228KB.
  - 주의: 앱이 /data 에 있어서 초기화하면 칸은 남고 앱은 없어짐 → 다시 스토어에서 설치해야 함.
- 12-06 설정 첫 화면 아이콘·순서 수정 (대우 오버레이):
  - 순서: 소프트웨어 업데이트(320000) → 사용 설명서(340000) → 원격 지원(350000으로 변경) → 폰 정보(400000).
  - 원격 지원 아이콘: 오버레이 자체 drawable c1q_ic_remote_support.xml = 노란 원(설정앱 color/sec_dashboard_online_help_color #fdbe4e) + 흰 헤드셋.
  - 사용 설명서 아이콘: 노란 책 → 파란 책. c1q_ic_user_manual.xml = 파란 원(color/sec_dashboard_software_update_color #387aff) + 흰 책(원래 그림). 첫 화면 xml 에서 이 항목 아이콘만 교체.
  - 두 아이콘 모두 원형(다른 아이콘과 같은 모양), 야간용 sec_dashboard_layer_color 덮개 포함.
  - DaewooSignature.apk 50004 B, sha256 24a91bda…. 재부팅 후 화면 확인, 충돌 0건. /system 남은 공간 224KB.

## 카메라 야간 촬영 시 앱 꺼짐 수정 + system 파티션 확장 (2026-12-06)
- 증상: 어두운 곳/야간 촬영 후 처리 중 카메라 앱 꺼짐. InvalidOperationException: load nativeNode(id: 2710200) fail (SuperNightNodeChainComposer).
- 원인: floating_feature 의 CAMERA_CONFIG_VENDOR_LIB_INFO 에 super_night.mpi.v2 가 있어 앱이 MPI 야간 엔진을 쓰는데, /system/lib64 에 libAIQSolution_MPI.camera.samsung.so 가 없어서 dlopen 실패. 노트20 순정에 있던 야간 라이브러리 8개 중 5개(libMultiFrameProcessing30·snapwrapper·Tuning, libSwIsp_core, libSwIsp_wrapper_v1)는 이미 순정과 같은 해시로 있었고, 3개가 빠져 있었음. 카메라 공개 라이브러리 목록에도 5줄이 빠져 있었음.
- system 확장 (TWRP lptools): super 빈 공간 103948288 B 전부를 system 에 붙임. system 8998514688 → 9102462976 B (두 번째 조각 20918000..21121024 섹터). e2fsck -f(오류 없음) 후 resize2fs → 2222281 블록. super 빈 공간 0. /system 남은 공간 약 97MB(df 기준 83MB, 비상용 16MB 제외).
  - 백업: 바탕화면 c1q_kernel_backup_20261204\super_meta_before_system_resize.bin (sha256 534b47f8…), lpdump_before_system_resize.txt.
- 추가 파일 (노트20 순정 SM-N981N_KOO system/lib64 에서, root:root 644 system_lib_file):
  - libAIQSolution_MPI.camera.samsung.so (sha256 3986cabd…), libLocalTM_pcc.camera.samsung.so (8e034a8a…), libObjectDetector_v1.camera.samsung.so (55be3ef7…).
  - /system/etc/public.libraries-camera.samsung.txt 끝에 5줄 추가(노트20 순정과 같음): libObjectDetector_v1, libAIQSolution_MPI, libSwIsp_wrapper_v1, libMultiFrameProcessing30, libLocalTM_pcc (.camera.samsung.so). 새 sha256 701b7b50…, 원본 백업 public.libraries-camera.samsung_before_night.txt.
- 확인: 어두운 상태로 2장 촬영 → MpiSuperNight 처리 끝까지 완료(makeSuperNight X), 사진 저장, 충돌 0건. 사용자도 카메라 정상 확인.
- 되돌리기: 추가한 3개 lib 삭제 + 목록 파일 원본으로 복원. 파티션은 super_meta 백업으로 되돌릴 수 있으나 파일시스템이 이미 커졌으므로 되돌리지 않는 것이 안전.
- 12-06 카메라 앱 최고 수준(speed) 컴파일을 시스템에 넣음 (초기화해도 유지):
  - cmd package compile -m speed -f com.sec.android.app.camera 결과(/data/dalvik-cache) → /system/priv-app/SamsungCamera/oat/arm64/SamsungCamera.odex (98600048 B) + SamsungCamera.vdex (704008 B). root:root, 폴더 755 / 파일 644, system_file. cmp 로 원본과 일치 확인.
  - /data 쪽 결과는 cmd package delete-dexopt 로 삭제(99MB 확보). 재부팅 후 dumpsys dexopt: status=speed, location=/system/priv-app/SamsungCamera/oat/arm64/SamsungCamera.odex. artd: kOatUpToDate 'speed'. 카메라 실행·충돌 0건.
  - /system 남은 공간 2820KB (더 넣으려면 공간 확보 필요).
  - 주의: 이 odex 는 지금 부팅 이미지(odrefresh가 폰에서 만든 것) 기준. 롬을 다시 올리거나 ART 모듈이 바뀌면 맞지 않게 되어 자동으로 /data 에서 다시 컴파일됨(문제는 없고 그때만 시스템 odex 효과가 없어짐).
  - 되돌리기: /system/priv-app/SamsungCamera/oat 폴더 삭제.
- 12-06 카메라 저조도 HDR(LLHDR) 처리 중 앱 꺼짐 수정 (초기화해도 유지):
  - 증상: 어두운 곳 촬영 후 처리 중 카메라 꺼짐. IllegalStateException: LlHdrDummyNode can't initialize. need to check nodeFeature(llhdr) in VENDOR_LIB_INFO. (LlHdrNodeChainComposer)
  - 원인: floating_feature 에 llhdr.arcsoft.v3 가 있어 앱이 저조도 HDR 을 쓰는데, 라이브러리 liblow_light_hdr.arcsoft.so 는 /system/lib64 에 이미 있으나(노트20 순정과 sha256 5ae97f19… 동일) 앱 공개 라이브러리 목록에 빠져 있어 못 불러옴. 노트20 순정은 public.libraries-arcsoft.txt 10번째 줄에 있음. 의존: libmpbase.so(있음), liblog/libc/libm/libdl.
  - 수정: /system/etc/public.libraries-arcsoft.txt 끝에 liblow_light_hdr.arcsoft.so 한 줄 추가. 새 sha256 5c83b7bc…. root:root 644 system_file.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\public.libraries-arcsoft_before_llhdr.txt (폰 /data/local/tmp 에도 있음).
  - 적용: 카메라 앱을 완전히 닫고 다시 열면 적용됨(재부팅 불필요).
  - 되돌리기: 목록 파일을 원본 백업으로 복원.
  - 결과(01:06 촬영 로그): 꺼짐은 없었으나 저조도 HDR 모드가 선택되지 않았을 뿐. 앱 시작 로그에 "NodeFeatureLoader: invalid node feature name [llhdr.arcsoft.v3]", "[mfhdr.arcsoft.v3]" → S26 카메라 앱이 이 기능 이름 자체를 모름. 위 목록 한 줄은 효과 없음(해도 없음, 그대로 둠).
- 12-06 카메라 기능 목록에서 저조도 HDR 두 항목 제거 (초기화해도 유지):
  - /system/etc/floating_feature.xml 의 SEC_FLOATING_FEATURE_CAMERA_CONFIG_VENDOR_LIB_INFO 에서 ",mfhdr.arcsoft.v3" 와 ",llhdr.arcsoft.v3" 삭제. 38321 → 38287 B, 새 sha256 e55b2b2c…, root:root 644 system_file. 다른 내용은 그대로.
  - /vendor/etc/floating_feature.xml 은 건드리지 않음(앱은 /system 쪽을 읽음).
  - 효과: 조금 어두운 곳에서 앱이 저조도 HDR(빈 노드)을 고르지 않아 꺼지지 않음. 그 장면은 일반 처리/야간으로 찍힘.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\floating_feature_before_llhdr.xml (sha256 e1ee1ac1…, 폰 /data/local/tmp 에도 있음).
  - 되돌리기: 원본 백업으로 덮어쓰기.
- 12-06 사진 모드 야간 자동(달 아이콘) 끔 — 사용자 요청 "아예 처음부터 없던 것처럼" (초기화해도 유지):
  - 배경: 아주 어두운 곳 야간 처리 약 10초(사진 6장 2.2초 + 합성 2.3초 + 노이즈 제거 3.6초 + 마무리 1초, NPU 정상 사용). 카메라 앱의 "장면별 최적 촬영"이 이미 꺼져 있어도 달 모드가 켜졌음.
  - /system/cameradata/camera-feature.xml 191번째 줄 SUPPORT_PHOTO_NIGHT value="true" → "false". 20858 → 20859 B, 새 sha256 d6d368d0…, root:root 644 system_file. 다른 줄은 그대로.
  - 따로 있는 "야간" 촬영 모드(SHOOTING_MODE_NIGHT)는 그대로 둠.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\camera-feature_before_photonight.xml (sha256 ebd3db8e…, 폰 /data/local/tmp 에도 있음).
  - 재부팅 후 값 유지 확인. 실제 촬영 화면 확인은 사용자 몫.
  - 되돌리기: 원본 백업으로 덮어쓰기 후 재부팅.
- 12-06 카메라 작업 마무리(사용자 만족):
  - 최종 상태: 야간 라이브러리 3개 추가(SuperNight 꺼짐 해결), 카메라 speed odex 시스템 탑재, 저조도 HDR(llhdr/mfhdr) 기능 목록에서 제거(꺼짐 해결), 사진 모드 야간 자동 끔(바로 찍힘). "야간" 촬영 모드는 남아 있음.
  - public.libraries-arcsoft.txt 의 liblow_light_hdr 한 줄은 효과 없지만 해도 없어 그대로 둠.
  - 재부팅 후 카메라 꺼짐 0건, 촬영·저장 정상. 모두 /system 안이라 초기화해도 유지.
  - /system 남은 공간 약 2.8MB.
- 12-06 설정 앱 "UN1CA 설정" 부분을 DAEWOO 로 바꿈 (초기화해도 유지, 설정 앱 자체는 수정 안 함):
  - 대우 오버레이(DaewooSignature.apk)에 추가 — 이름이 같은 설정앱 리소스를 덮어씀:
    - 문자열 67개/33개 언어: unica_settings_title("UN1CA 설정"→"DAEWOO 설정"), unica_updates_title("UN1CA 업데이트"→"DAEWOO 업데이트"), keywords_unica_settings("DAEWOO Settings"). 값은 설정앱(signed7.apk) aapt2 dump 에서 뽑아 UN1CA→DAEWOO 치환(~/fw/un_vals.txt, ~/fw/unstr.py).
    - 제외(사용자 요청): unica_bugreport_share_failed — 실제 저장 폴더 이름 UN1CA/reports 안내라 그대로.
    - 첫 화면 UN1CA "1" 아이콘(drawable/sec_ic_settings_unica) → 사용자 사진 1(파란 동그라미 대우 마크)을 144x144 PNG(c1q_daewoo_circle.png)로 줄여 28dp layer-list 로.
    - DAEWOO 설정 화면 위 로고(drawable/unica_logo, 원래 1437x520 webp, 80dp 높이 centerInside) → 사용자 사진 3(흰 대우 마크+대우가족, 2000x342)을 원래 로고 비율 1437x520 투명 캔버스 가운데에 배치한 PNG. 처음엔 사진 그대로 넣었더니 카드 폭 가득 너무 커서 다시 만듦(원래 UN1CA 로고와 같은 영역 크기).
    - 빌드: ~/fw/ov7.sh(ov6.sh + 위 단계), 그림 원본 ~/fw/dlogo. 새 DaewooSignature.apk 115812 B, sha256 1faf443f….
    - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\DaewooSignature_before_un.apk (50004 B).
  - ROM 버전 글자 "3.2.1-2cefdbc-dirty (Miracle)" → "2.0 HAIN First (Daewoo)":
    - 설정앱이 ro.unica.version + " (" + ro.unica.codename + ")" 로 만듦(ROMVersionPreferenceController).
    - /system/build.prop 338번째 줄 ro.unica.version=2.0 HAIN First, 347번째 줄 ro.unica.codename=Daewoo. 다른 줄은 그대로(권한 600 유지). 새 sha256 ca335c75….
    - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\build.prop_before_daewoo_ver.
    - 주의: ro.unica.fingerprint(unica/c1q:3.2.1/2cefdbc.dirty/…)는 그대로. 버전 값이 바뀌어서 "DAEWOO 업데이트"(UN1CA 업데이트 확인)는 버전 비교가 틀어질 수 있음.
  - 재부팅 후 확인: 제목 "DAEWOO 설정", ROM 버전 "2.0 HAIN First (Daewoo)", 로고 교체 확인(첫 크기). 로고 크기 수정본과 첫 화면 아이콘은 잠금화면이라 사용자 확인 필요.
  - /system 남은 공간 2756KB.
  - 되돌리기: 백업한 DaewooSignature_before_un.apk 와 build.prop_before_daewoo_ver 로 덮어쓰고 재부팅.
  - 사용자 확인(12-06): 줄인 대우가족 로고 크기·DAEWOO 설정 아이콘·글자·ROM 버전 모두 만족. 이 상태로 확정.
- 12-06 팁스(팁과 사용 설명서, com.samsung.android.app.tips 9.0.01.1, 갤럭시 스토어 설치·/data) 튕김 조사 — 해결 못 함, 폰은 원래대로:
  - 증상: 열자마자 0.1~0.2초 뒤 앱이 스스로 닫힘(wm_finish_activity app-request). 크래시 기록 없음.
  - 원인: 앱이 삼성 보안 키(SAK, 별칭 tips_sak)로 기기 ID 증명을 요청 → keystore2 "Error::Km(CANNOT_ATTEST_IDS) code -66" 로 실패하면 앱이 닫힘. 구글 서비스(근처 공유·checkin)도 같은 오류.
  - 시도 1: /system/build.prop 에 ro.product.device_for_attestation=c1q 추가 → init 이 부팅 때 ro.product.device 값(m1q)으로 덮어써서 효과 없음 → 원본으로 복원.
  - 시도 2: ro.product.device=m1q → c1q (사용자 승인) → 증명용 값은 c1q 로 바뀌었지만 같은 CANNOT_ATTEST_IDS 계속 → 원본(m1q)으로 복원, 재부팅 확인.
  - 결론(추정): 커스텀 커널/TWRP 로 녹스 보증 퓨즈가 끊긴 기기는 삼성 TEE 가 기기 ID 증명(SAK)을 막음(ro.boot.warranty_bit 는 커널이 0 으로 보여주지만 실제 퓨즈는 다름). 소프트웨어로 고칠 수 없음. 증명이 필요 없는 옛 버전 팁스나 다른 방법을 써야 함.
  - /system/build.prop 최종 sha256 ca335c75…(시도 전과 같음). 백업: 바탕화면 c1q_kernel_backup_20261204\build.prop_before_attest, build.prop_before_device_c1q (둘 다 같은 원본).
- 12-06 전원 끔 충전 화면이 알약(One UI 7) 대신 기본 배터리 아이콘으로 나오던 문제:
  - 원인: 충전 모드에서 삼성 lpm(/system/bin/lpm) 과 안드로이드 기본 charger(/system/bin/charger) 가 같이 켜짐. charger 가 화면(DRM)을 먼저 잡아서 lpm 은 "lpmui_drm_atomic : [UpdatePlaneFB] Atomic commit failed ret=-13" 반복 → 기본 배터리 아이콘만 보임. 충전 자체는 정상(last_kmsg: [LPM] 89% 4245mV).
  - 왜 둘 다 켜지나: S26 시스템 init.rc 에 "on charger / class_start charger" + /system/bin/charger 있음, 노트20 vendor init.qcom.rc 에 "service charger /system/bin/charger class charger" 정의. 노트20 순정 시스템엔 class_start charger 도 /system/bin/charger 도 없음(그래서 순정은 lpm 만 뜸). S26 vendor 엔 charger 서비스 정의가 없음.
  - 수정: /system/bin/charger 삭제(노트20 순정과 같게). 원본 288960 B, sha256 781ac00a…, root:shell 755 charger_exec. 백업: 바탕화면 c1q_kernel_backup_20261204\system_bin_charger_before_remove (해시 일치 확인).
  - /system 남은 공간 3012KB.
  - 확인 필요: 전원 끄고 충전기 꽂았을 때 알약 그림이 나오는지(사용자 확인).
  - 되돌리기: 백업 파일을 /system/bin/charger 로 복사, root:shell 755, chcon u:object_r:charger_exec:s0.
  - 사용자 확인(12-06): 전원 끔 충전 화면 정상(알약 그림) — 해결 확정.
- 12-06 풀스크린 AOD(AOD 에 배경화면 표시) 켬 — 사용자 요청:
  - /system/etc/floating_feature.xml 184번째 줄 SEC_FLOATING_FEATURE_LCD_CONFIG_AOD_FULLSCREEN 0 → 1 (S26 순정 값). 크기 같음(38287 B), 새 sha256 215cf103…, root:root 644 system_file.
  - LCD_CONFIG_AOD_REFRESH_RATE(1Hz LTPO)·AOD_BRIGHTNESS_ANIMATION 은 노트20 패널이 지원 못 해 0 그대로.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\floating_feature_before_aodfull.xml.
  - 주의: 노트20 5G 화면은 1Hz 저주사율이 안 돼서 배터리 소모·번인이 S26 보다 클 수 있음.
  - 되돌리기: 백업으로 덮어쓰고 재부팅.
  - 문제: 위 값만 1로 바꿨더니 AOD 설정에 "잠금화면 배경 표시" 메뉴가 안 나옴.
  - 원인: UN1CA 가 framework.jar 안 io/mesalabs/unica/FloatingFeatureHooks(<clinit>)에서 SEC_FLOATING_FEATURE_LCD_CONFIG_AOD_FULLSCREEN 을 기기와 상관없이 0 으로 강제(SemFloatingFeature.getInt 가 이 값을 먼저 돌려줌). 그래서 AOD 앱(AODService_v80, sc0.y() = K0==1)이 메뉴(prefsShowWallpaper)를 숨김.
  - 수정(사용자가 위험 감수하고 승인): /system/framework/framework.jar 의 classes6.dex 에서 그 강제 4줄(const-string … HashMap put)만 지움. 다른 코드 그대로. classes6.dex 만 다시 만들어 jar 에 무압축으로 넣고 zipalign -p 4.
    - 원본 56816340 B sha256 ea1d1452…, 새 파일 56816272 B sha256 ccbbd82e…, root:root 644 system_file.
    - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\framework_before_aodfull.jar (폰에도 /data/local/tmp/framework.jar.orig, 초기화하면 지워짐).
    - 작업 파일: WSL ~/fw/fwk (od = classes6 풀어놓은 것, nj/framework.jar = 새 파일, FloatingFeatureHooks.smali.orig = 원본 코드).
  - 최적화: 이 롬은 /system 에 미리 만든 부팅 이미지가 없고, 부팅 때 odrefresh 가 /data 에 boot.art·boot-framework 등을 다시 만듦. 재부팅 때 자동으로 다시 컴파일됨("odrefresh compiled all artifacts"). 초기화해도 첫 부팅 때 다시 만들어져서 유지됨.
  - 재부팅 후 확인: 부팅 정상, AOD 설정에 "잠금화면 배경 표시"·"배경 삭제" 메뉴 나옴. 사용자 확인(12-06): 잘 됨.
  - 되돌리기: 백업 jar 를 /system/framework/framework.jar 로 덮어쓰고(쓰기 켜기 후 cat 백업 > 대상) 재부팅.
  - /system 남은 공간 약 3000KB.
- 12-06 효과음이 너무 크게 들리는 문제(사용자: "효과음이 너무 크다") — 효과음 파일 크기 낮춤 (초기화해도 유지):
  - 조사: 스피커 2개·cirrus 앰프(cs35l41 8-0040/8-0041) 정상, 보정값(rdc 8493/8456) 있음, 비정상 음소거·과열 0. 소리 floating feature 도 노트20 순정과 거의 같음 → 스테레오 문제 아님.
  - 원인 1: 스피커 시스템 음량이 15/15(최대)로 저장돼 있음(persist.audio.sysvolume=15). 설정 > 소리 및 진동 > 음량 > 시스템 막대로 조절 가능.
  - 원인 2: /system/media/audio/ui 효과음 32개가 S26 파일이라 노트20 순정과 다름. ffmpeg volumedetect 로 재 보니 화면 캡처 +19dB, 충전 시작(Calm/Fun/Retro 테마) +4~10dB, Fun/Retro 터치음 +6~9dB, 배터리 부족 +5~6dB 등이 더 큼. 기본 터치음·잠금·잠금 해제는 순정과 비슷하거나 작음.
  - 수정(사용자 선택 A): 순정보다 평균 음량이 1dB 넘게 큰 19개만 골라 노트20 순정 평균 음량에 맞게 줄임(소리는 S26 그대로, ffmpeg volume=-1.4~-19.4dB, libvorbis q5 로 다시 인코딩). 대상: ChargingStarted_Calm/Fast_Calm/Fast_Fun/Fast_Retro/Fun/Retro, LowBattery, LowBattery_Fun, Pen_det_alert, S_HW_Touch_Calm/Fun/Retro, Screen_Capture, TW_Touch_Calm/Fun/Retro, Timepicker_scroll, picker_fast, picker_slow.
    - 기존 파일에 cat 으로 덮어써서 권한·보안 라벨 그대로(root:root 644 system_file). 전체 크기 491537 → 245015 B.
    - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\media_audio_ui_before_quiet\ (19개). 작업 파일: WSL ~/fw/snd (now/ui = 원본, out = 줄인 것, ~/fw/snd17.sh = 만드는 스크립트).
  - 재부팅 후 19개 해시 일치 확인. /system 남은 공간 3240KB.
  - 확인 필요: 실제로 들어서 크기가 괜찮은지(사용자 확인). 그래도 크면 시스템 음량 막대를 내리거나 음량표(/vendor audio_policy_volumes)로 추가 조절 가능.
  - 되돌리기: 백업 폴더 파일들을 /system/media/audio/ui 에 덮어쓰고 재부팅.
- 12-06 효과음 한 번 더 줄임(사용자: "조금더 줄여봐"):
  - /system/media/audio/ui 의 효과음 92개 전부 원본(S26)에서 다시 만듦: 앞의 19개는 "순정 크기 맞춤 + 추가 -4dB", 나머지 73개(기본 터치음·잠금·잠금 해제·키보드 등)는 -4dB. libvorbis q5. 전체 크기 2046649 → 1364225 B.
  - 건너뜀(그대로): Cam_Start, Cam_Stop, Shutter(카메라 셔터음 — 한국 강제 셔터음이라 손대지 않음), VIB_Vibration_Call(진동용).
  - 원본 전체 백업: 바탕화면 c1q_kernel_backup_20261204\media_audio_ui_original_all\ (96개 전부). 작업 파일 WSL ~/fw/snd/out2, 스크립트 ~/fw/snd21.sh (EXTRA=-4 값만 바꾸면 다른 크기로 다시 만들 수 있음).
  - 재부팅 후 92개 해시 일치 확인. /system 남은 공간 3660KB.
  - 되돌리기: media_audio_ui_original_all 파일들을 /system/media/audio/ui 에 덮어쓰고 재부팅.
- 12-06 효과음 한 번 더 줄임(사용자: "좀더"): 같은 방식으로 원본에서 다시 만듦, 추가 감소 -4dB → -8dB (EXTRA=-8). 92개, 전체 1341834 B. 재부팅 후 92개 해시 일치. /system 남은 공간 3688KB. 백업·되돌리기는 위와 같음(media_audio_ui_original_all).
- 12-06 효과음 한 번 더 줄임(사용자: "좀더"): 추가 감소 -8dB → -12dB (EXTRA=-12), 원본에서 다시 만듦. 92개, 전체 1318205 B. /system 남은 공간 3692KB. 백업·되돌리기는 위와 같음(media_audio_ui_original_all).
- 12-06 효과음 원본 대비 -24dB 로 줄임(사용자: "원본 대비 24정도"): EXTRA=-24, 원본에서 다시 만듦(앞 19개는 순정 크기 맞춤 후 -24dB). 92개, 전체 1202514 B. /system 남은 공간 3800KB. 백업·되돌리기는 위와 같음(media_audio_ui_original_all).
- 12-06 효과음 원본 대비 -30dB 로 변경(사용자: "24말고 30"): EXTRA=-30, 원본에서 다시 만듦(앞 19개는 순정 크기 맞춤 후 -30dB). 92개, 전체 1133522 B. /system 남은 공간 3872KB. 백업·되돌리기는 위와 같음(media_audio_ui_original_all).
- 12-06 SKT 통신사 전원 켜기/끄기 소리 -30dB (사용자 요청, 초기화해도 유지 — prism 파티션):
  - 파일: /prism/media/carriers/SKC/media/audio/ui/PowerOn.ogg (원본 284303 B, 평균 -16.1dB → 새 73482 B, -46.1dB), PowerOff.ogg (원본 118775 B, -8.8dB → 새 38447 B, -38.8dB). ffmpeg volume=-30dB, libvorbis q5, 48000Hz 2채널 그대로. root:root 644 system_file 유지.
  - /prism 은 /dev/block/sda30 ext4(ro) → blockdev --setrw + remount rw 로 쓰고 다시 ro 로 되돌림. 남은 공간 넉넉(약 340MB).
  - 작업 중 사고: 첫 스크립트가 새 파일 없이 cat 으로 덮어써 PowerOn.ogg 가 잠깐 0 B 가 됨 → 미리 복사해 둔 원본(/data/local/tmp)에서 다시 만들어 정상 설치, 해시 확인.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\prism_SKC_power_sound_original\ (PowerOn.ogg, PowerOff.ogg). 작업 파일 WSL ~/fw/prism.
  - 참고: /system/media/audio/ui/PowerOn.ogg·NonPowerOn.ogg 는 앞의 효과음 일괄 -30dB 에 이미 포함됨. 통신사 SKC 에선 prism 쪽 파일이 실제로 쓰임.
  - 되돌리기: 백업 파일을 같은 경로에 덮어쓰기(/prism 쓰기 켜기 필요).
- 12-07 KernelSU 모듈 kr_volte_fix(v2.0, lodeuk927) 분석 → 필요한 부분만 시스템에 넣음 (초기화해도 유지):
  - 모듈 내용: ① VoLTE — imsprofile_0.xml 의 SKT/KT/LGU VoLTE 프로필 pcscf_pref 5→0, need_omadm_config true→false 후 IMS 재시작(30초마다 검사) ② RCS — 처음 한 번 rcs_user_setting=1 ③ MMS — 문자 DB(sms/pdu/im/ft)에 restricted 칸이 없고 문자가 0개면 칸 있는 빈 템플릿 DB 로 바꿈.
  - 이 폰 상태: imsprofile_0.xml 자체가 없어 ①은 아무것도 안 함. KT VoLTE 는 모듈 없이 LTE(5G NSA 포함, isNrAvailable/EnDc true)에서 등록됨. ②는 배포 zip 에 .rcs_init 이 이미 들어 있어 실행 안 됨(rcs_user_setting=-1). ③만 실제로 12-06 18:59 에 DB 를 템플릿으로 바꿈.
  - zip 문제점: 다른 사람 폰의 volte.log·LGU imsprofile 백업·.rcs_init 포함, 문자 개수 조회 실패 시 0개로 보고 DB 를 바꿀 위험, DB 교체 때 com.android.phone 강제 종료.
  - 원인: 문자 앱(/vendor/app/SamsungMessages 16.3.27.7)은 실제 restricted 칸을 씀. S26 SecTelephonyProvider(v17)는 read_restriction 칸만 만들고 restricted 는 보기(view)에서 계산값으로만 만듦 → 새 DB(초기화 후)에선 장문·사진 저장 실패.
  - 수정: /system/priv-app/SecTelephonyProvider/SecTelephonyProvider.apk 의 classes.dex(MmsSmsDatabaseHelper, MmsSmsSecViewHelper)만 고침.
    - CREATE TABLE pdu/sms/ft/im 4개 끝에 ",restricted INTEGER DEFAULT 0" 추가.
    - 보기 만들 때 칸을 계산값으로 바꾸는 lambda 4개의 비교 대상 "read_restriction" → "restricted" (진짜 restricted 칸 자리에 계산값이 들어가고 read_restriction 은 그대로 → 이름 겹침 없음). 첫 시도(표 정의만 바꿈)는 보기에 restricted 가 두 번 들어가 "near ':1': syntax error" 로 DB 생성 실패했음 → 이걸로 해결.
    - 삼성 서명 블록을 그대로 둔 채 classes.dex 만 바꿔 다시 묶음(~/fw/repack.py, 시스템 앱은 부팅 때 인증서만 읽음). 패키지 정상 인식(codePath·버전 17 그대로).
    - 원본 2218356 B sha256 0385ee90…, 새 파일 2223637 B sha256 1f50a549…. 원본 백업: 바탕화면 c1q_kernel_backup_20261204\SecTelephonyProvider_before_restricted.apk. 작업 파일 WSL ~/fw/tp (dec, *.smali.orig, vf18.sh).
  - 확인(재부팅 후 DB 새로 만들게 함, 문자 0개라 손실 없음): 새 mmssms.db 에 restricted 칸 4개 + read_restriction 칸 생김, 시험 문자(restricted=0) 넣기·읽기·지우기 정상. KT VoLTE REGISTERED, IsVoiceCallAvailable=true.
  - SecTelephonyProvider 통신사 rro(product overlay) idmap 실패 로그는 원본 apk 로도 똑같이 남 → 원래 있던 것, 이번 작업과 무관.
  - 모듈은 지우지 않고 꺼 둠(/data/adb/modules/kr_volte_fix/disable). 이전 DB 백업: 폰 /data/local/tmp/mmsdb_before_provider.
  - /system 남은 공간 3864KB.
  - 되돌리기: 백업 apk 를 같은 경로에 cat 으로 덮어쓰고 재부팅.
  - 확인 필요: 실제 문자·장문·사진(MMS) 보내고 받기(사용자 확인).
- 12-07 3G 임시로 끔(사용자 요청, 설정값만 — 초기화하면 원래대로): cmd phone set-allowed-network-types-for-users -s 0 11000001000000000000 → 허용 망 GPRS|EDGE|UMTS|HSPA…|LTE|GSM|LTE_CA|NR → LTE|LTE_CA|NR. 바꾼 뒤 LTE·VoLTE 가능 확인. 되돌리기: 설정 > 연결 > 모바일 네트워크 > 네트워크 모드에서 다시 고르기.
- 12-07 SKT·LG U+ VoLTE 기본 설정을 모듈 값으로 시스템에 넣음 (사용자: "3사 니 예상으로 동작하게", 초기화해도 유지):
  - /system/priv-app/imsservice/imsservice.apk (6.0.261126.0) 안 res/raw/imsprofile.json 에서 "SKT VoLTE", "LGU VoLTE" 두 프로필만 pcscf_pref 5→0(망이 주는 P-CSCF 사용), need_omadm_config true→false. KT VoLTE(pcscf_pref 없음, need_omadm true)와 나머지 1484개 프로필은 그대로 — 바뀐 값 4개뿐임을 파싱해서 확인. 글자 단위로만 바꿈(1603179→1603181 B).
  - 삼성 서명 블록 유지하고 그 entry 만 다시 압축해 묶음(~/fw/repack.py 압축 entry 지원 추가, ~/fw/ims3.py). 원본 10055697 B sha256 91ef773c…, 새 파일 10051920 B sha256 465cb78a…. zip 안 다른 entry 내용 모두 같음 확인.
  - 원본 백업: 바탕화면 c1q_kernel_backup_20261204\imsservice_before_skt_lgu.apk. 작업 파일 WSL ~/fw/ims.
  - 재부팅 후: imsservice 정상 실행, KT VoLTE REGISTERED(mmtel·smsip·video), IsVoiceCallAvailable=true. /system 남은 공간 3868KB.
  - 확인 필요: SKT 유심으로 VoLTE 등록(사용자 확인 가능). LG U+ 는 유심이 없어 확인 불가 — SKT 와 같은 방식이라 될 것으로 예상.
  - 주의: 유심을 바꿨는데 예전 프로필 캐시(/data/user_de/0/com.sec.imsservice/shared_prefs/imsprofile_0.xml)가 남아 있으면 그쪽 값이 쓰일 수 있음 → 그땐 그 파일 지우고 재부팅.
  - 되돌리기: 백업 apk 를 같은 경로에 cat 으로 덮어쓰고 재부팅.
- 12-07 통신 정리(사용자 질문 답): KT — VoLTE·단문(smsip) 확인, MMS 는 DB 고침 확인(실제 전송은 사용자 확인). SKT — VoLTE 설정 고침, 유심으로 확인 필요. LG U+ — 같은 고침, 유심 없어 예상만. 채팅+(RCS) — 고친 것 없음·미확인(안 돼도 일반 문자/MMS 로 감). 초기화해도 시스템 고침은 유지, 3G 끔·채팅+ 스위치는 다시 해야 함.
- 12-07 이 폰을 덤프해 다른 노트20 에 올릴 때(정리): 같은 모델 SM-N981N + 부트로더 풀림 필요. system·vendor·product·prism·optics·odm + boot·dtbo·vbmeta 등 부팅 파티션까지 함께 옮길 것. /efs(IMEI·스피커 보정값)와 /data 는 덤프·덮어쓰기 금지(대상 폰 것 사용). 폰 설정(AOD 스위치, 3G 끔, 음량)과 KernelSU 모듈은 따라가지 않음. 첫 부팅은 최적화로 오래 걸림, 부팅 후 VoLTE·문자·MMS 확인.
- 12-07 통화 중 알림음 미리듣기 안 들림 → 원인: 효과음 -30dB 줄일 때 통화용 소리도 같이 줄어 통화 스피커 음량에선 거의 안 들림(InCallNotification 최대 -4dB → -34dB). 통화용 4개(Alert_on_call, InCallNotification, Call_Connect, TW_Call_Disconnect)만 /system/media/audio/ui 에 원본(media_audio_ui_original_all)으로 되돌림, md5 같음 확인. 나머지 효과음은 -30dB 유지.
- 12-07 통화 중 전화알림음 미리듣기("뿝") 조사 결과: 파일이 아니라 ToneGenerator 톤(대기음, DTMF 스트림)이고 음량은 벨소리 음량을 따라감 + vendor situation_audio_policy_volumes_sec.xml 의 stv_call_waiting 값(126, 노트20 원래 값) 적용. 벨소리 5/15 일 땐 거의 안 들림 → 벨소리 최대로 올린 뒤 사용자 "이제 된다" 확인. 시스템 파일 추가 수정 없음(통화용 소리 4개 원본 복원은 그대로 유지).
- 12-07 통화 중 전화알림음 미리듣기("뿝") 안 들림 고침(최종):
  - 원인: S26 설정 앱이 미리듣기 톤(ToneGenerator 22번 300ms)을 DTMF 스트림으로 냄 → DTMF 는 벨소리 음량을 따라감(벨소리 3/15 → -36dB). 거기에 노트20 vendor 음량표의 stv_call_waiting 이 126 고정(-30dB)이라 벨소리 최대일 때만 겨우 들림.
  - 1) /system/lib64/libaudiopolicyenginedefault.so: 음량표 파일 이름 문자열 "situation_audio_policy_volumes_sec.xml" → "../../system/etc/c1q_sit.xml"(나머지 0 채움, 크기 같음). sha 054b54f8… → 4f6a487c…. vendor 는 erofs 라 직접 수정 불가해서 이렇게 함.
  - 2) /system/etc/c1q_sit.xml: 노트20 원본 음량표에서 stv_call_waiting SPEAKER 줄만 126 고정 → 0,163,…,4096(2dB 단계) 로 바꾼 것. 재부팅 후 dumpsys media.audio_policy 에서 적용 확인.
  - 3) /system/priv-app/SecSettings/SecSettings.apk(classes3.dex): 미리듣기 ToneGenerator 스트림 DTMF(8) → SYSTEM(1) (SecSeekBarVolumizer, SecSeekBarVolumizerDTMF 두 곳). 소리 종류·길이(22번, 300ms)는 원래대로. sha 3d145c0e… → 9b0e2172…, Samsung 서명 그대로 인식, speed-profile 컴파일함. (중간에 톤 800ms 로 바꿔 본 판은 버림)
  - 중간에 시도한 /system/etc/init/c1q_situation_audio.rc(부팅 때 bind mount)는 init 에서 동작 안 해서 지움.
  - 백업: 바탕화면 c1q_kernel_backup_20261204\ libaudiopolicyenginedefault_original.so, situation_audio_policy_volumes_sec_original.xml, SecSettings_before_tone.apk. 작업 파일 WSL ~/fw/st.
  - 되돌리기: 위 원본 2개를 제자리에 덮어쓰고 /system/etc/c1q_sit.xml 지운 뒤 재부팅.
- 12-07 사용자 요청("뿝 관련 다 빼고 -30dB 때로 되돌려")으로 통화 중 전화알림음 관련 변경 전부 되돌림:
  - SecSettings.apk → 원본(sha 3d145c0e…), libaudiopolicyenginedefault.so → 원본(sha 054b54f8…), /system/etc/c1q_sit.xml 삭제(rc 도 없음).
  - 통화용 소리 4개(Alert_on_call, InCallNotification, Call_Connect, TW_Call_Disconnect) → 다시 -30dB 판(~/fw/snd/out2, md5 일치).
  - 재부팅 후 확인: 설정 앱 Samsung 서명 정상·speed-profile 컴파일, 음량표 stv_call_waiting 126(원래값) 로 돌아옴. 위 12-07 "통화 중 알림음" 관련 항목들은 모두 무효. 결과적으로 효과음 -30dB 끝낸 때와 같은 상태.
  - 참고: 통화 중 전화알림음 미리듣기는 벨소리 음량을 따라가고 원래 작게(-30dB) 나옴 → 벨소리 최대일 때만 들림.
- 12-07 "부드러운 모션 및 화면 전환" 메뉴 없앰(노트20 은 60Hz 전용):
  - 원인: S26 설정 앱 SecDisplayUtils.getHighRefreshRateSeamlessType() 이 floating feature 와 상관없이 4(고주사율 지원) 고정 반환 → Rune.supportHighRefreshRate 참 → 메뉴 표시.
  - 고침: /system/priv-app/SecSettings/SecSettings.apk classes3.dex 에서 그 반환값 4 → 0 한 줄. sha 3d145c0e…(원본) → 20fc0450…. Samsung 서명 그대로 인식, speed-profile 컴파일함. 음량 관련 코드는 원본과 같음 확인.
  - 60Hz: 화면 모드는 원래부터 60Hz 하나뿐(dumpsys display: mode 1개, renderFrameRate 60). 메뉴가 없어져 바꿀 길도 없음. floating feature HFR_MODE=0, refresh_rate_mode=0 그대로.
  - 백업: 바탕화면 c1q_kernel_backup_20261204\SecSettings_before_tone.apk (= 원본). 되돌리기: 그 파일을 덮어쓰고 재부팅.
- 12-07 화면 깜박임·잠금 안 풀림(SystemUI 4초마다 죽음) 응급 복구:
  - 상황: 사용자가 wallpaper-res.apk(priv-app, 199MB) 를 지우고 직접 만든 180MB 판(sha cf407267…, 동영상 5개 res/*.mp4)을 넣음. 화면 쪽만 재시작(stop/start)으로 지운 파일 공간을 풀었음.
  - 원인: 잠금·홈 배경이 wallpaper-res 의 동영상(video_004 → 설정 비우니 기본값 video_001)이라 SystemUI 가 재생 시작하자마자 네이티브 크래시(SIGSEGV, libgui BLASTBufferQueue::onFrameAvailable → libandroid_runtime JavaBBinderExt 소멸자 null). 동영상 배경이면 어떤 것이든 죽음.
  - TWRP 에서 조치(폰에서만): /system/priv-app/wallpaper-res/wallpaper-res.apk 를 /data/local/tmp/wp_bak_20261207/wallpaper-res_user.apk 로 옮김(sha 같음 확인, 폴더는 빈 채로 둠). /data/system/users/0/wallpaper_info.xml(+.tmp) 두 벌을 같은 폴더(첫 판), second/(두 번째 판)로 옮김.
  - 결과: 부팅 후 SystemUI 1분 넘게 안 죽고 잠금 풀림 확인. /system 남은 공간 약 202MB.
  - 되돌리기: wallpaper-res_user.apk 를 제자리에 넣으면 동영상 배경 때문에 다시 죽음.
- 12-07 동영상 배경 SystemUI 크래시 — 시스템 라이브러리 수정(사용자 "라이브러리도 시도해"):
  - 중간 시도(실패): 동영상 5개를 1080x2400·30fps 로 다시 인코딩한 wallpaper-res(131MB, sha 9d6fec55…) → 50초 뒤 또 죽음. 형식 문제 아님(video_001 은 원래 1080x2400 H.264 Main 8bit). 그 판은 뺌.
  - 원인(기계어 확인): /system/lib64/libandroid_runtime.so 의 JavaBBinderExt 소멸자(0x22b244~)가 mVM->GetEnv 로 JNIEnv 를 얻는데, 동영상 디코더(ACodec) 스레드는 자바에 안 붙어 있어 env=NULL → env->DeleteGlobalRef 에서 null 역참조(SIGSEGV). BLASTBufferQueue::onFrameAvailable 에서 마지막 참조가 풀릴 때 발생.
  - 고침: 0x22b2ac~0x22b2bc 5개 명령 재배치 — "cbz x0(env), 건너뛰기" 추가하고 원래 뒤의 nop 자리를 씀(15바이트, 크기 같음). env 없으면 DeleteGlobalRef 만 건너뜀(그 경우 자바 객체 하나 정리 안 됨 = 아주 작은 누수). sha 원본 → 1a5e3d14….
  - wallpaper-res: 사용자 원래 판(sha cf407267…, 180MB, 60fps)을 /system/priv-app/wallpaper-res/ 에 다시 넣음.
  - 결과: 재부팅 후 동영상 배경(video_001→video_002) 상태로 SystemUI 3분 넘게 안 죽음, 새 native_crash 없음.
  - 백업: 바탕화면 c1q_kernel_backup_20261204\libandroid_runtime_original.so, libgui_original.so. 폰 /data/local/tmp/libandroid_runtime_orig.so.
  - 되돌리기(TWRP): sh /data/local/tmp/twrp_rb2.sh (라이브러리 원본, 배경 apk 빼고, 배경 설정 비움).
- 12-07 라이브러리 수정 후 점검(켜진 지 약 15분, 사용자 "이상한 거 없는지 봐봐"): SystemUI 가 동영상 디코더(OMX.qcom.video.decoder.avc)를 43번 켰다 껐는데 크래시·ANR 0건, system_server/systemui/런처/surfaceflinger 재시작 없음, 로그에 FATAL·JNI 오류 없음. SystemUI JNI 글로벌 참조 1426 → 1505 → 1505(더 안 쌓임). 남은 tombstone(11:00~11:01)은 수정 전 30fps 시험 때 것. 장시간(하루 이상) 사용 시 누적 여부는 아직 미확인.
- 12-07 동영상 배경용 libandroid_runtime.so 수정 — 무엇으로 어떻게 했나(방법 정리):
  1) 원인 찾기: 폰 /data/system/dropbox/system_app_native_crash@*.txt 의 backtrace 에서 죽는 곳 = libandroid_runtime.so (JavaBBinderExt::~JavaBBinderExt()+108), 호출 경로 libgui BLASTBufferQueue::onFrameAvailable ← libstagefright ACodec(동영상 디코더 스레드).
  2) 기계어 보기: TWRP 에서 /system_root/system/lib64/libandroid_runtime.so 를 PC 로 받아(바탕화면 백업 libandroid_runtime_original.so) WSL 의 llvm-objdump -d 로 0x22b244~ 소멸자 분해. 내용: mVM->GetEnv(&env, 0x10004) 후 env->DeleteGlobalRef(mObject) 를 env 검사 없이 호출 → 자바에 안 붙은 디코더 스레드에선 env=NULL 이라 죽음.
  3) 수정 파일 만들기: 파이썬 스크립트(바탕화면 백업 libandroid_runtime_patch.py, WSL ~/fw/lib/patch_art.py)로 0x22b2ac~0x22b2bf 20바이트만 교체. 원래 [ldr x1,[x19,#0x20] / ldr x8,[x0] / ldr x8,[x8,#0xb0] / blr x8 / nop] → [cbz x0,+0x14 / ldr x1,[x19,#0x20] / ldr x8,[x0] / ldr x8,[x8,#0xb0] / blr x8]. 스크립트가 원래 바이트·앞뒤 명령이 맞을 때만 바꿈. 실제 달라진 바이트 15개, 파일 크기 같음. 결과 sha 1a5e3d14…(바탕화면 백업 libandroid_runtime_patched.so).
  4) 설치: TWRP 에서 /system_root rw 마운트 → 원본을 /data/local/tmp/libandroid_runtime_orig.so 로 복사 → cat 수정본 > /system_root/system/lib64/libandroid_runtime.so (권한·SELinux 라벨 system_lib_file 유지) → wallpaper-res_user.apk 도 제자리로 → 재부팅.
  5) 확인: 재부팅 후 kill -3 으로 SystemUI 스레드 덤프를 떠서 JNI globals 수 비교, dropbox·tombstone·logcat 으로 크래시 확인. 69분 지나도 크래시·ANR 0, globals 1505 그대로, 동영상 디코더 계속 사용됨.
- 12-07 폰 롬 덤프 → 전부 erofs 설치 zip 만들기:
  - 결과물: %USERPROFILE%\Downloads\c1q_dump_erofs_20261207.zip (6.7GB, TWRP에서 바로 설치, 따로 마운트할 것 없음).
  - 덤프(adb exec-out, root cat): system(dm-0, ext4 9.1GB) vendor(dm-1) product(dm-2) odm(dm-3) boot dtbo vbmeta prism optics. 크기 모두 일치. WSL ~/c1q_dump/img 에 원본 덤프 보관.
  - 제외: efs, sec_efs, persist, modem, apnhlos, dsp, carrier, userdata 등 기기 고유/개인 데이터. vbmeta 는 이미 검증 꺼짐(Flags 2)이라 넣지 않음.
  - erofs 로 새로 만든 것: system, prism, optics (UN1CA 와 같은 mkfs.erofs -z lz4hc,9 -b 4096 -T 1640995200, 원본 SELinux 라벨·소유자 그대로). vendor 는 fstab 만 고쳐 다시 erofs. product, odm 은 원래 erofs 라 그대로.
  - fstab 수정(두 곳: boot 램디스크 fstab.qcom, vendor/etc/fstab.qcom): system·prism·optics 에 erofs 줄을 ext4 줄 앞에 추가(ext4 줄은 예비로 남김). 장치트리 fstab 은 disabled 라 손댈 필요 없음. boot 는 커널·cmdline 그대로, 램디스크만 다시 묶음.
  - zip 구성: UN1CA 방식(dynamic_partitions_op_list + unsparse_super_empty.img + *.new.dat.br/transfer.list + update-binary 는 UN1CA zip 에서 가져옴). system 6456508416 / vendor 1197068288 / product 512774144 / odm 606208. prism/optics/dtbo/boot 는 by-name 에 바로 씀. 설치 스크립트가 system_root/vendor/product/odm/prism/optics 마운트를 알아서 풀고 진행.
  - 검사: erofs 6개 fsck 통과, zip 안 데이터를 되돌려 풀어 4개 이미지 sha256 일치, zip 무결성 OK, 새 system 의 SELinux 라벨 정상, libandroid_runtime 패치본(1a5e3d14…)·SecSettings 수정본(20fc0450…) 포함 확인.
  - 주의: 이 zip 으로 깔면 system 이 읽기 전용(erofs)이 되어 지금처럼 폰에서 직접 파일을 바꿀 수 없음. 데이터는 안 지움(필요하면 TWRP 에서 따로 초기화).
  - 작업 중 C 드라이브가 0MB 까지 찼음(WSL 가상 디스크가 커짐). 사용자가 정리해서 이어서 완료.
- 12-07 erofs 전용 버전 zip 추가 (기존 zip 은 그대로 둠):
  - 결과물: %USERPROFILE%\Downloads\c1q_dump_erofs_only_20261207.zip (6.7GB, TWRP에서 바로 설치).
  - 기존판과 차이: fstab 두 곳(boot 램디스크, vendor/etc/fstab.qcom)에서 system·prism·optics 의 ext4 예비 줄을 지우고 erofs 줄만 남김. 그래서 vendor.new.dat.br 와 boot.img 만 다름. system·product·odm·prism·optics·dtbo 는 기존판과 같음.
  - 검사: zip 속 vendor 를 되돌려 풀어 sha256 일치, 그 안 fstab 에 erofs 줄만 있음 확인, boot 커널·dtb 원본과 같음, system/product/odm 데이터 기존판과 같음, zip 무결성 OK.
  - 주의: 이 판은 system/prism/optics 가 ext4 이면 아예 마운트 안 됨 → 반드시 zip 전체(이 zip 의 system/prism/optics 포함)를 같이 깔아야 함. boot 만 따로 다른 롬에 쓰면 부팅 안 됨.
