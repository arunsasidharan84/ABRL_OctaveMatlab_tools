%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_demoScript
%   -   Script that demontrates the use of some of the functions for BESS
%       data
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

if ~exist('EEG','var')
	%% Select ASCII (text file) exported from BESS Waveform viewer
	[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
		  'Select .txt file exported from BESS Waveform viewer', ...
		  'MultiSelect', 'off'); 

	%% Load ASCII (text file) exported from BESS Waveform viewer
	cd(rootDir);
	[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);
else
	EEGdata = double(EEG.data);
	srate = EEG.srate;
	chanlist = {EEG.chanlocs.labels};	
end

%% Plot the waveform
accs_plotEEGwaveform(EEGdata,srate,chanlist);

%% Get channel location information (EEGLAB format)
[chanlocs,chan_absent] = accs_generateChanlocs(chanlist);

%% Plot scalp map for a timepoint
channel_values = EEGdata(:,randi(size(EEGdata,2)));
figure;
accs_plotheadmap(channel_values,chanlist);

%% Compute single taper amplitude spectrum of a channel
[ASD,freqs] = accs_computeAmplitudeSpectrum(EEGdata,srate,1);
figure;plot(freqs,ASD,'Linewidth',2);xlabel('Frequency (Hz)','FontSize',15);ylabel('Amplitude (uV)','FontSize',15);set(gca,'FontSize',15)
xlim([0 45])

%% Compute single taper power spectrum density of a channel (PWELCH algorithm)

for chan_no = 1:length(chanlist)
    [PSD_temp,freqs] = pwelch(EEGdata(chan_no,:),[],[],[],srate);
    if chan_no == 1; PSD = zeros(length(chanlist),length(freqs));end
    PSD(chan_no,:) = PSD_temp;
end
figure;plot(freqs,PSD,'Linewidth',2);xlabel('Frequency (Hz)','FontSize',15);ylabel('Power (dB/Hz)','FontSize',15);set(gca,'FontSize',15)
xlim([0 45])

%% Compute Principle Component Analysis and display first 3 components
[pc,pc_wt,pc_residualvar] = accs_PCA(EEGdata,srate,chanlist,3);