import os
from snakemake.io import glob_wildcards

# Configuration file
configfile: "config.yaml"

# Defining the names of the folders
RAW = config["raw_dir"]
RESULTS = config["results_dir"]
LOGS = config["logs_dir"]
SCRIPTS = config["scripts_dir"]

THREADS = config["threads"]

# Conda environments to be used during this file
QC_ENV = config["environments"]["qc"]
QIIME2_ENV = config["environments"]["qiime2"]

# Gathering the R1 samples automatically
SAMPLES = glob_wildcards(RAW + "/{sample}_R1.fastq.gz").sample

# Creating the necessary folders
## The raws and scripts respective folders must be already present at the same level as this file
os.makedirs(RESULTS, exist_ok=True)
os.makedirs(LOGS, exist_ok=True)

# Building fastp options from config.yaml
FASTP = config["fastp"]
FASTP_OPTIONS = []

if FASTP.get("detect_adapter_for_pe", False):
	FASTP_OPTIONS.append("--detect_adapter_for_pe")

if FASTP.get("cut_tail", False):
	FASTP_OPTIONS.append("--cut_tail")

for parameter in [
	"cut_mean_quality",
	"qualified_quality_phred",
	"unqualified_percent_limit",
	"n_base_limit",
	"length_required"
]:
	if parameter in FASTP:
		FASTP_OPTIONS.extend([
			"--" + parameter,
			str(FASTP[parameter])
		])

# DADA2 configuration
DADA2 = config["dada2"]


# Defining the final results files in the folders in the RESULTS directory
## MultiQC
rule all:
	input:
		RESULTS + "/multiqc_before/multiqc_before_fastp.html",
		RESULTS + "/multiqc_after/multiqc_after_fastp.html",
		RESULTS + "/files_for_qiime2/manifest.tsv",
		RESULTS + "/files_for_qiime2/demux-paired.qza",
		RESULTS + "/files_for_qiime2/demux-summary.qzv",
		RESULTS + "/dada2/table.qza",
		RESULTS + "/dada2/representative_sequences.qza",
		RESULTS + "/dada2/denoising_stats.qza",
		RESULTS + "/dada2/base_transition_stats.qza",
		RESULTS + "/dada2/table_vizualization.qzv",
		RESULTS + "/dada2/feature_frequencies.qza",
		RESULTS + "/dada2/sample_frequencies.qza",
		RESULTS + "/taxonomy/taxonomy.qza",
		"metadata/metadata.tsv",
		"metadata/filtered_metadata.tsv",
		RESULTS + "/taxonomy/taxa-bar-plots.qzv",
		RESULTS + "/phylogeny/rooted-tree.qza"

## FastQC before cleaning with FastP
rule fastqc_before:
	input:
		R1 = RAW + "/{sample}_R1.fastq.gz",
		R2 = RAW + "/{sample}_R2.fastq.gz"

	output:
		RESULTS + "/fastqc_before/{sample}_R1_fastqc.zip",
		RESULTS + "/fastqc_before/{sample}_R2_fastqc.zip"

	log:
		LOGS + "/fastqc_before/{sample}.log"

	threads: THREADS

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			bash {SCRIPTS}/run_fastqc.sh \
			{input.R1:q} {input.R2:q} \
			{RESULTS}/fastqc_before {threads} \
			> {log:q} 2>&1
		"""

## MultiQC before FastP
rule multiqc_before:
	input:
		expand(
			RESULTS + "/fastqc_before/{sample}_{read}_fastqc.zip",
			sample=SAMPLES,
			read=["R1", "R2"]
		)

	output:
		RESULTS + "/multiqc_before/multiqc_before_fastp.html"

	log:
		LOGS + "/multiqc_before.log"

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			bash {SCRIPTS}/run_multiqc.sh \
			{RESULTS}/fastqc_before \
			{RESULTS}/multiqc_before \
			multiqc_before_fastp.html \
			> {log:q} 2>&1
		"""

## FastP Cleanup
rule fastp:
	input:
		R1 = RAW + "/{sample}_R1.fastq.gz",
		R2 = RAW + "/{sample}_R2.fastq.gz"

	output:
		R1 = RESULTS + "/fastp/{sample}_R1_clean.fastq.gz",
		R2 = RESULTS + "/fastp/{sample}_R2_clean.fastq.gz",
		HTML = RESULTS + "/fastp/{sample}_fastp.html",
		JSON = RESULTS + "/fastp/{sample}_fastp.json"

	log:
		LOGS + "/fastP/{sample}.log"

	threads: THREADS

	params:
		fastp_options = FASTP_OPTIONS

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			bash {SCRIPTS}/run_fastp.sh \
			{input.R1:q} {input.R2:q} \
			{output.R1:q} {output.R2:q} \
			{output.HTML:q} {output.JSON:q} \
			{threads} \
			{params.fastp_options:q} \
			> {log:q} 2>&1
		"""

## FastQC after cleaning with FastP
rule fastqc_after:
	input:
		R1 = RESULTS + "/fastp/{sample}_R1_clean.fastq.gz",
		R2 = RESULTS + "/fastp/{sample}_R2_clean.fastq.gz"

	output:
		RESULTS + "/fastqc_after/{sample}_R1_clean_fastqc.zip",
		RESULTS + "/fastqc_after/{sample}_R2_clean_fastqc.zip"

	log:
		LOGS + "/fastqc_after/{sample}.log"

	threads: THREADS

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			bash {SCRIPTS}/run_fastqc.sh \
			{input.R1:q} {input.R2:q} \
			{RESULTS}/fastqc_after {threads} \
			> {log:q} 2>&1
		"""

## MultiQC after FastP
rule multiqc_after:
	input:
		expand(
			RESULTS + "/fastqc_after/{sample}_{read}_clean_fastqc.zip",
			sample=SAMPLES,
			read=["R1", "R2"]
		)

	output:
		RESULTS + "/multiqc_after/multiqc_after_fastp.html"

	log:
		LOGS + "/multiqc_after.log"

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			bash {SCRIPTS}/run_multiqc.sh \
			{RESULTS}/fastqc_after \
			{RESULTS}/multiqc_after \
			multiqc_after_fastp.html \
			> {log:q} 2>&1
		"""

## Creating the manifest file for QIIME2
rule create_manifest:
	input:
		script = SCRIPTS + "/create_manifest.py",
		R1 = expand(
			RESULTS + "/fastp/{sample}_R1_clean.fastq.gz",
			sample=SAMPLES
		),
		R2 = expand(
			RESULTS + "/fastp/{sample}_R2_clean.fastq.gz",
			sample=SAMPLES
		)

	output:
		RESULTS + "/files_for_qiime2/manifest.tsv"

	log:
		LOGS + "/create_manifest.log"

	shell:
		"""
		mkdir -p "$(dirname {output:q})"
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			python {input.script:q} \
			> {log:q} 2>&1
		"""

# Importing the FASTQ files into QIIME2 and summarize their quality
rule run_qiime_import:
	input:
		manifest = RESULTS + "/files_for_qiime2/manifest.tsv"

	output:
		demux = RESULTS + "/files_for_qiime2/demux-paired.qza",
		summary = RESULTS + "/files_for_qiime2/demux-summary.qzv"

	log:
		LOGS + "/qiime2_import.log"

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {SCRIPTS:q}/run_qiime_import.sh \
			{input.manifest:q} \
			{output.demux:q} \
			{output.summary:q} \
			> {log:q} 2>&1
		"""

# DADA2 denoising with the files imported into QIIME2 + creation of feature table
rule dada2:
	input:
		DEMUX = RESULTS + "/files_for_qiime2/demux-paired.qza"

	output:
		TABLE = RESULTS + "/dada2/table.qza",
		REP_SEQS = RESULTS + "/dada2/representative_sequences.qza",
		STATS = RESULTS + "/dada2/denoising_stats.qza",
		BASE_STATS = RESULTS + "/dada2/base_transition_stats.qza"

	log:
		LOGS + "/dada2/denoising.log"

	params:
		trim_left_f = DADA2["trim_left_f"],
		trim_left_r = DADA2["trim_left_r"],
		trunc_len_f = DADA2["trunc_len_f"],
		trunc_len_r = DADA2["trunc_len_r"],
		max_ee_f = DADA2["max_ee_f"],
		max_ee_r = DADA2["max_ee_r"],
		trunc_q = DADA2["trunc_q"]

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {SCRIPTS}/run_dada2.sh \
			{input.DEMUX:q} \
			{output.TABLE:q} \
			{output.REP_SEQS:q} \
			{output.STATS:q} \
			{output.BASE_STATS:q} \
			{threads} \
			{params.trim_left_f} \
			{params.trim_left_r} \
			{params.trunc_len_f} \
			{params.trunc_len_r} \
			{params.max_ee_f} \
			{params.max_ee_r} \
			{params.trunc_q} \
			> {log:q} 2>&1
		"""

# Feature table vizualization
rule feature_table_vizualization:
	input:
		TABLE = RESULTS + "/dada2/table.qza"

	output:
		SUMMARY = RESULTS + "/dada2/table_vizualization.qzv",
		FEATURE_FREQ = RESULTS + "/dada2/feature_frequencies.qza",
		SAMPLE_FREQ = RESULTS + "/dada2/sample_frequencies.qza"

	log:
		LOGS + "/dada2/feature_table_vizualization.log"

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {SCRIPTS}/run_feature_table_vizualization.sh \
			{input.TABLE:q}	\
			{output.FEATURE_FREQ:q} \
			{output.SAMPLE_FREQ:q} \
			{output.SUMMARY:q} \
			> {log:q} 2>&1
		"""

# Downloading the SILVA classifier
rule download_classifier:
	output:
		CLASSIFIER = config["taxonomy"]["classifier_file"]

	params:
		url = config["taxonomy"]["classifier_url"]

	log:
		LOGS + "/taxonomy/download_classifier.log"

	shell:
		"""
		mkdir -p "$(dirname {output.CLASSIFIER:q})"
		mkdir -p "$(dirname {log:q})"
		bash {SCRIPTS}/download_silva_classifier.sh \
			{params.url:q} \
			{output.CLASSIFIER:q} \
			> {log:q} 2>&1
		"""

# Taxonomy Classification
rule taxonomy_classification:
	input:
		REP_SEQS =  RESULTS + "/dada2/representative_sequences.qza",
		CLASSIFIER = config["taxonomy"]["classifier_file"]

	output:
		TAXONOMY = RESULTS + "/taxonomy/taxonomy.qza"

	params:
		confidence = config["taxonomy"]["confidence"]

	threads: THREADS

	log:
		LOGS + "/taxonomy/classification.log"

	shell:
		"""
		mkdir -p "$(dirname {output.TAXONOMY:q})"
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {SCRIPTS}/run_taxonomic_classification.sh \
			{input.REP_SEQS:q} \
			{input.CLASSIFIER:q} \
			{output.TAXONOMY:q} \
			{params.confidence:q} \
			{threads} \
			> {log:q} 2>&1
		"""

# Script to merge the metadata files 

rule merge_metadata:
	input:
		script = SCRIPTS + "/merge_metadata.py",
		metadata_dir = "metadata/source",
		fastq_dir = "raw_data"

	output:
		metadata = "metadata/metadata.tsv"

	log:
		LOGS + "/metadata/merge_metadata.log"

	shell:
		"""
		mkdir -p "$(dirname {output.metadata:q})"
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			python {input.script:q} \
			> {log:q} 2>&1
		"""

# Script to filter the metadata.tsv

rule filter_metadata:
	input:
		metadata = "metadata/metadata.tsv",
		script = SCRIPTS + "/filter_metadata.py"

	output:
		"metadata/filtered_metadata.tsv"

	log:
		LOGS + "/metadata/filter_metadata.log"

	shell:
		"""
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QC_ENV:q} \
			python scripts/filter_metadata.py \	
			> {log:q} 2>&1
		"""

# Script to create the barplots for the taxonomy classification

rule taxa_barplot:
	input:
		table=config["barplots"]["table"],
		taxonomy=config["barplots"]["taxonomy"],
		metadata=config["barplots"]["metadata"],
		script=SCRIPTS + "/taxa_barplot.sh"

	output:
		"results/taxonomy/taxa-bar-plots.qzv"

	log:
		LOGS + "/taxonomy/taxa_barplot.log"

	shell:
		"""
		mkdir -p "$(dirname {output:q})"
		mkdir -p "$(dirname {log:q})"
		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {input.script:q} \
			{input.table:q} \
			{input.taxonomy:q} \
			{input.metadata:q} \
			{output:q} \
			> {log:q} 2>&1
		"""

# Script to do the phylogenetic attribution

rule phylogenetic_assignment:
	input:
		sequences=config["phylogeny"]["sequences"],
		script=SCRIPTS + "/run_phylogenetic_attribution.sh"

	output:
		alignment=config["phylogeny"]["alignment"],
		masked_alignment=config["phylogeny"]["masked_alignment"],
		tree=config["phylogeny"]["tree"],
		rooted_tree=config["phylogeny"]["rooted_tree"]

	threads: THREADS

	log:
		LOGS + "/phylogeny/phylogenetic_attribution.log"

	shell:
		"""
		mkdir -p "$(dirname {output.rooted_tree:q})"
		mkdir -p "$(dirname {log:q})"

		conda run --no-capture-output -n {QIIME2_ENV:q} \
			bash {input.script:q} \
			{input.sequences:q} \
			{output.alignment:q} \
			{output.masked_alignment:q} \
			{output.tree:q} \
			{output.rooted_tree:q} \
			{threads} \
			> {log:q} 2>&1
		"""
