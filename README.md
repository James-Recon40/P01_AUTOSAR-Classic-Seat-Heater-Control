# P01. AUTOSAR Classic 기반 열선 시트 강도 제어

AUTOSAR Classic 기반 ECU를 구성하고, 가변저항의 ADC 입력값에 따른 열선 시트 강도 제어 로직을 구현하고 검증한 프로젝트입니다. MPC5606B 보드에서 LED4의 PWM 밝기로 열선 강도 4단계를 모사했습니다.

| 항목 | 내용 |
| --- | --- |
| 기간 | 2026.09.29 ~ 2026.10.05 (7일) |
| 개발 환경 | MPC5606B, mobilgene Studio, CodeWarrior, C |
| 직접 수행 | SW-C·Port 구성 및 RTE 연결, ECU Configuration 및 Code Generation, ADC/PWM 제어 로직 구현, 보드 다운로드 및 동작 검증 |
| 검증 | 교실 보드에서 LED4 밝기 4단계 확인. 후속 재현 빌드에서 PowerPC ELF 생성과 Runnable 3개 연결 확인 |

## 제어 흐름

HeatingDial Runnable이 가변저항의 10비트 ADC 값을 10 ms마다 읽고 입력을 네 구간으로 나눕니다. SHControl SW-C가 제어 활성 조건을 판단하고, SeatHeating SW-C가 전달받은 강도에 맞춰 LED4의 PWM 듀티를 설정합니다. SW-C 간 강도는 RTE를 통해 전달합니다.

```mermaid
flowchart LR
    ADC["가변저항 ADC"] --> Dial["HeatingDial SW-C"]
    Dial -->|RTE| Control["SHControl SW-C"]
    Control -->|RTE| Heating["SeatHeating SW-C"]
    Heating --> PWM["PWM"]
    PWM --> LED["LED4"]
```

| ADC 입력 | 강도 | PWM 명령값 | LED4 PWM 설정 듀티 |
| --- | ---: | ---: | ---: |
| 0–254 | 4 | `0x8000` | 100% |
| 255–510 | 3 | `0x4000` | 50% |
| 511–766 | 2 | `0x1500` | 16.41% |
| 767–1023 | 1 | `0x0800` | 6.25% |

LED4 PWM은 **100 Hz · Active Low**로 설정했습니다. 주기 중 LOW 구간에 LED4가 점등하고, 제어를 끈 유휴 상태에서는 HIGH를 유지합니다. 표는 소스와 ECU 설정을 대조한 명령값입니다.

- [SW-C와 RTE 구조](docs/architecture.md)
- [보드 동작과 재현 빌드 검증](docs/validation.md)

## 소스 코드와 보드 시연

| 파일 | 역할 |
| --- | --- |
| [HeatingDial.c](src/HeatingDial.c) | ADC 입력을 읽어 강도 1~4 선택 |
| [SHControl.c](src/SHControl.c) | 활성 조건 적용 및 강도 전달 |
| [SeatHeating.c](src/SeatHeating.c) | 강도별 PWM과 LED4 유휴 출력 제어 |
| [App_SeatHeating.arxml](config/App_SeatHeating.arxml) | SW-C, Port, Runnable과 이벤트 모델 |
| [Build-SeatHeating.ps1](tools/Build-SeatHeating.ps1) | 교육용 기반 프로젝트와 이 저장소의 소스로 ELF 재현 |

[보드 빌드와 시연 절차](docs/board-demo.md)에서 필요한 환경, 실행 명령, CodeWarrior 다운로드 순서, LED4 확인 항목을 확인할 수 있습니다. 재현 빌드에는 로컬의 교육용 `hot_io` 기반 프로젝트와 기존 개발 도구가 필요합니다.
