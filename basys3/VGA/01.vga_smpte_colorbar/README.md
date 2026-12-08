# 01. VGA SMPTE Colorbar

Basys3(Artix-7) FPGA에서 640×480@60Hz VGA 타이밍을 직접 구현하고, 방송용 화면조정 패턴인 **SMPTE 컬러바**를 출력하는 프로젝트입니다.

동작 영상: https://youtu.be/q4n_iV7p6cg

[![동작 영상](https://img.youtube.com/vi/q4n_iV7p6cg/0.jpg)](https://youtu.be/q4n_iV7p6cg)

![결과](VGA_SMPTE_Colorbar_동작사진.jpg)

## 개발 환경

| 항목 | 내용 |
|---|---|
| 보드 | Digilent Basys3 (XC7A35T-1CPG236C) |
| 언어 | SystemVerilog |
| 툴 | Vivado 2020.2 |
| 출력 | VGA (4비트 R-2R DAC, 4096색) |

## 블록 구조

```
clk (100 MHz)
  └─ top_vga_rgb
       ├─ vga_sync_gen
       │    ├─ pclk_gen_25MHz   Clocking Wizard(MMCM) → pclk 25.17301 MHz, locked
       │    ├─ pixel_counter    pclk 로 동작, h_count 0~799, v_count 0~524
       │    │                   리셋 = rst | ~locked
       │    └─ vga_decoder      h_sync, v_sync, de, x_pixel, y_pixel
       └─ vga_rgb_sw            (x, y) 좌표 → SMPTE 컬러바 RGB, sw_color_bar 로 출력 On/Off
```

## VGA 타이밍 (640×480 @ 60Hz)

| 구분 | Visible | Front porch | Sync pulse | Back porch | Total |
|---|---|---|---|---|---|
| 수평 (pixel) | 640 | 16 | 96 | 48 | 800 |
| 수직 (line) | 480 | 10 | 2 | 33 | 525 |

- h_sync, v_sync: Active Low

### 픽셀 클럭

**목표값 계산**
한 프레임은 800 × 525 = 420,000 픽셀이므로, 60Hz를 얻으려면 픽셀 클럭은 800 × 525 × 60 = **25.2 MHz**가 필요합니다.

**VGA 규격값은 25.175 MHz**
VGA는 NTSC 방송 주파수인 59.94Hz(60 / 1.001)를 기준으로 정의되어 있어서, 규격 픽셀 클럭은 800 × 525 × 59.94 ≈ **25.175 MHz**입니다.

### 이전 버전과 비교

| 항목 | 이전: 카운터 분주 | 현재: Clocking Wizard (MMCM) |
|---|---|---|
| 픽셀 클럭 생성 | 100 MHz를 4분주한 enable 펄스 | MMCM으로 만든 별도 클럭 |
| 픽셀 클럭 | 25 MHz | 25.17301 MHz |
| 수평 주파수 | 31.25 kHz | 31.466 kHz |
| 수직 주파수 | 59.52 Hz | 59.936 Hz |
| 규격(25.175 MHz) 대비 오차 | 약 -0.7% | 약 -0.008% |
| VESA 픽셀 클럭 허용 오차 ±0.5% | 벗어남 | 만족 |
| VGA 로직 동작 클럭 | 100 MHz + 25 MHz enable | pclk 25.17301 MHz |

**바꾼 이유**

이전 버전은 모니터에서 정상 출력됐지만, 픽셀 클럭이 규격보다 약 0.7% 낮아 VESA 타이밍의 일반적인 허용 오차(±0.5%)를 벗어났습니다.

카운터 분주로는 이 오차를 줄일 수 없었습니다.
- 100 MHz를 정수로 나누면 25 MHz(÷4) 다음이 33.3 MHz(÷3)라서 그 사이 값을 만들 수 없습니다.
- enable 펄스 간격을 3클럭과 4클럭으로 섞어 평균 주파수를 맞추면, 픽셀 폭이 30 ns와 40 ns로 들쭉날쭉해져 모니터 샘플링과 어긋날 수 있습니다.

그래서 클럭 자체를 규격에 가깝게 만드는 MMCM으로 바꿨습니다.

**Clocking Wizard 설정**

| 항목 | 값 |
|---|---|
| Primitive | MMCM |
| 입력 클럭 | 100 MHz |
| 출력 clk_out1 | 요청 25.175 MHz → 실제 25.17301 MHz |
| Reset | Active High (btnC) |
| locked | 사용 |

MMCM은 리셋 직후나 전원 인가 직후 바로 안정되지 않으므로, `locked`가 1이 되기 전까지는 `rst | ~locked`로 픽셀 카운터를 리셋 상태로 유지합니다.

## 640×480 영상이 큰 모니터에 꽉 차게 보이는 이유

구현한 영상은 640×480이지만, 모니터에 내장된 스케일러가 입력 해상도를 인식해 패널 해상도에 맞게 자동으로 확대해 주기 때문에 더 큰 모니터에서도 화면 가득 표시됩니다.

## SMPTE 컬러바 레이아웃

화면을 세로로 2/3, 1/12, 1/4 비율로 나눴습니다.

| 영역 | y 범위 | 구성 |
|---|---|---|
| 위 | 0 ~ 319 | 75% 컬러바 7개 (막대 폭 91px, 마지막 94px) |
| 가운데 | 320 ~ 359 | Reverse bars |
| 아래 | 360 ~ 479 | -I, 100% White, +Q, Black, PLUGE, Black |

### RGB 값 (4비트, 0~F)

**위: 75% 컬러바**

| 색 | x 범위 | R | G | B |
|---|---|---|---|---|
| 75% White | 0 ~ 90 | B | B | B |
| Yellow | 91 ~ 181 | B | B | 0 |
| Cyan | 182 ~ 272 | 0 | B | B |
| Green | 273 ~ 363 | 0 | B | 0 |
| Magenta | 364 ~ 454 | B | 0 | B |
| Red | 455 ~ 545 | B | 0 | 0 |
| Blue | 546 ~ 639 | 0 | 0 | B |

**가운데: Reverse bars**

| 색 | x 범위 | R | G | B |
|---|---|---|---|---|
| Blue | 0 ~ 90 | 0 | 0 | B |
| Black | 91 ~ 181 | 1 | 1 | 1 |
| Magenta | 182 ~ 272 | B | 0 | B |
| Black | 273 ~ 363 | 1 | 1 | 1 |
| Cyan | 364 ~ 454 | 0 | B | B |
| Black | 455 ~ 545 | 1 | 1 | 1 |
| 75% White | 546 ~ 639 | B | B | B |

**아래**

| 색 | x 범위 | R | G | B |
|---|---|---|---|---|
| -I (남색) | 0 ~ 112 | 0 | 3 | 6 |
| 100% White | 113 ~ 225 | F | F | F |
| +Q (보라) | 226 ~ 338 | 4 | 1 | 7 |
| Black | 339 ~ 454 | 1 | 1 | 1 |
| PLUGE -4% | 455 ~ 484 | 0 | 0 | 0 |
| PLUGE 0% | 485 ~ 514 | 1 | 1 | 1 |
| PLUGE +4% | 515 ~ 545 | 2 | 2 | 2 |
| Black | 546 ~ 639 | 0 | 0 | 0 |

## 설계 포인트

**1. 75% 밝기 적용**
SMPTE 규격의 위쪽 막대는 75% 밝기입니다. 4비트에서 15 × 0.75 = 11.25이므로 가장 가까운 `4'hB`(11)를 사용했습니다. 그래서 첫 번째 막대가 흰색이 아닌 밝은 회색으로 나옵니다.

**2. 4비트 DAC 한계에 맞춘 PLUGE 구현**
PLUGE는 기준 검정보다 4% 어두운 칸, 같은 칸, 4% 밝은 칸으로 모니터 밝기를 조정하는 영역입니다. Basys3의 R-2R DAC는 0V 아래 전압을 낼 수 없고, 한 단계가 1/15 ≈ 6.7%라서 규격 그대로는 세 칸이 구분되지 않습니다.
그래서 **기준 검정을 `1`로 올리고**, PLUGE를 `0 / 1 / 2`로 구성해 -4%, 0%, +4%의 상대 관계를 DAC 한 단계 단위로 재현했습니다.

**3. -I, +Q 색상**
-I, +Q는 아날로그 NTSC의 색 위상 기준 신호라 RGB로 정해진 값이 없습니다. YCbCr 기준값을 RGB로 환산한 근사치를 4비트로 옮겨 사용했습니다.

## 핀 배치 (Basys3)

| 신호 | 핀 | 비고 |
|---|---|---|
| clk | W5 | 100 MHz |
| rst | U18 | btnC |
| sw_color_bar | V17 | sw[0], 컬러바 출력 On/Off |
| port_red[3:0] | G19, H19, J19, N19 | VGA |
| port_green[3:0] | J17, H17, G17, D17 | VGA |
| port_blue[3:0] | N18, L18, K18, J18 | VGA |
| h_sync / v_sync | P19 / R19 | VGA |

## 폴더 구성

| 폴더 | 내용 |
|---|---|
| `01.RTL` | `top_vga_rgb.sv`, `vga_sync_gen.sv`, `vga_rgb_sw.sv` |
| `02.xdc` | Basys3 핀 제약 |
| `03.ip` | Clocking Wizard 설정 파일 (`clk_wiz_0.xci`) |

## 재현 방법

1. Vivado 2020.2에서 Basys3 보드(XC7A35T-1CPG236C)로 새 프로젝트를 만듭니다.
2. Design Sources에 `01.RTL`의 `.sv` 파일 3개를 추가합니다.
3. Design Sources에 `03.ip/clk_wiz_0.xci`를 추가하고 Generate Output Products를 실행합니다.
4. Constraints에 `02.xdc/Basys-3-Master.xdc`를 추가합니다.
5. 비트스트림을 생성해 보드에 다운로드하고 VGA 모니터를 연결합니다.
6. sw[0]을 올리면 컬러바가 출력되고, btnC는 리셋입니다.

## Contact

- GitHub: https://github.com/Gigwangwakeup
- LinkedIn: https://www.linkedin.com/in/%EA%B8%B0%EA%B4%91-%EC%9D%B4-538212345/
- Email: lmop624@naver.com

---

이 README는 Claude(AI)로 정리했습니다.
