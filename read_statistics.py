from pathlib import Path
import gzip
import csv
from statistics import mean, median

# Directories
RAW_DIR = Path("raw_data")
CLEAN_DIR = Path("results/fastp")
OUTPUT_FILE = Path("results/read_statistics.csv")

# Couting the reads in a zipped FastQ file
def count_reads(fastq_file):
    with gzip.open(fastq_file, "rt") as f:
        lines = sum(1 for _ in f)

    if lines % 4 != 0:
        raise ValueError("Invalid FastQ file: {fastq_file}")

    return lines // 4

# Couting the base pairs
def count_base_pairs(fastq_file):
	total_bp = 0

	with gzip.open(fastq_file, "rt") as f:
		for i, line in enumerate(f):
			if i % 4 == 1:
				total_bp += len(line.strip())
	return total_bp


# 
def collect_counts(directory, read_type, clean=False):
    counts = {}
    suffix = "_clean" if clean else ""
    pattern = f"*_{read_type}{suffix}.fastq.gz"

    for file in sorted(directory.glob(pattern)):
        sample = file.name.replace(f"_{read_type}{suffix}.fastq.gz", "")

        counts[sample] = count_base_pairs(file)

    return counts

# Calculating the statistics
def calculate_statistics(counts):
    values = list(counts.values())

    if not values:
        raise ValueError("No FastQ files found!")

    return {
        "Minimmum": min(values),
        "Median": median(values),
        "Mean": mean(values),
        "Maximum": max(values),
        "Total": sum(values)
    }

# Collecting statistics
results = {}

for read_type in ["R1", "R2"]:
    before = collect_counts(RAW_DIR, read_type)
    after = collect_counts(CLEAN_DIR, read_type, clean=True)

    if set(before) != set(after):
        raise ValueError(
            f"Sample mismatch for {read_type}!\n"
            f"Before QC missing after QC: {set(before) - set(after)}\n"
            f"After QC missing before QC: {set(after) - set(before)}"
        )

    results[read_type] = {
        "Before QC": calculate_statistics(before),
        "After QC": calculate_statistics(after)
    }

# Creating the output table 
columns = [
    "Statistic",
    "Before QC - Forward",
    "AFter QC - Forward",
    "Before QC - Reverse",
    "AFter QC - Reverse"
]

rows = []

for statistic in ["Minimmum", "Median", "Mean", "Maximum", "Total"]:

    rows.append([
        statistic,
        round(results["R1"]["Before QC"][statistic]),
        round(results["R1"]["After QC"][statistic]),
        round(results["R2"]["Before QC"][statistic]),
        round(results["R2"]["After QC"][statistic]),
    ])

# Export CSV
OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)

with open(OUTPUT_FILE, "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(columns)
    writer.writerow(rows)

# Printing the results
print("\nNUmber of forward and reverse reads\n")

print(f"{'Statistic':<12}"
      f"{'Before QC R1':>18}"
      f"{'After QC R1':>18}"
      f"{'Before QC R2':>18}"
      f"{'After QC R2':>18}"      
)

for row in rows:
    print(
        f"{row[0]:<12}"
        f"{row[1]:>18}"
        f"{row[2]:>18}"
        f"{row[3]:>18}"
        f"{row[4]:>18}"
    )

print(f"\nResults saved to: {OUTPUT_FILE}")
