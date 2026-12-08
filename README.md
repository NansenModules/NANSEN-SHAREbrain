# NANSEN - SHAREbrain

This module provides plugins for NANSEN that are used in the SHAREbrain workflow

## Requirements
The module's dependencies are declared in `+nansen/+module/+sharebrain/dependencies.nansen.json`, and `requirements.txt` lists the same toolboxes for MatBox:

- [EBRAINS Services Toolbox](https://github.com/ehennestad/EBRAINS-MATLAB) for the collab bucket and collab lookup
- [openMINDS for MATLAB](https://github.com/openMetadataInitiative/openMINDS_MATLAB) for the Knowledge Graph metadata
- [openMINDS KG Sync](https://github.com/ehennestad/openminds-kg-sync) (`kgsave`, `kgpull`, `kgdelete`) for writing to the Knowledge Graph
- Optional: [MatNWB](https://github.com/ehennestad/matnwb) for the NWB file adapter, and the Image Processing Toolbox for the NIfTI file adapter

The NeoPickle, NeoNix and IgorPro file adapters also need Python with [Neo](https://neo.readthedocs.io) and SciPy set up in `pyenv`. A NANSEN manifest cannot declare Python packages.

Run the tests with coverage from the root of the repository, with NANSEN on the path:

    addpath("tools/tasks"); testToolbox()
