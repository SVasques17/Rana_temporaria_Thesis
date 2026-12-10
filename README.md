# Introduction of the Project
Scripts used for my thesis project on the metagenomic 16S amplicon analysis of Rana temporaria gut microbiota of two populations: one from northern Spain and another from northern Sweden

## Installing
```text
git clone https://github.com/SVasques17/Rana_temporaria_Thesis.git
```

## Warnings & Notes
This *README* will only touch upon what is necessary to do for a single population. If there's more than one population being analysed, each population should have a separate folder.

## Table of Contents
1. [Main File and Configuration File](#main-file-and-configuration-file)

2. [Before Running](#before-running)
     
     -[Different Environments](#different-environments)
     
     -[Folder Structure](#folder-structure)
     
     -[Scripts](#scripts)

3. [How to Run](#how-to-run)

## Main File and Configuration File 
The file named *Snakefile* will be the main file to run when executing this pipeline.

If there are so parameters to be changed, they should be altered in the *config.yaml* file. The several flags of the Fastp used in the *run_fastp.sh* script are all descriminated there and can be changed as the user sees fit.   

## Before Running
### Different Environments
To be able to run this project, there are some things that should already be installed on the user's Linux command line:

**-->** Snakemake conda environment. If it is not installed, the next command will install it:

```text
conda create -c conda-forge -c bioconda -c nodefaults -n snakemake snakemake
```

**-->** Two other conda environments: a conda environment that is comprised of FastQC, FastP and MultiQC; and another one that has QIIME2 installed. If they are not already installed, the next commands will install them:

```text
conda create -c conda-forge -c bioconda -c nodefaults -n qc_pipeline fastqc fastp multiqc
```

```text
conda env create --name rachis-qiime-2026.7 --file https://raw.githubusercontent.com/qiime2/distributions/dev/2026.7/amplicon/released/qiime2-amplicon-ubuntu-latest-conda.yml
```
(*Example of the 2026.7 version*) 

### Folder Structure
The main folder structure is:
```text
PopulationName/
├── logs/
├── metadata/
├── raw_data/
├── resources/
├── results/
└── scripts/ 
```
The logs/, results/ and resources/ folders are created by the *Snakefile* and the scripts, **however** inside the main folder, there needs to be already a raw_data/ folder (with all the .fastq.gz raw files), a scripts/ folder (with all the scripts done to be used by the *Snakefile*) and a metadata/ folder (with all of the metadata files to be converted into a single file in a folder named source/).

### Scripts
#### run_fastqc.sh
This script does the first part of the quality control phase of the analysis. It's main goal is to gather quality control reports about every *.fastq.gz* file.

#### run_multiqc.sh
In this script, the files created by the last script are aggregated into a single file to be easier to verify the quality of the *.fastq.gz* files.

#### run_fastp.sh
In this last part of quality control, all the errors and other artifacts present in the *.fastq.gz* files can be corrected.

#### create_manifest.sh
This script run through all the cleaned FASTQ files, identifies all the forward and reverse pair files of each sample and writes the path to those files in a file named *manifest.tsv*.

#### run_qiime_import.sh
This script imports all the cleaned FASTQ files to the QIIME2 format, creating the *demux-paired.qza* artifact. After that, it generates the *demux-summary.qzv* file with the summary of the quality of the samples.

#### run_dada2.sh
With this script, after importing all the cleaned FASTQ files to the QIIME2 format, the dada2 plugin from QIIME2 generates four files: *table.qza* (the feature table with the abundance of the ASVs by sample); *representative_sequences.qza* (the representative sequences of the ASVs); *denoising_stats.qza* (statistics of read retention); and *base_transition_stats.qza* (statistics on transitions between bases and quality).

#### run_feature_table_vizualization.sh
This script generates three new files: *table_vizualization.qzv* (vizualization of a summary of the feature table); *feature_frequencies.qza* (frequency data from each ASV); and *sample_frequencies.qza* (frequency data from each sample).

#### download_silva_classifier.sh
With this script, the right classifier can be downloaded from the SILVA database website. If the user wants another classifier, it can be changed in the *config.yaml*.

#### run_taxonomic_classification.sh
This script generates the *taxonomy.qza* file that shows all of the biological taxa assigned to the ASV features of all the samples.

#### taxa_barplot.sh
This script generates the barplots with the taxonomic clasffication of each ASV feature identified. For this, all the sample metadata files had to be converted into a single one (using the *merge_metadata.py* python script) and then in my specific case filtered (using the *filter_metadata.py* python script).

#### run_phylogenetic_attribution.sh
This script generates four files needed for the statistical analysis: the *rooted-tree.qza*, the *unrooted-tree.qza*, the *aligned-rep-seqd.qza* and the *masked-aligned-rep-seqs.qza*.

## How to Run
To verify the integrity of every file and if everything will run smoothly, first the user should run the following command:
```text
snakemake -n
```
After that, if there are no error, to finally execute the pipeline, the user should run:
```text
snakemake --cores 8
```
