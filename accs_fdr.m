function varargout = accs_fdr(varargin)
% Computes FDR threshold for a vector of p-values
%
% Usage:
% [pthr,pcor,padj] = fdr(pvals,q,cV)
%
% Inputs:
%   pvals		- Vecor of p-values
%	q 			- Allowed proportion of false positives
%						Default = 0.05
%	cV			- If 0, uses an harmonic sum for c(V). otherwise uses c(V)=1
%						Default = 1
%
% Outputs:
%	pthr 		- FDR Threshold
%   pcor		- FDR corrected p-values
%	padj		- FDR adjusted p-values
%
% Disclaimer: Replicated codes of Anderson M. Winkler
%							http://brainder.org
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Anderson M. Winkler (http://brainder.org)
% Modified author: Sep 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) Anderson M. Winkler (http://brainder.org)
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


switch nargin,
	case 0,
		error('Error: Not enough arguments.')
	case 1
		pval 	= varargin{1};
		qval 	= 0.05;
		cV 		= 1;
	case 2
		pval 	= varargin{1};
		qval 	= varargin{2};
		cV 		= 1;
	case 3
		pval 	= varargin{1};
		qval 	= varargin{2};
		if varargin{3}, cV = 1;
		else cV = sum(1./(1:numel(pval)));
		end
	otherwise
		error('Error: Too many arguments.')
end

% Check if pval is a vector
if numel(pval) ~= length(pval),
	error('p-values should be a column or row vector, not an array.')
end

% Check if pvals are within the interval
if min(pval) < 0 || max(pval) > 1,
	error('Values out of range (0-1).')
end

% Check if qval is within the interval
if qval < 0 || qval > 1
	error('q-value out of range (0-1).')
end

%=======================[PART 1: FDR THRESHOLD]=================================

% Sort p-values
[pval,oidx] = sort(pval);

% Number of observations
V = numel(pval);

% Order (indices), in the same size as the pvalues
idx = reshape(1:V,size(pval));

% Line to be used as cutoff
thrline = idx*qval/(V*cV);

% Find the largest pval, still under the line
thr = max(pval(pval<=thrline));

% Deal with the case when all the points under the line are equal to zero,
% and other points are above the line
if thr == 0,
	thr = max(thrline(pval<=thrline));
end

% Case when it does not cross
if isempty(thr), 
	thr = 0; 
end

% Returns the result
varargout{1} = thr;

%=======================[PART 2: FDR CORRECTED]=================================

if nargout == 2 || nargout == 3,
	
	% p-corrected
	pcor = pval.*V.*cV./idx;
	
	% Sort back to the original order and output
	[~,oidxR] = sort(oidx);
	varargout{2} = pcor(oidxR);
	
end

%=======================[PART 3: FDR ADJUSTED]==================================

if nargout ==3,
	
	% Loop over each sorted original p-value
	padj = zeros(size(pval));
	prev = 1;
	for i = V:-1:1,
		% The p-adjusted for the current p-value is the smallest slope among
		% all the slopes of each of the p-values larger than the current one
		% Yekutieli & Benjamini (1999), euqatio  #3.
		padj(i) = min(prev,pval(i)*V*cV/i);
		prev = padj(i);
	end
	varargout{3} = padj(oidxR);
end

% END