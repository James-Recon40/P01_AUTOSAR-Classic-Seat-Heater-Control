# MPC5606B 보드 시연 재현

## 준비물

- Windows와 PowerShell
- 실습 때 사용한 `edu_mpc5606b_r2401_hot_io` 교육용 기반 프로젝트와 생성된 RTE, BSW, MCAL
- 교육 환경의 CodeWarrior Power Architecture 컴파일러, Python 2.7.6.1, SCons 2.3.4가 들어 있는 `C:\ts_mirr` 구조
- MPC5606B 교육용 보드와 해당 보드에 맞는 디버그 프로브

원본 `autosar-seat-heating-portfolio_v01` 묶음이 있다면 기반 프로젝트는 `local/edu_mpc5606b_r2401_hot_io`에 있습니다. 원본 묶음의 `local/`에는 기반 프로젝트와 이전 ELF 및 S-record도 들어 있습니다. GitHub에는 열선 제어용 C 소스, SW-C ARXML, 재현 스크립트를 제공합니다.

## 소스로부터 빌드

이 저장소를 받은 뒤 저장소 폴더에서 PowerShell을 실행합니다. `-BaseProject`에 교육용 기반 프로젝트를 지정합니다.

```powershell
.\tools\Build-SeatHeating.ps1 -BaseProject 'D:\Training\autosar-seat-heating-portfolio_v01\local\edu_mpc5606b_r2401_hot_io'
```

스크립트가 비교하는 것은 애플리케이션 ARXML과 일치하는 생성된 RTE입니다. 기존 생성 파일과 저장소의 C 소스를 별도 작업 폴더에 적용해 ELF, MAP, S-record를 생성합니다. 마지막에 출력된 `ELF` 경로를 보드 다운로드에 사용합니다. 작업 폴더는 기본값에서 Windows 임시 폴더에 만들어집니다. 계속 보관해야 하면 경로가 짧은 작업 폴더를 미리 만든 뒤 `-OutputRoot`로 지정합니다. 구형 CodeWarrior가 `.opt` 파일을 열지 못하면 더 짧은 경로에서 다시 실행합니다.

기존 C, ARXML, RTE를 기준으로 컴파일과 링크를 재현하는 구성입니다. ARXML을 변경한 경우 교육용 생성 환경에서 맞는 RTE와 ECU 설정을 다시 생성해야 합니다.

## 보드에서 실행

1. CodeWarrior에서 **File → Import → MCU Executable Importer**로 새 ELF를 엽니다. 원본 묶음의 `local/edu_mpc5606b_r2401_hot_io/Debug/edu_mpc5606b_r2401_hot_io.elf`로도 기존 펌웨어를 바로 시연할 수 있습니다.
2. 대상 MCU를 **MPC5606B**, 명령어 세트를 **VLE**로 설정합니다. 실제 연결한 프로브를 선택한 뒤 **Debug → Resume** 순으로 실행합니다.
3. LED2의 주기 표시와 LED4의 밝기 4단계를 확인합니다. 다이얼을 돌리면서 ADC 경계 254/255, 510/511, 766/767에서 강도가 바뀌는지 확인합니다.

| ADC 입력 | LED4 강도 | PWM 설정 듀티 |
| --- | ---: | ---: |
| 0–254 | 4 | 100% |
| 255–510 | 3 | 50% |
| 511–766 | 2 | 16.41% |
| 767–1023 | 1 | 6.25% |

위 값은 100 Hz, Active Low 출력의 명령값입니다. 실제 LED 동작과 실측값은 보드에서 확인합니다.

## 재현 빌드 검증

재현용 소스와 기존 생성 파일로 PowerPC ELF를 만들고, MAP에서 Runnable 3개가 링크된 것을 확인했습니다. 이 구성으로 다시 빌드한 S-record의 SHA-256은 기존 데모와 같습니다.

```text
6B1C9A59795049E38BC821EEE0A2FA42496EA78962E2668F7949EB3C05655408
```

[구현 구조](architecture.md) · [검증 범위](validation.md)
