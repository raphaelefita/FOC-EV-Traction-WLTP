# EV Traction IPMSM Field-Oriented Control (WLTP Class 3b)

Closed-loop Simulink/Simscape Electrical simulation of an **Interior Permanent Magnet Synchronous Motor (IPMSM)** traction drive with **MTPA, Field Weakening, and Regenerative Braking** evaluated over the official **1,800 s UNECE WLTP Class 3b** driving cycle.

---

## Key Results (1,800 s WLTP Class 3b)

| Metric | Value | Notes |
| --- | --- | --- |
| **Cycle Duration / Distance** | `1,800.0 s` / `23.268 km` | Official UNECE WLTP Class 3b (`wltp_class3b.csv`) |
| **Peak Speed** | `36.49 m/s` (`131.36 km/h`) | Reference max: `131.30 km/h` |
| **Speed Tracking (RMS / Max Error)** | `0.526 km/h` / `2.628 km/h` | `99.44%` of cycle within $\pm 2\text{ km/h}$ tolerance |
| **Torque Command Range** | `[-81.52, +105.73] Nm` | Controller limit: `[-250, +250] Nm` |
| **Peak Electrical Power** | `+42.26 kW` motoring / `-32.30 kW` regen | At motor `dq` terminals |
| **Motoring / Regen Energy** | `3.2548 kWh` / `0.9634 kWh` | **`29.6%` regenerative energy recovery** |
| **Net Traction Consumption** | **`2.2914 kWh` (`98.48 Wh/km`)** | `9.85 kWh/100km` (motor-terminal electrical energy) |

### Per-Phase WLTP Breakdown

| Phase | Window | Distance | $V_{\max}$ | RMS Error | Motoring | Regen | Net Energy | Consumption |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Low** | `0–589 s` | `3.098 km` | `56.7 km/h` | `0.537 km/h` | `0.378 kWh` | `0.217 kWh` | `0.161 kWh` | `52.0 Wh/km` |
| **Medium** | `589–1022 s` | `4.756 km` | `76.9 km/h` | `0.638 km/h` | `0.626 kWh` | `0.316 kWh` | `0.310 kWh` | `65.2 Wh/km` |
| **High** | `1022–1477 s` | `7.159 km` | `97.4 km/h` | `0.552 km/h` | `0.903 kWh` | `0.265 kWh` | `0.637 kWh` | `89.0 Wh/km` |
| **Extra-High** | `1477–1800 s` | `8.255 km` | `131.4 km/h` | `0.203 km/h` | `1.349 kWh` | `0.165 kWh` | `1.183 kWh` | `143.3 Wh/km` |

---

## Simulation Plots & Simulink Scopes

### Speed Tracking & WLTP $\pm 2\text{ km/h}$ Tolerance
![WLTP Speed Tracking](docs/images/wltp_speed_tracking.png)

### Motor Torque Command & Electrical Power
![WLTP Torque and Power](docs/images/wltp_torque_power.png)

### Per-Phase Energy & Consumption
![WLTP Phase Energy](docs/images/wltp_phase_energy.png)

### Simulink Scope Captures (`T = 1800 s`)
| `Scope_speed` (Reference vs. Vehicle Speed, m/s) | `Scope_dq` ($i_d$, $i_q$ Reference vs. Actual, A) |
| :---: | :---: |
| ![Scope Speed](docs/images/scope_speed_1800s.png) | ![Scope dq](docs/images/scope_dq_1800s.jpg) |

---

## System Architecture

```mermaid
flowchart LR
    A["WLTP_cycle (wltp_ref, m/s)"] --> B["Driver_PI (1 kHz, +-250 Nm)"]
    B --> C["MTPA_FW (10 kHz, LUT + FW + Voltage Ellipse)"]
    C -->|id_ref, iq_ref| D["Current_PI (10 kHz, Decoupling + Anti-Windup)"]
    D -->|vd, vq| E["InvPark (+1.5 Ts w_e Lead Comp)"]
    E -->|vabc + Unit_Delay_V| F["CVS3 -> CS3 -> PMSM (Simscape)"]
    F -->|iabc| G["Clarke_Park"]
    G -->|id, iq| D
    F -->|w_m, theta_m| H["Vehicle Road Load (1500 kg) -> Torque_Source"]
    H -->|v| A
```

### Plant & Control Parameters
- **IPMSM (`PMSM`, wye-connected, neutral grounded to `Elec_Ref`):**
  - Pole pairs $p = 4$, PM flux linkage $\psi_f = 0.1\text{ Wb}$, $R_s = 0.01\ \Omega$
  - Inductances: $L_d = 0.2\text{ mH}$, $L_q = 0.5\text{ mH}$, $L_0 = 0.16\text{ mH}$
  - Peak current limit $I_{\max} = 340\text{ A}$, phase voltage vector limit $V_{\max} = 199.532\text{ V}$
- **Vehicle & Drivetrain (`Vehicle`, `Inertia`):**
  - Vehicle mass $m = 1,500\text{ kg}$, rolling resistance $C_{rr} = 0.01$, aero drag factor $0.5 \rho C_d A = 0.5 \times 1.2 \times 0.62\text{ kg/m}$
  - Drivetrain ratio $r_w / G = 0.0333333\text{ m/rad}$, reflected shaft inertia $J_{\text{eq}} = 1.7167\text{ kg}\cdot\text{m}^2$ (+ $0.01\text{ kg}\cdot\text{m}^2$ motor rotor)
- **Control Loops & Solver:**
  - `Driver_PI`: $T_s = 1\text{ ms}$, $K_p = 100$, $K_i = 50$, clamping anti-windup, output limit $\pm 250\text{ Nm}$
  - `MTPA_FW`: $T_s = 100\ \mu\text{s}$, 120-point MTPA LUTs (`0–266.77 Nm`), flux-weakening onset `V_fw = 188 V`, `FW_gain = -50`, `id_ref` clamped to `[-320, 0] A`, `iq_ref` clamped by `min(Iq_current_circle, Iq_voltage_ellipse)` (`192 V`)
  - `Current_PI`: $T_s = 100\ \mu\text{s}$, $K_{p,d} = 0.62832$, $K_{p,q} = 1.5708$, $K_i = 31.4159$, $dq$ decoupling feedforward, circular voltage scaling (`199.532 V`), conditional post-decoupling tracking anti-windup (`Scale_sat < 0.999`)
  - `InvPark`: $1.5\,T_s\,\omega_e$ (`0.00015 * w_e`) phase-lead compensation cancelling the $100\ \mu\text{s}$ `Unit_Delay_V` + zero-order hold lag at high electrical speeds
  - Solver: `ode14x`, fixed step `5e-5 s` (`50 us`)

---

## Repository Structure

```text
FOC_EV_Traction_WLTP/
├── FOC_EV_Traction_WLTP.slx     # Main Simulink / Simscape Electrical model
├── setup_wltp.m                 # Workspace loader ('quick_100s', 'full_1800s', or 'csv')
├── run_wltp_sim.m               # Scripted simulation runner + KPI summary
├── analyze_results.m            # Post-processing & plot generator from saved .mat logs
├── wltp_class3b.csv             # Official 1 Hz UNECE WLTP Class 3b cycle (0–1800 s, km/h)
├── docs/images/                 # Generated plots and Simulink Scope captures
├── .gitignore
└── README.md
```

---

## Quick Start (MATLAB / Simulink R2024b+)

### Option A: Run from Simulink UI (Real 1,800 s WLTP Class 3b)
1. Open `FOC_EV_Traction_WLTP.slx` in Simulink.
2. In the MATLAB Command Window, load the official WLTP profile (this updates `wltp_ref` and sets `StopTime = 1800`):
   ```matlab
   setup_wltp('csv', 'wltp_class3b.csv');
   ```
3. Set **Simulation Mode** to **`Accelerator`** in the Simulink toolstrip (recommended for the 1,800 s run at `50 us` fixed step) and click **Run**.

### Option B: Quick 100 s Functional Check
Opening `FOC_EV_Traction_WLTP.slx` automatically populates the condensed `quick_100s` cycle (`0 -> 50 -> 80 -> 131.3 km/h -> 0`) via `PreLoadFcn` / `InitFcn` if `wltp_ref` is absent, or run:
```matlab
run_wltp_sim
```

### Option C: Regenerate Plots from Saved Logs
After saving `v_log`, `vref_log`, `Tref_log`, `Pelec_log` to `wltp_1800s_results.mat`, run:
```matlab
analyze_results
```

---

## Requirements
- MATLAB & Simulink (developed/verified on **R2024b**)
- Simscape & Simscape Electrical
