function [mean_bootstrap,CI_bootstrap,data_bootstrap] = accs_bootstrapstatistics(data,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_bootstrapstatistics
%   - To extract descriptives based on Bootstrap statistics
% 
% Usage:
%   >> [mean_bootstrap,CI_bootstrap,data_bootstrap] =...
%         accs_bootstrapstatistics(data,nIterations,alpha)
%
% Inputs:
%   data     		- 	data vector or matrix
%
% Optional Inputs:
%   nIterations     -   number of iterations or surrogate samples
%                       1000 (default)
%   alpha           -   0.05 i.e. 95% CI (default); 
%                       can also use FDR corrected value
%   dimension		-   dimension to analyse
% 
% Outputs:
%   mean_bootstrap	-   mean from bootstrap resampling
%   CI_bootstrap	-   95% Confidence Intervals from bootstrap resampling
%	data_bootstrap	- 	data from bootstrap resampling
% 
% DISCLAIMER: Based on codes from
%       http://courses.washington.edu/matlab1/Bootstrap_examples.html#36
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2017; Arun Sasidharan, ABRL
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
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% STEP 1: Get the Inputs
if nargin >= 2
    nIterations = varargin{1};
else
    nIterations = 1000;
end
if nargin >= 3
    alpha = varargin{2};
else
    alpha = .05;                   % alpha value
end
if nargin >= 4
    dimension = varargin{3};
else
    [~,dimension] = max(size(data)); % largest dimension
end

samplesize = size(data,dimension);   % sample size

%% Generate surrogate data by drawing from normal distributions
data_bootstrap = zeros([size(data),nIterations]); % initialize

% Prepare the indices based on dimension of interest
indx = repmat({1},1,ndims(data));
sizedata = size(data);
for dim_no = 1:length(sizedata)
	indx{dim_no} = 1:sizedata(dim_no);
end
indx1 = indx;

for iteration_no = 1:nIterations
	indx1{dimension} = ceil(rand(samplesize,1)*samplesize)';
    surrogate_data = data(indx1{:});
    data_bootstrap(indx{:},iteration_no) = surrogate_data;
end

%% Calculate the confidence interval
CI_bootstrap = mean(prctile(data_bootstrap,[100*alpha/2,100*(1-alpha/2)],dimension),length(sizedata)+1);
mean_bootstrap = mean(CI_bootstrap,dimension); 

fprintf('Analysed descriptives using Bootstrap statistics of %i samples\n',nIterations);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%