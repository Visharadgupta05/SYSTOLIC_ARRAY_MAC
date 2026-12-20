# 8×8 Systolic Array MAC Accelerator

## About the Project

This project is an **8×8 Systolic Array MAC Accelerator** designed using SystemVerilog.

It performs matrix multiplication using 64 Processing Elements (PEs) arranged in an 8×8 structure.

Each PE takes two signed 4-bit inputs, multiplies them, and adds the result to an 11-bit accumulator.

The project also includes a Python script that uses PyTorch to apply activation functions to the output matrix.

## Features

- 8×8 Systolic Array with 64 Processing Elements.
- Signed 4-bit input and weight values.
- 11-bit accumulators.
- Booth multiplication.
- Input and weight memories.
- Input and weight skewing.
- FSM to control the complete operation.
- Matrix multiplication.
- Python-based activation functions.

## Project Structure

```text
SYSTOLIC_ARRAY_MAC/
│
├── RTL/
│   └── SYSTOLIC_ACCELERATOR.sv
│
├── Testbench/
│   └── tb_SYSTOLIC_ACCELERATOR.sv
│
├── Python/
│   └── OUTPUT_MATRIX_ACTIVATION.py
│
└── README.md
```

## How It Works

The accelerator takes two 8×8 matrices:

- Input Matrix (A)
- Weight Matrix (B)

It performs matrix multiplication:

**C = A × B**

The input and weight values are stored in their respective memories.

After loading the data, the input and weight skewing blocks provide the required delays so that data reaches the Processing Elements at the correct time.

Each PE performs multiplication and accumulation. Finally, the accelerator produces an 8×8 output matrix.

## FSM States

The FSM controls the operation of the accelerator using the following states:

1. **IDLE:** Waits for the start signal.
2. **LOAD_MEM:** Loads input and weight data into memories.
3. **READ_MEM:** Reads data from memories.
4. **LOAD_REG:** Loads data into registers.
5. **COMPUTE:** Performs matrix multiplication.
6. **FLUSH:** Completes the remaining operations.
7. **DONE:** Indicates that the operation is complete.

## Simulation

The project can be simulated using Xilinx Vivado.

Steps:

1. Create a new Vivado project.
2. Add the RTL file.
3. Add the testbench file.
4. Set `tb_SYSTOLIC_ACCELERATOR` as the simulation top.
5. Run Behavioral Simulation.
6. Check the output matrix in the simulation.

The testbench also calculates the expected matrix multiplication result and compares it with the accelerator output.

## Activation Functions Using Python

After simulation, the output matrix is read by a Python script.

The script uses PyTorch to apply the following activation functions:

- ReLU
- Sigmoid
- Tanh
- Softmax

Activation functions can be enabled or disabled using the configuration setting.

### How to Run the Python Script

First, install PyTorch:

```bash
pip install torch
```

Then open Command Prompt and navigate to the Python folder:

```bash
cd Python
```

Run the script:

```bash
python OUTPUT_MATRIX_ACTIVATION.py
```

**Note:** Make sure the output matrix file path in the Python script matches the location where the Vivado testbench saves the file.

## Tools Used

- SystemVerilog
- Xilinx Vivado
- Python
- PyTorch
- GitHub

## Author

**Visharad Gupta**
