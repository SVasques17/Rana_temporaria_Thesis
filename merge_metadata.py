from pathlib import Path
import sys
import pandas as pd
import re

# PATHS ##################################################################################
METADATA_DIR = Path("metadata/source")
FASTQ_DIR = Path("raw_data")
OUTPUT_FILE = Path("metadata/metadata.tsv")

# METHODS ################################################################################

# Method to read the type of file that the user puts here
# It can only be from four types of files: XLSX, XLS, CSV or TSV
def read_metadata(file_path):
    #Read Excel, CSV or TSV metadata file.
    suffix = file_path.suffix.lower()

    if suffix in [".xlsx", ".xls"]:
        return pd.read_excel(file_path, skiprows=14)

    if suffix == ".tsv":
        return pd.read_csv(file_path, sep="\t", skiprows=14)

    if suffix == ".csv":
        return pd.read_csv(file_path, skiprows=14, encoding="cp1252", sep=";")

    raise ValueError(f"Unsupported file format: {file_path}")

# Method that adds the sample location to the sample IDs _L or _B
def add_location(sample_id):
    if pd.isna(sample_id):
        return sample_id

    sample_id = sample_id.strip()

    #Avoiding to add a suffix if one exists already
    if sample_id.endswith(("_P", "_L")):
        return sample_id

    match = re.search(r"\d+", sample_id)

    if not match:
        return sample_id

    sample_number = int(match.group())

    if 577 <= sample_number <= 864:
        return sample_id + "_P"

    elif sample_number > 864:
        return sample_id + "_L"

    return sample_id


# Merges every metadata file in a single one
def main():

    # Gathering all the metadata files
    metadata_files = sorted(
        file for file in METADATA_DIR.iterdir()
        if file.suffix.lower() in [".xlsx", ".xls", ".csv", ".tsv"]
    )

    if not metadata_files:
        sys.exit(f"ERROR: No metadata files found in {METADATA_DIR}")

    print(f"Found {len(metadata_files)} metadata files.")

    # Read and concatenate metadata
    dataframes = []

    for file in metadata_files:
        print(f"Reading: {file.name}")
        df = read_metadata(file)
        df.columns = df.columns.str.strip()
        dataframes.append(df)

    metadata = pd.concat(dataframes, ignore_index=True)

    # Identifying the sample ID column
    sample_column = "Your sample name" #the real name of the column: not a space to be changed

    if sample_column not in metadata.columns:
        sys.exit(
            f"ERROR: Column '{sample_column}' not found in metadata files."
        )

    # Cleaning sample IDs
    metadata[sample_column] = (metadata[sample_column].astype("string").str.strip())

    # Adding location suffixes to sample IDs
    metadata[sample_column] = metadata[sample_column].apply(add_location)

    # Removing empty sample IDs
    missing_ids = metadata[sample_column].isna() | (metadata[sample_column] == "")

    #If there are any empty ones, this removes them
    if missing_ids.any():
        print(f"WARNING: Removing {missing_ids.sum()} rows without sample IDs.")
        metadata = metadata.loc[~missing_ids].copy()
        metadata = metadata.loc[metadata[sample_column] != "UDF/Customer Name"].copy()

    #print("\n PRINTING: ") 
    #print(metadata[metadata[sample_column].duplicated(keep=False)])

    # Checking for duplicates in the sample IDs
    duplicates = metadata[metadata[sample_column].duplicated(keep=False)]

    if not duplicates.empty:
        print("\nERROR: Duplicate sample IDs detected: ")
        print(duplicates[sample_column].tolist())
        sys.exit("Please resolve duplicate samples before continuing.")

    # Renaming sample column for QIIME2
    metadata = metadata.rename(columns={sample_column: "sample-id"})

    # Moving the sample-id to the first column
    columns = ["sample-id"] + [column for column in metadata.columns if column!= "sample-id"]
    metadata = metadata[columns]

    # Finding FASTQ sample IDs and putting them on the column
    fastq_files = list(FASTQ_DIR.glob("*.fastq.gz"))
    fastq_files += list(FASTQ_DIR.glob("*.fastq"))

    fastq_ids = set()

    for file in fastq_files:
        match = re.match(r"(.+)_R[12]", file.name)
        if match:
            fastq_ids.add(match.group(1))

    metadata_ids = set(metadata["sample-id"])

    # Comparing metadata with FASTQ files
    missing_fastq = sorted(metadata_ids - fastq_ids)
    missing_metadata = sorted(fastq_ids - metadata_ids)

    print("\n--- Sample Validation ---")
    print(f"Metadata samples: {len(metadata_ids)}")
    print(f"FASTQ samples: {len(fastq_ids)}")

    if missing_fastq:
        print("\nSamples in metadata without FASTQ files:")
        for sample in missing_fastq:
            print(f"    - {sample}")

    if missing_metadata:
        print("\nSamples in FASTQ files without missing metadata:")
        for sample in missing_metadata:
            print(f"    - {sample}")

    if not missing_fastq and not missing_metadata:
        print("All sample IDs match.")

    # Creating the output directory
    OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)

    # Exporting final metadata
    metadata.to_csv(OUTPUT_FILE, sep="\t", index=False)

    print(f"\nMetadata file created: {OUTPUT_FILE}")
    print(f"Total samples exported: {len(metadata)}")

if __name__ == "__main__":
    main()
