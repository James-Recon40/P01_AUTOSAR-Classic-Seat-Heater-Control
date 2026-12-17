# SW-C와 RTE 구조

가변저항의 ADC 입력을 읽는 SW-C, 요청 강도를 결정하는 SW-C, PWM을 설정하는 SW-C로 역할을 나눴습니다.

```mermaid
flowchart LR
    Input["가변저항"] --> ADC["ADC / IoHwAb"]
    ADC --> Dial["HeatingDial SW-C"]
    Dial -->|RTE · 선택 강도| Control["SHControl SW-C"]
    Control -->|RTE · 요청 강도| Output["SeatHeating SW-C"]
    Output --> PWM["PWM / IoHwAb"]
    PWM --> LED["LED4"]
```

| 구성 | 동작 |
| --- | --- |
| HeatingDial | 10 ms Timing Event를 기준으로 ADC 입력을 읽고 강도 1~4를 선택합니다. |
| SHControl | 활성 조건을 적용합니다. 조건이 충족되면 요청 강도를 전달하고, 충족되지 않으면 출력에 강도 0을 요청합니다. |
| SeatHeating | 요청 강도에 맞춰 PWM 듀티를 갱신합니다. 강도 0에서는 유휴 상태로 전환합니다. |
| RTE / OS Task | SW-C 사이에서 강도를 전달하며, 주기 Runnable이 실행되도록 OS Task와 연결합니다. |
| IoHwAb / MCAL | 보드 ADC 입력과 PWM 출력을 애플리케이션에서 사용할 수 있게 연결합니다. |

활성 조건은 실습 구성에서 초기값이 활성인 소프트웨어 변수입니다. LED4는 열선 강도의 대리 출력입니다.
