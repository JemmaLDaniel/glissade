# glissade

A tool for controlling the false discovery rate (FDR) of mass spectrometry de novo peptide sequencing.

## Overview

Glissade estimates FDR for de novo sequencing results by leveraging database search results as a reference. It uses a bootstrapping approach to:

1. Identify peptides that match between de novo and database search results ("matched" peptides)
2. Separate peptides unique to de novo results that aren't in the reference proteome ("external" peptides)
3. Estimate the mixing parameter π₀ (proportion of incorrect predictions in external peptides)
4. Assign q-values to each external peptide based on inferred FDR

## Method

### Peptide Classification

Glissade classifies each de novo prediction into categories based on comparison with database search results and a reference proteome:

| Category | Definition | Interpretation |
| -------- | ---------- | -------------- |
| **Matched** | Spectrum identified by database search (at 1% FDR) AND de novo prediction matches the database result | High-confidence true positives used to model the correct prediction score distribution |
| **External** | Spectrum NOT identified by database search AND de novo prediction NOT found in reference FASTA | Potentially novel peptides to be scored; mixture of true and false positives |
| Excluded | Spectrum not identified by database search BUT de novo prediction IS in reference FASTA | Excluded because these may be true positives that database search missed |

### Sequence Matching

A de novo prediction is considered to "match" a database search result (or reference FASTA) based on **exact sequence identity** after normalization:

1. **Modifications stripped**: Bracketed modifications (e.g., `M[UNIMOD:35]`) are removed
2. **Non-alphabetic characters removed**: Only amino acid letters are compared
3. **I/L equivalence**: Isoleucine (I) and Leucine (L) are treated as identical (both normalized to L)

For example, these would all match:

- `PEPTLDE` matches `PEPTIDE` (I/L equivalence)
- `PEM[+15.99]PTIDE` matches `PEMPTIDE` (modification stripped)

This is a strict sequence-level comparison — no fragment ion matching or partial alignment is performed.

### Why is the FASTA file required?

The reference FASTA is essential for defining the "external" peptide set. Peptides that appear in the reference proteome but weren't identified by database search are excluded from FDR estimation because they could be true positives (correct predictions that database search failed to find). By excluding these, the external set contains only peptides that are either:

- Truly novel (not in the reference) — true positives
- Incorrect predictions — false positives

This separation is critical for accurate FDR estimation.

### Output: q-value (Threshold-Based FDR)

The output `q-value` represents the **minimum FDR at which each peptide would be accepted** based on its score. This is a threshold-based, set-level FDR estimate:

| Metric | Meaning | Provided by Glissade? |
| ------ | ------- | --------------------- |
| **q-value** | If you accept all peptides scoring ≥ this threshold, this is the expected false discovery proportion in that set | Yes |
| **Per-PSM FDR** | The FDR estimated individually for this specific PSM | No |
| **PEP** | Posterior error probability — the probability this specific identification is incorrect | No |

Glissade provides threshold-based q-values, not per-PSM error estimates. To filter results at a desired FDR (e.g., 1%), accept all peptides with `q-value ≤ 0.01`.

The q-values are computed by:

1. Estimating FDR at many score thresholds using bootstrapped samples
2. Applying a monotonicity transform so that higher-scoring peptides never have higher q-values
3. Assigning each peptide the q-value corresponding to its score threshold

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

### Tabular Mode (--parquet)

For working with custom de novo model outputs in tabular format (parquet, CSV, or TSV):

```bash
glissade --parquet <denovo_results> <labelled_results> <fasta_file> [options]
```

| Argument | Description |
| ---------- | ------------- |
| `denovo_results` | De novo predictions file (`.parquet`, `.csv`, or `.tsv`) with columns: `predictions`, `log_probs`, `spectrum_id` |
| `labelled_results` | Labelled spectra file (`.parquet`, `.csv`, or `.tsv`) at 1% FDR with columns: `sequence`, `spectrum_id` |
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

Glissade outputs a tab-separated file `peptide.tsv` containing **only external peptides** (those not identified by database search and not in the reference proteome):

| Column | Description |
| -------- | ------------- |
| `Peptide` | The de novo peptide sequence |
| `Score` | Log-transformed de novo confidence score |
| `q-value` | Estimated false discovery rate at the score threshold |

## Practical Workflow

Glissade is designed to estimate FDR for **potentially novel peptides** that cannot be validated by database search. The intended workflow for using glissade with your full prediction set:

| Prediction Category | Source of FDR Estimate |
| ------------------- | ---------------------- |
| De novo matches database search result | Use database search q-value (already validated) |
| De novo found in reference proteome, no DB match | Likely correct; consider accepting or use conservative threshold |
| De novo NOT in proteome, no DB match | **Use glissade q-value** from `peptide.tsv` |

### Step-by-step workflow

1. **Run glissade** to get q-values for external peptides
2. **Join results** with your full predictions on peptide sequence
3. **Assign FDR** to each prediction:
   - If spectrum has a database search match → use database search q-value
   - If de novo peptide is in `peptide.tsv` → use glissade q-value
   - If de novo peptide is in reference proteome → flag as "potentially correct" (no q-value needed)
4. **Filter** at your desired FDR threshold

### Important considerations

- Glissade does **not** output q-values for matched or in-proteome peptides — these are already validated or likely correct
- The output `peptide.tsv` contains only the "external" subset of your predictions
- To filter your full results, you must join glissade output back to your original predictions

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

### Tabular Mode (--parquet)

Supports `.parquet`, `.csv`, and `.tsv` file formats.

#### De novo predictions file

Tabular file containing all de novo predictions (labelled and unlabelled spectra):

| Column | Description |
| -------- | ------------- |
| `predictions` | Predicted peptide sequence |
| `log_probs` | Model confidence score (log probability) |
| `spectrum_id` | Unique spectrum identifier |

#### Labelled spectra file

Tabular file containing spectra with known peptide identifications (pre-filtered to 1% FDR):

| Column | Description |
| -------- | ------------- |
| `sequence` | Ground truth peptide sequence from database search |
| `spectrum_id` | Unique spectrum identifier (must match de novo predictions file) |

## License

Apache License 2.0
