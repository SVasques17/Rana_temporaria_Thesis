#!/bin/bash

# INPUTS ####################################################################

TABLE="$1"
TAXONOMY="$2"
METADATA="$3"
OUTPUT="$4"


# RUN QIIME2 ###############################################################
qiime taxa barplot \
	--i-table "$TABLE" \
	--i-taxonomy "$TAXONOMY" \
	--m-metadata-file "$METADATA" \
	--o-visualization "$OUTPUT"

