# PCB Heat Distribution and Hotspot Detection

A MATLAB GUI that simulates how heat spreads across a printed circuit
board (PCB) over time and shows where the hottest point is.

## Features
- Live colour heat map with optional contour lines
- Hotspot location and temperature tracking
- Peak temperature vs. time plot
- Automatic time-step adjustment for stability

## Inputs
| Input | Unit |
|---|---|
| Board width and height | m |
| Thermal conductivity | W/m·K |
| Density | kg/m³ |
| Specific heat | J/kg·K |
| 3 heat sources (X, Y, power) | m, m, W |
| Initial and ambient temperature | °C |
| Time step and final time | s |

## Method
2D transient heat conduction, solved with an explicit finite difference
method on a 50 × 50 grid. The board edges are held at ambient temperature.

## How to run
**With MATLAB:** open `PCBThermalSim.m` and click **Run**.

**Without MATLAB (Windows):** download the installer from **Releases**.
It needs internet access to download MATLAB Runtime.

## Limitations
This is a simplified 2D model for learning and early design checks.

## Authors
Sudipto Podder and Amir Hamza Asif

Course project for EEE 212, BUET.
