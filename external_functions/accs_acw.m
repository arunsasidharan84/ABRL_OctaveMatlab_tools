function [acw,acw_data,time] = accs_acw(EEGdata,srate,drop,lag)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_acw
%   - to estimate the width of the mean lobe of the autocorrelation
% 
% Usage: [acw,acw_data,time] = accs_acw(eegdata,srate,drop,lag)
% 
% Inputs:
%       EEGdata   = [nchan x nsamples]
%       srate     = sampling rate
%       drop      = percentage drop in autocorrelation as acw width
% 
% Outputs:
%       acw       = Estimation of the width of the main lobe of the ACW
%       acw_data  = ACW across lag       
%       time      = ACW time across lag 
% 
% Disclaimer:
%   This code is modified from "ACW_estimation.m" of "dynameas" - DYNAmic MEASures toolbox
%  	https://github.com/SorenWT/dynameas
% 
%   Original REF: Honey, Christopher J., et al. "Slow cortical dynamics and 
%   the accumulation of information over long timescales." Neuron 76.2 (2012):
%   423-434.
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2017; Arun Sasidharan, ABRL
% 
% Copyright (C) 2017 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

%% Set initial defaults (user-specified)
if nargin<3 || isempty(drop)
    drop = 50;
end
if nargin<4 || isempty(lag)
    lag = 1; % in secs
end


nchan       = size(EEGdata,1);
acw         = zeros(nchan,1); 
acw_data    = zeros(nchan,round(srate*lag*2)+1);
for chan_no = 1:nchan
    acw_data(chan_no,:) = xcorr(EEGdata(chan_no,:),round(srate*lag),'coeff');
    
    % Look for the index where the mean of the ACF is maximum
    [acw_max,index] = max(acw_data(chan_no,:));
    
    % Number of indices over the half in the right side of the lobe
    ac_index        = acw_data(chan_no,:) >= (acw_max*drop/100);
    ac_index        = ac_index(index:end);
    ac_threshold    = find(ac_index==0);
	
    acw_samples     = ac_threshold(1); 	 % ACW in samples
    acw(chan_no)    = acw_samples/srate; % ACW in time
end

% Only to plot
time = linspace(-lag,lag,2*(lag*srate)+1);