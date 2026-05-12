function [CSDdata] = accs_CSD_computeData(EEGdata,G,H,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_CSD_computeData
%   - To compute current source density or
%     laplacian transform from matrices calulated using Perrin et al method
% 
% Usage:    [CSDdata] = accs_CSD_computeData(EEGdata,G,H)
% 
% Inputs:
%   EEGdata = data array (channel x timepoints)
%         G = G electrodes-by-electrodes matrix (SP spline)
%         H = H electrodes-by-electrodes matrix (CSD spline)
% 
% Optional Inputs:
%   smoothing : G smoothing parameter (lambda)[Default is 1e-5]
% 
% Disclaimer:
%    This code is originally from mikexcohen@gmail.com, and is based on
%    Perrin, Pernier, Bertrand, and Echallier (1989). PubMed #2464490
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% Modified author: Oct 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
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

if nargin<1
    help accs_CSD_computeData
    error('Read help file!')
end

% reshape data to electrodes X time/trials
orig_data_size = squeeze(size(EEGdata));
if any(orig_data_size==1)
    EEGdata = EEGdata(:);
else
    EEGdata = reshape(EEGdata,orig_data_size(1),prod(orig_data_size(2:end)));
end

numelectrodes = size(EEGdata,1);

% smoothing constant
if numel(varargin)>0 && ~isempty(varargin{1})
    smoothing=varargin{1};
else
    smoothing=1e-5;
end

% add smoothing constant to diagonal 
% (change G so output is unadulterated)
Gs = G + eye(numelectrodes)*smoothing;

% compute C matrix
GsinvS = sum(inv(Gs));
dataGs = EEGdata'/Gs;
C      = dataGs - (sum(dataGs,2)/sum(GsinvS))*GsinvS;

% compute surface Laplacian (and reshape to original data size)
CSDdata = reshape((C*H')',orig_data_size);