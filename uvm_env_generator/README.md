# UVM Environment Generator (Python)

Conversione in Python dei sei script Tcl (`.do`) originali che generano
uno scheletro di ambiente di verifica UVM per Questa/ModelSim:

| Script originale (.do)   | Equivalente Python              |
|---------------------------|----------------------------------|
| `Create_UVM_TB.do`        | `cli.py` (o `generate.py`) — orchestrazione |
| `create_folders.do`       | `core/generator.py::_create_folders`   |
| `create_modules.do`       | `core/generator.py::_create_modules`   |
| `create_agent.do`         | `core/generator.py::_create_agent`     |
| `create_test_cases.do`    | `core/generator.py::_create_test_cases`|
| `create_scripts.do`       | `core/generator.py::_create_scripts`   |

**Cosa NON è cambiato**: i file generati (`.sv` e gli script `.do` di
compilazione/simulazione) restano necessariamente in SystemVerilog e Tcl,
perché devono girare dentro Questa/ModelSim — nessun linguaggio diverso
può sostituirli lì. Python sostituisce solo la parte che **genera** questi
file, che nell'originale era anch'essa scritta (in modo un po' scomodo)
in Tcl.

## Perché questa conversione, in pratica

- **Template Jinja2 invece di stringhe Tcl con `\"` ovunque**: molto più
  leggibili e facili da modificare (guarda `templates/`).
- **Parametri validati** con `argparse`/dataclass invece di `$1 $2 $3`
  posizionali senza controllo di tipo.
- **File di configurazione YAML** (`--config` / `--save-config`) per
  salvare e riusare una configurazione, invece di dover ricordare gli
  argomenti posizionali ogni volta.
- **Preparato per la fase 2**: la struttura a template separati per
  cartella (`templates/agent/`, `templates/modules/`, ecc.) è pensata
  apposta per essere riusata quando vorrai generare più agenti/protocolli
  diversi nello stesso progetto (vedi sezione "Verso la fase 2" sotto).

## Installazione

```bash
cd uvm_env_generator
pip install -r requirements.txt
```

## Uso base (equivalente all'originale)

L'originale si lanciava così, dentro ModelSim/Questa:
```tcl
do Create_UVM_TB.do my_dut MIL1553 5
```

L'equivalente Python, da terminale:
```bash
python3 generate.py --dut-name my_dut --agent-name MIL1553 --num-tests 5
```

Questo crea, nella cartella corrente, `./uvm_project/` con la stessa
struttura (`Modules/`, `Test_Cases/`, `Scripts/`) che creava lo script Tcl.

## Uso con parametri aggiuntivi

```bash
python3 generate.py \
    --dut-name my_dut --agent-name MIL1553 --num-tests 5 \
    --output-dir ./progetti/mil1553_env \
    --data-width 16 --addr-width 10 \
    --clock-period-ns 8 \
    --num-transactions 50 \
    --no-scoreboard \
    --author "Riccardo Tamburrino" \
    --project-name "MIL1553_Verification"
```

Vedi `python3 generate.py --help` per l'elenco completo dei parametri
(data/addr width del DUT di esempio, periodo di clock, istante di
deassert del reset, numero di transazioni di default, abilitazione di
scoreboard/coverage, autore/nome progetto nelle intestazioni dei file).

## Salvare e riusare una configurazione

```bash
# Salva la configurazione invece di generare subito
python3 generate.py --dut-name my_dut --agent-name MIL1553 --num-tests 5 \
    --data-width 16 --save-config mil1553.yaml

# La riusi in futuro (anche su un'altra macchina)
python3 generate.py --config mil1553.yaml

# Puoi anche sovrascrivere solo alcuni campi rispetto al file
python3 generate.py --config mil1553.yaml --num-tests 20
```

## Struttura del progetto

```
uvm_env_generator/
├── generate.py              # entry point (python3 generate.py ...)
├── cli.py                   # parsing argomenti + validazione
├── requirements.txt
├── core/
│   ├── config.py             # ProjectConfig (dataclass con tutti i parametri)
│   ├── filesystem.py         # make_dir / make_file (equivalenti Tcl)
│   ├── render.py              # setup Jinja2
│   └── generator.py           # orchestrazione (equivalente ai 6 .do)
└── templates/
    ├── modules/                # Design.sv, Top_TB.sv, Interface.sv, Environment.sv,
    │                           # Base_Test.sv, Test.sv, Scoreboard.sv, Sequence.sv,
    │                           # Config.sv, TB_pkg.sv
    ├── agent/                  # Sequence_Item, Sequencer, Driver, Monitor, Agent,
    │                           # Tasks, pkg — un set completo per agente
    ├── test_case/               # Test.sv, Sequence.sv, force.do, wave.do per test case
    └── scripts/                 # Global_PARAMS.do, compile_*.do, simulate_*.do,
                                  # Overal_Report.do
```

## Bug corretti rispetto all'originale

Durante la conversione sono emersi alcuni problemi nei `.do` originali,
corretti in questa versione (documentati anche nei commenti dei template
interessati):

1. **`simulate_single.do`** cercava il file sequenza con un nome
   (`_sequence.sv`, minuscolo) diverso da quello effettivamente creato
   da `create_test_cases.do` (`_Sequence.sv`, maiuscolo) — su filesystem
   case-sensitive (Linux) questo avrebbe sempre fallito il check.
2. Nel test case generato, `seq.num_transactions` veniva assegnato
   **dopo** `seq.start(...)` — troppo tardi, perché `start()` esegue
   già `body()` con il valore di default. Corretto invertendo l'ordine.
3. Le chiamate `` `uvm_info(...) `` nei test case avevano l'ID e il
   messaggio invertiti (il messaggio vero e proprio finiva nel campo ID).
4. Il messaggio di fine simulazione in `simulate_single.do` stampava due
   volte "Simulation Start Time" (la seconda volta, alla fine, era un
   copia-incolla non aggiornato) — corretto in "Simulation End Time".
5. In `{{ NAME_AGNT }}_Tasks.sv`, l'originale istanziava un oggetto a
   livello di dichiarazione di campo della classe
   (`... data = ..._Sequence_Item::type_id::create(...)`), che con la
   UVM factory è un pattern rischioso (ordine di elaborazione non
   garantito prima che la factory sia pronta) — rimosso, lasciando il
   campo da popolare esplicitamente dove serve.

## Più agenti nello stesso progetto

Lo script supporta la generazione di più agenti UVM nello stesso progetto,
non solo uno alla volta:

```bash
python3 generate.py --dut-name my_dut --agent-name MIL1553 APB3 --num-tests 5
```

Il primo nome passato a `--agent-name` è l'agente "primario" (usato anche
come default per la classe `Modules/Test.sv`), gli altri sono agenti
aggiuntivi. Cosa cambia, rispetto a un solo agente:

- Ogni agente ottiene il proprio pacchetto UVM completo
  (`Modules/UVM_Agents/<agente>_Agent/`) e il proprio set di test case
  (`<agente>_TEST_01`, `02`, ...).
- `Environment.sv` istanzia e connette **tutti** gli agenti.
- `Scoreboard.sv` usa la macro `` `uvm_analysis_imp_decl `` per generare un
  import dedicato per ciascun agente, con un metodo `write_<agente>(...)`
  invece del generico `write(...)`. Questo risolve esattamente il problema
  di collisione di nome che succede quando più agenti (con tipi di
  transazione diversi) scrivono sullo stesso scoreboard: un `uvm_analysis_imp`
  "normale" implementa sempre un metodo chiamato `write`, quindi non può
  essercene più di uno con firme diverse sulla stessa classe.
- `TB_pkg.sv` importa il pacchetto di ogni agente, e gli script di
  compilazione/simulazione (`Global_PARAMS.do`, `simulate_single.do`,
  `simulate_all.do`) compilano e filtrano su tutti gli agenti, non solo sul
  primario.

**Limite attuale**: ogni test case generato pilota il sequencer di un solo
agente (quello nel cui nome compare, es. `MIL1553_TEST_01` pilota solo il
sequencer MIL1553). Non genera automaticamente test che coordinano più
agenti insieme nello stesso test — quello richiede una **virtual sequence**
scritta a mano, che lancia sequenze diverse in parallelo sui sequencer dei
vari agenti (lo stesso pattern `fork ... join` con `seq.start(...)` visto
nel modulo 4 del piano di studio UVM).

## Verso una vera libreria di agenti per protocollo

Il supporto multi-agente qui sopra risolve la parte "generare più agenti
insieme in un progetto", ma ogni agente resta comunque generato dal
template generico in `templates/agent/` (con `write_en`/`address`/`data`
come nel DUT di esempio) — non è ancora una libreria di agenti specifici
per protocollo (MIL-STD-1553, SPI, APB reali, ecc.).

Quando vorrai costruire quella libreria, la struttura è già pronta per
essere estesa in due modi, che puoi anche combinare:

**A. Un set di template per protocollo**, sotto `templates/agent/<protocollo>/`
invece dell'unico `templates/agent/` generico attuale, selezionato in base
al nome/tipo di ciascun agente invece che sempre lo stesso template.

**B. Un vero pacchetto Python di agenti**, dove ogni protocollo diventa
una funzione/classe che sa generare il proprio set di file (sequence item
con i campi giusti per quel protocollo, driver/monitor con la logica di
pilotaggio/campionamento specifica), invece di un template SV generico con
solo placeholder. Più lavoro per protocollo, ma agenti "pronti all'uso".

Quando sarai pronto per questo passo, possiamo discutere quale approccio
ha più senso per i protocolli che ti interessano.
