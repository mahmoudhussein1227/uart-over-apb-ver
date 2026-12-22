# UART over APB

Repository: [mahmoudhussein1227/uart-over-apb-ver](https://github.com/mahmoudhussein1227/uart-over-apb-ver)

This repository contains a UART peripheral verification project integrated with an AMBA APB interface. It includes design and verification documentation, a SystemVerilog/UVM testbench, APB agents and sequences, a structural UVM register model, and QuestaSim simulation resources.

## Overview

The project verifies a configurable UART controlled through a mapped APB register interface. The register model covers baud, frame format, parity, stop bits, transmit/receive data, status, control, interrupts, FIFO levels, and feature configuration.

## Contents

- `testbench/` - SystemVerilog/UVM verification environment
  - APB interface, agent, driver, monitor, sequencer, and sequences
  - UART agent and configuration objects
  - UVM register classes and `uart_reg_block`
  - Environment, model, test, and top-level testbench files
- `docs/` - Design and verification HTML documentation plus supporting diagrams
- `sim/` - QuestaSim project, simulation scripts, and generated output
- `modelsim.ini` - QuestaSim library configuration
- `README.md` - Project overview

The current verification environment is structured around UVM. The register block defines the `apb_reg_map` and maps the UART registers to the documented APB addresses from `0x00` through `0x2C`.
