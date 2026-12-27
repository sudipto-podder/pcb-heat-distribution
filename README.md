# PCB Heat Distribution and Hotspot Detection

A MATLAB GUI that simulates how heat spreads across a printed circuit
board (PCB) over time and shows where the hottest point is.

## Features
- Set the board size, material properties and temperatures
- Place up to 3 heat sources and set their power
- Live colour heat map with optional contour lines
- Hotspot location and temperature tracking
- Peak temperature vs. time plot
- Automatic time-step adjustment to keep the simulation stable

## Method
Solves the 2D transient heat conduction equation using an explicit
finite difference method on a 50 × 50 grid. The board edges are held
at a fixed temperature.

## How to run
**With MATLAB:** open `PCBThermalSim.m` and click **Run**.

**Without MATLAB (Windows):** download the installer from **Releases**.
It needs internet access to download MATLAB Runtime.

## Authors
- Sudipto Podder
- Amir Hamza Asif

Course project for EEE 212 (Numerical Technique Laboratory), BUET.
