# UART over APB

Repository: [mahmoudhussein1227/uart-over-apb-ver](https://github.com/mahmoudhussein1227/uart-over-apb-ver)

This repository contains a UART peripheral verification project integrated with an AMBA APB interface. It includes design and verification documentation, a SystemVerilog/UVM testbench, APB agents and sequences, a structural UVM register model, and QuestaSim simulation resources.

## Overview

The project verifies a configurable UART controlled through a mapped APB register interface. The register model covers baud, frame format, parity, stop bits, transmit/receive data, status, control, interrupts, FIFO levels, and feature configuration.

## Contents

- `testbench/` - SystemVerilog/UVM verification environment
  - `base_agent_pkg/` - base agent, agent configuration, driver, monitor, sequencer, and shared UART types
  - `apb_agent_pkg/` - APB interface, items, agent configuration, driver, monitor, adapter, sequencer, sequences, and agent
  - `tx_agent_pkg/` - UART TX interface, items, agent configuration, driver, monitor, sequencer, sequence, and agent
  - `rx_agent_pkg/` - UART RX interface, items, agent configuration, driver, sequencer, sequence, and agent
  - `reg_pkg/` - UVM register classes and `uart_reg_block`
  - `uart_reg_predictor.sv` - custom register predictor with legal-transaction validation
  - `env_pkg.sv`, `test_pkg.sv`, `uart_model.sv`, `uart_env.sv`, `uart_test_base.sv`, and `testbench.sv`
- `docs/` - Design and verification HTML documentation plus supporting diagrams
- `rtl/` - Register-transfer-level design sources
- `sim/` - QuestaSim project, `run.do`, and generated simulation output
- `work/` - Additional workspace resources
- `README.md` - Project overview

## Project Layout

```text
uart-over-apb-ver/
|-- docs/
|-- rtl/
|-- sim/
|   |-- run.do
|   `-- transcript
|-- testbench/
|   |-- base_agent_pkg/
|   |-- apb_agent_pkg/
|   |-- tx_agent_pkg/
|   |-- rx_agent_pkg/
|   |-- reg_pkg/
|   |-- env_pkg.sv
|   |-- test_pkg.sv
|   |-- uart_model.sv
|   |-- uart_env.sv
|   |-- uart_test_base.sv
|   |-- uart_reg_predictor.sv
|   `-- testbench.sv
|-- work/
`-- README.md
```

## Finished Work

- Split the register model into a dedicated `reg_pkg` containing `uart_reg_pkg`, `uart_reg_block`, and register classes.
- Split the verification architecture into base, APB, TX, and RX agent packages.
- Implemented APB, TX, and RX interfaces, agents, monitors, sequencers, drivers, items, sequences, and resource database configuration.
- Implemented APB register adapter/predictor integration and connected the monitor to the predictor and model.
- Implemented TX frame monitoring and hexadecimal frame conversion in `uart_tx_item_mon`.
- Added APB and TX interface waveform groups to `sim/run.do`.
- Updated `env_pkg`, `test_pkg`, and `run.do` for the structured package layout.
- Added RTL sources and `rtl/files.list` compilation to `run.do`.
- The testbench uses `1ns/1ps` compilation timescale and includes RTL, agent, register, and testbench sources.

The current verification environment is structured around UVM. The register block defines the `apb_reg_map` and maps the UART registers to the documented APB addresses from `0x00` through `0x2C`.
