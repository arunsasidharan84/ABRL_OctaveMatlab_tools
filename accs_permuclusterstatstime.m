function stats = accs_permuclusterstatstime(data1,data2,nPermutations,pThreshold,plotfig)
% Computes Permutation-based cluster stats across time
%
% Usage:
%   stats = accs_permuclusterstatstime(data1,data2,nPermutations,pThreshold)
%   stats = accs_permuclusterstatstime(data1,data2)
%
% Inputs:
%   data1		    - [nsubjs x nsamples]
%   data2		    - [nsubjs x nsamples]
% 
% Optional Inputs:
%   nPermutations   - number of permutations    (Default = 1000)
%   pThreshold      - cluster-forming threshold (Default = 0.05)
%   plotfig         - plot figure               (Defualt = 0) 
%
% Outputs:
%   stats
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Modified author: Dec 2024; Arun Sasidharan, CCS, NIMHANS
% 
% Copyright (C) 2024 CCS, NIMHANS, Bengaluru, India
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

if ~exist('nPermutations','var')
    nPermutations   = 1000; % Number of permutations
elseif isempty(nPermutations)
    nPermutations   = 1000; % Number of permutations
end
if ~exist('pThreshold','var')    
    pThreshold      = 0.05; % Cluster-forming threshold
elseif isempty(pThreshold)
    pThreshold      = 0.05; % Cluster-forming threshold
end
if ~exist('plotfig','var')    
    plotfig      = 0; % Plot figure
elseif isempty(plotfig)
    plotfig      = 0; % Plot figure
end

% Check dimensions
[subjects1, timePoints] = size(data1);
[subjects2, ~]          = size(data2);
if timePoints ~= size(data2, 2)
    error('Datasets must have the same number of time points.');
end


% Initialize variables
observedDiff    = mean(data1) - mean(data2); % Observed difference between group means
combinedData    = [data1; data2];
nSubjects       = size(combinedData, 1);
nSubjects1      = subjects1;

% Permutation test
permDiffs = zeros(nPermutations, timePoints);
for p = 1:nPermutations
    permLabels = randperm(nSubjects); % Shuffle subject labels
    permGroup1 = combinedData(permLabels(1:nSubjects1), :);
    permGroup2 = combinedData(permLabels(nSubjects1+1:end), :);
    permDiffs(p, :) = mean(permGroup1) - mean(permGroup2);
end

% Compute the cluster-based statistic
pValues = sum(abs(permDiffs) >= abs(observedDiff), 1) / nPermutations;
clusters = bwconncomp(pValues < pThreshold); % Identify significant clusters
clusterSizes = cellfun(@numel, clusters.PixelIdxList);

% Maximum cluster size distribution from permutations
maxClusterSizes = zeros(1, nPermutations);
for p = 1:nPermutations
    permPValues = sum(abs(permDiffs) >= abs(permDiffs(p, :)), 1) / nPermutations;
    permClusters = bwconncomp(permPValues < pThreshold);
    if ~isempty(permClusters.PixelIdxList)
        maxClusterSizes(p) = max(cellfun(@numel, permClusters.PixelIdxList));
    end
end

% Cluster-level correction
clusterThreshold = prctile(maxClusterSizes, 95); % 95th percentile of max cluster sizes
significantClusters = find(clusterSizes > clusterThreshold);


% Display results
fprintf('Significant Clusters:\n');
for i = 1:length(significantClusters)
    fprintf('Cluster %d: Size = %d, Time Points = %s\n', ...
        i, clusterSizes(significantClusters(i)), mat2str(clusters.PixelIdxList{significantClusters(i)}));
end

% Plot results
if plotfig == 1
    figure;
    subplot(2, 1, 1);
    plot(1:timePoints, observedDiff, 'k', 'LineWidth', 2);
    hold on;
    for i = 1:length(significantClusters)
        clusterIdx = clusters.PixelIdxList{significantClusters(i)};
        plot(clusterIdx, observedDiff(clusterIdx), 'r', 'LineWidth', 2);
    end
    title('Observed Difference with Significant Clusters');
    xlabel('Time Points');
    ylabel('Mean Difference');
    legend('Observed Difference', 'Significant Cluster');
    
    subplot(2, 1, 2);
    histogram(maxClusterSizes, 30, 'Normalization', 'probability');
    hold on;
    xline(clusterThreshold, 'r', 'LineWidth', 2);
    title('Permutation Cluster Size Distribution');
    xlabel('Cluster Size');
    ylabel('Probability');
    legend('Cluster Size Distribution', '95% Threshold');
end

% Compile results
stats = struct();
stats.clusterindx       = clusters.PixelIdxList(significantClusters);
stats.clustersizes      = clusterSizes(significantClusters);
stats.clusterThreshold  = clusterThreshold;