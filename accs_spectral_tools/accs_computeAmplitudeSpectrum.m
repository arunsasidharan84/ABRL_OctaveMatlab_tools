function [ASD,freqs] = accs_computeAmplitudeSpectrum(EEGdata,srate)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_computeAmplitudeSpectrum
%   - To compute power and amplitude spectrum using FFT 
% 
% Usage: [ASD,freqs] = accs_computeAmplitudeSpectrum(EEGdata,srate)
% 
% Inputs:
%       EEGdata     = EEG data [n_channels x n_samples]
%       srate       = sampling rate fo the EEG data
% 
% Outputs:
%       ASD         = amplitude spectrum [n_channels x n_freq]
%       freqs       = list of frequencies       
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

try
    if isOctave==1; pkg load 'signal'; end % add octave package for 'hann' function
catch
end

n_chans = size(EEGdata,1);
n_data  = size(EEGdata,2);

%% Window the data
window          = repmat(hann(n_data)',n_chans,1);
% window        = .5*(1-cos(2*pi*(1:n_data)/(n_data-1)));
windowed_data   =  window .* EEGdata;


%% Compute FFT
N               = length(windowed_data);
FFT_value       = fft(windowed_data,N,2);
FFT_value       = FFT_value(:,1:floor(n_data/2)+1);
ASD             = 2*(abs(FFT_value)/(n_data/2));
freqs           = 0:srate/n_data:srate/2;
