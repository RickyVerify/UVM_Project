"""
Equivalenti Python delle procedure Tcl `make_dir` e `make_file` usate
in tutti i file .do originali.

Comportamento mantenuto identico all'originale:
- make_dir: crea la cartella solo se non esiste gia' (altrimenti skip + log)
- make_file: scrive il file solo se non esiste gia' (altrimenti skip + log,
  per non sovrascrivere modifiche manuali fatte dall'utente sui file generati)

In piu', rispetto al .do originale, e' stato aggiunto un flag "overwrite"
esplicito per i casi in cui si vuole rigenerare tutto da zero.
"""

from pathlib import Path


def make_dir(path: Path) -> None:
    if path.is_dir():
        print(f"  [SKIP] Cartella già esistente: {path}")
    else:
        path.mkdir(parents=True, exist_ok=True)
        print(f"  [DIR]  Creata cartella: {path}")


def make_file(path: Path, content: str, overwrite: bool = False) -> None:
    if path.exists() and not overwrite:
        print(f"  [SKIP] File già esistente: {path}")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    action = "Sovrascritto" if path.exists() and overwrite else "Creato"
    print(f"  [FILE] {action} file: {path}")


def reset_generated_folders(output_dir: Path) -> None:
    """
    Equivalente alla parte iniziale di create_folders.do che cancellava
    ./Modules e ./Scripts prima di rigenerarle.
    """
    import shutil

    for sub in ("Modules", "Scripts"):
        target = output_dir / sub
        if target.exists():
            shutil.rmtree(target)
            print(f"  [DEL]  Cancellata cartella esistente: {target}")
