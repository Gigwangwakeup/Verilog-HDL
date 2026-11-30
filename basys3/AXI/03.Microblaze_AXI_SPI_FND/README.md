# 03. MicroBlaze SPI FND

Basys3 보드의 MicroBlaze가 C 코드로 AXI4-Lite SPI 마스터 IP(`spi_1.0`)의 레지스터에 값을 쓰면, SPI 슬레이브(`spi_fnd_controller`)가 그 값을 받아 FND 4자리에 10진수로 표시하는 실습입니다.

동작 영상: https://youtu.be/ngjX6M4hAqI

[![동작 영상](https://img.youtube.com/vi/ngjX6M4hAqI/0.jpg)](https://youtu.be/ngjX6M4hAqI)

## 한눈에 보기

| 항목 | 내용 |
|---|---|
| 구분 | 교육과정 실습, 2026.11 |
| 보드 | Digilent Basys3 (XC7A35T-1CPG236C) |
| 툴 | Vivado 2020.2, Vitis 2020.2 |
| 언어 | Verilog, SystemVerilog(테스트벤치), C |
| 클럭 | 100MHz (Clocking Wizard) |
| SPI | Mode 0 (CPOL 0, CPHA 0), MSB 먼저, 8비트, SCLK 1MHz (`BRR = 49`) |
| 결과 | `fnd_write(128)`은 `0128`, `fnd_write(0xff)`는 `0255`로 표시 |

## 목차

1. [시스템 구조](#1-시스템-구조)
2. [레지스터 맵과 C 코드](#2-레지스터-맵과-c-코드)
3. [슬레이브 내부 구조](#3-슬레이브-내부-구조)
4. [검증 과정](#4-검증-과정)
5. [MISO 오류 원인](#5-miso-오류-원인)
6. [MISO 오류 수정](#6-miso-오류-수정)
7. [보드 동작 결과](#7-보드-동작-결과)
8. [시연 영상](#8-시연-영상)
9. [개선 방향](#9-개선-방향)
10. [정리](#10-정리)
11. [폴더 구성](#폴더-구성)
12. [재현 방법](#재현-방법)

## 1. 시스템 구조

![시스템 구조](images/slide02.png)

SPI 마스터(`spi_0`)는 AXI4-Lite IP로 패키징했고, SPI 슬레이브와 FND 표시 로직은 IP로 묶지 않고 Add Module(Module Reference)로 RTL을 그대로 넣었습니다. 마스터와 슬레이브는 같은 100MHz 클럭을 쓰고, SPI 네 선은 칩 안에서 바로 이어져 보드 핀으로 나가지 않습니다.

| 장치 | 베이스 주소 | 연결 |
|---|---|---|
| AXI UART Lite | 0x4060_0000 | USB-UART (콘솔) |
| spi_0 | 0x44A0_0000 | 내부에서 `spi_fnd_controller_0`와 연결 |
| LMB BRAM | 0x0000_0000 | 명령어, 데이터 메모리 128KB |

가운데 버튼(BTNC)은 시스템 리셋입니다.

## 2. 레지스터 맵과 C 코드

![레지스터 맵과 C 코드](images/slide03.png)

AXI4-Lite 슬레이브(`spi_v1_0_S00_AXI.v`)의 레지스터 4개가 `spi_v1_0.v` 안의 `spi_master` FSM(IDLE, START, DATA, STOP)에 연결됩니다.

| 오프셋 | 레지스터 | 접근 | 설명 |
|---|---|---|---|
| 0x0 | SR | R | bit0 `busy`(전송 중), bit1 `ready_flag`(수신 데이터 있음) |
| 0x4 | TDR | R/W | 하위 8비트에 쓰면 그 클럭에 `start` 펄스가 나가 전송 시작 |
| 0x8 | RDR | R | 전송이 끝나면(`done`) MISO로 받은 값이 들어옴. 읽으면 `ready_flag`가 0으로 내려감 |
| 0xC | BRR | R/W | 하위 8비트 `clk_div`. `SCLK = 100MHz / (2 × (clk_div + 1))` |

```verilog
2'h0 : reg_data_out <= {{30{1'b0}}, ready_flag, busy};
2'h1 : reg_data_out <= spi_tdr;
2'h2 : reg_data_out <= spi_rdr;
2'h3 : reg_data_out <= spi_brr;
```

C 코드는 Xilinx 드라이버 함수 없이 레지스터 주소를 포인터 매크로로 잡아 접근합니다. 슬라이드의 예시는 `fnd_write(128)`이고, 지금 `00.C/main.c`는 `fnd_write(255)`를 1초마다 보냅니다.

## 3. 슬레이브 내부 구조

![슬레이브 내부 구조](images/slide04.png)

| 모듈 | 역할 |
|---|---|
| `spi_slave` | SCLK, CSN을 3단 플립플롭으로 동기화해 에지를 검출. SCLK 상승에서 MOSI 수신, 하강에서 MISO 송신. CSN이 올라가면 `rx_data`를 갱신 |
| `fnd_controller` | 받은 값을 FND로 표시하고, 같은 값을 `tx_data`로 되돌려 다음 전송 때 MISO로 내보냄 |
| `digit_splitter` | 8비트 값을 1, 10, 100, 1000의 자리로 나눔 |
| `fnd_com_sel` | 약 2.08ms(208,333클럭)마다 자리 선택을 바꿈 |
| `mux_4x1`, `bcd` | 선택된 자리의 숫자를 7세그먼트 패턴(active low)으로 바꿈 |

## 4. 검증 과정

![검증 과정](images/slide05.png)

`05.tb/tb_spi_system.sv`는 `spi_master`와 `spi_slave`를 바로 연결해 MOSI와 MISO가 모두 맞는지 5번 연속 전송으로 확인합니다. 결과는 `MOSI: 3c -> 3c   MISO: a5 -> a5   OK` 형식으로 찍힙니다. 이 슬레이브 테스트벤치는 AI로 작성했습니다(슬라이드 표기 그대로).

시뮬레이션 소스에는 `05.tb/spi_master.v`와 `01.RTL/spi_fnd_controller.v`(`spi_slave`가 들어 있음)를 함께 넣어야 합니다. `05.tb/spi_master.v`는 IP 안의 `spi_master`와 같은 코드를 따로 떼어 둔 파일입니다.

## 5. MISO 오류 원인

![MISO 오류 원인](images/slide06.png)

5회 연속 전송 테스트벤치에서 1회차만 맞고 2회차부터 MISO가 한 비트씩 밀렸습니다. SCLK 동기화 레지스터의 리셋 값이 1이라, 1회차에만 가짜 SCLK 하강 에지가 생겨 bit7이 나갔기 때문입니다.

## 6. MISO 오류 수정

![MISO 오류 수정](images/slide07.png)

동기화 레지스터 리셋 값을 0으로 바꾸고, CSN 하강 에지에서 `tx_data[7]`을 바로 MISO로 내보내도록 고쳤습니다. 지금 `spi_fnd_controller.v`에 들어 있는 코드가 최종 버전입니다.

```verilog
if (csn_negedge) begin
    tx_shift_reg <= {tx_data[6:0],1'b0};
    miso_r <= tx_data[7];
    busy_r <= 1'b1;
end
```

## 7. 보드 동작 결과

![보드 동작 결과](images/slide08.png)

## 8. 시연 영상

![시연 영상](images/slide09.png)

`fnd_write(128)`에서 `fnd_write(255)`로 바꿔 다시 빌드하면 FND가 `0128`에서 `0255`로 바뀝니다. 영상: https://youtu.be/ngjX6M4hAqI

## 9. 개선 방향

![개선 방향](images/slide10.png)

## 10. 정리

![정리](images/slide11.png)

## 폴더 구성

| 폴더 | 내용 |
|---|---|
| `00.C` | Vitis 애플리케이션 `main.c` |
| `01.RTL/spi_1.0` | AXI4-Lite SPI 마스터 IP (hdl, component.xml) |
| `01.RTL/spi_fnd_controller.v` | SPI 슬레이브와 FND 컨트롤러 (Block Design Module Reference) |
| `02.xdc` | Basys3 핀 제약 |
| `03.bd` | Block Design 재생성 tcl (`spi_design_1.tcl`) |
| `04.xsa` | 비트스트림을 포함한 하드웨어 플랫폼 |
| `05.tb` | SPI 마스터, 슬레이브 연결 테스트벤치 |
| `images` | 발표 슬라이드 PNG |

## 재현 방법

1. Vivado 2020.2에서 Basys3 보드로 새 프로젝트를 만듭니다.
2. Settings의 IP Repository에 `01.RTL` 폴더를 추가합니다.
3. Design Sources에 `01.RTL/spi_fnd_controller.v`를 추가합니다. Block Design이 이 모듈을 참조하므로 tcl보다 먼저 넣어야 합니다.
4. Tcl Console에서 `source 03.bd/spi_design_1.tcl`로 Block Design을 만듭니다.
5. Block Design에서 HDL Wrapper를 만들고 `02.xdc`의 제약 파일을 추가합니다.
6. 비트스트림을 생성하고 File > Export > Export Hardware에서 Include bitstream으로 XSA를 내보냅니다. 1~6단계를 건너뛰려면 `04.xsa`의 파일을 그대로 써도 됩니다.
7. Vitis 2020.2에서 XSA로 Platform Project를 만들고, Empty Application(C)을 만든 뒤 `00.C/main.c`를 `src`에 넣고 빌드합니다.
8. Program FPGA 후 Run As > Launch Hardware로 실행하면 FND에 `0255`가 표시됩니다.

## 참고

- `fnd_write()`는 SPI가 전송 중이면 값을 버립니다. 지금은 1초 간격이라 문제가 없지만, 빠르게 연속으로 보내려면 `busy`가 0이 될 때까지 기다려야 합니다.
- 슬레이브는 받은 값을 다음 전송 때 MISO로 돌려보내므로, RDR에는 한 번 앞의 전송값이 들어옵니다. 지금 `main.c`는 RDR을 읽지 않습니다.
- `digit_splitter`의 입력이 8비트라 최대 255까지만 표시되고, 1000의 자리는 항상 0입니다.
- `05.tb/spi_master.v`와 IP의 `spi_master`는 같은 내용이라, 한쪽을 고치면 다른 쪽도 맞춰야 합니다.
- `02.xdc`의 클럭 핀(W5) 제약은 `clk` 포트 이름으로 적혀 있지만 Block Design의 클럭 포트는 `sys_clock`입니다. 클럭 입력은 Clocking Wizard의 보드 설정으로 잡힙니다.

## Contact

- GitHub: https://github.com/Gigwangwakeup
- LinkedIn: https://www.linkedin.com/in/%EA%B8%B0%EA%B4%91-%EC%9D%B4-538212345/
- Email: gigwangwakeup@gmail.com

---

이 README는 Claude(AI)로 정리했습니다.
