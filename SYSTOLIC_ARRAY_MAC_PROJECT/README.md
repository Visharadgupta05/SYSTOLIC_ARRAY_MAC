# SYSTOLIC ARRAY MAC PROJECT

This project contains the 8x8 systolic MAC accelerator RTL, its SystemVerilog
testbench, and a Python script that reads the simulation output matrix and
applies activation functions using PyTorch.

## Folder structure

- `RTL/SYSTOLIC_ACCELERATOR.sv` — RTL modules for the accelerator.
- `Testbench/tb_SYSTOLIC_ACCELERATOR.sv` — SystemVerilog testbench.
- `Python/OUTPUT_MATRIX_ACTIVATION.py` — reads `output_matrix.txt` and applies
  ReLU, Sigmoid, Tanh, and Softmax when activation is enabled.

## Running

1. Add the RTL and testbench files to a SystemVerilog simulator project (for
   example, Vivado).
2. Set `tb_SYSTOLIC_ACCELERATOR` as the simulation top module.
3. Run the simulation. The testbench writes `output_matrix.txt` to the Windows
   path configured inside the testbench.
4. Run `OUTPUT_MATRIX_ACTIVATION.py` with Python and PyTorch installed.

The Python script's input path must match the output path used by the testbench.
The activation functions are applied in Python; the RTL configuration bit is
used by the testbench/Python flow to enable or bypass that processing.
