"""
Setup dell'ambiente Jinja2 usato per renderizzare tutti i template
(.sv.j2 e .do.j2) con il contesto della ProjectConfig.
"""

from pathlib import Path
from jinja2 import Environment, FileSystemLoader, StrictUndefined

TEMPLATES_DIR = Path(__file__).parent.parent / "templates"


def get_jinja_env() -> Environment:
    env = Environment(
        loader=FileSystemLoader(str(TEMPLATES_DIR)),
        # StrictUndefined: se un template usa una variabile non passata nel
        # contesto, si ottiene un errore esplicito invece di un output silenziosamente
        # sbagliato (a differenza delle sostituzioni ${VAR} del Tcl originale,
        # che in caso di variabile non definita avrebbero semplicemente fallito
        # a runtime nel simulatore, molto piu' tardi e in modo piu' oscuro).
        undefined=StrictUndefined,
        trim_blocks=True,
        lstrip_blocks=True,
        keep_trailing_newline=True,
    )
    return env


def render(template_relpath: str, context: dict) -> str:
    env = get_jinja_env()
    template = env.get_template(template_relpath)
    return template.render(**context)
