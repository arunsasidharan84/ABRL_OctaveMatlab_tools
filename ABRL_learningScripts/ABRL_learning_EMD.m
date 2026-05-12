%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_learning_EMD
%   -   Script that demontrates Emperical Mode Decomposition (EMD) 
%   from BESS exported waveform
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2019; Arun Sasidharan, ABRL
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

%% Select ASCII (text file) exported from BESS Waveform viewer
[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
      'Select .txt file exported from BESS Waveform viewer', ...
      'MultiSelect', 'off'); 

% Load ASCII (text file) exported from BESS Waveform viewer
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

% Select a random single channel data
channel_data = EEGdata(randi(length(chanlist),1),:);

% Plot the data
accs_plotEEGwaveform(channel_data,srate)

%% Compute EMD
maxorder    = 6; 
minstd      = 0.3;
maxiter     = 200;
show        = false;
timeid = tic;
[imfs,imf_residualvar,imf_freq,imf_env]  = accs_EMD(channel_data,maxorder,minstd,maxiter,EEG.srate,show);
toc(timeid);

% Display IMFs
accs_plotEEGwaveform(squeeze(imfs),srate);

% Check FFT and Wavelet of IMFs
for imf_no = 1:size(imfs,2)
    [ASD,freqs] = accs_computeAmplitudeSpectrum(squeeze(imfs(:,imf_no,:))',srate,1);
    figure;plot(freqs,ASD);
    [tfvalues,freqs] = accs_wavelet(squeeze(imfs(:,imf_no,:))',srate,freqs,[3,15]);
    hold on;plot(freqs,trimmean(abs(tfvalues),20,2),'r')
    figure;accs_plottimefreq(tfvalues,srate,freqs,1,'voltage');    
end


%% Compare wavelet and EMD-based tome frequency plots
maxorder    = 6; 
minstd      = 0.3;
maxiter     = 200;
show        = false;
freqs       = logspace(log10(1),log10(100),70);

timeid = tic;
[tfvalues2,freqs] = accs_wavelet(channel_data,srate,freqs,[3,15]);
toc(timeid);
figure;accs_plottimefreq(tfvalues2,srate,freqs,1,'voltage');
figure;accs_plottimefreq(tfvalues2,srate,freqs,1,'phase');


timeid = tic;
[imfs,imf_residualvar,imf_freq,imf_env]  = accs_EMD(channel_data,maxorder,minstd,maxiter,srate,show);
tfvalues1 = accs_imf2timefreq(imfs,srate,freqs);
toc(timeid);
figure;accs_plottimefreq(tfvalues1,srate,freqs,1,'voltage');
figure;accs_plottimefreq(tfvalues1,srate,freqs,1,'phase');


    
%% Average power spectrum from IMFs
ASD_fromEMD = nanmean(abs(tfvalues1),2)';
figure;bar(freqs,ASD_fromEMD);
xlim([0 100]);
title('Amplitude spectrum from EMD');
ylimits = get(gca,'ylim');

[ASD_FFT,freqs] = accs_computeAmplitudeSpectrum(channel_data,srate,1);
figure;bar(freqs,ASD_FFT);
xlim([0 100]);
ylim(ylimits);
title('Amplitude spectrum from FFT');