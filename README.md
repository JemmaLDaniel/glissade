# glissade

A tool for controlling the false discovery rate (FDR) of mass spectrometry de novo peptide sequencing.

## Overview

Glissade estimates FDR for de novo sequencing results by leveraging database search results as a reference. It uses a bootstrapping approach to:

1. Identify peptides that match between de novo and database search results ("matched" peptides)
2. Separate peptides unique to de novo results that aren't in the reference proteome ("external" peptides)
3. Estimate the mixing parameter π₀ (proportion of incorrect predictions in external peptides)
4. Assign q-values to each external peptide based on inferred FDR

## Installation

Clone this repository and install with [uv](https://docs.astral.sh/uv/):

```bash
git clone https://github.com/your-username/glissade.git
cd glissade
uv sync
```

Or install with pip:

```bash
pip install .
```

## Usage

Glissade supports two input modes: the original mztab/psms.txt format, and a parquet-based format for working with custom de novo models.

### Default Mode (mztab + psms.txt)

```bash
glissade <denovo_results> <labelled_results> <fasta_file> [options]
```

| Argument | Description |
| ---------- | ------------- |
| `denovo_results` | Path to de novo sequencing results file (`.mztab` format) |
| `labelled_results` | Path to database search results file (Tide `psms.txt` format) |
| `fasta_file` | Path to reference FASTA file for peptide validation |

**Example:**

```bash
glissade results.mztab tide_search.psms.txt uniprot_human.fasta -n 200
```

### Parquet Mode

For working with custom de novo model outputs in parquet format:

```bash
glissade --parquet <denovo_results> <labelled_results> <fasta_file> [options]
```

| Argument | Description |
| ---------- | ------------- |
| `denovo_results` | Parquet file with de novo predictions (columns: `predictions`, `log_probs`, `spectrum_id`) |
| `labelled_results` | Parquet file with labelled spectra at 1% FDR (columns: `sequence`, `spectrum_id`) |
| `fasta_file` | Path to reference FASTA file for peptide validation |

**Example:**

```bash
glissade --parquet denovo_predictions.parquet labelled_spectra.parquet uniprot_human.fasta
```

### Options

| Option | Default | Description |
| -------- | --------- | ------------- |
| `--parquet` | off | Enable parquet input mode |
| `-n`, `--n_bootstraps` | 100 | Number of bootstrap iterations for FDR estimation |

## Output

Glissade outputs a tab-separated file `peptide.tsv` containing:

| Column | Description |
| -------- | ------------- |
| `Peptide` | The de novo peptide sequence |
| `Score` | Log-transformed de novo confidence score |
| `q-value` | Estimated false discovery rate at the score threshold |

## Input Formats

### Default Mode

#### De novo results (mztab)

Supports `.mztab` format with columns:

- `spectra_ref`: Spectrum reference containing scan number
- `sequence`: Predicted peptide sequence
- `search_engine_score[1]`: De novo confidence score

#### Database search results (psms.txt)

Supports Tide `psms.txt` format with columns:

- `PSMId`: Peptide-spectrum match identifier
- `peptide`: Database peptide sequence
- `q-value`: Database search FDR

### Parquet Mode

#### De novo predictions parquet

Parquet file containing all de novo predictions (labelled and unlabelled spectra):

| Column | Description |
| -------- | ------------- |
| `predictions` | Predicted peptide sequence |
| `log_probs` | Model confidence score (log probability) |
| `spectrum_id` | Unique spectrum identifier |

#### Labelled spectra parquet

Parquet file containing spectra with known peptide identifications (pre-filtered to 1% FDR):

| Column | Description |
| -------- | ------------- |
| `sequence` | Ground truth peptide sequence from database search |
| `spectrum_id` | Unique spectrum identifier (must match de novo predictions file) |

## License

Apache License 2.0
