# ABRL Octave/MATLAB Tools

ABRL Octave/MATLAB Tools is a research toolbox for EEG, sleep, source, spectral, connectivity, and visualisation workflows in MATLAB and GNU Octave. It was developed around work at Axxonet Brain Research Lab (ABRL), Axxonet, and the Centre for Consciousness Studies (CCS), NIMHANS.

The repository is organised as a collection of standalone MATLAB/Octave functions. Function names and file names are intentionally kept stable because many scripts call these tools directly.

## What this toolbox contains

- EEG preprocessing and cleaning utilities, including bad-channel detection, bad-segment detection, ICA-based artefact handling, PCA-based cleaning, ASR calibration/correction, CSD transforms, and CCS cleaning pipelines.
- File I/O helpers for EDF, EEGLAB `.set`/`.fdt`, EEGLAB structures, and ERPLAB-style structures.
- Spectral analysis tools for sine-wave generation, wavelets, Hilbert transforms, empirical mode decomposition (EMD), amplitude spectra, phase-amplitude coupling (PAC), phase connectivity, PTE connectivity, and graph metrics.
- Plotting tools for EEG waveforms, time-frequency maps, PAC results, scalp/head maps, channel connections, Mohawk-style head maps, and ROI connections.
- Source-analysis helpers for spherical head-model gain matrices, sLORETA lead fields, voxel/ROI utilities, and ROI extraction.
- Sleep-analysis utilities for sleep-stage lists, hypnogram plotting, scoring EDF creation, stage analysis, and NeuroLoopGain workflows.
- Learning/demo scripts and small sample/resource files for exploring common workflows.

## Repository layout

| Path | Purpose |
| --- | --- |
| `*.m` at repository root | Core preprocessing, statistics, transforms, EEG cleaning, event, and utility functions. |
| `accs_fileio_tools/` | EDF, EEGLAB, SET/FDT, and ERPLAB import/export helpers. |
| `accs_spectral_tools/` | Spectral, time-frequency, PAC, EMD, phase, connectivity, and graph-analysis functions. |
| `accs_plot_tools/` | Plotting and visualisation functions for EEG, scalp maps, connectivity, and time-frequency outputs. |
| `accs_source_tools/` | Source modelling and ROI extraction helpers. |
| `accs_sleep_tools/` | Sleep-stage, hypnogram, scoring EDF, and NeuroLoopGain utilities. |
| `ABRL_learningScripts/` | Tutorial/demo scripts for learning FFT, wavelets, PAC, EMD, topography, and source analysis. |
| `TestScripts/` | Test/demo scripts used while developing or validating workflows. |
| `external_functions/` | Bundled third-party and locally adapted helper functions. Review individual file headers for original authorship/licensing. |
| `resources/` | Channel-location files and other supporting resources. |
| `sampledata/` | Small sample data files used by examples and demos. |
| `Contents.m` | MATLAB-style toolbox index for quick discovery from MATLAB/Octave. |

## Main function groups

### Preprocessing and cleaning

Common entry points:

- `accs_CCScleaningpipeline` and `accs_CCScleaningpipeline2`: CCS-style preprocessing pipelines for EEGLAB structures.
- `accs_badchandetection`: bad-channel detection for epoched EEG data.
- `accs_badsegmentdetection`: bad-segment detection using PrepPipeline-style quality metrics.
- `accs_eyeblinkdetection` and `accs_eyeblinkremoval`: blink detection and ICA/ICALABEL-based removal.
- `accs_autoICAremoval`: component detection/removal using ICA labels.
- `accs_asr_calibrate` and `accs_asr_epochcorrection`: Artifact Subspace Reconstruction calibration and epoch correction.
- `accs_CSD_computeMatrix` and `accs_CSD_computeData`: current source density matrix generation and application.

### File I/O

Use `accs_fileio_tools/` when converting data between formats:

- `accs_ReadEDF` / `accs_SaveEDF`
- `accs_loadEDFtoEEG`
- `accs_loadSET`
- `accs_exportEEGtoSET`
- `accs_exportSETtoEDF`
- `accs_createEEGLABformat`
- `accs_createERPLABformat`
- `accs_createEDFheader`, `accs_createEDFdata`, and `accs_addEDFannotations`

### Spectral, time-frequency, and connectivity analysis

Useful functions in `accs_spectral_tools/` include:

- `accs_generateSineWave`
- `accs_generateWavelets`
- `accs_wavelet`
- `accs_hilbertT`
- `accs_EMD`
- `accs_imf2timefreq`
- `accs_PAC_compute` and `accs_PAC_compute2`
- `accs_phaseconnectivitytime`
- `accs_computeAmplitudeSpectrum`
- `accs_computegraphtheory`
- `accs_catch22connectivity`

### Plotting

Functions in `accs_plot_tools/` produce common EEG visualisations:

- `accs_plotEEGwaveform`
- `accs_plottimefreq`
- `accs_plotPAC`
- `accs_plotheadmap`
- `accs_plotheadmapconnections`
- `accs_plotmohawkheadmap`
- `accs_roiconnections`
- `accs_generateChanlocs`

### Source analysis

Functions in `accs_source_tools/` support simple spherical head-model workflows:

- `accs_generateForwardSphericalHeadModel`
- `accs_sLORETA`
- `accs_extractROIdata`

### Sleep analysis

Functions in `accs_sleep_tools/` include:

- `accs_sleep_StageListCreator`
- `accs_sleep_StageAnalyser`
- `accs_plothypnogram`
- `accs_sleep_ScoringEDFCreator`
- `accs_sleep_NeuroloopgainGenerator`
- `accs_sleep_NeuroloopAnalysisScript`

## Basic setup

From MATLAB or Octave, add the repository and its subfolders to the path:

```matlab
repoDir = '/path/to/ABRL_OctaveMatlab_tools';
addpath(genpath(repoDir));
savepath;   % optional
```

On this Mac, the current local path is:

```matlab
repoDir = '/Users/arunsasidharan/Code/ActiveProjects/ABRL_OctaveMatlab_tools';
addpath(genpath(repoDir));
```

Some functions depend on EEGLAB-style structures, ICALABEL, signal-processing routines, statistics functions, or bundled helper files under `external_functions/`. If a function errors because a dependency is missing, first confirm that `addpath(genpath(repoDir))` has been run and that any required external toolbox, such as EEGLAB/ICALABEL for ICA workflows, is available on the MATLAB path.

## Minimal examples

Generate a sine wave:

```matlab
[sineWave, times] = accs_generateSineWave(10, 2, 1, 250, 0);
plot(times, sineWave);
xlabel('Time (s)');
ylabel('Amplitude');
```

Load an EEGLAB `.set` file:

```matlab
EEG = accs_loadSET('sampledata/MetaMaps_2023_06.set');
```

Create an EEGLAB-style structure from a channel-by-time matrix:

```matlab
EEG = accs_createEEGLABformat(EEGdata, srate, chanlist);
```

Run the CCS cleaning pipeline on an EEGLAB structure:

```matlab
[cleanEEG, preprocessLog, pipelineOptions] = accs_CCScleaningpipeline2(EEG);
```

Compute a wavelet time-frequency representation:

```matlab
[tfvalues, freqs] = accs_wavelet(EEGdata, srate, 1:40);
```

## Notes for contributors and users

- Keep function names, file names, input order, and output order stable unless all dependent scripts are updated together.
- Prefer adding clear header comments and examples over changing internal behaviour.
- Keep third-party helper functions in `external_functions/` visibly separated from ABRL/CCS-authored functions.
- Avoid moving files between folders unless the downstream MATLAB path and all existing scripts are reviewed.
- Some files are research scripts rather than polished library functions; check assumptions, sampling rates, channel labels, and expected data shapes before using them in a new analysis.

## Licence

This repository includes an MIT-style `LICENSE` file for the toolbox. Some bundled helper functions under `external_functions/` include their own authorship and licence headers; review those files before redistribution.
