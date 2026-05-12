function [ampli_values,phase_values] = accs_hilbertT(signal)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_hilbertT
%   - To extract instantaneous amplitude and phase values using 
%     hilbert transform
% 
% Usage: [ampli_values,phase_values]  = accs_hilbertT(signal)
% 
% Inputs:
%       signal    = narrow-band filtered time series 
%                   [nchan x nsamples]
% 
% Outputs:
%       ampli_values = instantaneous ampltitude values
%                      [nsamples x nchan]
%       phase_values = instantaneous phase values
%                      [nsamples x nchan]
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

[~,n_data] = size(signal);

% Take FFT of the signal
imf_fft = fft(signal,[],2);

% Find indices of positive and negative frequencies
posF = 2:floor(n_data/2)+mod(n_data,2);
negF = ceil(n_data/2)+1+~mod(n_data,2):n_data;

% Rotate Fourier coefficients
imf_fft(:,posF) = imf_fft(:,posF)*2;
imf_fft(:,negF) = imf_fft(:,negF)*0;

% Take inverse FFT
hilbert_imf = ifft(imf_fft,[],2);

% Extract amplitude and phase
ampli_values   = abs(hilbert_imf);
phase_values   = angle(hilbert_imf);