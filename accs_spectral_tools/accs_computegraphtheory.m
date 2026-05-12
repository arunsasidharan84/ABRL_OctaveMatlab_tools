function [graphvalues] = accs_computegraphtheory(connvalues,chanpairs,threshold)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_computegraphtheory
%   - To compute graph theory measures on connectivity results 
% 
% Usage: [graphvalues] = accs_computegraphtheory(connvalues,chanpairs,threshold)
% 
% Inputs:
%       connvalues  = connectivity measures for each channel pair
%       chanpairs   = pair of channel numbers used for connectivity analysis
%       threshold   = connectivity threshold   
% 
% Outputs:
%       graphvalues = graph theory measures:
%                       	clustering
%                       	globalefficiency
%                       	localefficiency
%                       	cost
% 
% Disclaimer:
%   This code uses codes based on CONN fMRI connectivity toolbox
%  	https://web.conn-toolbox.org/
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
if nargin < 2
    help accs_computegraphtheory
    error('Not enough inputs. See help file.');
end

if isempty(threshold)
    threshold = 70;
end

nchans = length(unique(chanpairs(:)));
conn_threshold = prctile(connvalues,threshold);
chanconnections.chanPairs       = chanpairs(connvalues>conn_threshold,:);  
chanconnections.connectStrength = connvalues(connvalues>conn_threshold);

% Convert to square matrix
E = [chanconnections.chanPairs,chanconnections.connectStrength];
C = zeros(nchans);
C(sub2ind(size(C),E(:,2),E(:,1))) = E(:,3);
C(sub2ind(size(C),E(:,1),E(:,2))) = E(:,3);
C(logical(eye(size(C)))) = NaN;% Remove diagonal entries

% Compute Graph theory measures
graphvalues.clustering = conn_network_clustering(C);
[graphvalues.globalefficiency,graphvalues.localefficiency,graphvalues.cost] =...
	conn_network_efficiency(C);
