"""
Generatore dell'ambiente di verifica UVM.

Equivalente Python dei 6 file .do originali:
  - Create_UVM_TB.do    -> generate_project() (entry point, orchestrazione)
  - create_folders.do   -> _create_folders()
  - create_modules.do   -> _create_modules()
  - create_agent.do     -> _create_agent()
  - create_test_cases.do-> _create_test_cases()
  - create_scripts.do   -> _create_scripts()
"""

from pathlib import Path

from .config import ProjectConfig
from .filesystem import make_dir, make_file, reset_generated_folders
from .render import render


def _create_folders(cfg: ProjectConfig) -> None:
    """Equivalente a create_folders.do"""
    if cfg.overwrite:
        reset_generated_folders(cfg.output_dir)

    make_dir(cfg.output_dir / "Modules")
    make_dir(cfg.output_dir / "Test_Cases")
    make_dir(cfg.output_dir / "Modules" / "Device_Modules")
    make_dir(cfg.output_dir / "Modules" / "UVM_Agents")
    for agent_name in cfg.agent_names:
        make_dir(cfg.agent_dir(agent_name))
    make_dir(cfg.output_dir / "Scripts")


def _create_modules(cfg: ProjectConfig) -> None:
    """Equivalente a create_modules.do"""
    ctx = cfg.as_template_context()
    modules_dir = cfg.output_dir / "Modules"

    files = {
        "design.sv.j2":       modules_dir / "Device_Modules" / "Design.sv",
        "top_tb.sv.j2":       modules_dir / "Top_TB.sv",
        "interface.sv.j2":    modules_dir / "Interface.sv",
        "environment.sv.j2":  modules_dir / "Environment.sv",
        "base_test.sv.j2":    modules_dir / "Base_Test.sv",
        "test.sv.j2":         modules_dir / "Test.sv",
        "scoreboard.sv.j2":   modules_dir / "Scoreboard.sv",
        "sequence.sv.j2":     modules_dir / "Sequence.sv",
        "config.sv.j2":       modules_dir / "Config.sv",
        "tb_pkg.sv.j2":       modules_dir / "TB_pkg.sv",
    }
    for template_name, out_path in files.items():
        content = render(f"modules/{template_name}", ctx)
        make_file(out_path, content, overwrite=cfg.overwrite)


def _create_agent(cfg: ProjectConfig) -> None:
    """Equivalente a create_agent.do, ripetuto per ogni agente della lista."""
    base_ctx = cfg.as_template_context()

    for agent_name in cfg.agent_names:
        ctx = dict(base_ctx, NAME_AGNT=agent_name)  # ogni agente vede il proprio nome come NAME_AGNT
        agent_dir = cfg.agent_dir(agent_name)

        files = {
            "sequence_item.sv.j2": agent_dir / f"{agent_name}_Sequence_Item.sv",
            "sequencer.sv.j2":     agent_dir / f"{agent_name}_Sequencer.sv",
            "driver.sv.j2":        agent_dir / f"{agent_name}_Driver.sv",
            "monitor.sv.j2":       agent_dir / f"{agent_name}_Monitor.sv",
            "agent.sv.j2":         agent_dir / f"{agent_name}_Agent.sv",
            "tasks.sv.j2":         agent_dir / f"{agent_name}_Tasks.sv",
            "pkg.sv.j2":           agent_dir / f"{agent_name}_pkg.sv",
        }
        for template_name, out_path in files.items():
            content = render(f"agent/{template_name}", ctx)
            make_file(out_path, content, overwrite=cfg.overwrite)


def _create_test_cases(cfg: ProjectConfig) -> None:
    """Equivalente a create_test_cases.do, ripetuto per ogni agente.

    Ogni agente ottiene il proprio set di test case (${AGENTE}_TEST_01, 02, ...),
    ciascuno con una classe Test che pilota il sequencer di QUELL'agente
    (env.<agente>_agnt.sequencer). Non genera automaticamente test che
    coordinano più agenti insieme: quello richiede una virtual sequence
    scritta a mano (vedi nota nel README).
    """
    base_ctx = cfg.as_template_context()

    for agent_name in cfg.agent_names:
        for i in range(1, cfg.num_test_cases + 1):
            tc_name = cfg.test_case_name(agent_name, i)
            tc_dir = cfg.test_case_dir(agent_name, i)

            ctx = dict(base_ctx, NAME_AGNT=agent_name, TC_NAME=tc_name, TC_INDEX=i)

            make_file(tc_dir / f"{tc_name}.sv", render("test_case/test.sv.j2", ctx), overwrite=cfg.overwrite)
            make_file(tc_dir / f"{tc_name}_Sequence.sv", render("test_case/sequence.sv.j2", ctx), overwrite=cfg.overwrite)
            make_file(tc_dir / f"{tc_name}_force.do", render("test_case/force.do.j2", ctx), overwrite=cfg.overwrite)
            make_file(tc_dir / f"{tc_name}_wave.do", render("test_case/wave.do.j2", ctx), overwrite=cfg.overwrite)


def _create_scripts(cfg: ProjectConfig) -> None:
    """Equivalente a create_scripts.do"""
    ctx = cfg.as_template_context()
    scripts_dir = cfg.output_dir / "Scripts"

    files = {
        "global_params.do.j2":    scripts_dir / "Global_PARAMS.do",
        "compile_tb.do.j2":       scripts_dir / "compile_TB.do",
        "compile_dut.do.j2":      scripts_dir / "compile_DUT.do",
        "compile_all.do.j2":      scripts_dir / "compile_ALL.do",
        "simulate_single.do.j2":  scripts_dir / "simulate_single.do",
        "simulate_all.do.j2":     scripts_dir / "simulate_all.do",
        "overall_report.do.j2":   scripts_dir / "Overal_Report.do",
    }
    for template_name, out_path in files.items():
        content = render(f"scripts/{template_name}", ctx)
        make_file(out_path, content, overwrite=cfg.overwrite)


def generate_project(cfg: ProjectConfig) -> None:
    """
    Entry point principale — equivalente a Create_UVM_TB.do.
    Esegue in sequenza le 5 fasi, esattamente come il .do originale.
    """
    print("============================================")
    print(f" Generazione ambiente UVM: DUT={cfg.dut_name}  Agents={', '.join(cfg.agent_names)}  "
          f"Test Cases per agente={cfg.num_test_cases}")
    print(f" Output: {cfg.output_dir.resolve()}")
    print("============================================")

    print("\n[1/5] Creazione cartelle...")
    _create_folders(cfg)

    print("\n[2/5] Creazione file base in Modules/...")
    _create_modules(cfg)

    print("\n[3/5] Creazione file agente...")
    _create_agent(cfg)

    print("\n[4/5] Creazione test case...")
    _create_test_cases(cfg)

    print("\n[5/5] Creazione script...")
    _create_scripts(cfg)

    print("\n============================================")
    print(" Struttura UVM generata con successo.")
    print("============================================")
