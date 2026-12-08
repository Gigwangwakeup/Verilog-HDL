# Verilog-HDL

Basys3(Xilinx Artix-7) 보드 실습 기록입니다. MicroBlaze 소프트 프로세서에 AXI4-Lite 커스텀 IP를 직접 만들어 C로 제어하는 AXI 실습과, VGA 타이밍을 RTL로 구현해 화면에 출력하는 VGA 실습이 있습니다.

RTL 설계, SystemVerilog, UVM 검증, RISC-V CPU 기록은 [HDL](https://github.com/Gigwangwakeup/HDL) 저장소에 있습니다.

## 개발 환경

| 항목 | 내용 |
|---|---|
| 보드 | Digilent Basys3 (XC7A35T-1CPG236C) |
| 툴 | Vivado 2020.2, Vitis 2020.2 |
| 언어 | Verilog, SystemVerilog, C |
| 프로세서 | MicroBlaze, 100MHz, LMB BRAM 128KB (AXI 실습) |

## 프로젝트 목록

각 프로젝트의 동작, 주소 맵, 레지스터 구성은 폴더 안의 README에 정리되어 있습니다.

### AXI

| # | 프로젝트 | 내용 | 주요 기술 |
|---|---|---|---|
| 01 | [Microblaze_AXI_GPIO_led_button](basys3/AXI/01.Microblaze_AXI_GPIO_led_button) | 커스텀 GPIO IP 5개로 LED 16개 파도타기, 버튼으로 방향 전환 | AXI4-Lite 슬레이브, CR/ODR/IDR 레지스터, 구조체 포인터 |
| 02 | [Microblaze_AXI_GPIO_UART](basys3/AXI/02.Microblaze_AXI_GPIO_UART) | 커스텀 UART IP로 Pmod JB에 송수신, 받은 글자를 USB 콘솔에 출력 | UART TX/RX FSM, SR/TDR/RDR/CR 레지스터, AXI UART Lite |
| 03 | [Microblaze_AXI_SPI_FND](basys3/AXI/03.Microblaze_AXI_SPI_FND) | 커스텀 SPI 마스터 IP로 보낸 값을 SPI 슬레이브가 받아 FND에 10진수로 표시 | SPI Mode 0, SR/TDR/RDR/BRR 레지스터, Module Reference, SCLK 직접 동작 슬레이브, 토글 CDC |

### VGA

| # | 프로젝트 | 내용 | 주요 기술 |
|---|---|---|---|
| 01 | [vga_smpte_colorbar](basys3/VGA/01.vga_smpte_colorbar) | 640×480@60Hz VGA 타이밍을 직접 구현하고 방송용 화면조정 패턴인 SMPTE 컬러바 출력 ([영상](https://youtu.be/q4n_iV7p6cg)) | VGA 동기 신호, Clocking Wizard(MMCM) 25.175MHz 픽셀 클럭, 4비트 R-2R DAC |

## 폴더 공통 구조

```
<Project>/
├── README.md   프로젝트 설명
├── 00.C/       Vitis 애플리케이션 소스 (main.c, driver/)
├── 01.RTL/     AXI4-Lite 커스텀 IP (hdl, component.xml, drivers)
├── 02.xdc/     Basys3 핀 제약
├── 03.bd/      Block Design 재생성 tcl
├── 04.xsa/     비트스트림을 포함한 하드웨어 플랫폼
└── 05.tb/      테스트벤치 (있는 프로젝트만)
```

VGA 실습은 C와 Block Design이 없어 `01.RTL`, `02.xdc`, `03.ip`(Clocking Wizard 설정 `.xci`)로 구성합니다.

> Vivado, Vitis 생성물(`.runs`, `.cache`, workspace 등)은 올리지 않았습니다. 재현 방법은 각 프로젝트 README에 있습니다.
