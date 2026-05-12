function [badsegments,goodmask] = accs_badsegmentdetection2(rawdata,srate,noisyOut)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_badsegmentdetection2
%       - function to detect bad segment from PrepPipeline parameters as
%       well as EEG features (for blink)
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


nchans 		= size(rawdata,1);
epochsize   = (srate*noisyOut.correlationWindowSeconds);
nepoch 		= floor(size(rawdata,2)/epochsize);
rawdata     = rawdata(:,[1:epochsize*nepoch]);% remove incomplete epoch portion
rawdata     = bsxfun(@minus,rawdata,mean(rawdata)); % average reference the data
epocheddata = reshape(rawdata,[nchans,epochsize,nepoch]);
ncolumns    = length(noisyOut.correlationOffsets);
if nepoch > ncolumns
    epocheddata = epocheddata(:,:,(1:ncolumns));
    nepoch = ncolumns;
end

%% Get noisy epochs based on amplitude envelope  
amplitude_env = squeeze(max(epocheddata,[],2)) - squeeze(min(epocheddata,[],2));
noisyepochs_env_zscore = (amplitude_env - repmat(trimmean(amplitude_env,20,2),1,nepoch))./...
    repmat(0.7413 *squeeze(diff(quantile(amplitude_env,[0.25 0.75],2),1,2)),1,nepoch);
noisyepochs_env_zspread = abs(squeeze(mean(quantile(noisyepochs_env_zscore,[0.80:0.1:1],1),1)))./...
    abs(squeeze(mean(quantile(noisyepochs_env_zscore,[0:0.1:0.2],1),1)));
noisyepochs_env_zmax = max(noisyepochs_env_zscore,[],1);
noisyepochs_env_max = max(amplitude_env,[],1);

%% Get noisy epochs based on SD  
regular_SD  = squeeze(std(epocheddata,[],2));
noisyepochs_SD_zscore = (regular_SD - repmat(trimmean(regular_SD,20,2),1,nepoch))./...
    repmat(0.7413 *squeeze(diff(quantile(regular_SD,[0.25 0.75],2),1,2)),1,nepoch);
noisyepochs_SD_zspread = squeeze(mean(quantile(noisyepochs_SD_zscore,[0.80:0.1:1],1),1))./...
    squeeze(mean(quantile(noisyepochs_SD_zscore,[0:0.1:0.2],1),1));
noisyepochs_SD_zmax = max(noisyepochs_SD_zscore,[],1);
noisyepochs_SD_threshold = noisyOut.channelDeviationMedian + (4*noisyOut.channelDeviationSD);
[~,noisyepochs_SD_detection] = find(noisyepochs_SD_zmax>25 & noisyepochs_SD_zspread>5);

%% Get noisy epochs based on HF noise levels
noisyepochs_HF_zscore = (noisyOut.noiseLevels - repmat(trimmean(noisyOut.noiseLevels,20,2),1,ncolumns))./...
    repmat(0.7413 *squeeze(diff(quantile(noisyOut.noiseLevels,[0.25 0.75],2),1,2)),1,ncolumns);
noisyepochs_HF_zspread = squeeze(diff(quantile(noisyepochs_HF_zscore,[0.8 1],1),1,1))./...
    squeeze(diff(quantile(noisyepochs_HF_zscore,[0 0.2],1),1,1));
noisyepochs_HF_zmax = max(noisyepochs_HF_zscore,[],1);
[~,noisyepochs_HF_detection] = find(noisyepochs_HF_zmax>6 & noisyepochs_HF_zspread<6);

%% Get noisy epochs based on maximum channel Correlations
max_corr = noisyOut.maximumCorrelations;
noisyepochs_corr_zscore = (noisyOut.maximumCorrelations - repmat(trimmean(noisyOut.maximumCorrelations,20,2),1,ncolumns))./...
    repmat(0.7413 *squeeze(diff(quantile(noisyOut.maximumCorrelations,[0.25 0.75],2),1,2)),1,ncolumns);
noisyepochs_corr_zspread = abs(squeeze(diff(quantile(noisyepochs_corr_zscore,[0.8 1],1),1,1)) -...
    squeeze(diff(quantile(noisyepochs_corr_zscore,[0 0.2],1),1,1)));
noisyepochs_corr_zmax = min(noisyepochs_corr_zscore,[],1);
noisyepochs_corr_zmean = repmat(trimmean(noisyepochs_corr_zscore,20,1),nchans,1);
[~,noisyepochs_corr_detection] = find(noisyepochs_corr_zmax<-2.5 & noisyepochs_corr_zspread<1.2);


%% Remove consistently bad channels
goodchannels = sum(amplitude_env > 500,2) < (0.4*nepoch);

%% Classify artefacts
[~,elecpop_epoch] = find(...
    noisyepochs_corr_zscore(goodchannels,:) < -1 &...
    amplitude_env(goodchannels,:) > 50 &...
    noisyepochs_env_zscore(goodchannels,:) > 1.5 &...
    noisyepochs_corr_zmean(goodchannels,:) < 0.8); 

front_chanindx = intersect(find(strncmpi(noisyOut.chanlist,'Fp',2)),find(goodchannels));
cent_chanindx = intersect(find(strncmpi(noisyOut.chanlist,'C',1)),find(goodchannels));
[~,blink_epoch] = find(...
    sum(noisyepochs_corr_zscore(front_chanindx,:) > 1,1) &...
    sum(amplitude_env(front_chanindx,:) > 50,1) &...
    sum(noisyepochs_env_zscore(front_chanindx,:) > 2,1) &...
    trimmean(amplitude_env(goodchannels,:),50) < 60 &...
    sum(noisyepochs_corr_zmean(front_chanindx,:) > 0.1,1) &...
    ((sum(amplitude_env(front_chanindx,:),1) ./ sum(amplitude_env(cent_chanindx,:),1)) > 3.5)); 

%% Compile the bad segments
badsegments.high = unique([blink_epoch,elecpop_epoch']);
badsegments.med  = unique(blink_epoch);
badsegments.low  = unique(elecpop_epoch');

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


%% Trouble shoot
% figid = figure;
% for i = 57:80;
%     figid1 = subplot(121);accs_plotEEGwaveform(epocheddata(:,:,i),srate,chanlist,150,figid1);
%     figid2 = subplot(122);accs_plotheadmap(noisyepochs_corr_zscore(:,i),chanlist);
%         title(sprintf('epoch %i',i));
%     pause(0.25);cla(figid1);cla(figid2);
% end;