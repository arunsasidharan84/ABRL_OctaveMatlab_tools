function [chanlocs,chan_absent] = accs_generateChanlocs(chanlist,chansystem)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_generateChanlocs
%   - To get channel locations compatible with EEGLAB 
% 
% Usage: [chan_loc,chan_absent] = accs_generateChanlocs(chan_list,chansystem)
% 
% Inputs:
%       chanlist    = cell list of channel labels
%       chansystem  = '10-10_70' (Default)
%                     'GSN_HydroCel_129'
% 
% Outputs:
%       chanlocs    = channel location in EEGLAB format
%       chan_absent = indices of channels that did not have a valid channel location       
% 
% NOTE: the channel locations are read from "ChanLoc64.mat" file that has a
% list of all standard 64 EEG channels in 10-10 system and also 4 channels
% that are part of the older 10-20 system (i.e., T3, T4, T5, T6). Even A1,
% A2, M1 and M2 have locations and will not be marked as "chan_absent".
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2017; Arun Sasidharan, ABRL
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

if ~exist('chansystem','var')
    chansystem = '10-05_346';
end

%% Load the default channel location file (This file should be in the path)
load(['chanloc_',chansystem,'.mat'],'defaultChanLocs');
 
%% Read channel location for each channel and store into a structure
noof_chan = length(chanlist);
%chanlocs = defaultChanLocs(1:noof_chan); %#ok<NODEF>
chanlocs  = struct(...
    'labels',[],'type','','theta',[],'radius',[],...
    'X',[],'Y',[],'Z',[],...
    'sph_theta',[],'sph_phi',[],'sph_radius',[],...
    'urchan',[],'ref','');	
chan_absent = [];
for chan_no = 1:noof_chan
    % chan_index = find(cellfun(@(x) strncmpi(x,chanlist{chan_no},...
    %     length(chanlist{chan_no})), {defaultChanLocs(:).labels}), 1, 'first'); %#ok<IDISVAR,NODEF>
    chan_index = find(cellfun(@(x) strcmpi(x,chanlist{chan_no}),...
        {defaultChanLocs(:).labels}), 1, 'first'); 
    if ~isempty(chan_index)
        %chanlocs(chan_no) = defaultChanLocs(chan_index);
        
        chanlocs(chan_no).labels    = chanlist{chan_no};
        chanlocs(chan_no).type      = defaultChanLocs(chan_index).type;
        chanlocs(chan_no).theta     = defaultChanLocs(chan_index).theta;
        chanlocs(chan_no).radius    = defaultChanLocs(chan_index).radius;
        chanlocs(chan_no).X         = defaultChanLocs(chan_index).X;
        chanlocs(chan_no).Y         = defaultChanLocs(chan_index).Y;
        chanlocs(chan_no).Z         = defaultChanLocs(chan_index).Z;
        chanlocs(chan_no).sph_theta = defaultChanLocs(chan_index).sph_theta;
        chanlocs(chan_no).sph_phi   = defaultChanLocs(chan_index).sph_phi;
        chanlocs(chan_no).sph_radius = defaultChanLocs(chan_index).sph_radius;
        chanlocs(chan_no).urchan    = chan_no;
        chanlocs(chan_no).ref       = ' ';
    else
        chan_absent = [chan_absent,chan_no]; %#ok<AGROW>
				
        % Create empty chanloc info
        chanlocs(chan_no).labels = chanlist{chan_no};
        chanlocs(chan_no).type = ' ';
        chanlocs(chan_no).theta = [];
        chanlocs(chan_no).radius = [];
        chanlocs(chan_no).X = [];
        chanlocs(chan_no).Y = [];
        chanlocs(chan_no).Z = [];
        chanlocs(chan_no).sph_theta = [];
        chanlocs(chan_no).sph_phi = [];
        chanlocs(chan_no).sph_radius = [];
        chanlocs(chan_no).urchan = chan_no;
        chanlocs(chan_no).ref = ' ';		
    end
end
