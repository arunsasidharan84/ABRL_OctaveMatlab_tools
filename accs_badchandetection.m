function [new_epochdata,badchans] = accs_badchandetection(epochdata,method,chanlist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_badchandetection   
%   - Automated bad channel detection
% 
% Inputs 
%       epochdata   = epoch data [nchan x nsamples x trials] 
% 		method 		= 
% 			0 - data covariance & correlation matrices
% 			1 - interpolate the bad channel
% 			2 - use interpolation to re-confirm the bad channel detection
%       chanlist    = string array of channel list or chanloc structure
% 
% Optional Inputs:
%       optns   = structure with options
%           covlimit            = 50^2;
%           corelstddevlimit    = 2.5;
%           covstddevlimit      = 15;
%           chanmeaniqrlimit    = 2.5;
%           chansigiqrlimit     = 4;
%
% Outputs
%       new_epochdata 	= cleaned epoch data [nchan x nsamples x trials]
%       badchans        = indices of bad channels
% 
% Disclaimer:   This code based on parmeters from accs_cleanEEG ("PrepPipeline")
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jun 2017; Arun Sasidharan, ABRL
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

try
    pkg load statistics	
catch
end
warning off
if ~exist("method", 'var')
	 method = 1;
end


defoptns.covlimit            = 50^2;
defoptns.corelstddevlimit    = 2.5;
defoptns.covstddevlimit      = 15;
defoptns.chanmeaniqrlimit    = 2.5;
defoptns.chansigiqrlimit     = 4;
defoptns.badthresholdtypes   = [1,2,4];

% Update pipelineoptns based on user input
if nargin > 3 && isstruct(varargin{1})
    optns = varargin{1};
    paramlabels = fieldnames(defoptns);
    for no = 1:length(paramlabels)        
        if ~any(ismember(fieldnames(optns),paramlabels{no}))
            optns.(paramlabels{no}) = defoptns.(paramlabels{no});
        end
    end
else
    optns = defoptns;
end



%% Get channel locations
if iscell(chanlist)
    [chanloc,~] = accs_generateChanlocs(chanlist);
elseif isstruct(chanlist) && isfield(chanlist,'X') &&...
        isfield(chanlist,'Y') && isfield(chanlist,'Z')
    chanloc = chanlist;
	chanlist = {chanloc.labels}'; 
end

[nchans,ntimes,nepochs] = size(epochdata);

% Detect bad channels and interpolate - per epoch
badchans = zeros(nepochs,nchans);

if nepochs < 1000
    for epoch_no = 1:nepochs
        if epoch_no == 1
            new_epochdata = epochdata;
        end
	    EEGdata = epochdata(:,:,epoch_no);
	    
	    EEG_covar = (EEGdata*EEGdata')./(ntimes-1);
	    EEG_covar = diag(EEG_covar);
	    EEG_corel = corrcoef(EEGdata');
	    EEG_corel = prctile(EEG_corel - eye(nchans),95,2);
	    [covar_mu,covar_sig] = deal(trimmean(EEG_covar,50),0.7413*iqr(EEG_covar));
	    [corel_mu,corel_sig] = deal(trimmean(EEG_corel,50),0.7413*iqr(EEG_corel));
        [chan_mu,chan_sig]   = deal(trimmean(abs(EEGdata),50,2),0.7413*iqr(abs(EEGdata),2));
        [data_mu,data_sig]   = deal(trimmean(chan_mu,50),trimmean(chan_sig,50));

        badchan_indx = [];
        for i = 1:length(optns.badthresholdtypes) %#ok<*PFBNS>
            switch optns.badthresholdtypes(i)
                case 1
                    badchan_tempindx = find(...
                        abs(EEG_covar) >= optns.covlimit & ...
                        abs(EEG_corel) <= max(corel_mu - (optns.corelstddevlimit*corel_sig),0)...
                        ); %#ok<*NASGU> % Value higher than EEG limits and uncorrelated
                case 2
                    badchan_tempindx = find(...
                        abs(EEG_covar) > covar_mu + (optns.covstddevlimit*covar_sig) &...
                        abs(EEG_corel) <= max(corel_mu - (optns.corelstddevlimit*corel_sig),0)...
                        );% Value higher than others and uncorrelated
                case 3
                    badchan_tempindx = find(...
                        abs(chan_mu) > abs(data_mu) + (optns.chanmeaniqrlimit*iqr(chan_mu))...
                        );
                case 4
                    badchan_tempindx = find(...
                        abs(chan_sig) > abs(data_sig) + (optns.chansigiqrlimit*iqr(chan_sig))...
                        );% Value higher than others
            end
            badchan_indx = [badchan_indx;badchan_tempindx]; %#ok<*AGROW>
        end
        badchan_indx = unique(badchan_indx);
    
	    %% Do spherical interpolation and re-confirm bad channels        
	    if ~isempty(badchan_indx) && length(badchan_indx) < (0.4*nchans) && method >= 1
		    % Do spherical interpolation of bad channels
		    EEGdata2 = accs_sphericalinterpolate(EEGdata,chanloc,badchan_indx);
    
		    % Re-confirm bad channels from interpolation performance
		    if method >= 2
			    corel_inter = diag(corr(EEGdata2',EEGdata'));
			    covar_inter = diag((EEGdata2*EEGdata')./(ntimes-1));
			    badchan_recheck = abs(covar_inter(badchan_indx)) < covar_mu + (3*covar_sig) &...
				    abs(corel_inter(badchan_indx)) > 0.5; 
			    badchan_recheck = corel_inter(badchan_indx) > 0.7;
			    if any(badchan_recheck)        
				    EEGdata2(:,badchan_recheck) = EEGdata(:,badchan_recheck);
				    badchan_indx(badchan_recheck) = []; 
			    end
		    end
	    else
		    EEGdata2 = EEGdata;
	    end
	    badchans(epoch_no,badchan_indx) = 1;
	    if length(size(epochdata)) == 3
		    new_epochdata(:,:,epoch_no) = EEGdata2;
	    elseif length(size(epochdata)) == 2
		    new_epochdata = EEGdata2;
	    end
	    fprintf('.')
    end
else
    parfor epoch_no = 1:nepochs
        if epoch_no == 1
            new_epochdata = epochdata; %#ok<PFTUSW>
        end
	    EEGdata = epochdata(:,:,epoch_no);
	    
	    EEG_covar = (EEGdata*EEGdata')./(ntimes-1);
	    EEG_covar = diag(EEG_covar);
	    EEG_corel = corrcoef(EEGdata');
	    EEG_corel = prctile(EEG_corel - eye(nchans),95,2);
	    [covar_mu,covar_sig] = deal(trimmean(EEG_covar,50),0.7413*iqr(EEG_covar));
	    [corel_mu,corel_sig] = deal(trimmean(EEG_corel,50),0.7413*iqr(EEG_corel));
        [chan_mu,chan_sig]   = deal(trimmean(abs(EEGdata),50,2),0.7413*iqr(abs(EEGdata),2));
        [data_mu,data_sig]   = deal(trimmean(chan_mu,50),trimmean(chan_sig,50));
	    
        badchan_indx = [];
        for i = 1:length(optns.badthresholdtypes) %#ok<*PFBNS>
            switch optns.badthresholdtypes(i)
                case 1
                    badchan_tempindx = find(...
                        abs(EEG_covar) >= optns.covlimit & ...
                        abs(EEG_corel) <= max(corel_mu - (optns.corelstddevlimit*corel_sig),0)...
                        ); %#ok<*NASGU> % Value higher than EEG limits and uncorrelated
                case 2
                    badchan_tempindx = find(...
                        abs(EEG_covar) > covar_mu + (optns.covstddevlimit*covar_sig) &...
                        abs(EEG_corel) <= max(corel_mu - (optns.corelstddevlimit*corel_sig),0)...
                        );% Value higher than others and uncorrelated
                case 3
                    badchan_tempindx = find(...
                        abs(chan_mu) > abs(data_mu) + (optns.chanmeaniqrlimit*iqr(chan_mu))...
                        );
                case 4
                    badchan_tempindx = find(...
                        abs(chan_sig) > abs(data_sig) + (optns.chansigiqrlimit*iqr(chan_sig))...
                        );% Value higher than others
            end
            badchan_indx = [badchan_indx;badchan_tempindx];
        end
        badchan_indx = unique(badchan_indx);
       
	    %% Do spherical interpolation and re-confirm bad channels        
	    if ~isempty(badchan_indx) && length(badchan_indx) < (0.4*nchans) && method >= 1
		    % Do spherical interpolation of bad channels
		    EEGdata2 = accs_sphericalinterpolate(EEGdata,chanloc,badchan_indx);
    
		    % Re-confirm bad channels from interpolation performance
		    if method >= 2
			    corel_inter = diag(corr(EEGdata2',EEGdata'));
			    covar_inter = diag((EEGdata2*EEGdata')./(ntimes-1));
			    badchan_recheck = abs(covar_inter(badchan_indx)) < covar_mu + (3*covar_sig) &...
				    abs(corel_inter(badchan_indx)) > 0.5; 
			    badchan_recheck = corel_inter(badchan_indx) > 0.7;
			    if any(badchan_recheck)        
				    EEGdata2(:,badchan_recheck) = EEGdata(:,badchan_recheck);
				    badchan_indx(badchan_recheck) = []; 
			    end
		    end
	    else
		    EEGdata2 = EEGdata;
	    end
	    % badchans(epoch_no,badchan_indx) = 1;
	    if length(size(epochdata)) == 3
		    new_epochdata(:,:,epoch_no) = EEGdata2;
	    elseif length(size(epochdata)) == 2
		    new_epochdata = EEGdata2;
	    end
	    fprintf('.');
    end    
end
fprintf('\n');