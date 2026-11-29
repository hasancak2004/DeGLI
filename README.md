# DeGLI on FPGA

FPGA implementation of **DeGLI (Deep Griffin–Lim Iteration)**, a DNN-assisted phase reconstruction algorithm for audio, developed by the **ITU Yonga** digital design team for the **AMD Open Hardware Competition 2026**.

This repository contains my contributions to the project, written in SystemVerilog and verified in AMD Vivado.

## My Contributions

| Module | Description | Status |
|---|---|---|
| **Sigmoid unit** | LUT-based sigmoid activation using symmetry, σ(−x) = 1 − σ(x) | Designed, simulated, benchmarked |
| **DeGLI control FSM** | 13-state controller sequencing STFT → DNN layers → iSTFT over iterations | Designed, simulated |
| **Weight ROM** | Block-RAM ROM holding ~112k INT8 network weights | Designed, simulated |
| **I2S driver** | Audio interface for the ADAU1761 codec (RX/TX cores, async FIFO) | Designed, simulated |

## Sigmoid Unit

A hardware-friendly replacement for the sigmoid function, which is too costly to compute directly on an FPGA.

- **Input:** 16-bit signed Q8.8. **Output:** 8-bit unsigned Q0.8 (0–255 represents 0–~1).
- Only the **positive half** of the curve is stored in Block RAM. Negative inputs are computed as `255 − LUT(|x|)`, which halves the memory size.
- Inputs with |x| ≥ 8 saturate to the last table entry.
- **Latency:** 1 clock cycle (synchronous BRAM read).

Three memory depths were compared with a figure of merit (FoM) that rewards accuracy and penalizes latency and resource usage:

```
FoM = Accuracy² / ( Latency × (0.2·BRAM + 0.005·LUT + 1.0·DSP) )
```

| Depth | MAE | Max Error | Accuracy | LUT | BRAM | DSP | FoM |
|---|---|---|---|---|---|---|---|
| 2¹⁰ | 0.001907 | 0.003861 | 99.8093% | 33 | 0.5 | 0 | 37,592.06 |
| **2¹¹** | **0.001897** | **0.003861** | **99.8103%** | **33** | **0.5** | **0** | **37,592.81** |
| 2¹² | 0.001895 | 0.003861 | 99.8105% | 35 | 1 | 0 | 26,565.69 |

**The 2¹¹-entry design was selected:** it has the highest FoM. Going to 2¹² doubles the BRAM for almost no accuracy gain.

## DeGLI Control FSM

The main state machine that coordinates the pipeline:

`IDLE → STFT_RUN → Q15_TO_INT8 → FEATURE_PREP → DNN_LAYER0–3 → RESIDUAL_SUB → ITER_CHECK → INT8_TO_Q15 → ISTFT_RUN → DONE`

The FSM repeats for a configurable number of iterations (`MAX_ITER`, default 10) and handles the start/done handshakes with the STFT, DNN and iSTFT blocks.

## Weight ROM

- Stores ~112,000 INT8 weights from the quantization-aware-trained (QAT) network in Block RAM (17-bit address).
- Python scripts convert the trained `.npz` weights into a `.hex` file that Vivado loads at initialization.

## I2S Driver (ADAU1761)

- Separate RX and TX cores, an asynchronous FIFO for clock-domain crossing, and a clocking wizard for the codec master clock.
- Serial-to-parallel conversion of 16-bit audio samples at a ~3.07 MHz bit clock, verified in simulation.
- This driver was designed and simulated but not used in the final team design.

## Repository Structure

| Path | Contents |
|---|---|
| `sigmoid_FoM/` | Sigmoid RTL, testbench, ROM file, waveform and FoM report |
| `ÖDEV/Part 1/degli_fsm/` | Control FSM and testbench |
| `ÖDEV/Part 1/weight_rom/` | Weight ROM, testbench and Python conversion scripts |
| `ÖDEV/Part 1/i2s_driver/` | I2S driver sources and testbench |
| `*.md`, `*.pdf` (top level) | Research notes on the algorithm and sigmoid approximation |

## How to Simulate

1. Create an RTL project in AMD Vivado (Artix-7 or any 7-series part).
2. Add the module's `.sv` file as a design source. For the sigmoid unit, also add `sigmoid_sym_rom.mem`.
3. Add the matching `_tb.sv` file as a simulation source and set it as top.
4. Run **Behavioral Simulation**.

## Tools

SystemVerilog · AMD Vivado · Python (NumPy)

---
*Author: Hasan Sancak, Istanbul Technical University. Part of the ITU Yonga team.*
