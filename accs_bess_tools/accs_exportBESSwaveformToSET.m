function [EEG] = accs_exportBESSwaveformToSET(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_exportBESSwaveformToSET
%
% ABRL, Axxonet System Technologies Pvt Ltd.
%   - To convert text data exported from BESS waveform tool to EEGLAB structure
% 
% Usage:
%   >> EEG = accs_exportBESSwaveformToSET(filename)
% 
% Inputs:
%   filename    =   [string] name of the .txt file to be imported
% 
% Outputs:
%   EEG         =   [structure] in EEGLAB format
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 10 MAY 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2019 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Load the text file exported from BESS wavefoem viewer
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

%% Create EEGLAB format
[EEG] = accs_createEEGLABformat(EEGdata,srate,chanlist);

%% Generate header and data variables recquired for EDF generation
header  = accs_createEDFheader(EEG.nbchan,EEG.srate,{EEG.chanlocs.labels}');
data    = accs_createEDFdata(EEG.data);

%% Create EDF file
edf_filename = strrep(filename,'.txt','.edf');
accs_SaveEDF(edf_filename, data, header);