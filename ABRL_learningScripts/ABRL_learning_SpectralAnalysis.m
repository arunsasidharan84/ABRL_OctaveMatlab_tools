%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_learning_SpectralAnalysis
%   -   Script that demontrates SpectralAnalysis from BESS exported
%   waveform
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jan 2019; Arun Sasidharan, ABRL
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

%% Load ASCII (text file) exported from BESS Waveform viewer
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

%% Select a random single channel data
channel_data = EEGdata(randi(length(chanlist),1),:);
times = 0:1/srate:length(channel_data)/srate;
times(end) = [];

%% Compute single taper amplitude spectrum of a channel
[ASD,freqs] = accs_computeAmplitudeSpectrum(channel_data,srate);

%% Show the effect of log transformation
power = ASD.^2;
figure;
linewidth = 1.5; fontsize = 12;
subplot(3,1,1);plot(times,channel_data,'Linewidth',linewidth);%xlim([0,70]);
    xlabel('Time (s)','FontSize',fontsize);
    ylabel('Amplitude (\muV)','FontSize',fontsize);
    set(gca,'FontSize',fontsize)
    title('EEG data');
subplot(3,1,2);plot(freqs,power,'Linewidth',linewidth);xlim([0,70]);
    xlabel('Frequency (Hz)','FontSize',fontsize);
    ylabel('Power (uV^2)','FontSize',fontsize);
    set(gca,'FontSize',fontsize);
    title('Power Spectrum');
subplot(3,1,3);plot(freqs,log10(power),'Linewidth',linewidth);xlim([0,70]);
    xlabel('Frequency (Hz)','FontSize',fontsize);
    ylabel('Log_1_0(Power)','FontSize',fontsize);
    set(gca,'FontSize',fontsize)
    title('Power Spectrum - log transformed');
subplot(1,3,3);plot(log10(freqs),log10(power),'Linewidth',linewidth);xlim([log10(0),log10(70)]);
    xlabel('Log_1_0(Frequency)','FontSize',fontsize);
    ylabel('Log_1_0(Power)','FontSize',fontsize);
    set(gca,'FontSize',fontsize)
    
%% Compute wavelet analysis
wavelet_freq = (1:0.2:35);
figure;accs_wavelet(channel_data,srate,wavelet_freq,[3,15],1);