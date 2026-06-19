#!/usr/bin/env python3
"""Prepare tabular inputs for glissade --parquet from split dataset directories."""

import argparse
from pathlib import Path

import pandas as pd

DENOVO_COLS = ["predictions", "log_probs", "spectrum_id"]
LABELLED_COLS = ["sequence", "spectrum_id"]


def prepare(data_dir: Path, out_dir: Path) -> None:
    data_dir = data_dir.resolve()
    out_dir = out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    train_csv = data_dir / "annotated_train.csv"
    raw_csv = data_dir / "raw_unlabelled.csv"
    train_parquet = data_dir / "annotated_train.parquet"

    for path in (train_csv, raw_csv, train_parquet):
        if not path.exists():
            raise FileNotFoundError(path)

    train_preds = pd.read_csv(train_csv, usecols=DENOVO_COLS)
    raw_preds = pd.read_csv(raw_csv, usecols=DENOVO_COLS)
    denovo = pd.concat([train_preds, raw_preds], ignore_index=True)
    denovo.to_parquet(out_dir / "glissade_denovo.parquet", index=False)
    raw_preds[["spectrum_id"]].to_parquet(
        out_dir / "raw_unlabelled_spectrum_ids.parquet", index=False
    )

    train_labels = pd.read_parquet(train_parquet, columns=["sequence"])
    if len(train_labels) != len(train_preds):
        raise ValueError(
            f"Row count mismatch: {train_parquet} has {len(train_labels)} rows, "
            f"{train_csv} has {len(train_preds)} rows"
        )
    labelled = pd.DataFrame(
        {
            "spectrum_id": train_preds["spectrum_id"].values,
            "sequence": train_labels["sequence"].values,
        }
    )
    labelled.to_parquet(out_dir / "glissade_labelled.parquet", index=False)

    print(f"Wrote {out_dir / 'glissade_denovo.parquet'} ({len(denovo)} rows)")
    print(f"Wrote {out_dir / 'glissade_labelled.parquet'} ({len(labelled)} rows)")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "data_dir",
        type=Path,
        help="Dataset split directory (e.g. sbrodae_split_parquet)",
    )
    parser.add_argument(
        "out_dir",
        type=Path,
        help="Output directory (e.g. build/sbrodae)",
    )
    args = parser.parse_args()
    prepare(args.data_dir, args.out_dir)


if __name__ == "__main__":
    main()
