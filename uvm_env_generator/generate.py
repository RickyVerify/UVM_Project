#!/usr/bin/env python3
"""
Entry point top-level dell'ambiente di generazione UVM.

Uso identico a cli.py: questo file esiste solo per avere un nome
piu' naturale da lanciare (`python3 generate.py ...`), dato che
"cli.py" resta comunque disponibile per import programmatico
(es. da un futuro script di generazione batch multi-agente, fase 2).
"""

from cli import main

if __name__ == "__main__":
    raise SystemExit(main())
