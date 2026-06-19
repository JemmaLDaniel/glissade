# Glissade tabular pipelines for celegans, sbrodae, and PXD019483 splits.
#
# Train labels calibrate FDR; q-values are mapped back to raw_unlabelled rows only.
# Outputs: build/<dataset>/glissade_external_peptides.tsv
#          build/<dataset>/glissade_raw_predictions_with_qvalues.tsv

UV := uv run
PYTHON := $(UV) python
N_BOOTSTRAPS ?= 100

FASTA_DIR := fasta
SCRIPTS := scripts

CELEGANS_DATA := celegans_split_parquet
SBRODAE_DATA := sbrodae_split_parquet
PXD019483_DATA := PXD019483_split_parquet
HELAQC_DATA = helaqc_split_parquet

CELEGANS_FASTA := $(FASTA_DIR)/Celegans.fasta
SBRODAE_FASTA := $(FASTA_DIR)/Sb_proteome.fasta
PXD019483_FASTA := $(FASTA_DIR)/human.fasta
HELAQC_FASTA := $(FASTA_DIR)/human.fasta

CELEGANS_BUILD := build/celegans
SBRODAE_BUILD := build/sbrodae
PXD019483_BUILD := build/PXD019483
HELAQC_BUILD := build/helaqc

.PHONY: all prepare join \
	prepare-celegans prepare-sbrodae prepare-PXD019483 \
	glissade-celegans glissade-sbrodae glissade-PXD019483 \
	join-celegans join-sbrodae join-PXD019483 \
	celegans sbrodae PXD019483 helaqc

all: celegans sbrodae PXD019483 helaqc

prepare: prepare-celegans prepare-sbrodae prepare-PXD019483 prepare-helaqc

join: join-celegans join-sbrodae join-PXD019483 join-helaqc

# --- celegans ---

prepare-celegans: $(CELEGANS_BUILD)/glissade_denovo.parquet

$(CELEGANS_BUILD)/glissade_denovo.parquet: \
		$(CELEGANS_DATA)/annotated_train.csv \
		$(CELEGANS_DATA)/raw_unlabelled.csv \
		$(CELEGANS_DATA)/annotated_train.parquet \
		$(SCRIPTS)/prepare_glissade_inputs.py
	$(PYTHON) $(SCRIPTS)/prepare_glissade_inputs.py $(CELEGANS_DATA) $(CELEGANS_BUILD)

glissade-celegans: prepare-celegans $(CELEGANS_FASTA)
	cd $(CELEGANS_BUILD) && $(UV) glissade --parquet \
		glissade_denovo.parquet glissade_labelled.parquet \
		../../$(CELEGANS_FASTA) -n $(N_BOOTSTRAPS)

join-celegans: glissade-celegans
	$(PYTHON) $(SCRIPTS)/join_glissade_output.py $(CELEGANS_BUILD)

celegans: join-celegans

# --- sbrodae ---

prepare-sbrodae: $(SBRODAE_BUILD)/glissade_denovo.parquet

$(SBRODAE_BUILD)/glissade_denovo.parquet: \
		$(SBRODAE_DATA)/annotated_train.csv \
		$(SBRODAE_DATA)/raw_unlabelled.csv \
		$(SBRODAE_DATA)/annotated_train.parquet \
		$(SCRIPTS)/prepare_glissade_inputs.py
	$(PYTHON) $(SCRIPTS)/prepare_glissade_inputs.py $(SBRODAE_DATA) $(SBRODAE_BUILD)

glissade-sbrodae: prepare-sbrodae $(SBRODAE_FASTA)
	cd $(SBRODAE_BUILD) && $(UV) glissade --parquet \
		glissade_denovo.parquet glissade_labelled.parquet \
		../../$(SBRODAE_FASTA) -n $(N_BOOTSTRAPS)

join-sbrodae: glissade-sbrodae
	$(PYTHON) $(SCRIPTS)/join_glissade_output.py $(SBRODAE_BUILD)

sbrodae: join-sbrodae

# --- PXD019483 ---

prepare-PXD019483: $(PXD019483_BUILD)/glissade_denovo.parquet

$(PXD019483_BUILD)/glissade_denovo.parquet: \
		$(PXD019483_DATA)/annotated_train.csv \
		$(PXD019483_DATA)/raw_unlabelled.csv \
		$(PXD019483_DATA)/annotated_train.parquet \
		$(SCRIPTS)/prepare_glissade_inputs.py
	$(PYTHON) $(SCRIPTS)/prepare_glissade_inputs.py $(PXD019483_DATA) $(PXD019483_BUILD)

glissade-PXD019483: prepare-PXD019483 $(PXD019483_FASTA)
	cd $(PXD019483_BUILD) && $(UV) glissade --parquet \
		glissade_denovo.parquet glissade_labelled.parquet \
		../../$(PXD019483_FASTA) -n $(N_BOOTSTRAPS)

join-PXD019483: glissade-PXD019483
	$(PYTHON) $(SCRIPTS)/join_glissade_output.py $(PXD019483_BUILD)

PXD019483: join-PXD019483

# --- helaqc ---

prepare-helaqc: $(HELAQC_BUILD)/glissade_denovo.parquet

$(HELAQC_BUILD)/glissade_denovo.parquet: \
		$(HELAQC_DATA)/annotated_train.csv \
		$(HELAQC_DATA)/raw_unlabelled.csv \
		$(HELAQC_DATA)/annotated_train.parquet \
		$(SCRIPTS)/prepare_glissade_inputs.py
	$(PYTHON) $(SCRIPTS)/prepare_glissade_inputs.py $(HELAQC_DATA) $(HELAQC_BUILD)

glissade-helaqc: prepare-helaqc $(HELAQC_FASTA)
	cd $(HELAQC_BUILD) && $(UV) glissade --parquet \
		glissade_denovo.parquet glissade_labelled.parquet \
		../../$(HELAQC_FASTA) -n $(N_BOOTSTRAPS)

join-helaqc: glissade-helaqc
	$(PYTHON) $(SCRIPTS)/join_glissade_output.py $(HELAQC_BUILD)

helaqc: join-helaqc
