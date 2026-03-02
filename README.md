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

```bash
glissade <denovo_results> <database_results> <fasta_file> [options]
```

### Arguments

| Argument | Description |
| ---------- | ------------- |
| `denovo_results` | Path to de novo sequencing results file (`.mztab` format) |
| `database_results` | Path to database search results file (Tide `psms.txt` format) |
| `fasta_file` | Path to reference FASTA file for peptide validation |

### Options

| Option | Default | Description |
| -------- | --------- | ------------- |
| `-n`, `--n_bootstraps` | 100 | Number of bootstrap iterations for FDR estimation |

### Example

```bash
glissade results.mztab tide_search.psms.txt uniprot_human.fasta -n 200
```

## Output

Glissade outputs a tab-separated file `peptide.tsv` containing:

| Column | Description |
| -------- | ------------- |
| `Peptide` | The de novo peptide sequence |
| `Score` | Log-transformed de novo confidence score |
| `q-value` | Estimated false discovery rate at the score threshold |

## Input Formats

### De novo results

Currently supports `.mztab` format with columns:

- `spectra_ref`: Spectrum reference containing scan number
- `sequence`: Predicted peptide sequence
- `search_engine_score[1]`: De novo confidence score

### Database search results

Currently supports Tide `psms.txt` format with columns:

- `PSMId`: Peptide-spectrum match identifier
- `peptide`: Database peptide sequence
- `q-value`: Database search FDR

## License

Apache License 2.0
