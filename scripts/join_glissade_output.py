#!/usr/bin/env python3
"""Map glissade peptide.tsv q-values back to raw_unlabelled prediction rows."""

import argparse
from pathlib import Path

import pandas as pd

RAW_PREFIX = "raw_unlabelled:"


def join_outputs(build_dir: Path) -> None:
    build_dir = build_dir.resolve()
    peptide_tsv = build_dir / "peptide.tsv"
    denovo_path = build_dir / "glissade_denovo.parquet"

    for path in (peptide_tsv, denovo_path):
        if not path.exists():
            raise FileNotFoundError(path)

    external = pd.read_csv(peptide_tsv, sep="\t")
    external = external.rename(
        columns={"Peptide": "peptide", "Score": "score", "q-value": "q-value"}
    )
    external_path = build_dir / "glissade_external_peptides.tsv"
    external.to_csv(external_path, sep="\t", index=False)

    denovo = pd.read_parquet(denovo_path)
    raw_ids_path = build_dir / "raw_unlabelled_spectrum_ids.parquet"
    if raw_ids_path.is_file():
        raw_ids = set(pd.read_parquet(raw_ids_path)["spectrum_id"].astype(str))
        raw = denovo[denovo["spectrum_id"].astype(str).isin(raw_ids)].copy()
    else:
        raw = denovo[denovo["spectrum_id"].str.startswith(RAW_PREFIX)].copy()
    raw = raw.rename(columns={"predictions": "peptide", "log_probs": "score"})
    qvalues = external[["peptide", "q-value"]].drop_duplicates(subset=["peptide"])
    merged = raw.merge(qvalues, on="peptide", how="left")
    merged = merged[["spectrum_id", "peptide", "score", "q-value"]]

    out_path = build_dir / "glissade_raw_predictions_with_qvalues.tsv"
    merged.to_csv(out_path, sep="\t", index=False)

    n_with_q = merged["q-value"].notna().sum()
    print(f"Wrote {external_path} ({len(external)} external peptides)")
    print(f"Wrote {out_path} ({len(merged)} raw rows, {n_with_q} with q-values)")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "build_dir",
        type=Path,
        help="Glissade build directory containing peptide.tsv and glissade_denovo.parquet",
    )
    args = parser.parse_args()
    join_outputs(args.build_dir)


if __name__ == "__main__":
    main()
