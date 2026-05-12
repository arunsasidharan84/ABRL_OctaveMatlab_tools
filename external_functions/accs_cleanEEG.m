function noisyOut = accs_cleanEEG(EEGdata,srate,chanlist,nMethods,winlen)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_cleanEEG
%       - function to do automated bad channel & bad segment detection
% 
% Inputs:
%   EEGdata     = [nchan x nsamples]
%   srate       = sampling rate
%   chanlist    = string array of channel list or channel location in EEGLAB format
%   nMethods    = number of methods to apply (1 to 4)
%   winlen      = length of window 
%
% Outputs:
%   noisyOut    = cleaning output parameters
%
% Defaults:
%     robustDeviationThreshold - z score cutoff for robust channel deviation
%     highFrequencyNoiseThreshold -  z score cutoff for SNR (signal above 50 Hz)
%     correlationWindowSeconds - correlation window size in seconds (default = 1 sec)
%     correlationThreshold - correlation below which window is bad (default = 0.4)
%     badTimeThreshold - cutoff fraction of bad corr windows (default = 0.01)
%     ransacSampleSize - samples for computing ransac (default = 50)
%     ransacChannelFraction - fraction of channels for robust reconstruction (default = 0.25)
%     ransacCorrelationThreshold - cutoff correlation for abnormal wrt neighbors(default = 0.75)
%     ransacUnbrokenTime - cutoff fraction of time channel can have poor ransac predictability (default = 0.4)
%     ransacWindowSeconds - correlation window for ransac (default = 1 sec)
% 
% 
% This function uses 4 methods for detecting bad channels after removing
% from consideration channels that have NaN data or channels that are
% identically constant.
%
% Method 1: too low or high amplitude. If the z score of robust
%           channel deviation falls below robustDeviationThreshold, 
%           the channel is considered to be bad.
% 
% Method 2: too low an SNR. If the z score of estimate of signal above
%           50 Hz to that below 50 Hz above highFrequencyNoiseThreshold, 
%           the channel is considered to be bad.
%
% Method 3: low correlation with other channels. Here correlationWindowSize 
%           is the window size over which the correlation is computed. 
%           If the maximum correlation of the channel to the other channels 
%           falls below correlationThreshold, the channel is considered 
%           bad in that window. If the fraction of bad correlation windows 
%           for a channel exceeds badTimeThreshold, the channel is marked 
%           as bad.
%
% After the channels from methods 2 and 3 are removed, method 4 is
% computed on the remaining signals
%
% Method 4: each channel is predicted using ransac interpolation based
%           on a ransac fraction of the channels. If the correlation of
%           the prediction to the actual behavior is too low for too
%           long, the channel is marked as bad.
% 
% Assumptions:
%  - The EEGdata has been high pass filtered.
%  - No segments of the EEGdata have been removed
% 
% Methods 1 and 4 are adapted from code by Christian Kothe, and 
% Methods 2 and 3 are adapted from code by Nima Bigdely-Shamlo
% 
% Disclaimer:   This code replicates the "findNoisyChannels.m" function of 
%               "PrepPipeline" for octave compatibility
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Modified author: 12 Jun 2017; Arun Sasidharan, ABRL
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
% Modified on: 24 Jan 2019; by Arun Sasidharan
%   - Removed requirement of EEG structure
%   - Increased bad correlation threshold to 40% of all assessed windows 
%       ("badTimeThreshold")
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% If Octave, then need to load some octave packages 
try
    if isOctave
        pkg load statistics
        %pkg load nan
        %jit_enable ()
    end
catch
    if ~ismatlab
        pkg load statistics
        %pkg load nan
        %jit_enable ()
    end
end

if nargin < 4
  nMethods = 4;
end

if nargin < 5
  winlen = 1;
end

%% Set the defaults
noisyOut.robustDeviationThreshold       = 5;
noisyOut.highFrequencyNoiseThreshold    = 5;
noisyOut.correlationWindowSeconds       = winlen;
noisyOut.correlationThreshold           = 0.4;
noisyOut.badTimeThreshold               = 0.4;
noisyOut.ransacSampleSize               = 50;
noisyOut.ransacChannelFraction          = 0.25;
noisyOut.ransacCorrelationThreshold     = 0.75;
noisyOut.ransacUnbrokenTime             = 0.4;
noisyOut.ransacWindowSeconds            = winlen;
noisyOut.ransacSampleSize               = 50;

noisyOut.srate       = srate;

if isstruct(chanlist)
	channelLocations = chanlist;
	chanlist = {chanlist.labels}';
else
	[channelLocations,~] = accs_generateChanlocs(chanlist);
end
	
noisyOut.chanlist    = chanlist;
nbchan               = length(chanlist);
originalChannels     = 1:nbchan;
evaluationChannels   = 1:nbchan;


%% Extract the data required
originaldata = EEGdata;
originalNumberChannels = size(EEGdata, 1);          % Save the original channels
EEGdata = double(EEGdata(evaluationChannels, :))';      % Remove the unneeded channels
signalSize = size(EEGdata, 1);

correlationFrames = round(noisyOut.correlationWindowSeconds * srate);
correlationWindow = 0:(correlationFrames - 1);
correlationOffsets = 1:correlationFrames:(signalSize-correlationFrames);
WCorrelation = length(correlationOffsets);

ransacFrames = round(noisyOut.ransacWindowSeconds * srate);
ransacWindow = 0:(ransacFrames - 1);
ransacOffsets = 1:ransacFrames:(signalSize-ransacFrames);
WRansac = length(ransacOffsets);

noisyOut.zscoreHFNoise 			= zeros(originalNumberChannels, 1);
noisyOut.noiseLevels 			= zeros(originalNumberChannels, WCorrelation);
noisyOut.maximumCorrelations 	= ones(originalNumberChannels, WCorrelation);
noisyOut.dropOuts 				= zeros(originalNumberChannels, WCorrelation);
noisyOut.correlationOffsets 	= correlationOffsets;
noisyOut.channelDeviations 		= zeros(originalNumberChannels, WCorrelation);
noisyOut.robustChannelDeviation = zeros(originalNumberChannels, 1);
noisyOut.ransacCorrelations 	= ones(originalNumberChannels, WRansac);
noisyOut.ransacOffsets 			= ransacOffsets;
noisyOut.noisiness 				= zeros(originalNumberChannels, 1);

%% Detect constant or NaN channels and remove from consideration
nanChannelMask = sum(isnan(EEGdata), 1) > 0;
noSignalChannelMask = mad(EEGdata, 1, 1) < 10e-10 | std(EEGdata, 1, 1) < 10e-10;
noisyOut.noisyChannels.badChannelsFromNaNs = evaluationChannels(nanChannelMask);
noisyOut.noisyChannels.badChannelsFromNoData = evaluationChannels(noSignalChannelMask);
evaluationChannels = setdiff(evaluationChannels, ...
    union(noisyOut.noisyChannels.badChannelsFromNaNs, ...
          noisyOut.noisyChannels.badChannelsFromNoData));% remove bad channels detected from further evaluation
EEGdata = originaldata;
EEGdata = double(EEGdata(evaluationChannels, :))';% update the data  
[signalSize, numberChannels] = size(EEGdata);

%% Method 1: Unusually high or low amplitude (using robust std)
if nMethods >= 1
  channelDeviation = 0.7413 *iqr(EEGdata); % Robust estimate of SD
  channelDeviationSD =  0.7413 * iqr(channelDeviation);
  channelDeviationMedian = nanmedian(channelDeviation);
  noisyOut.robustChannelDeviation(evaluationChannels) = ...
      (channelDeviation - channelDeviationMedian) / channelDeviationSD;% converted to z-scores

  % Find channels with unusually high deviation 
  badChannelsFromDeviation = ...
      abs(noisyOut.robustChannelDeviation) > ...
               noisyOut.robustDeviationThreshold | ...
               isnan(noisyOut.robustChannelDeviation);
  badChannelsFromDeviation = originalChannels(badChannelsFromDeviation);
  noisyOut.noisyChannels.badChannelsFromDeviation = badChannelsFromDeviation(:)';
  noisyOut.channelDeviationMedian = channelDeviationMedian;
  noisyOut.channelDeviationSD = channelDeviationSD;
else
  noisyOut.noisyChannels.badChannelsFromDeviation = [];
end
  
%% Method 2: Compute the SNR (based on Christian Kothe's clean_channels)
% Note: RANSAC uses the filtered values X of the data
if nMethods >= 2
  if srate > 100
      % Remove signal content above 40Hz and below 1 Hz
      B = design_fir(100,[2*[0 35 40]/srate 1],[1 1 0 0]);
      X = zeros(signalSize, numberChannels);
      parfor k = 1:numberChannels  % Could be changed to parfor
          X(:,k) = filtfilt_fast(B, 1, EEGdata(:, k)); end
      % Determine z-scored level of EM noise-to-signal ratio for each channel
      noisiness 		= mad(EEGdata- X, 1)./mad(X, 1);
      noisinessMedian 	= nanmedian(noisiness);
      noisinessSD 		= mad(noisiness, 1)*1.4826;
      zscoreHFNoiseTemp = (noisiness - noisinessMedian) ./ noisinessSD;
      noiseMask = (zscoreHFNoiseTemp > noisyOut.highFrequencyNoiseThreshold) | ...
                  isnan(zscoreHFNoiseTemp);
      % Remap channels to original numbering
      badChannelsFromHFNoise  = evaluationChannels(noiseMask);
      noisyOut.noisyChannels.badChannelsFromHFNoise = badChannelsFromHFNoise(:)';
  else
      X = EEGdata;
      noisiness 		= [];
      noisinessMedian 	= 0;
      noisinessSD 		= 1;
      zscoreHFNoiseTemp = zeros(numberChannels, 1);
      noisyOut.noisyChannels.badChannelsFromHFNoise = [];
  end

  % Remap the channels to original numbering for the zscoreHFNoise
  noisyOut.zscoreHFNoise(evaluationChannels) 	= zscoreHFNoiseTemp;
  noisyOut.noisiness(evaluationChannels)  		= noisiness;
  noisyOut.noisinessMedian 						= noisinessMedian;
  noisyOut.noisinessSD 							= noisinessSD;
else
  noisyOut.noisyChannels.badChannelsFromHFNoise = [];
end
  
%% Method 3: Global correlation criteria (from Nima Bigdely-Shamlo)
if nMethods >= 3
    channelCorrelations = ones(WCorrelation, numberChannels);
    noiseLevels = zeros(WCorrelation, numberChannels);
    channelDeviations = zeros(WCorrelation, numberChannels);
    n = length(correlationWindow);
    xWin = reshape(X(1:n*WCorrelation, :)', numberChannels, n, WCorrelation);% breaking LP-filtered data into epochs
    dataWin = reshape(EEGdata(1:n*WCorrelation, :)', numberChannels, n, WCorrelation);% breaking raw data into epochs

	timeid = tic;
    for k = 1:WCorrelation 
        eegPortion = squeeze(xWin(:, :, k))';
        dataPortion = squeeze(dataWin(:, :, k))';
        windowCorrelation = corrcoef(eegPortion);
        abs_corr = abs(windowCorrelation - diag(diag(windowCorrelation)));
        channelCorrelations(k, :)  = quantile(abs_corr, 0.98);% get 98th percentile to represent max values
        noiseLevels(k, :) = mad(dataPortion - eegPortion, 1)./mad(eegPortion, 1);
        channelDeviations(k, :) =  0.7413 *iqr(dataPortion);
    end;
	toc(timeid)
	
    dropOuts = isnan(channelCorrelations) | isnan(noiseLevels);
    channelCorrelations(dropOuts) = 0.0;
    noiseLevels(dropOuts) = 0.0;
    clear xWin;
    clear dataWin;
    noisyOut.maximumCorrelations(evaluationChannels, :) = channelCorrelations';
    noisyOut.noiseLevels(evaluationChannels, :) = noiseLevels';
    noisyOut.channelDeviations(evaluationChannels, :) = channelDeviations';
    noisyOut.dropOuts(evaluationChannels, :) = dropOuts';
    thresholdedCorrelations = ...
      noisyOut.maximumCorrelations < noisyOut.correlationThreshold;
    fractionBadCorrelationWindows = mean(thresholdedCorrelations, 2);
    fractionBadDropOutWindows = mean(noisyOut.dropOuts, 2);

    % Remap channels to their original numbers
    badChannelsFromCorrelation = find(fractionBadCorrelationWindows > noisyOut.badTimeThreshold);
    noisyOut.noisyChannels.badChannelsFromCorrelation = badChannelsFromCorrelation(:)';
    badChannelsFromDropOuts = find(fractionBadDropOutWindows > noisyOut.badTimeThreshold);
    noisyOut.noisyChannels.badChannelsFromDropOuts = badChannelsFromDropOuts(:)';
    noisyOut.medianMaxCorrelation =  median(noisyOut.maximumCorrelations, 2);

    %% Bad so far by amplitude and correlation (take these out before doing ransac)
    noisyChannels = union(noisyOut.noisyChannels.badChannelsFromDeviation, ...
      union(noisyOut.noisyChannels.badChannelsFromCorrelation, ...
            noisyOut.noisyChannels.badChannelsFromDropOuts));
else
    noisyOut.noisyChannels.badChannelsFromCorrelation = [];
    noisyOut.noisyChannels.badChannelsFromDropOuts = [];
end

%% Method 4: Ransac corelation (may not be performed)
% Setup for ransac (if a 2-stage algorithm, remove other bad channels first)
if nMethods >= 4
    noisyOut.ransacPerformed = true;
    if isempty(channelLocations) 
        warning('findNoisyChannels:noChannelLocation', ...
          'ransac could not be computed because there were no channel locations');
        noisyOut.ransacBadWindowFraction = 0;
        noisyOut.ransacPerformed = false;
    else % Set up parameters and make sure enough good channels to proceed
        [ransacChannels, idiff] = setdiff(evaluationChannels, noisyChannels);
        X = X(:, idiff);

        % Calculate the parameters for ransac
        ransacSubset = round(noisyOut.ransacChannelFraction*size(EEGdata, 2));
        if noisyOut.ransacUnbrokenTime < 0
          error('find_noisyChannels:BadUnbrokenParameter', ...
              'ransacUnbrokenTime must be greater than 0');
        elseif noisyOut.ransacUnbrokenTime < 1
          ransacUnbrokenFrames = signalSize*noisyOut.ransacUnbrokenTime;
        else
          ransacUnbrokenFrames = srate*noisyOut.ransacUnbrokenTime;
        end

        nchanlocs = channelLocations(ransacChannels);
        if length(nchanlocs) ~= size(nchanlocs, 2)
            nchanlocs = nchanlocs';
        end
        if length(nchanlocs) < ransacSubset + 1 || length(nchanlocs) < 3 || ...
              ransacSubset < 2
            warning('find_noisyChannels:NotEnoughGoodChannels', ...
              'Too many channels have failed quality tests to perform ransac');
            noisyOut.ransacBadWindowFraction = 0;
            noisyOut.ransacPerformed = false;
        end
    end

    if noisyOut.ransacPerformed 
        try 
            % Calculate all-channel reconstruction matrices from random channel subsets
            locs = [cell2mat({nchanlocs.X}); cell2mat({nchanlocs.Y});cell2mat({nchanlocs.Z})];
        catch err
            error('findNoisyChannels:NoXYZChannelLocations', ...
               'Must provide valid channel locations');
        end         
        if isempty(locs) || size(locs, 2) ~= length(ransacChannels) ...
              || any(isnan(locs(:))) 
            error('find_noisyChannels:EmptyChannelLocations', ...
              'The signal chanlocs must have valid X, Y, and Z components');      
        end

        P = calc_projector(locs, ...
          noisyOut.ransacSampleSize, ransacSubset);

        ransacCorrelationsT = zeros(length(locs), WRansac);

        % Calculate each channel's correlation to its RANSAC reconstruction for each window
        n = length(ransacWindow);
        m = length(ransacChannels);
        p = noisyOut.ransacSampleSize;
        Xwin = reshape(X(1:n*WRansac, :)', m, n, WRansac);
        for k = 1:WRansac
          ransacCorrelationsT(:, k) = ...
              calculateRansacWindow(squeeze(Xwin(:, :, k))', P, n, m, p);
        end
        clear Xwin;
        noisyOut.ransacCorrelations(ransacChannels, :) = ransacCorrelationsT;
        flagged = noisyOut.ransacCorrelations < noisyOut.ransacCorrelationThreshold;
        badChannelsFromRansac = find(sum(flagged, 2)*ransacFrames > ransacUnbrokenFrames)';
        noisyOut.noisyChannels.badChannelsFromRansac = badChannelsFromRansac(:)';
        noisyOut.ransacBadWindowFraction = sum(flagged, 2)/size(flagged, 2);
    end
else
    noisyOut.noisyChannels.badChannelsFromRansac = [];  
end

% Combine bad channels detected from all methods
noisyOut.noisyChannels.badChannelsFromLowSNR = intersect(...
    noisyOut.noisyChannels.badChannelsFromHFNoise, ...
    noisyOut.noisyChannels.badChannelsFromCorrelation);
noisyChannels = unique([...
    noisyOut.noisyChannels.badChannelsFromDeviation, ...
    noisyOut.noisyChannels.badChannelsFromCorrelation, ...
    noisyOut.noisyChannels.badChannelsFromDropOuts, ...
    noisyOut.noisyChannels.badChannelsFromRansac, ...
    noisyOut.noisyChannels.badChannelsFromHFNoise, ...
    noisyOut.noisyChannels.badChannelsFromNaNs, ...
    noisyOut.noisyChannels.badChannelsFromNoData]);
noisyOut.noisyChannels.all = noisyChannels(:)';
noisyOut.medianMaxCorrelation =  median(noisyOut.maximumCorrelations, 2);

%% Helper functions for findNoisyChannels
function P = calc_projector(locs, numberSamples, subsetSize)
    % Calculate a bag of reconstruction matrices from random channel subsets

    [permutedLocations, subsets] = getRandomSubsets(locs, subsetSize, numberSamples);
    randomSamples = cell(1, numberSamples);
    for k = 1:numberSamples
        tmp = zeros(size(locs, 2));
        slice = subsets(k, :);
        tmp(slice, :) = real(spherical_interpolate(permutedLocations(:, :, k), locs))';
        randomSamples{k} = tmp;
    end
    P = horzcat(randomSamples{:});

function [permutedLocations, subsets] = getRandomSubsets(locs, subsetSize, numberSamples)
    numberChannels = size(locs, 2);
    permutedLocations = zeros(3, subsetSize, numberSamples);
    subsets = zeros(numberSamples, subsetSize);
    for k = 1:numberSamples
        subset = randsample(1:numberChannels, subsetSize);
        subsets(k, :) = subset;
        permutedLocations(:, :,  k) = locs(:, subset);
    end

function Y = randsample(X, num)
    Y = zeros(1, num);
    for k = 1:num
        pick = round(1 + (length(X)-1).*rand);
        Y(k) = X(pick);
        X(pick) = [];% remove selected one from original list
    end

function rX = calculateRansacWindow(XX, P, n, m, p)
    YY = sort(reshape(XX*P, n, m, p),3);
    YY = YY(:, :, round(end/2));
    rX = sum(XX.*YY)./(sqrt(sum(XX.^2)).*sqrt(sum(YY.^2)));