%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_learning_sinewaveANDfft
%   -   Script that demontrates the generation of sine wave and computing FFT
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jun 2019; Arun Sasidharan, ABRL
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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Generate a pure sine wave
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Set the wave parameters
amplitude 	 	= 15;				% in uV
wave_freq 	 	= 9;				% in hertz
wave_phasestart = 135*(pi/180);		% in degrees but will be converted to radians
samplingrate 	= 500;				% in hertz
wave_duration 	= 5;				% in seconds
timeresolution 	= 1/samplingrate;	% in seconds
wave_timepts 	= 0:timeresolution:wave_duration-timeresolution;

%% Compute the sine wave
sinewave = amplitude*cos(2*pi*wave_freq*wave_timepts + wave_phasestart);

%% Modify sine wave
sinewave = sinewave + sawtooth(2*pi*wave_freq*wave_timepts,0.2);

sinewave = sinewave - (max(sinewave) - abs(min(sinewave)))/2;
sinewave = (amplitude/max(abs(sinewave)))*sinewave;

%% Window the data
window_list = {'none','hamming','hanning','blackman'};

for window_no = 1:length(window_list)
    
    %% Window the data
    switch window_list{window_no}
        case 'none'
            window = ones(1,numel(wave_timepts));
        case 'hamming'
            window = hamming(numel(wave_timepts))';
        case 'hanning'
            window = hann(numel(wave_timepts))';
        case 'backmann'
            window = blackman(numel(wave_timepts))';
    end
    windowed_data   =  window .* sinewave;   
    sinewave = windowed_data;

    %% Plot the sine wave
    figure;
    subplot(311);plot(wave_timepts,sinewave);
        title(sprintf('Sine wave; Window = %s',window_list{window_no}));
        %ylim([0, amplitude]);
        xlabel('Time (s)');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %% Compute amplitude of frequency components (Amplitude spectrum) using DFT
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    %% Define the number of FFT values (usually as many timepoints are there in the original sine wave)
    num_fftvalues 		= numel(wave_timepts);
    freqresolution 		= samplingrate/num_fftvalues;
    nyquestfreq_indx	= ceil(num_fftvalues/2);
    freqindx_positive	= 2:nyquestfreq_indx+1; 
    freqpts 			= (1:numel(freqindx_positive))*freqresolution;
    freqpts_all 		= cat(2,0,freqpts,-fliplr(freqpts(1:end-1)));

    %% Compute Discrete fourier transform (DFT)
    sinewave_dft = (1/num_fftvalues) * (fft(sinewave,num_fftvalues));% 1/num_fftvalues is a scaling due to MATLAB implementation of DFT 

    %% Plot the FFT
    freqlim = 75;
    subplot(312);plot(freqpts_all,abs(sinewave_dft),'-o');
        title('raw FFT');xlabel('Frequency (Hz)');
        xlim([-min(samplingrate/2,freqlim), min(samplingrate/2,freqlim)]);
        ylim([0, amplitude/2]);
    subplot(313);plot(freqpts,2*abs(sinewave_dft(freqindx_positive)),'-o');
        title('One-sided FFT');xlabel('Frequency (Hz)');% Multiplying by 2 to add the energy from negative side too
        xlim([min(0,freqlim), min(samplingrate/2,freqlim)]);
        ylim([0, amplitude]);
end        
