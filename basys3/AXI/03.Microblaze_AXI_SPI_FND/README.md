# 03. MicroBlaze SPI FND

Basys3 보드의 MicroBlaze가 C 코드로 AXI4-Lite SPI 마스터 IP(`spi_1.0`)의 레지스터에 값을 쓰면, SPI 슬레이브(`spi_fnd_controller`)가 그 값을 받아 FND 4자리에 10진수로 표시하는 실습입니다.

이 폴더에는 **v1**(SCLK를 100MHz로 동기화하는 슬레이브)과 **v2**(SCLK로 직접 동작하는 슬레이브)가 함께 있습니다. 바뀐 파일만 각 폴더 안의 `v1`, `v2`로 나눴습니다. v1만 올라가 있던 시점은 태그 [`v1-sync-slave`](https://github.com/Gigwangwakeup/Verilog-HDL/tree/v1-sync-slave/basys3/AXI/03.Microblaze_AXI_SPI_FND)에 남아 있습니다.

동작 영상(v1): https://youtu.be/ngjX6M4hAqI

프로젝트 정리 슬라이드(PDF): [SPI_FND_slides.pdf](SPI_FND_slides.pdf)

[![동작 영상](https://img.youtube.com/vi/ngjX6M4hAqI/0.jpg)](https://youtu.be/ngjX6M4hAqI)

## 한눈에 보기

| 항목 | 내용 |
|---|---|
| 구분 | 교육과정 실습, 2026.11 |
| 보드 | Digilent Basys3 (XC7A35T-1CPG236C) |
| 툴 | Vivado 2020.2, Vitis 2020.2 |
| 언어 | Verilog, SystemVerilog(테스트벤치), C |
| 클럭 | 100MHz (Clocking Wizard) |
| SPI | Mode 0 (CPOL 0, CPHA 0), MSB 먼저, 8비트 |
| 최대 SCLK | v1 12.5MHz (시뮬레이션), v2 50MHz (보드 확인, 마스터의 최대 속도) |
| 결과 | SCLK 50MHz에서 `fnd_write(170)`을 보내면 v1은 `0085`, v2는 `0170` 표시 |

## v1 → v2 변경 기록

바뀐 파일과 줄은 태그 비교에서 바로 볼 수 있습니다: [v1-sync-slave...v2](https://github.com/Gigwangwakeup/Verilog-HDL/compare/v1-sync-slave...v2)

| 항목 | v1 | v2 |
|---|---|---|
| `spi_slave` 클럭 | 100MHz 시스템 클럭. SCLK, CSN을 3단 플립플롭으로 동기화해 에지 검출 | SCLK로 직접 동작. 상승 에지 수신, 하강 에지 송신, CSN은 비동기 리셋 |
| bit7 출력 | CSN 하강 에지를 검출해 `miso_r`에 출력 | CSN이 내려가면 `tx_data[7]`이 조합 경로로 바로 MISO에 나감 |
| `done` | 1클럭 펄스 | 바이트를 받을 때마다 뒤집히는 토글 |
| 클럭 도메인 넘김 | 비트마다 (SCLK 자체를 동기화) | 바이트당 한 번 (`spi_receiver`가 `done` 토글만 3단 동기화하고, 바뀐 순간 `rx_data`를 저장) |
| 최대 SCLK | 12.5MHz (시뮬레이션) | 50MHz까지 확인 (마스터 상한) |
| `00.C/main.c` | `BRR = 49`, `fnd_write(255)` | `BRR = 0`, `fnd_write(170)` |
| `02.xdc` 클럭 포트 | `clk` (Block Design 포트 이름과 다름) | `sys_clock` (Block Design 포트 이름과 맞춤) |

바뀐 파일이 있는 `00.C`, `01.RTL`, `02.xdc`, `04.xsa`는 폴더 안을 `v1`, `v2`로 나눴습니다. 두 폴더 안의 파일 이름은 같습니다. 바뀌지 않은 IP(`01.RTL/spi_1.0`), `03.bd`, `05.tb`는 공통으로 하나만 둡니다.

### 왜 바꿨나

v1 슬레이브는 SCLK 에지를 100MHz로 3단 동기화한 뒤 찾기 때문에 실제 에지보다 약 3클럭 늦게 알아챕니다. SCLK 반주기가 이보다 짧으면 MOSI가 이미 다음 비트로 바뀐 뒤에 읽습니다. MISO는 출력 레지스터 1클럭이 더해져 한 단계 먼저 깨집니다.

| clk_div | SCLK | v1 MOSI | v1 MISO | v2 MOSI | v2 MISO |
|---|---|---|---|---|---|
| 0 | 50 MHz | 0/5 | 0/5 | 5/5 | 5/5 |
| 1 | 25 MHz | 0/5 | 0/5 | 5/5 | 5/5 |
| 2 | 16.7 MHz | 5/5 | 0/5 | 5/5 | 5/5 |
| 3 | 12.5 MHz | 5/5 | 5/5 | 5/5 | 5/5 |
| 4 | 10 MHz | 5/5 | 5/5 | 5/5 | 5/5 |

연속 5회 전송 중 맞은 횟수, 시뮬레이션 결과입니다. 마스터는 IP 안의 `spi_master`를 그대로 썼습니다.

### 보드 결과

같은 C 코드(`00.C/v2/main.c`: `BRR = 0`, SCLK 50MHz, `fnd_write(170)`)를 v1과 v2 비트스트림에 각각 올렸습니다. `04.xsa/v1`과 `04.xsa/v2`의 xsa로 그대로 재현할 수 있습니다.

| v1: `0085` | v2: `0170` |
|---|---|
| ![v1 SCLK 50MHz](images/v1_sclk50mhz_0085.jpg) | ![v2 SCLK 50MHz](images/v2_sclk50mhz_0170.jpg) |

170(`1010_1010`)이 85(`0101_0101`)로 바뀐 것은 v1이 MOSI를 한 비트씩 늦게 읽었다는 뜻입니다. 시뮬레이션에서 예측한 85와 보드 결과가 같았습니다. 0과 1이 번갈아 나오는 패턴이라 한 비트만 밀려도 모든 비트가 뒤집혀 결과가 분명하게 보입니다.

v2는 보드에서 `BRR = 49`(1MHz), `3`(12.5MHz), `0`(50MHz) 세 단계를 모두 확인했습니다.

## 목차

1. [시스템 구조](#1-시스템-구조)
2. [레지스터 맵과 C 코드](#2-레지스터-맵과-c-코드)
3. [슬레이브 내부 구조](#3-슬레이브-내부-구조)
4. [검증 과정](#4-검증-과정)
5. [MISO 오류 원인 (v1)](#5-miso-오류-원인-v1)
6. [MISO 오류 수정 (v1)](#6-miso-오류-수정-v1)
7. [보드 동작 결과](#7-보드-동작-결과)
8. [시연 영상](#8-시연-영상)
9. [개선 방향](#9-개선-방향)
10. [정리](#10-정리)
11. [폴더 구성](#폴더-구성)
12. [재현 방법](#재현-방법)

## 1. 시스템 구조

![시스템 구조](images/slide02.png)

SPI 마스터(`spi_0`)는 AXI4-Lite IP로 패키징했고, SPI 슬레이브와 FND 표시 로직은 IP로 묶지 않고 Add Module(Module Reference)로 RTL을 그대로 넣었습니다. SPI 네 선은 칩 안에서 바로 이어져 보드 핀으로 나가지 않습니다. v2에서 슬레이브는 SCLK로 동작하고, FND 쪽은 100MHz 클럭으로 동작합니다.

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

C 코드는 Xilinx 드라이버 함수 없이 레지스터 주소를 포인터 매크로로 잡아 접근합니다. `00.C/v1/main.c`는 `BRR = 49`(1MHz)로 `fnd_write(255)`를, `00.C/v2/main.c`는 `BRR = 0`(50MHz)으로 `fnd_write(170)`을 1초마다 보냅니다.

## 3. 슬레이브 내부 구조

![슬레이브 내부 구조 (v1)](images/slide04.png)

위 그림은 v1 구조입니다. v2에서는 `spi_slave`가 바뀌고 `spi_receiver`가 추가됐습니다.

| 모듈 | 클럭 | 역할 |
|---|---|---|
| `spi_slave` | SCLK | SCLK 상승에서 MOSI 수신, 하강에서 MISO 송신. CSN이 1이면 비트 카운터를 비동기 리셋. 8비트를 받으면 `rx_data`를 갱신하고 `done`을 뒤집음. 첫 하강 에지에 `tx_data`를 시프트 레지스터에 저장해서, 그 뒤로는 `tx_data`가 바뀌어도 송신에 영향 없음 |
| `spi_receiver` | 100MHz | `done` 토글을 3단 플립플롭으로 동기화하고, 값이 바뀐 순간 `rx_data`를 저장 |
| `fnd_controller` | 100MHz | 받은 값을 FND로 표시하고, 같은 값을 `tx_data`로 되돌려 다음 전송 때 MISO로 내보냄 |
| `digit_splitter` | 조합 | 8비트 값을 1, 10, 100, 1000의 자리로 나눔 |
| `fnd_com_sel` | 100MHz | 약 2.08ms(208,333클럭)마다 자리 선택을 바꿈 |
| `mux_4x1`, `bcd` | 100MHz | 선택된 자리의 숫자를 7세그먼트 패턴(active low)으로 바꿈 |

`rx_data` 8비트는 따로 동기화하지 않습니다. 비트마다 동기화하면 비트끼리 지연이 달라 섞인 값이 잡힐 수 있어서, `done` 토글 1비트만 동기화하고 데이터는 멈춰 있을 때 읽습니다. `rx_data`는 `done`과 같은 SCLK 에지에서 바뀌고, 다음 바이트는 50MHz에서도 최소 160ns 뒤에 오므로 동기화(약 30ns)가 끝날 때까지 그대로 있습니다.

## 4. 검증 과정

![검증 과정 (v1)](images/slide05.png)

`05.tb/tb_spi_system.sv`는 `spi_master`와 `spi_slave`를 바로 연결해 MOSI와 MISO가 모두 맞는지 5번 연속 전송으로 확인합니다. 결과는 `MOSI: 3c -> 3c   MISO: a5 -> a5   OK` 형식으로 찍힙니다. 이 슬레이브 테스트벤치는 AI로 작성했습니다(슬라이드 표기 그대로).

시뮬레이션 소스에는 `05.tb/spi_master.v`와 `01.RTL/v1/spi_fnd_controller.v`(`spi_slave`가 들어 있음)를 함께 넣어야 합니다. 이 TB는 v1 기준입니다. v2의 `done`은 바이트마다 뒤집히는 토글이라, `@(posedge s_done)`으로 기다리면 두 번에 한 번만 진행됩니다. `05.tb/spi_master.v`는 IP 안의 `spi_master`와 같은 코드를 따로 떼어 둔 파일입니다.

## 5. MISO 오류 원인 (v1)

![MISO 오류 원인](images/slide06.png)

5회 연속 전송 테스트벤치에서 1회차만 맞고 2회차부터 MISO가 한 비트씩 밀렸습니다. SCLK 동기화 레지스터의 리셋 값이 1이라, 1회차에만 가짜 SCLK 하강 에지가 생겨 bit7이 나갔기 때문입니다.

## 6. MISO 오류 수정 (v1)

![MISO 오류 수정](images/slide07.png)

동기화 레지스터 리셋 값을 0으로 바꾸고, CSN 하강 에지에서 `tx_data[7]`을 바로 MISO로 내보내도록 고쳤습니다. v1의 최종 코드는 태그 `v1-sync-slave`에 있습니다.

```verilog
if (csn_negedge) begin
    tx_shift_reg <= {tx_data[6:0],1'b0};
    miso_r <= tx_data[7];
    busy_r <= 1'b1;
end
```

## 7. 보드 동작 결과

![보드 동작 결과 (v1)](images/slide08.png)

## 8. 시연 영상

![시연 영상 (v1)](images/slide09.png)

`fnd_write(128)`에서 `fnd_write(255)`로 바꿔 다시 빌드하면 FND가 `0128`에서 `0255`로 바뀝니다. 영상: https://youtu.be/ngjX6M4hAqI

## 9. 개선 방향

![개선 방향](images/slide10.png)

v1에서 세운 개선 방향입니다. v2에서 이대로 구현했고, 결과는 위 [v1 → v2 변경 기록](#v1--v2-변경-기록)에 있습니다.

## 10. 정리

1. **연속 전송으로 검증**: 첫 전송만 확인하는 TB였다면 MISO 버그는 1회차만 맞는 동작 뒤에 숨어 있었습니다.
2. **SPI 동작 방식 기준으로 수정**: 리셋 값으로 만든 가짜 SCLK 하강 에지는 리셋 직후 1회차에만 동작했습니다. SPI mode 0 규칙대로 CSN 하강 에지에서 bit7이 나가도록 바꿨습니다.
3. **동기화를 비트에서 바이트로**: SCLK를 비트마다 동기화하던 슬레이브를 SCLK로 직접 동작시키고, 수신 완료 토글만 시스템 클럭으로 넘겼습니다. SCLK 50MHz에서 v1은 `0085`, v2는 `0170`을 표시했습니다.

## 폴더 구성

| 폴더 | 내용 |
|---|---|
| `00.C/v1`, `00.C/v2` | Vitis 애플리케이션 `main.c` |
| `01.RTL/spi_1.0` | AXI4-Lite SPI 마스터 IP (hdl, component.xml) |
| `01.RTL/v1`, `01.RTL/v2` | `spi_fnd_controller.v`: SPI 슬레이브와 FND 컨트롤러 (Block Design Module Reference) |
| `02.xdc/v1`, `02.xdc/v2` | Basys3 핀 제약 |
| `03.bd` | Block Design 재생성 tcl (`spi_design_1.tcl`) |
| `04.xsa/v1`, `04.xsa/v2` | 비트스트림을 포함한 하드웨어 플랫폼 |
| `05.tb` | SPI 마스터, 슬레이브 연결 테스트벤치 |
| `images` | 슬라이드 PNG, v1/v2 SCLK 50MHz 보드 사진 |
| `SPI_FND_slides.pdf` | 프로젝트 정리 슬라이드 (v2 결과 포함 12장) |

## 재현 방법

1. Vivado 2020.2에서 Basys3 보드로 새 프로젝트를 만듭니다.
2. Settings의 IP Repository에 `01.RTL` 폴더를 추가합니다.
3. Design Sources에 `01.RTL/v2/spi_fnd_controller.v`를 추가합니다(v1은 `01.RTL/v1`). Block Design이 이 모듈을 참조하므로 tcl보다 먼저 넣어야 합니다. 두 파일은 모듈 이름이 같으므로 한 프로젝트에 하나만 넣습니다.
4. Tcl Console에서 `source 03.bd/spi_design_1.tcl`로 Block Design을 만듭니다.
5. Block Design에서 HDL Wrapper를 만들고 `02.xdc/v2`의 제약 파일을 추가합니다.
6. 비트스트림을 생성하고 File > Export > Export Hardware에서 Include bitstream으로 XSA를 내보냅니다. 1~6단계를 건너뛰려면 `04.xsa/v2`의 xsa를 그대로 써도 됩니다. v1과 비교하려면 `04.xsa/v1`을 씁니다.
7. Vitis 2020.2에서 XSA로 Platform Project를 만들고, Empty Application(C)을 만든 뒤 `00.C/v2/main.c`를 `src`에 넣고 빌드합니다.
8. Program FPGA 후 Run As > Launch Hardware로 실행하면 FND에 `0170`이 표시됩니다.

## 참고

- 보드에서 확인한 것은 MOSI에서 FND까지의 경로입니다. MISO(echo)는 시뮬레이션에서 10MHz부터 50MHz까지 모두 맞았지만, `main.c`가 RDR을 읽지 않아 보드에서는 확인하지 않았습니다.
- v2 슬레이브는 SCLK를 클럭으로 씁니다. SCLK는 `spi_0` 안의 플립플롭 출력이라 Vivado가 클럭으로 자동 인식하지 않으므로, 지금 타이밍 리포트에는 슬레이브 쪽 경로가 검사되지 않습니다. 정확히 보려면 XDC에 SCLK를 generated clock으로 정의해야 합니다.
- `fnd_write()`는 SPI가 전송 중이면 값을 버립니다. 지금은 1초 간격이라 문제가 없지만, 빠르게 연속으로 보내려면 `busy`가 0이 될 때까지 기다려야 합니다.
- 슬레이브는 받은 값을 다음 전송 때 MISO로 돌려보내므로, RDR에는 한 번 앞의 전송값이 들어옵니다.
- `digit_splitter`의 입력이 8비트라 최대 255까지만 표시되고, 1000의 자리는 항상 0입니다.
- `05.tb/spi_master.v`와 IP의 `spi_master`는 같은 내용이라, 한쪽을 고치면 다른 쪽도 맞춰야 합니다.
- v1의 `02.xdc`는 클럭 핀(W5) 제약이 `clk` 포트 이름으로 적혀 있어 Block Design의 클럭 포트(`sys_clock`)와 맞지 않았습니다. v2에서 `sys_clock`으로 고쳤습니다.

## Contact

- GitHub: https://github.com/Gigwangwakeup
- LinkedIn: https://www.linkedin.com/in/%EA%B8%B0%EA%B4%91-%EC%9D%B4-538212345/
- Email: lmop624@naver.com

---

이 README는 Claude(AI)로 정리했습니다.
