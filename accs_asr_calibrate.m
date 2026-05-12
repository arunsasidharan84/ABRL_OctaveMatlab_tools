function [state] = accs_asr_calibrate(epochdata,srate,blocksize)
% Computing epoch state for Artifact Subspace Reconstruction (ASR) method.
try
    pkg load statistics	
catch
end
warning off
if ~exist('blocksize','var')
    blocksize = 10;
end

window_len      = 0.5;
window_overlap  = 0.66;

[nchans,ntimes,nepochs] = size(epochdata);
blocksize = floor(ntimes/floor(ntimes/blocksize));

% Compute covariance per block
if nepochs == 1
    EEGdata = epochdata;
else
    EEGdata = epochdata(:,:);
end

range       = 1:blocksize:size(EEGdata,2)-blocksize;
n_blocks    = length(range);
epochcov    = zeros(n_blocks,nchans,nchans);
for block_no = 1:n_blocks
    blockindx = (range(block_no):range(block_no)+blocksize-1);
    blockdata = EEGdata(:,blockindx);
    epochcov(block_no,:,:)    = (blockdata*blockdata')./(size(blockdata,2)-1);  
end

% Compute geometrical median of the covariance matrix across blocks
X = reshape(epochcov,[size(epochcov,1),nchans*nchans]);
cov_gmedian = axx_asr_blockgeometricmedian(X);% More faster
cov_gmedian = reshape(cov_gmedian,nchans,nchans);


% Compute mixing matrix
Mix_matrix = sqrtm(real(cov_gmedian));

% Compute PCA matrix (will be same when using 'cov_gmedian')
[pc_wt,~] = eig(Mix_matrix);


% Determine per-component parameters
pc_mu   = zeros(1,nchans);
pc_sig  = zeros(1,nchans);

pc_data = abs(pc_wt'*EEGdata)';
N = round(window_len*srate); % window length for calculating thresholds
for comp_no = nchans:-1:1

	% Compute RMS amplitude for each window [Faster Method]
    epoch_rms = pc_data(:,comp_no).^2;
    epoch_rms = sqrt(sum(epoch_rms(bsxfun(@plus,round(1:N*(1-window_overlap):(ntimes*nepochs)-N),(0:N-1)')))/N);

	% Get statisticial parameters of the RMS data
	[pc_mu(comp_no),pc_sig(comp_no)] = accs_asr_geteegstats(epoch_rms);
end


state.pc_mu            = pc_mu;
state.pc_sig           = pc_sig;
state.pc_wt            = pc_wt;
state.cov_gmedian      = cov_gmedian;
state.Mix_matrix       = Mix_matrix;
state.srate            = srate;
