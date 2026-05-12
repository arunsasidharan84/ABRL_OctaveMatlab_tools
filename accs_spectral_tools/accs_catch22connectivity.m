function [connvalues,chanpairs] = accs_catch22connectivity(EEGdata,chanpairs)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_catch22connectivity
%   - To perform multivariate connectivity analysis of EEG data using
%   CATCH22
% 
% Usage: [connvalues] = accs_phaseconnectivitytime(EEGdata,srate,freq,chanindx)
% 
% Inputs:
%       EEGdata   = [nchan x nsamples]
%    
% Optional Inputs:
%       chanpairs  = pair of channel numbers for connectivity analysis    
% 
% Outputs:
%       connvalues = connectivity measure based on correlation of 22
%       features
% 
% Disclaimer:
%   This code uses catch22 - CAnonical Time-series CHaracteristics
%  	https://github.com/DynamicsAndNeuralSystems/catch22
%   https://doi.org/10.1007/s10618-019-00647-x [Lubba et al. (2019)]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2022; Arun 
% 
% Copyright (C) 2022 CCS, NIMHANS, Bengaluru, India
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
[nchans,~] = size(EEGdata);

if isempty(chanpairs)
    chanpairs = fliplr(fullfact([nchans,nchans]));
end

% Extract features for each channel
featurevalues = zeros(nchans,22);
for chan_no = 1:nchans
    featurevalues(chan_no,:) = catch22(EEGdata(chan_no,:)')';
end

% Correlation of features between channel pairs
connvalues = corr(featurevalues');
connvalues = connvalues(chanpairs(:,1),chanpairs(:,2));
connvalues = connvalues(1,:)';

% Remove invalid channel pairs
validindx   = (chanpairs(:,1) - chanpairs(:,2)) ~= 0;
connvalues  = connvalues(validindx);
chanpairs   = chanpairs(validindx,:);