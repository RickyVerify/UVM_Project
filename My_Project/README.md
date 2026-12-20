# My_Project — Testbench UVM

Generato con UVM Testbench Studio. Autore: name_surname

## Struttura
```
Project/                       design (DUT) — inserire qui i sorgenti RTL
Testbench/
  Modules/
    Devices_Modules/          moduli da istanziare nel TB
    UVM_Agent/                agenti UVM (AXI4_M0, AXI4_S0)
    *.sv                       Config, Environment, Scoreboard, Base_Test, Test, Sequence, TB_pkg, Top_TB
  Scripts/                    script QuestaSim/ModelSim
  Test_Cases/                 un sotto-cartella per test case (test, sequenza, wave, force)
```

## Come lanciare (QuestaSim / ModelSim con UVM 1.2)
```
cd <percorso>/Testbench
do ./Scripts/compile_ALL.do
do ./Scripts/Simulate_Single.do AXI4_M0_TEST_01
do ./Scripts/Simulate_All.do
```
Modalità top: LOOPBACK (Master collegato direttamente allo Slave, nessun DUT richiesto)

## Test case
- AXI4_M0_TEST_01 — agente AXI4_M0, write_read_check, 20 transazioni
- AXI4_M0_TEST_02 — agente AXI4_M0, random, 50 transazioni
