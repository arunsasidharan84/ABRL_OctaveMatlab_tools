function [wavelets,freqs] = accs_generateWavelets(freqs,srate,n_timepoints,cycles,cycle_spacing)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_generateWavelets
%    - function to create morelet wavelets for wavelet based time
%      frequency analysis
% 
% Inputs:
%   freqs        = wavelet frequencies required (in ascending order)
%   srate        = sampling rate for the wavelet
%   n_timepoints = number timepoints in the wavelet 
%   cycles       = [number of cycle for lowest freq, number of cycle for highest freq]
%   cycle_spacing = 
%                  0 - A linear-spaced list of cycles is created between lowest
%                       and highest freq wavelets
%                  1 - A log-spaced list of cycles is created between lowest
%                       and highest freq wavelets [DEFAULT]
%                  This parameter helps to trade-off between time and freq
%                   resolution
%   
% Outputs:
%   wavelets     = [n_freq x n_timepoints];
%   freqs        = wavelet frequencies computed (in ascending order)
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Dec 2018; Arun Sasidharan, ABRL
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
% 
% Modified on 22 Apr 2018; by Arun Sasidharan; 
%   - Added normalisation of wavelet
% Modified on 13 May 2019; by Arun Sasidharan; 
%   - Corrects the lower limit of freq to adjust for the number of time
%     points
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin < 5
    cycle_spacing = 1;
end
    

min_freq = freqs(1);
%% Check if the number of wavelet timepoints sufficient to compute the lowest freq
if n_timepoints < (srate*cycles(1))/min_freq
    warning('Number of timepoints selected (%i) is not sufficient to generate the lowest freq wavelet (%2.2fHz) with %2.1f cycles',n_timepoints,min_freq,cycles(1));
    min_freq = (srate*cycles(1))/n_timepoints;
    warning('Therefore, removing frequencies lower than the min possible frequency (%2.2fHz)',min_freq);
    freqs(freqs<min_freq) = [];% remove the freq lower than that is computable
end

if ~rem(n_timepoints,2)% Keep number of wavelet timepoints odd for symmetry
    n_timepoints = n_timepoints+1;
end

% If only one cycle is mentioned create a two element cycle list
if length(cycles) == 1
    cycles = [cycles,cycles];
end

% Define wavelet parameters
tneg     = -1/srate:-1/srate:-1/srate*n_timepoints/2;
tpos     = 0:1/srate:1/srate*n_timepoints/2;
time     = [fliplr(tneg),tpos];
num_freq = length(freqs);
if cycle_spacing == 1
    cycle_list = logspace(log10(cycles(1)),log10(cycles(2)),num_freq)./(2*pi*freqs);
else
    cycle_list = linspace(cycles(1),cycles(2),num_freq)./(2*pi*freqs);
end

% Initialize
wavelets = zeros(num_freq,n_timepoints);

% Loop through frequencies and compute synchronization
for fi=1:num_freq    
    wavelets(fi,:) = sqrt(1/(cycle_list(fi)*sqrt(pi))) * exp(2*1i*pi*freqs(fi).*time)...
        .* exp(-time.^2./(2*(cycle_list(fi)^2)));
    
    % Normalise the wavelet
    %wavelets(fi,:) = (wavelets(fi,:) - min(wavelets(fi,:),[],2)) / (max(wavelets(fi,:),[],2) - min(wavelets(fi,:),[],2));
end


