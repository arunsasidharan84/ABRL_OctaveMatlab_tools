% ABRL_OCTAVEMATLAB_TOOLS  EEG analysis utilities for MATLAB and GNU Octave.
%
% Core cleaning and preprocessing
%   accs_CCScleaningpipeline   - CCS EEG cleaning pipeline for EEGLAB data.
%   accs_CCScleaningpipeline2  - Extended CCS cleaning pipeline with optional GPU support.
%   accs_badchandetection      - Detect bad channels in epoched EEG data.
%   accs_badsegmentdetection   - Detect bad data segments from PrepPipeline-style metrics.
%   accs_eyeblinkdetection     - Detect candidate eye blink events.
%   accs_eyeblinkremoval       - Remove blink components with ICA and ICALABEL.
%   accs_autoICAremoval        - Detect and optionally remove ICA-labelled artefact components.
%   accs_asr_calibrate         - Calibrate Artifact Subspace Reconstruction state.
%   accs_asr_epochcorrection   - Correct epoched data using an ASR state.
%
% Matrix transforms and statistics
%   accs_ICA_runica            - Run ICA decomposition.
%   accs_PCA                   - Run PCA decomposition.
%   accs_CSD_computeMatrix     - Build current source density matrices.
%   accs_CSD_computeData       - Apply current source density transform.
%   accs_bootstrapstatistics   - Bootstrap means and confidence intervals.
%   accs_fdr                   - False-discovery-rate correction.
%   accs_permuclusterstatstime - Time-domain permutation cluster statistics.
%
% Data format utilities
%   accs_fileio_tools/         - EDF, SET, EEGLAB, and ERPLAB import/export helpers.
%
% Spectral and connectivity tools
%   accs_spectral_tools/       - Wavelet, Hilbert, EMD, PAC, PTE, and graph metrics.
%
% Plotting and visualisation
%   accs_plot_tools/           - EEG waveform, head map, PAC, connectivity, and time-frequency plots.
%
% Source and sleep analysis
%   accs_source_tools/         - Spherical head model, sLORETA, and ROI helpers.
%   accs_sleep_tools/          - Hypnogram plotting, stage analysis, and NeuroLoopGain helpers.
%
% Examples, resources, and bundled dependencies
%   ABRL_learningScripts/      - Tutorial and demonstration scripts.
%   TestScripts/               - Test/demo scripts.
%   resources/                 - Channel locations and supporting resources.
%   sampledata/                - Small data files used by examples.
%   external_functions/        - Third-party and locally adapted helper functions.
