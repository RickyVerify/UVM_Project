"""
Configurazione del progetto UVM da generare.

Tutti i parametri che nel .do originale erano hard-coded o passati come
semplici argomenti posizionali ($1, $2, $3) sono qui esposti come campi
di un dataclass, cosi' da poter essere passati da CLI, da file YAML/JSON,
o da uno script Python che genera piu' agenti nello stesso progetto.
"""

from dataclasses import dataclass, field
from pathlib import Path
from typing import List


@dataclass
class ProjectConfig:
    # --- Identita' del progetto (equivalenti a $1 $2 $3 nel .do originale) ---
    dut_name: str                      # NAME_DUT
    agent_name: str                    # NAME_AGNT — primo agente / agente "primario"
    num_test_cases: int                # NUM_CASE — numero di test case generati PER agente

    # --- Percorso di output ---
    output_dir: Path = Path("./uvm_project")
    overwrite: bool = False            # se True, cancella Modules/ e Scripts/ come faceva il .do originale

    # --- Agenti aggiuntivi (supporto multi-agente) ---
    # L'agente "primario" resta agent_name (per retrocompatibilita' con l'uso
    # a singolo agente). Ogni nome qui aggiunge un secondo/terzo/... agente
    # nello stesso progetto: proprio pacchetto UVM, propria istanza in
    # Environment, propria import in TB_pkg, e un metodo write_<agente>
    # dedicato nello Scoreboard (vedi nota su uvm_analysis_imp_decl sotto).
    additional_agents: List[str] = field(default_factory=list)

    # --- Parametri del DUT di esempio (Design.sv) ---
    data_width: int = 32
    addr_width: int = 8

    # --- Parametri di clock/simulazione ---
    clock_period_ns: float = 10.0      # periodo di clock (100 MHz di default vs i 10 MHz originali)
    reset_deassert_ns: float = 4500.0

    # --- Parametri di verifica ---
    num_transactions: int = 10
    enable_scoreboard: bool = True
    enable_coverage: bool = True

    # --- Metadati inseriti nelle intestazioni dei file generati ---
    author: str = "name_surname"
    project_name: str = "My_Project"

    @property
    def agent_names(self) -> List[str]:
        """Elenco completo degli agenti da generare: primario + aggiuntivi, senza duplicati."""
        names = [self.agent_name] + [a for a in self.additional_agents if a != self.agent_name]
        # Rimuove eventuali duplicati mantenendo l'ordine
        seen = set()
        ordered = []
        for n in names:
            if n not in seen:
                seen.add(n)
                ordered.append(n)
        return ordered

    def agent_dir(self, agent_name: str) -> Path:
        return self.output_dir / "Modules" / "UVM_Agents" / f"{agent_name}_Agent"

    def test_case_name(self, agent_name: str, index: int) -> str:
        return f"{agent_name}_TEST_{index:02d}"

    def test_case_dir(self, agent_name: str, index: int) -> Path:
        return self.output_dir / "Test_Cases" / self.test_case_name(agent_name, index)

    def as_template_context(self) -> dict:
        """Contesto base passato a ogni template Jinja2 (NAME_AGNT viene
        sovrascritto dal generatore quando si renderizza per un agente
        specifico diverso dal primario)."""
        return {
            "NAME_DUT": self.dut_name,
            "NAME_AGNT": self.agent_name,
            "NAME_AGNTS": self.agent_names,   # lista completa, usata da Environment/Scoreboard/TB_pkg
            "NUM_CASE": self.num_test_cases,
            "DATA_WIDTH": self.data_width,
            "ADDR_WIDTH": self.addr_width,
            "CLOCK_PERIOD_NS": self.clock_period_ns,
            "RESET_DEASSERT_NS": self.reset_deassert_ns,
            "NUM_TRANSACTIONS": self.num_transactions,
            "ENABLE_SCOREBOARD": 1 if self.enable_scoreboard else 0,
            "ENABLE_COVERAGE": 1 if self.enable_coverage else 0,
            "AUTHOR": self.author,
            "PROJECT_NAME": self.project_name,
        }
