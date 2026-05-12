function [EEG,icainfo] = accs_autoICAremoval(EEG,threshold,removecomp,complist,maxcomp2rem,maxsig2rem)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_autoICAremoval
%   -   To automatically remove ICA artefacts from EEG data following ICA 
% 		using ICALABEL with dynamicaly determined thresholds
% 
% Usage: 	EEG = accs_autoICAremoval(EEG,threshold,removecomp,complist,maxcomp2rem,maxsig2rem)
% 			EEG = accs_autoICAremoval(EEG)
% 
% Inputs:
%       EEG     	= EEGLAB structure (if ICA weights are not found ICA will be computed)
% Optional Inputs:
%       threshold   = minimum threshold for ICA artefact in ICALABEL
% 					if pair of values [high low]: Determine automatically between the pairs
%       removecomp  = Remove bad components  	| 0:False | 1:True
%		complist 	= cell array of ICALABEL components to remove
% 						{'Brain','Muscle','Eye','Heart','Line Noise','Channel Noise','Other'}
%       maxcomp2rem = maximum proportion of ICA components to remove 
%       maxsig2rem  = maximum proportion of Brain ICA components to remove
% 
% Outputs:
%       EEG     	= EEGLAB structure (data cleaned if removecomp is True)
%       icainfo     = strcuture with ICA weights after artefact detection 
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

if ~exist("threshold", 'var')
	 threshold = [0.99,0.70];
end
if ~exist("removecomp", 'var')
	 removecomp = 1;
end
if ~exist("complist", 'var')
	 complist = {'Muscle','Eye','Heart','Line Noise','Channel Noise'};
end
if ~exist("maxcomp2rem", 'var')
	 maxcomp2rem = 0.1;
end
if ~exist("maxsig2rem", 'var')
	 maxsig2rem = 0.4;
end

tempEEG0    = EEG;

%% Compute ICA if not done
if isempty(tempEEG0.icaweights)
	% High pass filter
	tempEEG0 = pop_eegfiltnew(tempEEG0, 'locutoff',1,'hicutoff',0,'plotfreqz',0);
	
	% Run ICA
	tempEEG0 = pop_runica(tempEEG0, 'icatype', 'runica',...
		'extended',0,'maxsteps',50,'stop',0.01,'sphering','off');
end
	
%% Apply ICALABEL if not done
if isfield(tempEEG0.etc,'ic_classification')
	tempEEG0 = pop_iclabel(tempEEG0, 'default');
end

% Compute ICALABEL threshold dynamically
if length(threshold) == 2
	[ncompremoved,signalslost] = deal(0);
	threshold1 = threshold(1);
	threshold2 = threshold(2);
	compindx   = find(contains(tempEEG0.etc.ic_classification.ICLabel.classes,complist)); 
	while ncompremoved < maxcomp2rem*EEG.nbchan &&...
			signalslost < maxsig2rem && threshold1 > threshold2
		comp2remove = cell(length(compindx),1);
		for comp_no = 1:length(compindx)
			comp2remove{comp_no} = find(...
				(tempEEG0.etc.ic_classification.ICLabel.classifications(:,compindx(comp_no)) >= threshold1));
		end
		comp2remove = cell2mat(comp2remove);
		comp2remove = [comp2remove(:)];
		threshold1 = threshold1 - 0.0005;                    
		if length(comp2remove) > ncompremoved
			ncompremoved = length(comp2remove);
			signalslost = signalslost + ...
				sum(tempEEG0.etc.ic_classification.ICLabel.classifications(comp2remove,1));
		end
	end
else
	comp2remove = cell(length(compindx),1);
	for comp_no = 1:length(compindx)
		comp2remove{comp_no} = find(...
			(tempEEG0.etc.ic_classification.ICLabel.classifications(:,compindx(comp_no)) >= threshold));
	end
	comp2remove = cell2mat(comp2remove);
	comp2remove = [comp2remove(:)];
	if length(comp2remove) > ncompremoved
		ncompremoved = length(comp2remove);
		signalslost = signalslost + ...
			sum(tempEEG0.etc.ic_classification.ICLabel.classifications(comp2remove,1));
	end
end

%% Remove Artefactual components
if removecomp && ~isempty(comp2remove)
	tempEEG0 = pop_subcomp(tempEEG0, comp2remove, 0,0);
end

%% Output variables
EEG 					= tempEEG0;
icainfo 				= struct();
icainfo.icawinv     	= tempEEG0.icawinv;
icainfo.icaweights  	= tempEEG0.icaweights;
icainfo.icachansind 	= tempEEG0.icachansind;
icainfo.icasphere   	= tempEEG0.icasphere;
icainfo.reject      	= tempEEG0.reject;
icainfo.ICLabel     	= tempEEG0.etc.ic_classification.ICLabel;
icainfo.ncompremoved    = ncompremoved;
icainfo.comp2remove    	= comp2remove;
icainfo.signalslost 	= signalslost;