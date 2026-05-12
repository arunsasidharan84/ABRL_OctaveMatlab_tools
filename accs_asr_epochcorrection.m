function [new_epochdata,goodepochs] = accs_asr_epochcorrection(epochdata,state,cutoff,blocksize,blockoverlap)
% Automated epoch correction using Artifact Subspace Reconstruction (ASR) method.
try
    pkg load statistics	
catch
end
warning off

if ~exist('blocksize','var')
    blocksize = 10;
end
if ~exist('blockoverlap','var')
    blockoverlap = 0;
end
blockoverlap = floor(blocksize*(1-blockoverlap));

[nchans,ntimes,nepochs] = size(epochdata);

Mix_matrix      = state.Mix_matrix;
pc_mu           = state.pc_mu;
pc_sig          = state.pc_sig;
pc_wt           = state.pc_wt;

thresholded_wt  = diag(pc_mu + cutoff*pc_sig)*pc_wt';

range       = 1:blockoverlap:ntimes-blocksize+1;
n_blocks    = length(range);
goodepochs  = zeros(nepochs,n_blocks);
%goodepochs = ones(1,nepochs);
%new_epochdata = zeros(size(epochdata));
new_epochdata = epochdata;
for epoch_no = 1:nepochs
    EEGdata = epochdata(:,:,epoch_no);
    for block_no = 1:n_blocks
        if block_no < n_blocks
            blockindx = (range(block_no):range(block_no)+blocksize-1);
        else
            blockindx = (range(block_no):ntimes);
        end
        blockdata = EEGdata(:,blockindx);

        % Compute PCA for the epoch
        epochcov = (blockdata*blockdata')./(size(blockdata,2));
        [epoch_pc_wt,epoch_pc_residualvar] = eig(epochcov);
        [epoch_pc_residualvar,order]       = sort(reshape(diag(epoch_pc_residualvar),1,nchans)); 
        epoch_pc_wt         = epoch_pc_wt(:,order);

        % Determine which components to keep (variance below directional threshold or not admissible for rejection)
        keep    = epoch_pc_residualvar < sum((thresholded_wt*epoch_pc_wt).^2);
        goodepochs(epoch_no,block_no) = all(keep);

        % Update the reconstruction matrix (reconstruct artifact components using the mixing matrix)
        if ~goodepochs(epoch_no,block_no)
            Recon_matrix = real(Mix_matrix*pinv(bsxfun(@times,keep',epoch_pc_wt'*Mix_matrix))*epoch_pc_wt');
        else
            Recon_matrix = eye(nchans);
        end

        % Apply the reconstruction to intermediate samples (using raised-cosine blending)
        if block_no > 1
            if ~goodepochs(epoch_no,block_no) || ~goodepochs(epoch_no,block_no-1)
                blend = (1-cos(pi*(1:size(blockdata,2))/size(blockdata,2)))/2;
                new_blockdata =...
                    bsxfun(@times,blend,Recon_matrix*blockdata) +... % apply current reconstruction to last 2/3rd of the data
                    bsxfun(@times,1-blend,last_Recon_matrix*blockdata);% apply previous reconstruction to first 2/3rd of the data
            else
                new_blockdata = Recon_matrix*blockdata;
            end
        else
            new_blockdata = Recon_matrix*blockdata;
        end

        if nepochs == 1
            new_epochdata(:,blockindx)          = new_blockdata;
        else
            new_epochdata(:,blockindx,epoch_no) = new_blockdata;
        end
        last_Recon_matrix = Recon_matrix;
    end
end