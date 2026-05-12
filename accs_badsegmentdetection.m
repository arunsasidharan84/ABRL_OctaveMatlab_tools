function [badsegments,goodmask] = accs_badsegmentdetection(rawdata,srate,noisyOut)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_badsegmentdetection
%       - function to detect bad segment from PrepPipeline parameters
% 
% Inputs:
%       rawdata             = raw EEG data (channels x timepoints)
%       srate               = sampling rate
%       noisyOut            = output of axx_cleanEEG (optional)
%
% Outputs:
%       badsegments         = indices of bad EEG segments (default: 1s segments)
%       goodmask            = samplelevel mask of good segments
% 
% Disclaimer:   This code based on parmeters from accs_cleanEEG ("PrepPipeline")
%
% Created on 04 Dec 2017; by Arun Sasidharan
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Get noisy epochs based on robust SD  
%   The more different is the regular SD and robust SD, the greater
%   noisy is the channel/segment
%   Channel is also noisy if the robust SD is beyond 2.2*SD of the all
%   channel whole data robust SD
nchans 		= size(rawdata,1);
epochsize   = (srate*noisyOut.correlationWindowSeconds);
nepoch 		= floor(size(rawdata,2)/epochsize);
rawdata     = rawdata(:,[1:epochsize*nepoch]);% remove incomplete epoch portion
epocheddata = reshape(rawdata,[nchans,epochsize,nepoch]);
regular_SD  = squeeze(std(epocheddata,[],2));
robust_SD   = 0.7413 *squeeze(diff(quantile(epocheddata,[0.25 0.75],2),1,2));
noisyepochs_SD = (abs(regular_SD-robust_SD)./robust_SD > 0.4) + ...
    (robust_SD/noisyOut.channelDeviationMedian > 3.5);
noisyepochs_SD = find(sum(noisyepochs_SD,1))';

regular_SD_zscore = regular_SD - repmat(trimmean(regular_SD,20,2),1,nepoch)./...
    repmat(0.7413 *squeeze(diff(quantile(regular_SD,[0.25 0.75],2),1,2)),1,nepoch);
robust_SD_zscore = robust_SD - repmat(trimmean(robust_SD,20,2),1,nepoch)./...
    repmat(0.7413 *squeeze(diff(quantile(robust_SD,[0.25 0.75],2),1,2)),1,nepoch);

% Get noisy epochs based on HF noise levels
noisyepochs_HF = zeros(nchans,length(noisyOut.correlationOffsets));
for epoch_no = 1:length(noisyOut.correlationOffsets)
    noisyepochs_HF(:,epoch_no) = noisyOut.noiseLevels(:,epoch_no) > (noisyOut.noisiness*5); % 2.5 above noisiness across whole data (which is a MAD) represents 95%CI interval
end
%noisyepochs_HF(noisychannel,:) = []; 
noisyepochs_HF = find(sum(noisyepochs_HF,1))';

% Get noisy epochs based on maximum channel Correlations
correlation_mean = trimmean(noisyOut.maximumCorrelations,20,2);
correlation_SD   = 0.7413 *squeeze(diff(quantile(noisyOut.maximumCorrelations,[0.25 0.75],2),1,2));
ncolumns         = size(noisyOut.maximumCorrelations,2);
correlation_mean = repmat(correlation_mean,1,ncolumns);
correlation_SD   = repmat(correlation_SD,1,ncolumns);
correlation_zscore   = (noisyOut.maximumCorrelations - correlation_mean)./correlation_SD;
% [~,noisyepochs_cor] = find(noisyOut.maximumCorrelations > correlation_upperlim | noisyOut.maximumCorrelations < correlation_lowerlim);
% noisyepochs_cor     = unique(noisyepochs_cor);
[~,noisyepochs_cor] = find(noisyOut.maximumCorrelations < noisyOut.correlationThreshold);

%% Compile the bad segments
badsegments.high = unique([noisyepochs_cor;noisyepochs_HF;noisyepochs_SD]);
badsegments.med  = unique([noisyepochs_HF;noisyepochs_SD]);
badsegments.low  = noisyepochs_SD;

%% Identify good segments as continuous 1s epochs (useful for power analysis)
goodmask.high = true(size(epocheddata));
goodmask.high(:,:,badsegments.high) = false;
goodmask.high = reshape(goodmask.high,[nchans,epochsize*nepoch]);
goodmask.high = goodmask.high(1,:);

goodmask.med = true(size(epocheddata));
goodmask.med(:,:,badsegments.med) = false;
goodmask.med = reshape(goodmask.med,[nchans,epochsize*nepoch]);
goodmask.med = goodmask.med(1,:);

goodmask.low = true(size(epocheddata));
goodmask.low(:,:,badsegments.low) = false;
goodmask.low = reshape(goodmask.low,[nchans,epochsize*nepoch]);
goodmask.low = goodmask.low(1,:);