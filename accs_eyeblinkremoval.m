function [clean_EEGdata,icainfo] = accs_eyeblinkremoval(EEGdata,srate,chanlist,...
    eyechan,nepochs,nsteps,threshold,removeecg,removecomp)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_eyeblinkremoval
%   -   To remove eye artefacts from EEG data using blink detection
%   followed by ICA and ICALABEL
% 
% Usage: clean_EEGdata = accs_eyeblinkremoval(EEGdata,srate,chanlist,eyechan)
% 
% Inputs:
%       EEGdata     = eeg data matrix [nchan x nsamples]
%       srate       = sampling rate (Hz)
%   	chanlist    = string array of channel list or channel location in EEGLAB format
% Optional Inputs:
%       eyechan     = channel name for detecting eye blinks
%       nepochs     = maximum number of epochs for ICA analysis
%       nsteps      = maximum number of steps for ICA analysis
%       threshold   = minimum threshold for eye or ECG artefact in ICALABEL
% 					if pair of values [high low]: Determine automatically between the pairs
%       removeecg   = Remove ECG component also | 0:False | 1:True
%       removecomp  = Remove bad components  	| 0:False | 1:True
% 
% Outputs:
%       clean_EEGdata   = cleaned eeg data matrix [nchan x nsamples]
%       icainfo         = strcuture with ICA weights after eyeblink removal 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2024; Arun Sasidharan, CCS, NIMHANS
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

if ~exist("eyechan", 'var')
	 eyechan = 'FP1';
end
if ~exist("nepochs", 'var')
	 nepochs = 10;
end
if ~exist("nsteps", 'var')
	 nsteps = 100;
end
if ~exist("threshold", 'var')
	 threshold = [0.99,0.70];
end
if ~exist("removeecg", 'var')
	 removeecg = 0;
end
if ~exist("removecomp", 'var')
	 removecomp = 1;
end
epoch_lims = [-1,1];

if isstruct(chanlist)
	chan_loc = chanlist;
	chanlist = {chanlist.labels}';
else
	% Get channel locations
	try
		[chan_loc,~] = accs_generateChanlocs(chanlist);
	catch
		chan_loc = [];
	end
end

tempEEG0    = accs_createEEGLABformat(EEGdata,srate,chan_loc);


%% High pass filter
tempEEG0 = pop_eegfiltnew(tempEEG0, 'locutoff',1,'hicutoff',0,'plotfreqz',0);

%% Detect eye blinks
blinkchanindx = strcmpi(chanlist,eyechan);
blinkevts   = accs_eyeblinkdetection(EEGdata(blinkchanindx,:),srate);

%% Generate eye blink epochs
if ~isempty(blinkevts)
	tempepochs0 = eeg_addnewevents(tempEEG0,{[blinkevts{:}]},{999});
	tempepochs0 = pop_epoch(tempepochs0,{999},epoch_lims);
else
	tempepochs0 = eeg_regepochs(tempEEG0, 'recurrence', ...
		abs(diff(epoch_lims)), 'limits',epoch_lims,'rmbase', NaN);
end
tempepochs0 = pop_select(tempepochs0,'trial',...
    randperm(tempepochs0.trials,min([nepochs,tempepochs0.trials])));

%% Do ICA and detect eye blink artefacts using ICALABEL
try
	tempepochs0 = pop_runica(tempepochs0, 'icatype', 'binica',...
		'extended',0,'maxsteps',nsteps,'stop',0.01,'sphering','off');
    
    % Remove temp ICA files
    icatempfiles = dir('binica*.*');
    icatempfiles = {icatempfiles.name};
    for i = 1:length(icatempfiles)
      delete(icatempfiles{i});
    end
    
catch error5
	tempepochs0 = pop_runica(tempepochs0, 'icatype', 'runica',...
		'extended',0,'maxsteps',nsteps,'stop',0.01,'sphering','off');
end
tempepochs0 = pop_iclabel(tempepochs0, 'default');

% Compute ICALABEL threshold dynamically
if length(threshold) == 2
	[ncompremoved,signalslost] = deal(0);
	threshold1 = threshold(1);
	threshold2 = threshold(2);
	while ncompremoved < 0.1*length(chanlist) &&...
			signalslost < 0.4 && threshold1 > threshold2
		if removeecg == 1
			comp2remove = find(...
				(tempepochs0.etc.ic_classification.ICLabel.classifications(:,3) >= threshold1) |...
				(tempepochs0.etc.ic_classification.ICLabel.classifications(:,4) >= threshold1));
		else
			comp2remove = find(...
				(tempepochs0.etc.ic_classification.ICLabel.classifications(:,3) >= threshold1));
		end
		threshold1 = threshold1 - 0.0005;                    
		if length(comp2remove) > ncompremoved
			ncompremoved = length(comp2remove);
			signalslost = signalslost + ...
				sum(tempepochs0.etc.ic_classification.ICLabel.classifications(comp2remove,1));
		end
	end
else
	if removeecg == 1
		comp2remove = find(...
			(tempepochs0.etc.ic_classification.ICLabel.classifications(:,3) >= threshold) |...
			(tempepochs0.etc.ic_classification.ICLabel.classifications(:,4) >= threshold));
	else
		comp2remove = find(...
			(tempepochs0.etc.ic_classification.ICLabel.classifications(:,3) >= threshold));
	end
	
	ncompremoved = length(comp2remove);
	signalslost = ...
		sum(tempepochs0.etc.ic_classification.ICLabel.classifications(comp2remove,1));

end

% if removeecg == 1
    % tempepochs0 = pop_icflag(tempepochs0,...
        % [...
        % NaN NaN;...             Brain
        % NaN NaN;...             Muscle
        % threshold 1;...         Eye
        % NaN NaN;...             Heart
        % NaN NaN;...             Line Noise
        % NaN NaN;...             Channel Noise
        % NaN NaN...              Other
        % ]);
% else
        % tempepochs0 = pop_icflag(tempepochs0,...
        % [...
        % NaN NaN;...             Brain
        % NaN NaN;...             Muscle
        % threshold 1;...         Eye
        % threshold 1;...         Heart
        % NaN NaN;...             Line Noise
        % NaN NaN;...             Channel Noise
        % NaN NaN...              Other
        % ]);
% end
% comp2remove = find(tempepochs0.reject.gcompreject);

%% Remove eye blink component
tempEEG0.icawinv     = tempepochs0.icawinv;
tempEEG0.icaweights  = tempepochs0.icaweights;
tempEEG0.icachansind = tempepochs0.icachansind;
tempEEG0.icasphere   = tempepochs0.icasphere;
tempEEG0.data 		 = EEGdata; 
if removecomp && ~isempty(comp2remove)
	tempEEG0 = pop_subcomp(tempEEG0, comp2remove, 0,0);
end

%% Output variables
clean_EEGdata 			= tempEEG0.data;
icainfo 				= struct();
icainfo.icawinv     	= tempEEG0.icawinv;
icainfo.icaweights  	= tempEEG0.icaweights;
icainfo.icachansind 	= tempEEG0.icachansind;
icainfo.icasphere   	= tempEEG0.icasphere;
icainfo.reject      	= tempEEG0.reject;
icainfo.ICLabel     	= tempepochs0.etc.ic_classification.ICLabel;
icainfo.ncompremoved    = ncompremoved;
icainfo.comp2remove    	= comp2remove;
icainfo.signalslost 	= signalslost;
