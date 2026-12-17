# P01. AUTOSAR Classic 기반 열선 시트 강도 제어

가변저항을 돌려 열선 시트 강도를 4단계로 선택하고, 선택한 강도를 MPC5606B 교육용 보드의 LED4 밝기로 표시하는 ECU 교육 프로젝트입니다.

| 항목 | 내용 |
| --- | --- |
| 기간 | 2026.09.29 ~ 2026.10.05 (7일) |
| 환경 | AUTOSAR Classic, MPC5606B, mobilgene C Studio, CodeWarrior Power Architecture, C |
| 직접 수행 | SW-C와 Port 구성, RTE 연결, ECU 설정 및 코드 생성, C 로직 수정, 보드 다운로드 및 LED 동작 확인 |
| 검증 | 교실 보드에서 LED4 밝기 4단계 확인. 후속 재현 빌드에서 PowerPC ELF 생성과 Runnable 3개 연결 확인 |

## 제어 흐름

가변저항의 10비트 ADC 값을 10 ms마다 읽고, 입력을 4구간으로 나눕니다. 강도 설정을 RTE로 전달하고, 출력 컴포넌트가 LED4에 적용할 PWM 듀티를 결정합니다.

| ADC 입력 | 강도 | LED4 PWM 설정 듀티 |
| --- | ---: | ---: |
| 0–254 | 4 | 100% |
| 255–510 | 3 | 50% |
| 511–766 | 2 | 16.41% |
| 767–1023 | 1 | 6.25% |

LED4 PWM은 100 Hz, Active Low 설정입니다. 표는 소스와 ECU 설정을 대조한 명령값입니다.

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
