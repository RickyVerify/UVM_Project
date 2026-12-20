#!/usr/bin/env python3
"""
Esempi d'uso
-------------
Uso minimo (equivalente all'originale):
    python3 cli.py --dut-name my_dut --agent-name MIL1553 --num-tests 5

Con parametri aggiuntivi:
    python3 cli.py \\
        --dut-name my_dut --agent-name MIL1553 --num-tests 5 \\
        --output-dir ./progetti/mil1553_env \\
        --data-width 16 --addr-width 10 \\
        --clock-period-ns 8 \\
        --num-transactions 50 \\
        --no-scoreboard \\
        --author "Riccardo Tamburrino" \\
        --project-name "MIL1553_Verification"

Da file di configurazione YAML (utile per riprodurre un ambiente):
    python3 cli.py --config mio_progetto.yaml

Per salvare la configurazione usata, invece di generare subito:
    python3 cli.py --dut-name my_dut --agent-name MIL1553 --num-tests 5 \\
        --save-config mio_progetto.yaml

Più agenti nello stesso progetto (uno Scoreboard con un metodo write_<agente>
dedicato per ciascuno, per evitare collisioni di nome):
    python3 cli.py --dut-name my_dut --agent-name MIL1553 APB3 --num-tests 5
"""

import argparse
import sys
from pathlib import Path

from core.config import ProjectConfig
from core.generator import generate_project


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="uvm-env-generator",
        description="Genera uno scheletro di ambiente di verifica UVM (Modules/, Test_Cases/, Scripts/).",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )

    # --- Parametri obbligatori ---
    p.add_argument("--dut-name", "-d", metavar="NAME",
                    help="Nome del DUT")
    p.add_argument("--agent-name", "-a", metavar="NAME", nargs="+",
                    help="Nome/i dell'agente/i UVM da generare"
                         "Passa più nomi per generare più agenti nello stesso progetto, es.: "
                         "--agent-name MIL1553 APB3 SPI")
    p.add_argument("--num-tests", "-n", type=int, metavar="N",
                    help="Numero di Test Case da generare")

    # --- Output ---
    p.add_argument("--output-dir", "-o", type=Path, default=Path("./uvm_project"),
                    help="Cartella di progetto in cui generare Modules/, Scripts/, Test_Cases/"
                         "(default: ./uvm_project)")
    p.add_argument("--overwrite", action="store_true",
                    help="Sovrascrive i file esistenti e ricrea da zero Modules/ e Scripts/"
                         "disattivato di default per non perdere modifiche manuali)")

    # --- Parametri del DUT di esempio ---
    p.add_argument("--data-width", type=int, default=32,
                    help="Ampiezza in bit del bus dati del DUT di esempio (default: 32)")
    p.add_argument("--addr-width", type=int, default=8,
                    help="Ampiezza in bit del bus indirizzi del DUT di esempio (default: 8)")

    # --- Parametri di clock/simulazione ---
    p.add_argument("--clock-period-ns", type=float, default=10.0,
                    help="Periodo di clock in ns (default: 10 ns = 100 MHz)")
    p.add_argument("--reset-deassert-ns", type=float, default=4500.0,
                    help="Istante (in ns) in cui il reset viene deasserito (default: 4500)")

    # --- Parametri di verifica ---
    p.add_argument("--num-transactions", type=int, default=10,
                    help="Numero di transazioni generate di default da una sequenza (default: 10)")
    scoreboard_group = p.add_mutually_exclusive_group()
    scoreboard_group.add_argument("--scoreboard", dest="enable_scoreboard", action="store_true", default=True,
                                   help="Abilita lo scoreboard (default)")
    scoreboard_group.add_argument("--no-scoreboard", dest="enable_scoreboard", action="store_false",
                                   help="Disabilita lo scoreboard")
    coverage_group = p.add_mutually_exclusive_group()
    coverage_group.add_argument("--coverage", dest="enable_coverage", action="store_true", default=True,
                                 help="Abilita la raccolta di coverage (default)")
    coverage_group.add_argument("--no-coverage", dest="enable_coverage", action="store_false",
                                 help="Disabilita la raccolta di coverage")

    # --- Metadati ---
    p.add_argument("--author", default="name_surname",
                    help="Nome inserito nelle intestazioni dei file generati")
    p.add_argument("--project-name", default="My_Project",
                    help="Nome progetto inserito nelle intestazioni dei file generati")

    # --- Config file (per riprodurre/condividere una configurazione) ---
    p.add_argument("--config", type=Path, metavar="FILE",
                    help="Carica i parametri da un file YAML invece che dalla riga di comando. "
                         "I parametri passati anche da CLI sovrascrivono quelli del file.")
    p.add_argument("--save-config", type=Path, metavar="FILE",
                    help="Salva la configurazione risultante in un file YAML e termina, "
                         "senza generare il progetto (utile per creare un template da riusare).")

    return p


def load_config_file(path: Path) -> dict:
    import yaml
    with open(path, "r", encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


def save_config_file(path: Path, cfg: ProjectConfig) -> None:
    import yaml
    data = {
        "dut_name": cfg.dut_name,
        "agent_name": cfg.agent_name,
        "additional_agents": cfg.additional_agents,
        "num_test_cases": cfg.num_test_cases,
        "output_dir": str(cfg.output_dir),
        "overwrite": cfg.overwrite,
        "data_width": cfg.data_width,
        "addr_width": cfg.addr_width,
        "clock_period_ns": cfg.clock_period_ns,
        "reset_deassert_ns": cfg.reset_deassert_ns,
        "num_transactions": cfg.num_transactions,
        "enable_scoreboard": cfg.enable_scoreboard,
        "enable_coverage": cfg.enable_coverage,
        "author": cfg.author,
        "project_name": cfg.project_name,
    }
    with open(path, "w", encoding="utf-8") as f:
        yaml.safe_dump(data, f, sort_keys=False)
    print(f"Configurazione salvata in: {path}")


def main(argv=None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    # 1. Parte da eventuale file di config, poi la CLI sovrascrive i campi espliciti
    merged: dict = {}
    if args.config:
        merged.update(load_config_file(args.config))

    cli_overrides = {
        "dut_name": args.dut_name,
        "num_test_cases": args.num_tests,
        "output_dir": args.output_dir,
        "overwrite": args.overwrite,
        "data_width": args.data_width,
        "addr_width": args.addr_width,
        "clock_period_ns": args.clock_period_ns,
        "reset_deassert_ns": args.reset_deassert_ns,
        "num_transactions": args.num_transactions,
        "enable_scoreboard": args.enable_scoreboard,
        "enable_coverage": args.enable_coverage,
        "author": args.author,
        "project_name": args.project_name,
    }
    for key, value in cli_overrides.items():
        if value is not None:
            merged[key] = value

    # --agent-name accetta uno o più nomi: il primo è l'agente "primario",
    # gli altri (se presenti) diventano additional_agents. Se passato da CLI,
    # sovrascrive per intero quanto eventualmente presente nel file di config.
    if args.agent_name:
        merged["agent_name"] = args.agent_name[0]
        merged["additional_agents"] = args.agent_name[1:]

    # 2. Validazione dei tre parametri obbligatori (equivalente al check "argc == 3")
    missing = [k for k in ("dut_name", "agent_name", "num_test_cases") if not merged.get(k)]
    if missing:
        print("============================================")
        print("                --> ERROR <--               ")
        print("============================================")
        print()
        print("The following variables are necessary:")
        print("   -    1. Design Name  (--dut-name)          ")
        print("   -    2. Agent's Name (--agent-name)        ")
        print("   -    3. Number of Test Cases (--num-tests) ")
        print()
        print("...oppure passa un file di configurazione con --config")
        return 1

    cfg = ProjectConfig(
        dut_name=merged["dut_name"],
        agent_name=merged["agent_name"],
        num_test_cases=int(merged["num_test_cases"]),
        additional_agents=list(merged.get("additional_agents", [])),
        output_dir=Path(merged.get("output_dir", "./uvm_project")),
        overwrite=bool(merged.get("overwrite", False)),
        data_width=int(merged.get("data_width", 32)),
        addr_width=int(merged.get("addr_width", 8)),
        clock_period_ns=float(merged.get("clock_period_ns", 10.0)),
        reset_deassert_ns=float(merged.get("reset_deassert_ns", 4500.0)),
        num_transactions=int(merged.get("num_transactions", 10)),
        enable_scoreboard=bool(merged.get("enable_scoreboard", True)),
        enable_coverage=bool(merged.get("enable_coverage", True)),
        author=str(merged.get("author", "name_surname")),
        project_name=str(merged.get("project_name", "My_Project")),
    )

    if args.save_config:
        save_config_file(args.save_config, cfg)
        return 0

    generate_project(cfg)
    return 0


if __name__ == "__main__":
    sys.exit(main())
