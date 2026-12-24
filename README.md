# Programmable 2-Digit BCD Mod-N Up-Counter (AMD Spartan-7 FPGA)

A fully synchronous, hardware-verified **Programmable Mod-N BCD Up-Counter (`00` to `N − 1`)** written in **Verilog HDL** for the **Real Digital Boolean Board** (**AMD Xilinx Spartan-7 `XC7S50CSGA324-1`**).

![Real Digital Boolean Board - AMD Spartan-7](docs/spartan7_board.jpeg)

---

## Key Engineering Highlights
- **Single-Clock-Domain Architecture (`100 MHz`):** Clocks every flip-flop from the global `100 MHz` clock and drives logic with single-cycle (`10 ns`) enable pulses (`en_1hz`, `en_1khz`, `en_100hz`) to avoid clock-tree routing skew and hold-time violations.
- **3-Stage Pushbutton Conditioning:** Reduces metastability and mechanical switch bounce on `BTN[0]` (Run/Pause) and `BTN[1]` (Reset) using a 2-FF synchronizer, a `20 ms` shift-register filter (`100 Hz` sample rate), and a rising-edge pulse detector.
- **Dynamic Modulus & Fault Protection:** Uses `(curr_val + 1) >= mod_val` so reducing `N` via `SW[7:0]` mid-count wraps cleanly to `00` on the next `1 Hz` tick. Automatically asserts `LED15` and masks `D3D2` as `--` when `N = 00` or any switch nibble exceeds `9` (`0xA`–`0xF`).
- **Flicker-Free 7-Segment Multiplexing:** Scans all 4 digits at `250 Hz` (`1 ms` per digit) displaying `NN.CC` (`DP2` lit as decimal separator), paired with a `0.5 s` `LED0` indicator pulse on every rollover.

---

## System Architecture

### RTL Block Diagram
![RTL Block Diagram](docs/block_diagram.png)

### Module Hierarchy
```text
mod_n_top (Top-Level & 40 ns Power-On Reset)
├── u_clk_div  (clk_divider)  ──► 1 Hz, 1 kHz, 100 Hz single-cycle enables
├── u_db_btn0  (debouncer)    ──► BTN[0] Run/Pause debounced pulse
├── u_db_btn1  (debouncer)    ──► BTN[1] Synchronous Reset debounced pulse
├── u_core     (mod_n_core)   ──► BCD counter, control FSM, 0.5 s rollover timer
└── u_disp_mux (display_mux)  ──► 250 Hz active-low 4-digit 7-segment driver
```

### Control FSM (`mod_n_core`)
![Control FSM Diagram](docs/fsm_diagram.png)

- **`PAUSED` (Default on POR):** Holds current count; pressing `BTN[0]` transitions to `RUNNING` if `N` is valid.
- **`RUNNING`:** Increments BCD count every `1 s` (`en_1hz`) and wraps to `00` with a `0.5 s` `LED0` flash when `(curr_val + 1) >= mod_val`.
- **`INVALID_N`:** Entered asynchronously if `N == 00` or either BCD nibble `> 9`; forces `LED15 = 1`, resets count to `00`, and displays `--.00`.

---

## Board Pinout (`XC7S50CSGA324-1`)

| Port | Width | Direction | Pin(s) | Function |
| :--- | :---: | :---: | :--- | :--- |
| `clk` | 1 | Input | `F14` | `100 MHz` onboard oscillator |
| `SW[7:0]` | 8 | Input | `P2, R1, R2, T1, T2, U1, U2, V2` | `SW[7:4]` = `N` tens (BCD), `SW[3:0]` = `N` units (BCD) |
| `BTN[0]` | 1 | Input | `J2` | Run / Pause toggle (boots into `PAUSED`) |
| `BTN[1]` | 1 | Input | `J5` | Synchronous reset to `00` |
| `D0_AN[3:0]` | 4 | Output | `A8, C7, C4, D5` | Active-low digit anodes (`D3D2 = N`, `D1D0 = Count`) |
| `D0_SEG[7:0]` | 8 | Output | `A6, B5, D6, A7, B7, A5, C5, D7` | Active-low cathodes `{dp, g, f, e, d, c, b, a}` |
| `LED0` | 1 | Output | `G1` | Rollover flash (`0.5 s` ON when count wraps to `00`) |
| `LED15` | 1 | Output | `A4` | Fault indicator (`N = 00` or non-BCD nibble `> 9`) |

---

## Verification

### 1. Vivado Behavioral Simulation
The behavioral testbench (`tb/tb_mod_n_top.v`) uses simulation timer accelerators (`1 Hz`, `100 Hz`, and `0.5 s` rollover timer) to complete a full `750 ns` waveform sequence inside Vivado's default runtime window:
1. **Power-On Reset (`0–40 ns`):** Waits for initial reset with `SW = 8'h04`.
2. **Invalid Modulus Fault (`40–80 ns`):** Sets `SW = 8'h00` to assert `LED15`.
3. **Mod-04 Start (`80–200 ns`):** Restores `SW = 8'h04` and pulses `BTN[0]` (Start).
4. **Up-Counting & Rollover (`200–450 ns`):** Runs the counter through `00 → 01 → 02 → 03 → 00` with `LED0` rollover flash.
5. **Reset & Pause (`450–750 ns`):** Pulses `BTN[1]` (Reset) followed by `BTN[0]` (Pause).

![Vivado Behavioral Simulation Waveform](docs/simulation%20waveform.png)

### 2. Hardware Validation on Spartan-7

**Setting Modulus (`SW[7:0]`):** Entering a valid BCD modulus updates `D3D2` (`NN`) immediately while paused or running.

![Setting Modulus Input on Board](docs/set_input.jpeg)

**Mod-14 Rollover (`N = 14`):** Counter increments `14.00` → `14.13` at `1 Hz` and wraps to `14.00` while illuminating `LD0` for `0.5 s`.

![Hardware Verification - Mod-14 Rollover](docs/hardware_rollover.jpeg)

**Invalid Input Protection (`N = 00`):** Setting `SW[7:0] = 8'b0000_0000` masks the modulus digits to `--.00` and lights `LD15`.

![Invalid Input Fault Protection](docs/invalid_input.jpeg)

---

## Repository Structure
```text
FPGA-Programmable-Mod-N-Counter/
├── rtl/
│   ├── mod_n_top.v             # Top-level integration & 4-cycle POR
│   ├── clk_divider.v           # Single-cycle timing enable generator
│   ├── debouncer.v             # 2-FF synchronizer + 20 ms filter + edge detector
│   ├── mod_n_core.v            # BCD Mod-N up-counter & control FSM
│   └── display_mux.v           # 250 Hz 7-segment multiplexing driver
├── tb/
│   └── tb_mod_n_top.v          # Behavioral simulation testbench (750 ns run)
├── constraints/
│   └── ModN_Counter.xdc        # Boolean Board pin & LVCMOS33 constraints
├── docs/
│   ├── block_diagram.png       # RTL architecture block diagram
│   ├── fsm_diagram.png         # Control FSM state transition diagram
│   ├── hardware_rollover.jpeg  # Board photo showing rollover & LED0
│   ├── invalid_input.jpeg      # Board photo showing --.00 fault & LED15
│   ├── set_input.jpeg          # Board photo showing modulus input on switches
│   ├── simulation waveform.png # Vivado behavioral simulation capture
│   └── spartan7_board.jpeg     # Spartan-7 Boolean Board banner photo
├── .gitignore
├── LICENSE
└── README.md
```

## How to Run in Xilinx Vivado
1. Create a new RTL project targeting part **`xc7s50csga324-1`**.
2. Add all `.v` files from `rtl/` as **Design Sources**, `constraints/ModN_Counter.xdc` as **Constraints**, and `tb/tb_mod_n_top.v` as **Simulation Sources**.
3. Run **Run Simulation → Run Behavioral Simulation** and press **`F`** (Zoom Fit) to inspect the `0–750 ns` waveform.
4. Run **Generate Bitstream** and program the Boolean Board via **Hardware Manager**.
