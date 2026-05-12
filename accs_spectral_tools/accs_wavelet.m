function [tfvalues,freqs] = accs_wavelet(EEGdata,srate,freqs,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_wavelet
%   - To perform morelet wavelet based time-frequency analysis on EEG data 
% 
% Usage: [tfvalues,freqs] = accs_wavelet(EEGdata,srate,freqs)
%        [tfvalues,freqs] = accs_wavelet(EEGdata,srate,freqs,cycles,chanindx,plotype,baseline)
% 
% Inputs:
%       EEGdata   = [nchan x nsamples]
%       srate     = sampling rate
%       freqs     = frequencies to evaluate
%    
% Optional Inputs:
%       cycles    = [number of cycle for lowest freq, number of cycle for highest freq]
%       chanindx  = channel number(s) to plot
% 
% Outputs:
%       tfvalues  = Complex time-frequency values
%                         [nfreq x nsamples x nchan]
%       freqs     = frequencies evaluated
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Modified author: Jul 2019; Arun Sasidharan, ABRL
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

if nargin < 3
    help accs_wavelet
    error('Not enough inputs. See help file.');
end
if nargin >= 4 && ~isempty(varargin{1})
    cycles = varargin{1};
else
    cycles = [3,max([3,round(freqs(end)*0.5)])];
end

[num_chans,num_timepts]     = size(EEGdata);

% Create wavelets
[wavelets,freqs] = accs_generateWavelets(freqs,srate,num_timepts,cycles,0);
[num_freqs,n_wavelet] = size(wavelets);
half_of_wavelet_size = (n_wavelet-1)/2;

n_data        = num_timepts;
n_convolution = n_wavelet + n_data - 1;
no_fft_points = n_convolution;

% Compute FFT of wavelets
wavelet_fft = fft(wavelets,no_fft_points,2)';

% Scale the wavelet amplitude to 1 in freq domain
wavelet_fft = bsxfun(@rdivide,wavelet_fft,max(wavelet_fft)/2);% dividing by 2 to account for power of negative freq

% Compute FFT of data and replicate for each wavelet
eegfft = fft(EEGdata,no_fft_points,2);
    
tfvalues = zeros(num_freqs,n_data,num_chans);
for chan_no = 1:num_chans

    % Replicate FFT of EEG channel for each wavelet
    eegfft_matrix = repmat(eegfft(chan_no,:)',[1,num_freqs]); 

    % Dot product of FFTs (NOTE: this leads to circular convolution and not linear convolution)
    eegconv = ifft(wavelet_fft.*eegfft_matrix);
    
    % Flipping the order of frequencies
    eegconv = flipud(eegconv);
    
    % Remove the extra points to get only the linear convolution values
    eegconv = eegconv(1:n_convolution,:);        

    % Remove half-wavelet timepoints on either sides to discard edge artifacts        
    temp_tfvalues = eegconv((half_of_wavelet_size):(n_convolution-half_of_wavelet_size-1),:);
%     temp_tfvalues = eegconv((half_of_wavelet_size+1):(n_convolution-half_of_wavelet_size),:);
%     temp_tfvalues = flipud(temp_tfvalues);
    tfvalues(:,:,chan_no) = temp_tfvalues';
end