from pathlib import Path
import sys
import pandas as pd
import re

# PATHS #####################################################################
INPUT_FILE = Path("metadata/metadata.tsv")
OUTPUT_FILE = Path("metadata/filtered_metadata.tsv")


def main():

    # Reading the metadata created by merge_metadata.py
    if not INPUT_FILE.exists():
        sys.exit(f"ERROR: File not found: {INPUT_FILE}")

    metadata = pd.read_csv(INPUT_FILE, sep="\t", dtype="string")

    # Cleaning the column names => take out blanck spaces
    metadata.columns = metadata.columns.str.strip()

    # Renaming this column because of conflicts that happened 
    metadata = metadata.rename(columns={"Sample ID": "original_sample_id"})

    print(f"Original number of samples: {len(metadata)}")

    # Identifying the sample ID column
    sample_column = "sample-id"

    if sample_column not in metadata.columns:
        sys.exit(f"ERROR: Column '{sample_column}' not found.")

    # Cleaning the sample IDs
    sample_ids = metadata[sample_column].str.strip()

    # Keeping only the IDs starting with T
    starts_with_T = sample_ids.str.startswith("T", na=False)

    # Extracting the first number from each sample ID
    numbers = pd.to_numeric(
        sample_ids.str.extract(r"(\d+)", expand=False),
        errors="coerce"
    )

    # Keeping the IDs with a valid number
    valid_number = numbers.notna()

    # Applying the selection criteria
    selected = starts_with_T & valid_number

    filtered_metadata = metadata.loc[selected].copy()

    # Remove any duplicate IDs that might remain
    duplicates = filtered_metadata[
        filtered_metadata[sample_column].duplicated(keep=False)
    ]

    if not duplicates.empty:
        print("\nERROR: Duplicate sample IDs detected:")
        print(duplicates[sample_column].tolist())
        sys.exit("Please resolve duplicate samples before continuing.")

    # Exporting the filtered metadata into the filtered_metadata.tsv file
    OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)

    filtered_metadata.to_csv(
        OUTPUT_FILE,
        sep="\t",
        index=False
    )

    print("\n--- Filtering results ---")
    print(f"Original samples: {len(metadata)}")
    print(f"Selected samples: {len(filtered_metadata)}")
    print(f"Removed samples: {len(metadata) - len(filtered_metadata)}")
    print(f"\nFiltered metadata created: {OUTPUT_FILE}")


if __name__ == "__main__":
    main()
