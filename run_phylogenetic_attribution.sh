#!/bin/bash

# INPUTS ####################################################################

SEQUENCES="$1"
ALIGNMENT="$2"
MASKED_ALIGNMENT="$3"
TREE="$4"
ROOTED_TREE="$5"
THREADS="$6"

# QIIME 2 PART ##############################################################

qiime phylogeny align-to-tree-mafft-fasttree \
	--i-sequences "$SEQUENCES" \
	--o-alignment "$ALIGNMENT" \
	--o-masked-alignment "$MASKED_ALIGNMENT" \
	--o-tree "$TREE" \
	--o-rooted-tree "$ROOTED_TREE" \
	--p-n-threads "$THREADS"
